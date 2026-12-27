import AppKit
import SwiftUI

enum SettingsKey {
    static let saveDirectory = "saveDirectory"
    static let imageFormat = "imageFormat"
    static let copyToClipboard = "copyToClipboard"
    static let saveToFile = "saveToFile"
    static let playSound = "playSound"
    static let includeCursor = "includeCursor"
    static let captureDelay = "captureDelay"
    static let appearance = "appearanceMode"
    static let showMenuBarTitle = "showMenuBarTitle"
    static let globalHotKeysEnabled = "globalHotKeysEnabled"
}

enum ImageFormatOption: String, CaseIterable, Identifiable {
    case png
    case jpeg

    var id: String { rawValue }

    var title: String {
        switch self {
        case .png: return "PNG"
        case .jpeg: return "JPEG"
        }
    }

    var fileExtension: String {
        switch self {
        case .png: return "png"
        case .jpeg: return "jpg"
        }
    }

    /// The format name understood by /usr/sbin/screencapture.
    var screenshotFormat: String {
        switch self {
        case .png: return "png"
        case .jpeg: return "jpg"
        }
    }
}

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "浅色"
        case .dark: return "深色"
        }
    }

    var appearance: NSAppearance? {
        switch self {
        case .system: return nil
        case .light: return NSAppearance(named: .aqua)
        case .dark: return NSAppearance(named: .darkAqua)
        }
    }
}

enum AppSettings {
    static let defaultSaveDirectoryPath: String = {
        let pictures = FileManager.default.urls(for: .picturesDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true)
        return pictures.appendingPathComponent("轻截", isDirectory: true).path
    }()

    static let registrationDefaults: [String: Any] = [
        SettingsKey.saveDirectory: defaultSaveDirectoryPath,
        SettingsKey.imageFormat: ImageFormatOption.png.rawValue,
        SettingsKey.copyToClipboard: true,
        SettingsKey.saveToFile: true,
        SettingsKey.playSound: true,
        SettingsKey.includeCursor: false,
        SettingsKey.captureDelay: 0,
        SettingsKey.appearance: AppearanceMode.system.rawValue,
        SettingsKey.showMenuBarTitle: true,
        SettingsKey.globalHotKeysEnabled: true
    ]

    static func registerDefaults() {
        UserDefaults.standard.register(defaults: registrationDefaults)
    }

    static var saveDirectoryURL: URL {
        let value = UserDefaults.standard.string(forKey: SettingsKey.saveDirectory) ?? defaultSaveDirectoryPath
        let expanded = (value as NSString).expandingTildeInPath
        return URL(fileURLWithPath: expanded, isDirectory: true)
    }

    static var versionDescription: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "0.1.0"
        return "v\(short)"
    }

    static func applyAppearance() {
        let raw = UserDefaults.standard.string(forKey: SettingsKey.appearance) ?? AppearanceMode.system.rawValue
        let mode = AppearanceMode(rawValue: raw) ?? .system
        NSApp?.appearance = mode.appearance
    }

    static func openScreenRecordingSettings() {
        let candidates = [
            "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture",
            "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_ScreenCapture"
        ]
        for value in candidates {
            if let url = URL(string: value), NSWorkspace.shared.open(url) {
                return
            }
        }
    }
}
