import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private let settingsController = SettingsWindowController()
    private let captureService = CaptureService()
    private let hotKeyManager = HotKeyManager()
    private var lastHotKeyState: Bool?

    func applicationDidFinishLaunching(_ notification: Notification) {
        AppSettings.registerDefaults()
        NSApp.setActivationPolicy(.accessory)
        AppSettings.applyAppearance()

        setupStatusItem()
        hotKeyManager.onAction = { [weak self] action in
            self?.handleHotKey(action)
        }
        applyHotKeySetting(force: true)

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(userDefaultsDidChange(_:)),
            name: UserDefaults.didChangeNotification,
            object: nil
        )

        if CommandLine.arguments.contains("--show-settings") {
            DispatchQueue.main.async { [weak self] in
                self?.showSettings()
            }
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            handle(url: url)
        }
    }

    // MARK: - Status item

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = item.button {
            button.image = StatusIcon.make()
            button.imagePosition = .imageLeading
            button.font = NSFont.systemFont(ofSize: 13, weight: .medium)
            button.toolTip = "轻截 · 点击打开截图菜单"
            button.setAccessibilityLabel("轻截")
        }
        item.menu = makeMenu()
        statusItem = item
        updateStatusItemTitle()
    }

    private func updateStatusItemTitle() {
        let showTitle = UserDefaults.standard.bool(forKey: SettingsKey.showMenuBarTitle)
        statusItem?.button?.title = showTitle ? "轻截" : ""
    }

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false
        menu.delegate = self

        menu.addItem(makeItem(title: "区域截图", action: #selector(menuCaptureArea), key: "a", symbol: "viewfinder"))
        menu.addItem(makeItem(title: "全屏截图", action: #selector(menuCaptureFullScreen), key: "f", symbol: "rectangle.dashed"))
        menu.addItem(makeItem(title: "窗口截图", action: #selector(menuCaptureWindow), key: "w", symbol: "macwindow"))
        menu.addItem(.separator())
        menu.addItem(makeItem(title: "打开截图文件夹", action: #selector(menuOpenFolder), key: "", symbol: "folder"))
        menu.addItem(.separator())
        menu.addItem(makeItem(title: "设置…", action: #selector(menuSettings), key: ",", symbol: "gearshape"))
        menu.addItem(makeItem(title: "关于轻截", action: #selector(menuAbout), key: "", symbol: "info.circle"))
        menu.addItem(.separator())
        menu.addItem(makeItem(title: "退出轻截", action: #selector(menuQuit), key: "q", modifiers: [.command], symbol: "power"))
        return menu
    }

    private func makeItem(
        title: String,
        action: Selector,
        key: String,
        modifiers: NSEvent.ModifierFlags = [.control, .option],
        symbol: String
    ) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        item.keyEquivalentModifierMask = key.isEmpty ? [] : modifiers
        if let image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil) {
            image.isTemplate = true
            item.image = image
        }
        return item
    }

    // MARK: - Actions

    @objc private func menuCaptureArea() {
        captureService.capture(kind: .area)
    }

    @objc private func menuCaptureFullScreen() {
        captureService.capture(kind: .fullScreen)
    }

    @objc private func menuCaptureWindow() {
        captureService.capture(kind: .window)
    }

    @objc private func menuOpenFolder() {
        openScreenshotFolder()
    }

    @objc private func menuSettings() {
        showSettings()
    }

    @objc private func menuAbout() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel(nil)
    }

    @objc private func menuQuit() {
        NSApp.terminate(nil)
    }

    private func showSettings() {
        settingsController.showSettings()
    }

    private func openScreenshotFolder() {
        let directory = AppSettings.saveDirectoryURL
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        NSWorkspace.shared.open(directory)
    }

    private func handleHotKey(_ action: HotKeyManager.Action) {
        switch action {
        case .area:
            captureService.capture(kind: .area)
        case .fullScreen:
            captureService.capture(kind: .fullScreen)
        case .window:
            captureService.capture(kind: .window)
        case .settings:
            showSettings()
        }
    }

    // MARK: - URL scheme

    private func handle(url: URL) {
        guard url.scheme?.lowercased() == "qingjie" else { return }
        let host = url.host?.lowercased() ?? ""

        switch host {
        case "settings":
            showSettings()
        case "capture":
            let mode = url.pathComponents
                .filter { $0 != "/" }
                .first?
                .lowercased() ?? "area"
            switch mode {
            case "area", "region":
                captureService.capture(kind: .area)
            case "full", "fullscreen":
                captureService.capture(kind: .fullScreen)
            case "window":
                captureService.capture(kind: .window)
            default:
                break
            }
        case "folder":
            openScreenshotFolder()
        default:
            break
        }
    }

    // MARK: - Preferences changes

    @objc private func userDefaultsDidChange(_ notification: Notification) {
        if Thread.isMainThread {
            applyDefaultsChanges()
        } else {
            DispatchQueue.main.async { [weak self] in
                self?.applyDefaultsChanges()
            }
        }
    }

    private func applyDefaultsChanges() {
        updateStatusItemTitle()
        applyHotKeySetting(force: false)
    }

    private func applyHotKeySetting(force: Bool) {
        let enabled = UserDefaults.standard.bool(forKey: SettingsKey.globalHotKeysEnabled)
        if force || enabled != lastHotKeyState {
            hotKeyManager.setEnabled(enabled)
            lastHotKeyState = enabled
        }
    }
}
