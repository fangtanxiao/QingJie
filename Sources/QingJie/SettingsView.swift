import SwiftUI
import AppKit
import CoreGraphics

/// A tiny DynamicProperty wrapper around SwiftUI's own `State` type.
/// The Command Line Tools toolchain does not ship SwiftUI's macro plugin, so
/// `@State` cannot be expanded there.  The underlying State type is still
/// present and gives exactly the same view-local storage semantics.
@propertyWrapper
struct QJState<Value>: DynamicProperty {
    private var storage: State<Value>

    init(wrappedValue: Value) {
        self.storage = State(initialValue: wrappedValue)
    }

    var wrappedValue: Value {
        get { storage.wrappedValue }
        nonmutating set { storage.wrappedValue = newValue }
    }

    var projectedValue: Binding<Value> {
        storage.projectedValue
    }
}

enum SettingsTab: String, CaseIterable, Identifiable {
    case general
    case clipboard
    case capture
    case shortcuts
    case permissions

    var id: String { rawValue }

    var title: String {
        switch self {
        case .general: return "通用"
        case .clipboard: return "剪贴板"
        case .capture: return "截屏"
        case .shortcuts: return "键盘快捷键"
        case .permissions: return "权限"
        }
    }

    var icon: String {
        switch self {
        case .general: return "gearshape"
        case .clipboard: return "doc.on.clipboard"
        case .capture: return "camera.viewfinder"
        case .shortcuts: return "keyboard"
        case .permissions: return "lock.shield"
        }
    }
}

struct SettingsView: View {
    @QJState private var selectedTab: SettingsTab = .general
    @AppStorage(SettingsKey.appearance) private var appearanceRaw = AppearanceMode.system.rawValue

    var body: some View {
        HStack(spacing: 0) {
            SettingsSidebar(selection: $selectedTab)
            Divider()
            ScrollView {
                detail
                    .padding(.horizontal, 30)
                    .padding(.top, 26)
                    .padding(.bottom, 32)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(Color(nsColor: .windowBackgroundColor))
        }
        .frame(width: 820, height: 600)
        .onChange(of: appearanceRaw) { newValue in
            NSApp.appearance = (AppearanceMode(rawValue: newValue) ?? .system).appearance
        }
    }

    @ViewBuilder
    private var detail: some View {
        switch selectedTab {
        case .general:
            GeneralSettingsView()
        case .clipboard:
            ClipboardSettingsView()
        case .capture:
            CaptureSettingsView()
        case .shortcuts:
            ShortcutsSettingsView()
        case .permissions:
            PermissionsSettingsView()
        }
    }
}

private struct SettingsSidebar: View {
    @Binding var selection: SettingsTab

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(SettingsTab.allCases) { tab in
                Button {
                    selection = tab
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 15, weight: .medium))
                            .frame(width: 20)
                        Text(tab.title)
                            .font(.system(size: 13.5, weight: .medium))
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 37)
                    .foregroundColor(selection == tab ? .white : .primary)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(selection == tab ? Color.accentColor : Color.clear)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("tab-\(tab.rawValue)")
            }

            Spacer()

            HStack(spacing: 9) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 30, height: 30)
                VStack(alignment: .leading, spacing: 0) {
                    Text("轻截")
                        .font(.system(size: 13, weight: .semibold))
                    Text(AppSettings.versionDescription)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.leading, 6)
        }
        .padding(.horizontal, 14)
        .padding(.top, 18)
        .padding(.bottom, 16)
        .frame(width: 186, alignment: .leading)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color.primary.opacity(0.035))
    }
}

private struct PageHeader: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 26, weight: .bold))
            Text(subtitle)
                .font(.system(size: 12.5))
                .foregroundStyle(.secondary)
        }
        .padding(.bottom, 2)
    }
}

private struct SectionTitle: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.system(size: 12.5, weight: .semibold))
            .foregroundStyle(.secondary)
            .padding(.leading, 4)
    }
}

private struct SettingsCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.primary.opacity(0.05))
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

private struct RowDivider: View {
    var body: some View {
        Divider()
            .padding(.leading, 16)
            .opacity(0.5)
    }
}

private struct RowIcon: View {
    let systemName: String

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 16, weight: .medium))
            .foregroundColor(.accentColor)
            .frame(width: 24)
    }
}

