//
//  CommandTabInterceptor.swift
//  Panook
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import AppKit
import Carbon.HIToolbox

/// Takes over Cmd+Tab and Cmd+Shift+Tab from the system app switcher, when the user turns that option on.
///
/// macOS reserves Cmd+Tab, so `RegisterEventHotKey` cannot claim it. A keyboard event tap (Accessibility permission) sees each key press, swallows only Cmd+Tab and Cmd+Shift+Tab, and passes every other key through untouched. The tap exists only while the option is on.
@MainActor
final class CommandTabInterceptor {

    // MARK: - Private Variables

    private let onPress: (HotKey.Action) -> Void
    private var tap: CFMachPort?
    private var source: CFRunLoopSource?

    // MARK: - Life Cycle

    init(onPress: @escaping (HotKey.Action) -> Void) {
        self.onPress = onPress
    }

    // MARK: - Internal Methods

    /// Installs the event tap. Returns `false` when macOS refuses it (no Accessibility permission).
    func start() -> Bool {
        guard tap == nil else { return true }

        let mask = CGEventMask(1 << CGEventType.keyDown.rawValue)
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: Self.callback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else { return false }

        let source = CFMachPortCreateRunLoopSource(nil, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        self.tap = tap
        self.source = source
        return true
    }

    func stop() {
        if let tap {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFMachPortInvalidate(tap)
        }
        if let source {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        tap = nil
        source = nil
    }

    // MARK: - Private Methods

    /// Whether the key press is Cmd+Tab (with or without Shift, and nothing else held).
    nonisolated private static func action(for event: CGEvent) -> HotKey.Action? {
        guard event.getIntegerValueField(.keyboardEventKeycode) == Int64(kVK_Tab) else { return nil }
        let flags = event.flags
        guard flags.contains(.maskCommand),
              !flags.contains(.maskControl),
              !flags.contains(.maskAlternate) else { return nil }
        return flags.contains(.maskShift) ? .backward : .forward
    }

    private func reenable() {
        if let tap {
            CGEvent.tapEnable(tap: tap, enable: true)
        }
    }

    private func handle(_ action: HotKey.Action) {
        onPress(action)
    }

    /// Runs on the main run loop for every key press while the tap is on; it must stay quick.
    private static let callback: CGEventTapCallBack = { _, type, event, userInfo in
        guard let userInfo else { return Unmanaged.passUnretained(event) }
        nonisolated(unsafe) let context = userInfo

        // macOS disables a tap that is too slow or after secure input; turn it back on.
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            MainActor.assumeIsolated {
                Unmanaged<CommandTabInterceptor>.fromOpaque(context).takeUnretainedValue().reenable()
            }
            return Unmanaged.passUnretained(event)
        }

        guard type == .keyDown, let action = action(for: event) else {
            return Unmanaged.passUnretained(event)
        }
        MainActor.assumeIsolated {
            Unmanaged<CommandTabInterceptor>.fromOpaque(context).takeUnretainedValue().handle(action)
        }
        return nil
    }
}
