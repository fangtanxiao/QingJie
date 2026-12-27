import AppKit
import Carbon

/// Registers Carbon global hotkeys that work while 轻截 is running in the menu bar.
final class HotKeyManager {
    enum Action: UInt32, CaseIterable {
        case area = 1
        case fullScreen = 2
        case window = 3
        case settings = 4

        var title: String {
            switch self {
            case .area: return "区域截图"
            case .fullScreen: return "全屏截图"
            case .window: return "窗口截图"
            case .settings: return "打开设置"
            }
        }

        var icon: String {
            switch self {
            case .area: return "viewfinder"
            case .fullScreen: return "rectangle.dashed"
            case .window: return "macwindow"
            case .settings: return "gearshape"
            }
        }

        var keyCode: UInt32 {
            switch self {
            case .area: return UInt32(kVK_ANSI_A)
            case .fullScreen: return UInt32(kVK_ANSI_F)
            case .window: return UInt32(kVK_ANSI_W)
            case .settings: return UInt32(kVK_ANSI_Comma)
            }
        }

        var carbonModifiers: UInt32 {
            UInt32(controlKey) | UInt32(optionKey)
        }

        var shortcutDisplay: String {
            switch self {
            case .area: return "⌃⌥A"
            case .fullScreen: return "⌃⌥F"
            case .window: return "⌃⌥W"
            case .settings: return "⌃⌥,"
            }
        }
    }

    var onAction: ((Action) -> Void)?
    private var handlerRef: EventHandlerRef?
    private var hotKeyRefs: [EventHotKeyRef] = []
    private var isRegistered = false

    init() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        let selfPointer = Unmanaged.passUnretained(self).toOpaque()
        let status = InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, userData -> OSStatus in
                guard let event, let userData else { return OSStatus(eventNotHandledErr) }
                var hotKeyID = EventHotKeyID()
                let result = GetEventParameter(
                    event,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &hotKeyID
                )
                guard result == noErr else { return result }
                let manager = Unmanaged<HotKeyManager>.fromOpaque(userData).takeUnretainedValue()
                manager.handle(hotKeyID: hotKeyID.id)
                return noErr
            },
            1,
            &eventType,
            selfPointer,
            &handlerRef
        )
        if status != noErr {
            NSLog("轻截: InstallEventHandler failed with status \(status)")
        }
    }

    deinit {
        unregister()
        if let handlerRef {
            RemoveEventHandler(handlerRef)
        }
    }

    func setEnabled(_ enabled: Bool) {
        if enabled == isRegistered { return }
        if enabled {
            register()
        } else {
            unregister()
        }
    }

    private func handle(hotKeyID: UInt32) {
        guard let action = Action(rawValue: hotKeyID) else { return }
        DispatchQueue.main.async { [weak self] in
            self?.onAction?(action)
        }
    }

    private func register() {
        hotKeyRefs.removeAll()
        for action in Action.allCases {
            var ref: EventHotKeyRef?
            let hotKeyID = EventHotKeyID(signature: OSType(0x514A4945), id: action.rawValue) // "QJIE"
            let status = RegisterEventHotKey(
                action.keyCode,
                action.carbonModifiers,
                hotKeyID,
                GetApplicationEventTarget(),
                0,
                &ref
            )
            if status == noErr, let ref {
                hotKeyRefs.append(ref)
            } else {
                NSLog("轻截: RegisterEventHotKey \(action.shortcutDisplay) failed with status \(status)")
            }
        }
        isRegistered = true
    }

    private func unregister() {
        for ref in hotKeyRefs {
            UnregisterEventHotKey(ref)
        }
        hotKeyRefs.removeAll()
        isRegistered = false
    }
}
