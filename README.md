<p align="center">
  <img src="docs/app-icon.png" width="128" alt="轻截图标">
</p>

<h1 align="center">轻截 · QingJie</h1>

<p align="center">一款独立、原生、常驻 macOS 菜单栏的截图小工具。</p>

<p align="center"><a href="https://github.com/fangtanxiao/QingJie">GitHub · fangtanxiao/QingJie</a></p>

轻截是一个受“截图快捷工具”使用体验启发的独立重写版：用 SwiftUI 与 AppKit 原生实现，界面和操作方式与原工具相近，但**不需要安装或打开应用宝**，启动后会在屏幕右上角显示自己的菜单栏图标。

> 本项目与腾讯／应用宝官方无关，仓库不包含其二进制文件或图片资源。

![轻截设置窗口](docs/settings-general.png)

<p align="center"><img src="docs/status-menu.png" width="360" alt="轻截菜单栏菜单"></p>

## 功能

- **菜单栏常驻**：取景框图标 + 可选的“轻截”文字，点击即出菜单；不会出现在 Dock 中。
- **三种截图**：区域截图、全屏截图、窗口截图，使用 macOS 自带的 `screencapture` 完成选择与截取。
- **保存与复制**：可同时保存到 `~/Pictures/轻截` 并复制到剪贴板；支持 PNG / JPEG、自定义保存位置、延时截图、是否包含鼠标指针、是否播放声音。
- **全局快捷键**：默认使用 Control + Option 组合，避开系统自带的 ⌘⇧3 / ⌘⇧4 / ⌘⇧5。
- **五项设置**：通用、剪贴板、截屏、键盘快捷键、权限——布局与原工具相近，支持跟随系统／浅色／深色外观。
- **开机自动启动**：通过系统 `SMAppService` 注册，在“系统设置 → 通用 → 登录项”中可见、可管理。
- **权限自检**：设置中的“权限”页面可查看屏幕录制与保存文件夹状态，并可一键打开系统设置。
- **URL Scheme**：`qingjie://` 可用于快捷指令或自动化触发。
- **纯本地、无遥测**：不包含任何第三方 SDK、统计或联网上报代码。

## 环境要求

- macOS 13 Ventura 或更高版本。
- 当前 Release 构建为 **Apple Silicon（arm64）**、ad-hoc 签名、未经 Apple 公证。
- 从源码构建需要 Swift 5.9+（Command Line Tools 或 Xcode 均可）。Intel Mac 可从源码编译。

## 安装

1. 打开本仓库的 **Releases** 页面，下载最新的 `QingJie-<版本>-macOS-arm64.zip` 并解压。
2. 将 `轻截.app` 拖入“应用程序”文件夹（`/Applications`）。
3. 这是未经 Apple 公证的本地构建，首次打开时请到 Finder 中右键点按 `轻截` → **打开**，再在确认框中再次点按 **打开**。
   - 如果系统仍提示无法打开，可在终端执行：`xattr -dr com.apple.quarantine /Applications/轻截.app`，然后重新打开。只建议对信任来源的构建这样做。
4. 首次截图时，macOS 会请求 **屏幕录制** 权限。请按提示前往“系统设置 → 隐私与安全性 → 屏幕录制与系统音频”，打开 `轻截` 的开关；授权后退出并重新打开轻截。
   - 轻截设置中的“权限”页可以随时查看授权状态。
5. 启动成功后可看到右上角菜单栏出现取景框图标和“轻截”文字；点击图标即可使用。

> 开机自启、屏幕录制权限都基于 App 路径和签名。若稍后移动了 `轻截.app`，请在设置中重新打开“开机自动启动”，并按系统提示重新确认权限。

## 使用

点击菜单栏的取景框图标（或“轻截”文字），菜单包括：

| 菜单项 | 默认快捷键 | 说明 |
| --- | --- | --- |
| 区域截图 | ⌃⌥A | 拖动鼠标选择区域；按 Esc 取消 |
| 全屏截图 | ⌃⌥F | 截取整个屏幕 |
| 窗口截图 | ⌃⌥W | 点按要截取的窗口；按 Esc 取消 |
| 打开截图文件夹 | — | 在 Finder 中打开保存位置 |
| 设置… | ⌃⌥, | 打开五项设置窗口 |
| 关于轻截 | — | 查看版本与项目说明 |
| 退出轻截 | ⌘Q | 完全退出；菜单栏图标随之消失 |