private struct ToggleRow: View {
    let icon: String
    let title: String
    let subtitle: String
    @Binding var isOn: Bool

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            RowIcon(systemName: icon)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 13.5, weight: .medium))
                Text(subtitle)
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 18)
            Toggle("", isOn: $isOn)
                .labelsHidden()
                .toggleStyle(.switch)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
    }
}

private struct Keycap: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .semibold, design: .monospaced))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(Color.primary.opacity(0.08))
            )
    }
}

private struct StatusBadge: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.system(size: 11.5, weight: .semibold))
            .foregroundColor(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                Capsule()
                    .fill(color.opacity(0.14))
            )
    }
}

// MARK: - General

private struct GeneralSettingsView: View {
    @AppStorage(SettingsKey.appearance) private var appearanceRaw = AppearanceMode.system.rawValue
    @AppStorage(SettingsKey.showMenuBarTitle) private var showMenuBarTitle = true
    @QJState private var launchAtLogin = LaunchAtLogin.isOn
    @QJState private var loginMessage: String?
    @QJState private var needsLoginApproval = false

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            PageHeader(title: "通用", subtitle: "启动方式与外观")

            VStack(alignment: .leading, spacing: 9) {
                SectionTitle(title: "启动")
                SettingsCard {
                    ToggleRow(
                        icon: "power",
                        title: "开机自动启动",
                        subtitle: "登录 Mac 后在菜单栏运行轻截，随时可以截图。",
                        isOn: Binding(
                            get: { launchAtLogin },
                            set: { setLaunchAtLogin($0) }
                        )
                    )
                    if let loginMessage {
                        RowDivider()
                        HStack(alignment: .center, spacing: 10) {
                            Text(loginMessage)
                                .font(.system(size: 11.5))
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 8)
                            if needsLoginApproval {
                                Button("打开系统设置") {
                                    LaunchAtLogin.openSystemSettings()
                                }
                                .controlSize(.small)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 9) {
                SectionTitle(title: "外观")
                SettingsCard {
                    HStack(spacing: 14) {
                        RowIcon(systemName: "circle.lefthalf.filled")
                        Text("外观")
                            .font(.system(size: 13.5, weight: .medium))
                        Spacer(minLength: 16)
                        Picker("外观", selection: $appearanceRaw) {
                            ForEach(AppearanceMode.allCases) { mode in
                                Text(mode.title).tag(mode.rawValue)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.segmented)
                        .frame(width: 240)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
            }

            VStack(alignment: .leading, spacing: 9) {
                SectionTitle(title: "菜单栏")
                SettingsCard {
                    ToggleRow(
                        icon: "menubar.rectangle",
                        title: "在菜单栏显示“轻截”名称",
                        subtitle: "关闭后只显示取景框图标，节省菜单栏空间。",
                        isOn: $showMenuBarTitle
                    )
                }
                Text("轻截会一直留在屏幕右上角的菜单栏中，点击即可截图。")
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)
            }
        }
        .onAppear {
            refreshLoginState()
        }
    }

    private func refreshLoginState() {
        launchAtLogin = LaunchAtLogin.isOn
        needsLoginApproval = LaunchAtLogin.requiresApproval
        if needsLoginApproval {
            loginMessage = "已登记登录项。请在“系统设置 → 通用 → 登录项”中允许轻截。"
        } else if loginMessage != nil {
            loginMessage = nil
        }
    }

    private func setLaunchAtLogin(_ newValue: Bool) {
        loginMessage = nil
        do {
            try LaunchAtLogin.setEnabled(newValue)
        } catch {
            loginMessage = "无法更新登录项：\(error.localizedDescription)"
        }
        launchAtLogin = LaunchAtLogin.isOn
        needsLoginApproval = LaunchAtLogin.requiresApproval
        if needsLoginApproval {
            loginMessage = "已登记登录项。请在“系统设置 → 通用 → 登录项”中允许轻截。"
        }
    }
}

// MARK: - Clipboard

private struct ClipboardSettingsView: View {
    @AppStorage(SettingsKey.copyToClipboard) private var copyToClipboard = true

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            PageHeader(title: "剪贴板", subtitle: "截图后直接粘贴到其他应用")

            VStack(alignment: .leading, spacing: 9) {
                SectionTitle(title: "复制")
                SettingsCard {
                    ToggleRow(
                        icon: "doc.on.clipboard",
                        title: "截图后自动复制到剪贴板",
                        subtitle: "截图完成后可以直接在聊天、文档或设计工具中按 ⌘V 粘贴。",
                        isOn: $copyToClipboard
                    )
                }
            }

            HStack(alignment: .top, spacing: 9) {
                Image(systemName: "info.circle")
                    .font(.system(size: 12))
                Text("剪贴板中保存的是图像。如果同时开启了“保存到文件夹”，截图会既保存为文件，也进入剪贴板。")
                    .font(.system(size: 11.5))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(.secondary)
            .padding(.horizontal, 4)
        }
    }
}

// MARK: - Capture

private struct CaptureSettingsView: View {
    @AppStorage(SettingsKey.saveToFile) private var saveToFile = true
    @AppStorage(SettingsKey.saveDirectory) private var saveDirectory = AppSettings.defaultSaveDirectoryPath
    @AppStorage(SettingsKey.imageFormat) private var formatRaw = ImageFormatOption.png.rawValue
    @AppStorage(SettingsKey.captureDelay) private var captureDelay = 0
    @AppStorage(SettingsKey.includeCursor) private var includeCursor = false
    @AppStorage(SettingsKey.playSound) private var playSound = true

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            PageHeader(title: "截屏", subtitle: "截图保存与输出选项")

            VStack(alignment: .leading, spacing: 9) {
                SectionTitle(title: "保存")
                SettingsCard {
                    ToggleRow(
                        icon: "square.and.arrow.down",
                        title: "保存截图到文件夹",
                        subtitle: "截图完成后自动保存为图片文件。",
                        isOn: $saveToFile
                    )
                    RowDivider()
                    HStack(spacing: 14) {
                        RowIcon(systemName: "folder")
                        VStack(alignment: .leading, spacing: 3) {
                            Text("保存位置")
                                .font(.system(size: 13.5, weight: .medium))
                            Text(saveDirectory)
                                .font(.system(size: 11.5, design: .monospaced))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                                .help(saveDirectory)
                        }
                        Spacer(minLength: 10)
                        Button("选择…") { chooseFolder() }
                            .controlSize(.small)
                        Button("打开") { openFolder() }
                            .controlSize(.small)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)

                    RowDivider()
                    HStack(spacing: 14) {
                        RowIcon(systemName: "photo")
                        Text("图片格式")
                            .font(.system(size: 13.5, weight: .medium))
                        Spacer(minLength: 16)
                        Picker("图片格式", selection: $formatRaw) {
                            ForEach(ImageFormatOption.allCases) { format in
                                Text(format.title).tag(format.rawValue)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.segmented)
                        .frame(width: 170)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
            }

            VStack(alignment: .leading, spacing: 9) {
                SectionTitle(title: "截图")
                SettingsCard {
                    HStack(spacing: 14) {
                        RowIcon(systemName: "timer")
                        VStack(alignment: .leading, spacing: 3) {
                            Text("延时截图")
                                .font(.system(size: 13.5, weight: .medium))
                            Text("等待片刻再截取画面，方便先摆好窗口。")
                                .font(.system(size: 11.5))
                                .foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 16)
                        Picker("延时截图", selection: $captureDelay) {
                            Text("不延时").tag(0)
                            Text("3 秒").tag(3)
                            Text("5 秒").tag(5)
                            Text("10 秒").tag(10)
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .frame(width: 100)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)

                    RowDivider()
                    ToggleRow(
                        icon: "cursorarrow",
                        title: "在截图中包含鼠标指针",
                        subtitle: "适用于全屏截图和窗口截图。",
                        isOn: $includeCursor
                    )
                    RowDivider()
                    ToggleRow(
                        icon: "speaker.wave.2",
                        title: "播放截图提示音",
                        subtitle: "截图完成后播放系统提示音。",
                        isOn: $playSound
                    )
                }
            }

            Text("区域截图和窗口截图会进入系统选择界面，按 Esc 取消。")
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 4)
        }
    }

    private func chooseFolder() {
        NSApp.activate(ignoringOtherApps: true)
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = true
        panel.prompt = "选择"
        panel.message = "选择保存截图的文件夹"
        panel.directoryURL = AppSettings.saveDirectoryURL
        if panel.runModal() == .OK, let url = panel.url {
            saveDirectory = url.path
        }
    }

    private func openFolder() {
        let url = AppSettings.saveDirectoryURL
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        NSWorkspace.shared.open(url)
    }
}

// MARK: - Shortcuts

private struct ShortcutsSettingsView: View {
    @AppStorage(SettingsKey.globalHotKeysEnabled) private var hotKeysEnabled = true

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            PageHeader(title: "键盘快捷键", subtitle: "在任何应用中都能触发的全局快捷键")

            SettingsCard {
                ToggleRow(
                    icon: "command",
                    title: "启用全局快捷键",
                    subtitle: "关闭后仍可从菜单栏选择截图功能。",
                    isOn: $hotKeysEnabled
                )
            }

            VStack(alignment: .leading, spacing: 9) {
                SectionTitle(title: "快捷键")
                SettingsCard {
                    ForEach(HotKeyManager.Action.allCases, id: \.rawValue) { action in
                        if action != .area {
                            RowDivider()
                        }
                        HStack(spacing: 14) {
                            RowIcon(systemName: action.icon)
                                .opacity(hotKeysEnabled ? 1 : 0.45)
                            Text(action.title)
                                .font(.system(size: 13.5, weight: .medium))
                            Spacer(minLength: 16)
                            Keycap(text: action.shortcutDisplay)
                                .opacity(hotKeysEnabled ? 1 : 0.4)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                    }
                }
            }

            Text("快捷键使用 Control + Option 组合，避免与系统自带的 ⌘⇧3、⌘⇧4、⌘⇧5 截图冲突。")
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 4)
        }
    }
}

// MARK: - Permissions

private struct PermissionsSettingsView: View {
    @QJState private var screenGranted = CGPreflightScreenCaptureAccess()
    @QJState private var folderReady = false

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            PageHeader(title: "权限", subtitle: "轻截需要的系统权限及当前状态")

