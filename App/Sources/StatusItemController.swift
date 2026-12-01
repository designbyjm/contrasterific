import AppKit
import SwiftUI

final class StatusItemController: NSObject, NSPopoverDelegate {
    private let model: AppModel
    private let actions: AppActions
    private let hotkeys = HotkeyController()
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let popover = NSPopover()
    private var sampler: NSColorSampler?
    private var iconFlash: DispatchWorkItem?
    private var pickMonitor: Any?

    init(model: AppModel, actions: AppActions) {
        self.model = model
        self.actions = actions
        super.init()
    }

    func start() {
        configureStatusItem()
        configurePopover()
        wireActions()
        hotkeys.installHandlerIfNeeded()
        installPickMonitor()
        applyShortcut(model.shortcut)
        model.refreshLaunchAtLogin()
    }

    func togglePopover() {
        if popover.isShown {
            popover.performClose(nil)
        } else {
            presentPopover()
        }
    }

    func presentPopover() {
        guard let button = statusItem.button else { return }
        updateMaxHeight()
        if !popover.isShown {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
        button.isHighlighted = true
        makePopoverKey()
    }

    private func configureStatusItem() {
        guard let button = statusItem.button else { return }
        applyIcon()
        button.target = self
        button.action = #selector(handleClick(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.toolTip = "Contrasterific"
        button.setAccessibilityLabel("Contrasterific")
    }

    private func configurePopover() {
        let root = PopoverView()
            .environmentObject(model)
            .environmentObject(actions)
        let host = NSHostingController(rootView: root)
        host.sizingOptions = [.preferredContentSize]
        popover.contentViewController = host
        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self
        popover.contentSize = NSSize(width: Theme.popoverWidth, height: Theme.barHeight)
    }

    private func wireActions() {
        actions.pickForeground = { [weak self] in self?.pick(.foreground) }
        actions.pickBackground = { [weak self] in self?.pick(.background) }
        actions.beginRecording = { [weak self] in self?.hotkeys.beginRecording() }
        actions.endRecording = { [weak self] in self?.hotkeys.endRecording() }
        actions.onContentHeight = { [weak self] height in
            // Resize after SwiftUI finishes its layout pass. Resizing the popover from inside
            // the pass re-enters NSHostingView layout, which AppKit skips with a warning.
            DispatchQueue.main.async {
                self?.updatePopoverHeight(height)
            }
        }
        hotkeys.onPress = { [weak self] in
            self?.togglePopover()
        }
        hotkeys.onRecorded = { [weak self] shortcut in
            self?.model.updateShortcut(shortcut)
        }
        hotkeys.onRecordCancelled = { [weak self] in
            self?.model.cancelRecording()
        }
        hotkeys.onRecordRejected = { [weak self] message in
            self?.model.shortcutWarning = message
        }
        model.onShortcutChanged = { [weak self] shortcut in
            self?.applyShortcut(shortcut)
        }
    }

    private func applyShortcut(_ shortcut: GlobalShortcut) {
        let registered = hotkeys.register(shortcut)
        if shortcut.isEnabled && shortcut.hasPrimaryModifier && !registered {
            model.shortcutWarning = "That shortcut is already in use. Try another combination."
        } else if registered || !shortcut.isEnabled {
            if model.shortcutWarning == "That shortcut is already in use. Try another combination." {
                model.shortcutWarning = nil
            }
        }
    }

    private func installPickMonitor() {
        guard pickMonitor == nil else { return }
        pickMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            guard self.popover.isShown, !self.model.isRecordingShortcut else { return event }
            guard let slot = PopoverPick.slot(matching: event) else { return event }
            self.pick(slot)
            return nil
        }
    }

    private func pick(_ slot: ColorSlot) {
        let sampler = NSColorSampler()
        self.sampler = sampler
        // The system loupe wants the whole screen. Close the popover, then bring it back.
        popover.performClose(nil)
        sampler.show { [weak self] color in
            DispatchQueue.main.async {
                guard let self else { return }
                self.sampler = nil
                if let color, let sample = ScreenColorSampler.convert(color) {
                    self.model.applyPick(sample.color, to: slot, note: sample.note)
                } else if color != nil {
                    self.model.samplingNote = "That pixel could not be converted to sRGB."
                }
                self.presentPopover()
            }
        }
    }

    private func updateMaxHeight() {
        let screen = statusItem.button?.window?.screen ?? NSScreen.main
        let visible = screen?.visibleFrame.height ?? 800
        actions.maxHeight = max(480, visible - 16)
    }