默认情况下，截图会同时保存到 `~/Pictures/轻截/轻截_日期_时间.png` 并进入剪贴板。区域与窗口截图为 macOS 原生交互，选区完成后才生成文件。

### 设置项

- **通用**：开机自动启动、外观（跟随系统／浅色／深色）、是否在菜单栏显示“轻截”名称。
- **剪贴板**：截图后是否复制到剪贴板。
- **截屏**：保存位置、图片格式（PNG / JPEG）、保存时是否播放声音、是否包含鼠标指针、是否保存到文件夹、延时截图（0 / 3 / 5 / 10 秒）。
- **键盘快捷键**：启用／关闭全局快捷键，以及四种快捷键的键帽显示。
- **权限**：屏幕录制权限状态、保存文件夹可写状态、刷新状态和打开系统设置。

### URL Scheme（自动化）

| URL | 效果 |
| --- | --- |
| `qingjie://settings` | 打开设置窗口 |
| `qingjie://capture/area` | 区域截图（也接受 `region`） |
| `qingjie://capture/fullscreen` | 全屏截图（也接受 `full`） |
| `qingjie://capture/window` | 窗口截图 |
| `qingjie://folder` | 打开截图文件夹 |

例如：`open -g 'qingjie://settings'`。

## 从源码构建

```bash
git clone https://github.com/fangtanxiao/QingJie.git
cd QingJie
./Scripts/build_app.sh
open "build/轻截.app"
```

构建脚本会：

1. `swift build -c release` 编译可执行文件；
2. 组装 `build/轻截.app`（Info.plist、图标与资源）；
3. 进行本地 ad-hoc 签名并校验；
4. 在 `dist/` 生成 `QingJie-0.1.0-macOS-<架构>.zip`。

安装到本机：

```bash
ditto "build/轻截.app" "/Applications/轻截.app"
open "/Applications/轻截.app"
```

项目不依赖任何第三方 Swift 包。只有重新生成图标时才需要 Pillow：

```bash
python3 -m pip install pillow
python3 Scripts/make_icon.py   # 生成 Resources/AppIcon.icns 与 docs/app-icon.png
```

> 说明：非 Xcode 的 Command Line Tools 环境缺少 SwiftUI 宏插件，因此本项目用轻量的 `QJState` 属性包装器搭配 `@AppStorage`／`@Binding`，无需安装完整 Xcode 也能构建。

## 项目结构

```text
QingJie/
├── Package.swift
├── Sources/QingJie/
│   ├── AppDelegate.swift              # 生命周期、菜单栏图标与菜单、URL 分发
│   ├── AppSettings.swift              # 默认值、保存路径、外观、权限设置入口
│   ├── CaptureService.swift           # screencapture 调用、权限申请、保存/剪贴板
│   ├── HotKeyManager.swift            # Carbon 全局快捷键
│   ├── LaunchAtLogin.swift            # SMAppService 登录项
│   ├── SettingsView.swift             # SwiftUI 五项设置界面
│   ├── SettingsWindowController.swift # 设置窗口
│   ├── StatusIcon.swift               # 菜单栏取景框图标
│   └── main.swift
├── Resources/
│   ├── Info.plist
│   └── AppIcon.icns
├── Scripts/
│   ├── build_app.sh
│   └── make_icon.py
├── docs/
├── dist/                              # 构建产物（不提交到 git）
└── LICENSE
```

## 隐私

轻截不联网、不收集数据、不上传截图，也没有第三方 SDK。它只在你主动触发截图时，通过系统 `screencapture` 读取屏幕画面，并把结果写到本机文件或剪贴板。截图保存位置只在本机使用。

## 已知限制

- 0.1.0 聚焦于轻量的区域／全屏／窗口截图，不包含滚动截屏、OCR、录屏、标注画板、贴图或云上传。
- 当前签名方式为 ad-hoc，没有 Apple 公证；首次打开需要右键打开或手动移除 quarantine 属性。
- 未实现自动更新。
- 关闭设置窗口不会退出应用；要完全退出请使用菜单栏菜单中的“退出轻截”（⌘Q）。

## 许可证

[MIT](LICENSE) © 2026 轻截 contributors