            SettingsCard {
                PermissionRow(
                    icon: "rectangle.inset.filled",
                    title: "屏幕录制",
                    subtitle: "截取屏幕画面所必需。首次截图时 macOS 会请求此权限。",
                    statusText: screenGranted ? "已授权" : "未授权",
                    statusColor: screenGranted ? .green : .orange,
                    actionTitle: "打开设置",
                    action: { AppSettings.openScreenRecordingSettings() }
                )
                RowDivider()
                PermissionRow(
                    icon: "folder",
                    title: "保存文件夹",
                    subtitle: AppSettings.saveDirectoryURL.path,
                    statusText: folderReady ? "可写入" : "不可用",
                    statusColor: folderReady ? .green : .red,
                    actionTitle: "打开",
                    action: { openFolder() }
                )
                RowDivider()
                PermissionRow(
                    icon: "accessibility",
                    title: "辅助功能",
                    subtitle: "轻截不需要辅助功能权限，无需额外授权。",
                    statusText: "无需授权",
                    statusColor: .secondary,
                    actionTitle: nil,
                    action: nil
                )
            }

            HStack(spacing: 12) {
                Button("刷新状态") { refresh() }
                    .controlSize(.small)
                Text("如果刚刚授权，仍显示未授权时请退出并重新打开轻截。")
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 4)

