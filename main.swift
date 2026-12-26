import AppKit
import Carbon.HIToolbox
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var filter = KeyFilter()
    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    private var panel: NSPanel!
    private var panelNote: NSTextField!
    private let backlight = KeyboardBacklight()

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.target = self
        statusItem.button?.action = #selector(statusClicked)
        statusItem.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        makePanel()
        refresh()

        if !installTap() { requestPermission() }

        // Picks up a newly granted permission, and never shows "locked" when it isn't.
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            self?.checkHealth()
        }
    }

    // MARK: Event tap

    @discardableResult
    private func installTap() -> Bool {
        if tap != nil { return true }
        guard AXIsProcessTrusted() else { return false }

        let types: [UInt32] = [
            CGEventType.keyDown.rawValue, CGEventType.keyUp.rawValue,
            CGEventType.flagsChanged.rawValue, KeyFilter.systemDefined,
        ]
        let mask = types.reduce(CGEventMask(0)) { $0 | (CGEventMask(1) << $1) }

        let callback: CGEventTapCallBack = { _, type, event, info in
            let app = Unmanaged<AppDelegate>.fromOpaque(info!).takeUnretainedValue()
            return app.process(type: type, event: event)
        }

        guard let newTap = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
            eventsOfInterest: mask, callback: callback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()) else { return false }

        tap = newTap
        source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, newTap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: newTap, enable: true)
        return true
    }

    private func removeTap() {
        if let tap { CGEvent.tapEnable(tap: tap, enable: false); CFMachPortInvalidate(tap) }
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        tap = nil
        source = nil
    }

    private func process(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return Unmanaged.passUnretained(event)
        }
        switch filter.handle(type: type, event: event) {
        case .pass:
            return Unmanaged.passUnretained(event)
        case .swallow:
            return nil
        case .toggle:
            DispatchQueue.main.async { self.toggle() }
            return nil
        }
    }

    private func checkHealth() {
        if !AXIsProcessTrusted() {
            removeTap()
            if filter.locked { filter.locked = false; refresh() }
            return
        }
        if tap == nil, installTap() { refresh() }
        if filter.locked { updateNote() }
    }

    // MARK: Actions

    @objc private func toggle() {
        if !filter.locked && !installTap() {
            requestPermission()
            return
        }
        filter.locked.toggle()
        NSSound(named: filter.locked ? "Tink" : "Pop")?.play()
        refresh()
    }

    @objc private func statusClicked() {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            showMenu()
        } else {
            toggle()
        }
    }

    private func showMenu() {
        let menu = NSMenu()
        let lock = menu.addItem(withTitle: filter.locked ? "Unlock Keyboard" : "Lock Keyboard",
                                action: #selector(toggle), keyEquivalent: "")
        lock.target = self
        menu.addItem(withTitle: "Shortcut: ⌃⌥⌘L", action: nil, keyEquivalent: "")
        menu.addItem(.separator())
        if let backlight {
            menu.addItem(brightnessItem(backlight))
            menu.addItem(.separator())
        }
        let login = menu.addItem(withTitle: "Start at Login",
                                 action: #selector(toggleLogin), keyEquivalent: "")
        login.target = self
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(withTitle: "Quit Kid Lock",
                     action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")

        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    /// A menu row with a "Keyboard Brightness" slider.
    private func brightnessItem(_ backlight: KeyboardBacklight) -> NSMenuItem {
        let title = NSTextField(labelWithString: "Keyboard Brightness")
        title.font = .boldSystemFont(ofSize: NSFont.smallSystemFontSize)
        title.frame = NSRect(x: 14, y: 30, width: 212, height: 16)

        let slider = NSSlider()
        slider.cell = BlueSliderCell()
        slider.minValue = 0
        slider.maxValue = 1
        slider.doubleValue = Double(backlight.brightness)
        slider.target = self
        slider.action = #selector(brightnessChanged)
        slider.isContinuous = true
        slider.frame = NSRect(x: 38, y: 6, width: 164, height: 20)
        slider.setAccessibilityLabel("Keyboard Brightness")

        let view = NSView(frame: NSRect(x: 0, y: 0, width: 240, height: 50))
        view.addSubview(title)
        view.addSubview(slider)
        for (name, x) in [("light.min", 14.0), ("light.max", 208.0)] {
            let icon = NSImageView(frame: NSRect(x: x, y: 7, width: 18, height: 18))
            icon.image = NSImage(systemSymbolName: name, accessibilityDescription: nil)
            icon.contentTintColor = .secondaryLabelColor
            view.addSubview(icon)
        }

        let item = NSMenuItem()
        item.view = view
        return item
    }

    @objc private func brightnessChanged(_ slider: NSSlider) {
        backlight?.brightness = slider.floatValue
    }

    @objc private func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            NSAlert(error: error).runModal()
        }
    }

    private func requestPermission() {
        // Shows the macOS prompt that links to the Accessibility settings.
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }

    // MARK: UI

    private func refresh() {
        let locked = filter.locked
        statusItem.button?.image = statusIcon(locked: locked)
        statusItem.button?.toolTip = "Click to \(locked ? "unlock" : "lock") the keyboard. Right-click for options."

        if locked {
            updateNote()
            panel.orderFrontRegardless()
        } else {
            panel.orderOut(nil)
        }
    }

    private func updateNote() {
        // While a password field is active, macOS hides keystrokes from every app, this one included.
        let secure = IsSecureEventInputEnabled()
        panelNote.stringValue = secure ? "⚠️ Password field active: keys may get through"
                                       : "Unlock: click here or press ⌃⌥⌘L"
    }

    /// Small always-on-top badge with an Unlock button, shown while locked.
    private func makePanel() {
        let size = NSSize(width: 340, height: 96)
        panel = NSPanel(contentRect: NSRect(origin: .zero, size: size),
                        styleMask: [.titled, .nonactivatingPanel],
                        backing: .buffered, defer: false)
        panel.title = "Kid Lock"
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        let title = NSTextField(labelWithString: "🔒 Keyboard locked")
        title.font = .boldSystemFont(ofSize: 15)
        panelNote = NSTextField(labelWithString: "")
        panelNote.font = .systemFont(ofSize: 11)
        panelNote.textColor = .secondaryLabelColor
        let button = NSButton(title: "Unlock", target: self, action: #selector(toggle))
        button.bezelStyle = .rounded

        let stack = NSStackView(views: [title, panelNote, button])
        stack.orientation = .vertical
        stack.spacing = 6
        stack.edgeInsets = NSEdgeInsets(top: 8, left: 12, bottom: 10, right: 12)
        stack.frame = NSRect(origin: .zero, size: size)
        panel.contentView = stack

        if let screen = NSScreen.main?.visibleFrame {
            panel.setFrameTopLeftPoint(NSPoint(x: screen.maxX - size.width - 16, y: screen.maxY - 16))
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
