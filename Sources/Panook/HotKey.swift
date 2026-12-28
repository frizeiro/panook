//
//  HotKey.swift
//  Panook
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import Carbon.HIToolbox

/// Global Option+Tab and Option+Shift+Tab shortcuts through Carbon's `RegisterEventHotKey`, which needs no permission.
///
/// Registered hot keys keep firing while Panook is active, so repeated Tab presses arrive here too.
@MainActor
final class HotKey {

    // MARK: - Internal Variables

    enum Action: UInt32 {
        case forward = 1
        case backward = 2
    }

    /// Whether the handler and both shortcuts were registered. False when another app already owns Option+Tab.
    private(set) var isAvailable = true

    // MARK: - Static Private Variables

    /// Four-char code 'PNOK' that tags Panook's hot keys.
    private static let signature: OSType = 0x504E_4F4B

    // MARK: - Private Variables

    private let onPress: (Action) -> Void
    nonisolated(unsafe) private var hotKeyRefs: [EventHotKeyRef] = []
    nonisolated(unsafe) private var handlerRef: EventHandlerRef?

    // MARK: - Life Cycle

    init(onPress: @escaping (Action) -> Void) {
        self.onPress = onPress
        installHandler()
        register(
            .forward,
            modifiers: optionKey
        )
        register(
            .backward,
            modifiers: optionKey | shiftKey
        )
    }

    deinit {
        hotKeyRefs.forEach { UnregisterEventHotKey($0) }
        if let handlerRef {
            RemoveEventHandler(handlerRef)
        }
    }

    // MARK: - Private Methods

    private func handle(_ action: Action) {
        onPress(action)
    }

    private func installHandler() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        let userData = Unmanaged.passUnretained(self).toOpaque()

        let status = InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, userData in
                guard let event, let userData else { return OSStatus(eventNotHandledErr) }

                var hotKeyID = EventHotKeyID()
                let status = GetEventParameter(
                    event,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &hotKeyID
                )
                guard status == noErr,
                      hotKeyID.signature == HotKey.signature,
                      let action = HotKey.Action(rawValue: hotKeyID.id) else {
                    return OSStatus(eventNotHandledErr)
                }

                // Carbon delivers hot key events on the main thread.
                MainActor.assumeIsolated {
                    Unmanaged<HotKey>.fromOpaque(userData).takeUnretainedValue().handle(action)
                }
                return noErr
            },
            1,
            &eventType,
            userData,
            &handlerRef
        )
        if status != noErr {
            isAvailable = false
            NSLog("Panook: could not install the hot key handler (status \(status))")
        }
    }

    private func register(
        _ action: Action,
        modifiers: Int
    ) {
        var ref: EventHotKeyRef?
        let id = EventHotKeyID(
            signature: Self.signature,
            id: action.rawValue
        )
        let status = RegisterEventHotKey(
            UInt32(kVK_Tab),
            UInt32(modifiers),
            id,
            GetApplicationEventTarget(),
            0,
            &ref
        )
        if status == noErr, let ref {
            hotKeyRefs.append(ref)
        } else {
            isAvailable = false
            NSLog("Panook: could not register hot key \(action) (status \(status))")
        }
    }
}
