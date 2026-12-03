import AppKit
import SwiftUI
import Combine

/// Hooks the SwiftUI views use to reach window / menu actions.
@MainActor
enum AppActions {
    static var openWindow: () -> Void = {}
    static var openSettings: () -> Void = {}
    static var showAbout: () -> Void = {}
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let model = AppModel.shared
    private var statusItem: NSStatusItem!
    private let popover = NSPopover()
    private var windows: [NSWindow] = []
    private var settingsWindow: NSWindow?
    private var cancellables = Set<AnyCancellable>()
    private var pulseTimer: Timer?
    private var pulseStep = 0

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let b = statusItem.button {
            b.target = self
            b.action = #selector(statusClicked(_:))
            b.sendAction(on: [.leftMouseUp, .rightMouseUp])
            b.toolTip = "WiFi Glass"
        }

        popover.behavior = .transient
        popover.animates = true
        popover.contentSize = NSSize(width: 420, height: 720)
        popover.contentViewController = NSHostingController(
            rootView: DashboardView().environmentObject(model).frame(width: 420, height: 720))

        AppActions.openWindow = { [weak self] in self?.openDashboardWindow() }
        AppActions.openSettings = { [weak self] in self?.openSettings() }
        AppActions.showAbout = { [weak self] in self?.showAbout() }