    private func updatePopoverHeight(_ height: CGFloat) {
        let clamped = min(max(height, Theme.barHeight), actions.maxHeight)
        let width = actions.currentWidth
        let size = NSSize(width: width, height: clamped)
        if abs(popover.contentSize.height - clamped) > 1 || abs(popover.contentSize.width - width) > 1 {
            popover.contentSize = size
        }
    }

    private func makePopoverKey() {
        activate()
        popover.contentViewController?.view.window?.makeKey()
    }

    private func activate() {
        if #available(macOS 14, *) {
            NSApp.activate()
        } else {
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    private func applyIcon() {
        guard let button = statusItem.button else { return }
        // The Swap mark as a template image, so macOS tints it for light, dark and highlighted menu bars.
        if let glyph = NSImage(named: "MenuBarGlyph") {
            glyph.isTemplate = true
            glyph.size = NSSize(width: 18, height: 18)
            glyph.accessibilityDescription = "Contrasterific"
            button.image = glyph
        } else {
            button.image = templateSymbol("circle.lefthalf.filled", pointSize: 15, weight: .medium, accessibilityDescription: "Contrasterific")
        }
        button.imagePosition = .imageOnly
    }

    private func flashCopiedIcon() {
        guard let button = statusItem.button else { return }
        iconFlash?.cancel()
        button.image = templateSymbol("checkmark", pointSize: 14, weight: .semibold, accessibilityDescription: "Copied")
        let work = DispatchWorkItem { [weak self] in
            self?.applyIcon()
        }
        iconFlash = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0, execute: work)
    }

    private func copy(_ text: String, token: CopyToken) {
        guard Clipboard.copy(text) else { return }
        model.noteCopied(token)
        if !popover.isShown {
            flashCopiedIcon()
        }
    }

    @objc private func handleClick(_ sender: Any?) {
        guard let event = NSApp.currentEvent else {
            togglePopover()
            return
        }
        if event.type == .rightMouseUp || event.modifierFlags.contains(.control) {
            if popover.isShown {
                popover.performClose(nil)
            }
            showMenu()
            return
        }
        togglePopover()
    }

    @objc private func presentFromMenu() {
        presentPopover()
    }

    @objc private func openSettings() {
        model.showingSettings = true
        presentPopover()
    }

    @objc private func copyForegroundFromMenu() {
        copy(model.foregroundCopyText(), token: .foreground)
    }

    @objc private func copyBackgroundFromMenu() {
        copy(model.backgroundCopyText(), token: .background)
    }

    @objc private func copyPairFromMenu() {
        copy(model.pairCopyText(), token: .pair)
    }

    @objc private func toggleLaunchAtLogin() {
        model.setLaunchAtLogin(!model.launchAtLogin)
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    private func showMenu() {
        model.refreshLaunchAtLogin()
        let menu = NSMenu()
        menu.addItem(item("Open Contrasterific", action: #selector(presentFromMenu)))
        menu.addItem(.separator())
        menu.addItem(item("Copy Foreground Hex", action: #selector(copyForegroundFromMenu)))
        menu.addItem(item("Copy Background Hex", action: #selector(copyBackgroundFromMenu)))
        menu.addItem(item("Copy Both Colors", action: #selector(copyPairFromMenu)))
        menu.addItem(.separator())
        let login = item("Launch at Login", action: #selector(toggleLaunchAtLogin))
        login.state = model.launchAtLogin ? .on : .off
        menu.addItem(login)
        menu.addItem(item("Settings", action: #selector(openSettings)))
        menu.addItem(.separator())
        menu.addItem(item("Quit Contrasterific", action: #selector(quit)))
        guard let button = statusItem.button else { return }
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height), in: button)
    }

    private func item(_ title: String, action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        return item
    }

    private func templateSymbol(
        _ name: String,
        pointSize: CGFloat,
        weight: NSFont.Weight,
        accessibilityDescription: String
    ) -> NSImage? {
        guard let base = NSImage(systemSymbolName: name, accessibilityDescription: accessibilityDescription) else {
            return nil
        }
        let config = NSImage.SymbolConfiguration(pointSize: pointSize, weight: weight)
        let image = base.withSymbolConfiguration(config) ?? base
        image.isTemplate = true
        return image
    }

    func popoverDidShow(_ notification: Notification) {
        statusItem.button?.isHighlighted = true
        makePopoverKey()
    }

    func popoverDidClose(_ notification: Notification) {
        statusItem.button?.isHighlighted = false
        hotkeys.endRecording()
        model.cancelRecording()
        model.commitForegroundEditing()
        model.commitBackgroundEditing()
    }
}
