import AppKit
import Carbon.HIToolbox

struct GlobalShortcut: Equatable {
    var keyCode: UInt16
    var modifiers: UInt
    var isEnabled: Bool

    static let `default` = GlobalShortcut(
        keyCode: UInt16(kVK_ANSI_C),
        modifiers: NSEvent.ModifierFlags([.control, .option]).rawValue,
        isEnabled: true
    )

    var flags: NSEvent.ModifierFlags {
        NSEvent.ModifierFlags(rawValue: modifiers)
    }

    /// Carbon RegisterEventHotKey uses cmdKey, shiftKey, optionKey, and controlKey.
    var carbonModifiers: UInt32 {
        var value: UInt32 = 0
        if flags.contains(.command) { value |= UInt32(cmdKey) }
        if flags.contains(.shift) { value |= UInt32(shiftKey) }
        if flags.contains(.option) { value |= UInt32(optionKey) }
        if flags.contains(.control) { value |= UInt32(controlKey) }
        return value
    }

    var display: String {
        guard hasPrimaryModifier else { return "None" }
        var text = ""
        if flags.contains(.control) { text += "⌃" }
        if flags.contains(.option) { text += "⌥" }
        if flags.contains(.shift) { text += "⇧" }
        if flags.contains(.command) { text += "⌘" }
        text += KeyNames.name(for: keyCode)
        return text
    }

    var hasPrimaryModifier: Bool {
        flags.contains(.command) || flags.contains(.option) || flags.contains(.control)
    }
}

/// Local shortcuts while the popover is open. Control-Option-F picks foreground, Control-Option-B picks background.
enum PopoverPick {
    static let foreground = GlobalShortcut(
        keyCode: UInt16(kVK_ANSI_F),
        modifiers: NSEvent.ModifierFlags([.control, .option]).rawValue,
        isEnabled: true
    )
    static let background = GlobalShortcut(
        keyCode: UInt16(kVK_ANSI_B),
        modifiers: NSEvent.ModifierFlags([.control, .option]).rawValue,
        isEnabled: true
    )

    static func slot(matching event: NSEvent) -> ColorSlot? {
        let flags = event.modifierFlags.intersection([.command, .control, .option, .shift])
        guard flags == NSEvent.ModifierFlags([.control, .option]) else { return nil }
        if event.keyCode == foreground.keyCode {
            return .foreground
        }
        if event.keyCode == background.keyCode {
            return .background
        }
        return nil
    }
}

enum KeyNames {
    static func name(for keyCode: UInt16) -> String {
        names[keyCode] ?? "Key \(keyCode)"
    }

    private static let names: [UInt16: String] = [
        0: "A", 1: "S", 2: "D", 3: "F", 4: "H", 5: "G", 6: "Z", 7: "X",
        8: "C", 9: "V", 11: "B", 12: "Q", 13: "W", 14: "E", 15: "R",
        16: "Y", 17: "T", 18: "1", 19: "2", 20: "3", 21: "4", 22: "6",
        23: "5", 24: "=", 25: "9", 26: "7", 27: "-", 28: "8", 29: "0",
        30: "]", 31: "O", 32: "U", 33: "[", 34: "I", 35: "P", 37: "L",
        38: "J", 39: "'", 40: "K", 41: ";", 42: "\\", 43: ",", 44: "/",
        45: "N", 46: "M", 47: ".", 49: "Space", 50: "`",
        36: "Return", 48: "Tab", 51: "Delete", 53: "Esc", 117: "Forward Delete",
        123: "Left", 124: "Right", 125: "Down", 126: "Up",
        122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6",
        98: "F7", 100: "F8", 101: "F9", 109: "F10", 103: "F11", 111: "F12"
    ]
}

final class HotkeyController {
    var onPress: () -> Void = {}
    var onRecorded: (GlobalShortcut) -> Void = { _ in }
    var onRecordCancelled: () -> Void = {}
    var onRecordRejected: (String) -> Void = { _ in }

    private var hotKey: EventHotKeyRef?
    private var handler: EventHandlerRef?
    private var recordingMonitor: Any?

    func installHandlerIfNeeded() {
        guard handler == nil else { return }
        var spec = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        let status = InstallEventHandler(
            GetApplicationEventTarget(),
            hotkeyEventHandler,
            1,
            &spec,
            Unmanaged.passUnretained(self).toOpaque(),
            &handler
        )
        if status != noErr {
            handler = nil
        }
    }

    @discardableResult
    func register(_ shortcut: GlobalShortcut) -> Bool {
        unregisterHotKey()
        guard shortcut.isEnabled, shortcut.hasPrimaryModifier else { return false }
        installHandlerIfNeeded()
        guard handler != nil else { return false }
        let hotKeyID = EventHotKeyID(signature: OSType(0x43545354), id: 1)
        var registered: EventHotKeyRef?
        let status = RegisterEventHotKey(
            UInt32(shortcut.keyCode),
            shortcut.carbonModifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &registered
        )
        guard status == noErr, let registered else { return false }
        hotKey = registered
        return true
    }

    func unregisterHotKey() {
        if let hotKey {
            UnregisterEventHotKey(hotKey)
            self.hotKey = nil
        }
    }

    func beginRecording() {
        endRecording()
        recordingMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            self.handleRecording(event)
            return nil
        }
    }

    func endRecording() {
        if let recordingMonitor {
            NSEvent.removeMonitor(recordingMonitor)
            self.recordingMonitor = nil
        }
    }

    private func handleRecording(_ event: NSEvent) {
        if event.keyCode == UInt16(kVK_Escape) {
            endRecording()
            onRecordCancelled()
            return
        }
        let flags = event.modifierFlags.intersection([.command, .shift, .option, .control])
        let shortcut = GlobalShortcut(keyCode: event.keyCode, modifiers: flags.rawValue, isEnabled: true)
        if event.keyCode == UInt16(kVK_Delete) && !shortcut.hasPrimaryModifier {
            endRecording()
            onRecorded(GlobalShortcut(keyCode: event.keyCode, modifiers: 0, isEnabled: false))
            return
        }
        guard shortcut.hasPrimaryModifier else {
            onRecordRejected("Use Control, Option, or Command, plus a key.")
            return
        }
        endRecording()
        onRecorded(shortcut)
    }
}

private let hotkeyEventHandler: EventHandlerUPP = { _, _, userData in
    guard let userData else { return OSStatus(eventNotHandledErr) }
    let controller = Unmanaged<HotkeyController>.fromOpaque(userData).takeUnretainedValue()
    DispatchQueue.main.async {
        controller.onPress()
    }
    return noErr
}
