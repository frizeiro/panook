//
//  PrivateWindowFinder.swift
//  Panook
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import ApplicationServices
import Foundation

/// Finds an app's windows on every Space through undocumented macOS functions, the only part of Panook that is not public API.
///
/// The public Accessibility API only lists windows on the current Space. `_AXUIElementCreateWithRemoteToken` builds the Accessibility element of any window of an app from its element id, so trying the ids in turn finds the windows of every Space; `_AXUIElementGetWindow` gives each one its window server number, and `SLSCopySpacesForWindows` the Spaces it is on (a background tab is on none).
///
/// The functions are looked up at run time with `dlsym`, never linked: if a macOS version removes them, `shared` is `nil` and Panook falls back to remembering windows Space by Space.
final class PrivateWindowFinder: @unchecked Sendable {

    // MARK: - Internal Variables

    /// A window found by the lookup.
    struct FoundWindow: @unchecked Sendable {
        let element: AXUIElement
        let windowID: CGWindowID
        let isMinimized: Bool
    }

    /// The finder, or `nil` when this macOS lacks the functions it needs.
    static let shared = PrivateWindowFinder()

    // MARK: - Static Private Variables

    /// Element ids tried per app. Real windows were measured at ids up to about 1,000.
    private static let maximumElementID: UInt64 = 3_000

    /// Time limit per app, so a hung app cannot hold the lookup.
    private static let timeLimit: TimeInterval = 0.3

    /// Timeout of each Accessibility call during the lookup.
    private static let messagingTimeout: Float = 0.1

    /// Constant the remote token carries after the pid ("coco").
    private static let tokenMagic: Int32 = 0x636f_636f

    // MARK: - Private Variables

    private typealias CreateWithRemoteToken = @convention(c) (CFData) -> Unmanaged<AXUIElement>?
    private typealias GetWindow = @convention(c) (AXUIElement, UnsafeMutablePointer<CGWindowID>) -> AXError
    private typealias MainConnectionID = @convention(c) () -> Int32
    private typealias CopySpacesForWindows = @convention(c) (Int32, Int32, CFArray) -> Unmanaged<CFArray>?

    private let createWithRemoteToken: CreateWithRemoteToken
    private let getWindow: GetWindow
    private let copySpacesForWindows: CopySpacesForWindows?
    private let connection: Int32

    // MARK: - Life Cycle

    private init?() {
        let accessibility = dlopen("/System/Library/Frameworks/ApplicationServices.framework/ApplicationServices", RTLD_NOW)
        guard let create = dlsym(accessibility, "_AXUIElementCreateWithRemoteToken"),
              let getWindow = dlsym(accessibility, "_AXUIElementGetWindow") else { return nil }
        createWithRemoteToken = unsafeBitCast(create, to: CreateWithRemoteToken.self)
        self.getWindow = unsafeBitCast(getWindow, to: GetWindow.self)

        // Without the Spaces function, windows are still found, but background tabs are only told apart on the current Space.
        let skyLight = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_NOW)
        if let connection = dlsym(skyLight, "SLSMainConnectionID"),
           let spaces = dlsym(skyLight, "SLSCopySpacesForWindows") {
            self.connection = unsafeBitCast(connection, to: MainConnectionID.self)()
            copySpacesForWindows = unsafeBitCast(spaces, to: CopySpacesForWindows.self)
        } else {
            self.connection = 0
            copySpacesForWindows = nil
        }
    }

    // MARK: - Internal Methods

    /// Standard windows of the app on every Space, background tabs included. Slow (tens of milliseconds): call it off the main thread.
    func windows(of pid: Int32) -> [FoundWindow] {
        let deadline = Date().addingTimeInterval(Self.timeLimit)
        var found: [FoundWindow] = []
        for elementID in 0..<Self.maximumElementID {
            if elementID % 100 == 0, Date() > deadline { break }
            guard let element = createWithRemoteToken(Self.token(pid: pid, elementID: elementID))?.takeRetainedValue() else { continue }
            AXUIElementSetMessagingTimeout(element, Self.messagingTimeout)
            guard Self.string(element, kAXSubroleAttribute) == kAXStandardWindowSubrole as String,
                  let windowID = windowID(of: element) else { continue }
            var minimized: CFTypeRef?
            AXUIElementCopyAttributeValue(element, kAXMinimizedAttribute as CFString, &minimized)
            found.append(
                FoundWindow(
                    element: element,
                    windowID: windowID,
                    isMinimized: (minimized as? Bool) ?? false
                )
            )
        }
        return found
    }

    /// Window server number of a window element.
    func windowID(of element: AXUIElement) -> CGWindowID? {
        var windowID: CGWindowID = 0
        guard getWindow(element, &windowID) == .success, windowID != 0 else { return nil }
        return windowID
    }

    /// Number of Spaces the window is on (0 for a background tab); `nil` when the window server cannot be asked.
    func spaceCount(of windowID: CGWindowID) -> Int? {
        guard let copySpacesForWindows else { return nil }
        // Mask 7: current and other Spaces, of every kind.
        guard let spaces = copySpacesForWindows(connection, 7, [windowID] as CFArray)?.takeRetainedValue() else { return nil }
        return CFArrayGetCount(spaces)
    }

    // MARK: - Private Methods

    /// Remote token layout: pid (4 bytes), zero (4), "coco" (4), element id (8).
    private static func token(
        pid: Int32,
        elementID: UInt64
    ) -> CFData {
        var data = Data(count: 20)
        data.withUnsafeMutableBytes { bytes in
            bytes.storeBytes(of: pid, toByteOffset: 0, as: Int32.self)
            bytes.storeBytes(of: Int32(0), toByteOffset: 4, as: Int32.self)
            bytes.storeBytes(of: tokenMagic, toByteOffset: 8, as: Int32.self)
            bytes.storeBytes(of: elementID, toByteOffset: 12, as: UInt64.self)
        }
        return data as CFData
    }

    private static func string(
        _ element: AXUIElement,
        _ attribute: String
    ) -> String? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else { return nil }
        return value as? String
    }
}