        model.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.updateIcon() }
            .store(in: &cancellables)
        updateIcon()

        pulseTimer = Timer.scheduledTimer(withTimeInterval: 0.28, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.pulseTick() }
        }

        handleDebugArguments()
    }

    // MARK: Menu bar icon

    private func pulseTick() {
        if model.wifiChanging {
            pulseStep = pulseStep % 4 + 1
            updateIcon()
        } else if pulseStep != 0 {
            pulseStep = 0
            updateIcon()
        }
    }

    private func updateIcon() {
        statusItem?.button?.image = model.statusImage(pulseStep: model.wifiChanging ? max(pulseStep, 1) : 0)
    }

    @objc private func statusClicked(_ sender: NSStatusBarButton) {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            showMenu()
        } else {
            togglePopover()
        }
    }

    private func togglePopover() {
        if popover.isShown {
            popover.performClose(nil)
        } else if let b = statusItem.button {
            popover.show(relativeTo: b.bounds, of: b, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
            NSApp.activate()
        }
    }

    // MARK: Right-click menu

    private func showMenu() {
        popover.performClose(nil)
        let menu = NSMenu()
        func add(_ title: String, _ action: Selector, key: String = "", icon: String? = nil) -> NSMenuItem {
            let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
            item.target = self
            if let icon { item.image = NSImage(systemSymbolName: icon, accessibilityDescription: nil) }
            menu.addItem(item)
            return item
        }
        _ = add("Open Dashboard", #selector(menuOpenPopover), icon: "wifi")
        _ = add("Open in New Window", #selector(menuNewWindow), key: "n", icon: "macwindow.badge.plus")
        menu.addItem(.separator())
        let speed = add(model.speedTesting ? "Speed Test Running…" : "Run Speed Test", #selector(menuSpeedTest), icon: "bolt.fill")
        speed.isEnabled = !model.speedTesting
        _ = add("Scan Devices", #selector(menuScan), icon: "dot.radiowaves.left.and.right")
        menu.addItem(.separator())
        _ = add("Settings…", #selector(menuSettings), key: ",", icon: "gearshape")
        let login = add("Open at Login", #selector(menuToggleLogin), icon: "power.circle")
        login.state = model.launchAtLogin ? .on : .off
        _ = add("About WiFi Glass", #selector(menuAbout), icon: "info.circle")
        menu.addItem(.separator())
        _ = add("Quit WiFi Glass", #selector(menuQuit), key: "q")

        statusItem.menu = menu
        statusItem.button?.performClick(nil) // shows the menu; returns when it closes
        statusItem.menu = nil
    }

    @objc private func menuOpenPopover() { togglePopover() }
    @objc private func menuNewWindow() { openDashboardWindow() }
    @objc private func menuSpeedTest() { Task { await model.runSpeedTest() } }
    @objc private func menuScan() { Task { await model.scan() } }
    @objc private func menuSettings() { openSettings() }
    @objc private func menuToggleLogin() { model.setLaunchAtLogin(!model.launchAtLogin) }
    @objc private func menuAbout() { showAbout() }
    @objc private func menuQuit() { NSApp.terminate(nil) }

    // MARK: Windows

    /// Every call opens another resizable window, so you can park copies on other screens.
    func openDashboardWindow() {
        popover.performClose(nil)
        let host = NSHostingController(rootView:
            DashboardView(topInset: 18).environmentObject(model)
                .frame(minWidth: 380, idealWidth: 440, minHeight: 480, idealHeight: 780))
        host.sizingOptions = [.minSize]
        let w = NSWindow(contentViewController: host)
        w.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
        w.titlebarAppearsTransparent = true
        w.titleVisibility = .hidden
        w.title = "WiFi Glass"
        w.isReleasedWhenClosed = false
        w.delegate = self
        w.setContentSize(NSSize(width: 440, height: 780))
        if let last = windows.last {
            _ = w.cascadeTopLeft(from: NSPoint(x: last.frame.minX, y: last.frame.maxY))
            w.setFrameTopLeftPoint(NSPoint(x: last.frame.minX + 30, y: last.frame.maxY - 30))
        } else {
            w.center()
        }
        windows.append(w)
        showInDock(true)
        w.makeKeyAndOrderFront(nil)
        NSApp.activate()
    }

    func openSettings() {
        popover.performClose(nil)
        if settingsWindow == nil {
            let host = NSHostingController(rootView: SettingsView().environmentObject(model))
            host.sizingOptions = [.preferredContentSize]
            let w = NSWindow(contentViewController: host)
            w.styleMask = [.titled, .closable, .fullSizeContentView]
            w.titlebarAppearsTransparent = true
            w.titleVisibility = .hidden
            w.title = "WiFi Glass Settings"
            w.isReleasedWhenClosed = false
            w.delegate = self
            w.center()
            settingsWindow = w
        }
        showInDock(true)
        settingsWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate()
    }

    func showAbout() {
        popover.performClose(nil)
        NSApp.activate()
        let credits = NSAttributedString(
            string: "Your Wi-Fi at a glance: signal, speed, connected devices and VPN status, with a traffic-light icon in the menu bar.",
            attributes: [.font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.secondaryLabelColor])
        NSApp.orderFrontStandardAboutPanel(options: [
            .applicationName: "WiFi Glass",
            .applicationVersion: AppInfo.version,
            .credits: credits,
        ])
    }

    /// Show a Dock icon while any window is open, so Cmd-Tab and Mission Control work.
    private func showInDock(_ visible: Bool) {
        NSApp.setActivationPolicy(visible ? .regular : .accessory)
    }

    func windowWillClose(_ notification: Notification) {
        guard let w = notification.object as? NSWindow else { return }
        windows.removeAll { $0 === w }
        let settingsOpen = settingsWindow?.isVisible == true && settingsWindow !== w
        if windows.isEmpty && !settingsOpen { showInDock(false) }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { openDashboardWindow() }
        return true
    }

    // MARK: Debug helpers (used to check the UI during development)

    private func handleDebugArguments() {
        let args = CommandLine.arguments
        if args.contains("--window") { openDashboardWindow() }
        func path(after flag: String) -> String? {
            guard let i = args.firstIndex(of: flag), i + 1 < args.count else { return nil }
            return args[i + 1]
        }
        func save<V: View>(_ view: V, to path: String) {
            let r = ImageRenderer(content: view)
            r.scale = 2
            if let tiff = r.nsImage?.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff) {
                try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
            }
        }
        if let p = path(after: "--snapshot") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 30) { [model] in
                save(DashboardView(scrollable: false).environmentObject(model).frame(width: 420), to: p)
            }
        }
        if let dir = path(after: "--shots") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [model] in
                Screenshots.renderAll(model: model, to: dir)
                NSApp.terminate(nil)
            }
        }
        if let p = path(after: "--snapshot-icon") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 30) { [model] in
                let imgs = [0, 1, 2, 3, 4].map { model.statusImage(pulseStep: $0) }
                save(HStack(spacing: 14) { ForEach(0..<imgs.count, id: \.self) { Image(nsImage: imgs[$0]) } }
                        .padding(10).background(Color(white: 0.85)), to: p)
            }
        }
    }
}