            HStack(alignment: .top, spacing: 9) {
                Image(systemName: "info.circle")
                    .font(.system(size: 12))
                Text("屏幕录制权限位于“系统设置 → 隐私与安全性 → 屏幕录制与系统音频”。轻截只在你主动截图时读取屏幕画面，不会上传或保存任何屏幕内容。")
                    .font(.system(size: 11.5))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(.secondary)
            .padding(.horizontal, 4)
        }
        .onAppear { refresh() }
    }

    private func refresh() {
        screenGranted = CGPreflightScreenCaptureAccess()
        folderReady = checkFolder()
    }

    private func checkFolder() -> Bool {
        let url = AppSettings.saveDirectoryURL
        var isDirectory: ObjCBool = false
        if FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) {
            return isDirectory.boolValue && FileManager.default.isWritableFile(atPath: url.path)
        }
        return FileManager.default.isWritableFile(atPath: url.deletingLastPathComponent().path)
    }

    private func openFolder() {
        let url = AppSettings.saveDirectoryURL
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        NSWorkspace.shared.open(url)
    }
}

private struct PermissionRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let statusText: String
    let statusColor: Color
    let actionTitle: String?
    let action: (() -> Void)?

    var body: some View {
        HStack(spacing: 14) {
            RowIcon(systemName: icon)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 13.5, weight: .medium))
                Text(subtitle)
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 12)
            StatusBadge(text: statusText, color: statusColor)
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .controlSize(.small)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
    }
}
