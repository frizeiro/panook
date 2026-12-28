//
//  AccessibilityPermission.swift
//  Panook
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import AppKit
import ApplicationServices

/// Tracks whether Panook is trusted for the Accessibility API and asks for it when needed.
///
/// Changes are picked up from the system's `com.apple.accessibility.api` distributed notification, so there is no polling while idle.
@MainActor
final class AccessibilityPermission {

    // MARK: - Static Private Variables

    private static let changeNotification = Notification.Name("com.apple.accessibility.api")
    private static let promptOptionKey = "AXTrustedCheckOptionPrompt"
    private static let settingsURL = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")

    // MARK: - Internal Variables

    /// Whether the Accessibility permission is currently granted.
    private(set) var isGranted: Bool

    /// Called on the main actor whenever `isGranted` changes.
    var onChange: ((Bool) -> Void)?

    // MARK: - Private Variables

    /// Written only in `init`, read only in `deinit`.
    nonisolated(unsafe) private var observer: NSObjectProtocol?

    // MARK: - Life Cycle

    init() {
        isGranted = AXIsProcessTrusted()
        observer = DistributedNotificationCenter.default().addObserver(
            forName: Self.changeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.scheduleRefresh()
            }
        }
    }

    deinit {
        if let observer {
            DistributedNotificationCenter.default().removeObserver(observer)
        }
    }

    // MARK: - Internal Methods

    /// Shows the system prompt that leads the user to the Accessibility settings.
    func request() {
        let options = [Self.promptOptionKey: true] as CFDictionary
        let granted = AXIsProcessTrustedWithOptions(options)
        guard granted != isGranted else { return }
        isGranted = granted
        onChange?(granted)
    }

    /// Opens Privacy & Security › Accessibility in System Settings.
    func openSettings() {
        guard let url = Self.settingsURL else { return }
        NSWorkspace.shared.open(url)
    }

    // MARK: - Private Methods

    /// The trust flag is updated a moment after the notification arrives, so it is read again shortly after.
    private func scheduleRefresh() {
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(500))
            self?.refresh()
        }
    }

    private func refresh() {
        let granted = AXIsProcessTrusted()
        guard granted != isGranted else { return }
        isGranted = granted
        onChange?(granted)
    }
}
