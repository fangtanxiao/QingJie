import AppKit
import CoreGraphics

enum CaptureKind: String {
    case area
    case fullScreen
    case window

    var title: String {
        switch self {
        case .area: return "区域截图"
        case .fullScreen: return "全屏截图"
        case .window: return "窗口截图"
        }
    }
}

struct CaptureResult {
    let fileURL: URL?
    let copiedToClipboard: Bool
    let cancelled: Bool
}

enum CaptureFailure: LocalizedError {
    case alreadyRunning
    case noOutput
    case permissionDenied
    case couldNotStart(String)
    case commandFailed(String)
    case copyFailed

    var errorDescription: String? {
        switch self {
        case .alreadyRunning: return "已经有一次截图正在进行中。"
        case .noOutput: return "没有可用的输出方式。"
        case .permissionDenied: return "需要屏幕录制权限才能截图。"
        case .couldNotStart(let message): return "无法启动截图：\(message)"
        case .commandFailed(let message): return message
        case .copyFailed: return "无法把截图写入剪贴板。"
        }
    }
}

/// Uses the system `screencapture` tool so screenshots, window shadows and
/// display handling match macOS itself.  Output files are created by us only.
final class CaptureService {
    private var activeProcess: Process?
    private(set) var isCapturing = false

    func capture(
        kind: CaptureKind,
        completion: ((Result<CaptureResult, CaptureFailure>) -> Void)? = nil
    ) {
        guard !isCapturing else {
            NSSound.beep()
            completion?(.failure(.alreadyRunning))
            return
        }

        let defaults = UserDefaults.standard
        let savesToFile = defaults.bool(forKey: SettingsKey.saveToFile)
        let copiesToClipboard = defaults.bool(forKey: SettingsKey.copyToClipboard)

        guard savesToFile || copiesToClipboard else {
            showAlert(
                title: "没有可用的输出方式",
                message: "请先在设置中开启“保存到文件夹”或“复制到剪贴板”中的至少一项。"
            )
            completion?(.failure(.noOutput))
            return
        }

        guard ensureScreenRecordingPermission() else {
            completion?(.failure(.permissionDenied))
            return
        }

        let format = ImageFormatOption(
            rawValue: defaults.string(forKey: SettingsKey.imageFormat) ?? ""
        ) ?? .png

        let outputURL: URL
        if savesToFile {
            do {
                outputURL = try makeOutputURL(format: format)
            } catch {
                showAlert(
                    title: "无法创建截图文件",
                    message: "无法在 \(AppSettings.saveDirectoryURL.path) 创建文件夹或文件：\n\(error.localizedDescription)"
                )
                completion?(.failure(.couldNotStart(error.localizedDescription)))
                return
            }
        } else {
            outputURL = FileManager.default.temporaryDirectory
                .appendingPathComponent("QingJie-\(UUID().uuidString).\(format.fileExtension)")
        }

        let arguments = makeArguments(
            kind: kind,
            format: format,
            outputURL: outputURL,
            defaults: defaults
        )

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        process.arguments = arguments

        let errorPipe = Pipe()
        process.standardError = errorPipe

        process.terminationHandler = { [weak self] finishedProcess in
            let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
            let errorOutput = String(data: errorData, encoding: .utf8) ?? ""
            DispatchQueue.main.async {
                self?.finish(
                    process: finishedProcess,
                    outputURL: outputURL,
                    savedToFile: savesToFile,
                    copiedToClipboard: copiesToClipboard,
                    errorOutput: errorOutput,
                    completion: completion
                )
            }
        }

        do {
            isCapturing = true
            activeProcess = process
            try process.run()
        } catch {
            isCapturing = false
            activeProcess = nil
            showAlert(title: "无法启动截图", message: error.localizedDescription)
            completion?(.failure(.couldNotStart(error.localizedDescription)))
        }
    }

    private func makeArguments(
        kind: CaptureKind,
        format: ImageFormatOption,
        outputURL: URL,
        defaults: UserDefaults
    ) -> [String] {
        var arguments: [String] = []

        switch kind {
        case .area:
            arguments.append(contentsOf: ["-i", "-s"])
        case .window:
            arguments.append(contentsOf: ["-i", "-w"])
        case .fullScreen:
            break
        }

        if kind != .area, defaults.bool(forKey: SettingsKey.includeCursor) {
            arguments.append("-C")
        }

        let delay = max(0, defaults.integer(forKey: SettingsKey.captureDelay))
        if delay > 0 {
            arguments.append("-T\(delay)")
        }

        if !defaults.bool(forKey: SettingsKey.playSound) {
            arguments.append("-x")
        }

        arguments.append("-t\(format.screenshotFormat)")
        arguments.append(outputURL.path)
        return arguments
    }

    private func makeOutputURL(format: ImageFormatOption) throws -> URL {
        let directory = AppSettings.saveDirectoryURL
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd_HH.mm.ss"
        let baseName = "轻截_\(formatter.string(from: Date()))"

        var candidate = directory.appendingPathComponent("\(baseName).\(format.fileExtension)")
        var counter = 2
        while FileManager.default.fileExists(atPath: candidate.path) {
            candidate = directory.appendingPathComponent("\(baseName)_\(counter).\(format.fileExtension)")
            counter += 1
        }
        return candidate
    }

    private func ensureScreenRecordingPermission() -> Bool {
        if CGPreflightScreenCaptureAccess() {
            return true
        }

        // Shows the system prompt the first time. If permission was denied earlier,
        // this simply returns false and we explain where to enable it.
        let granted = CGRequestScreenCaptureAccess()
        if granted {
            return true
        }

        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = "需要屏幕录制权限"
        alert.informativeText = "轻截需要读取屏幕画面才能截图。\n\n请在“系统设置 → 隐私与安全性 → 屏幕录制与系统音频”中打开“轻截”，然后回到这里重试。授权后 macOS 可能要求退出并重新打开轻截。"
        alert.addButton(withTitle: "打开系统设置")
        alert.addButton(withTitle: "稍后")
        let response = alert.runModal()
        if response == .alertFirstButtonReturn {
            AppSettings.openScreenRecordingSettings()
        }
        return false
    }

    private func finish(
        process: Process,
        outputURL: URL,
        savedToFile: Bool,
        copiedToClipboard: Bool,
        errorOutput: String,
        completion: ((Result<CaptureResult, CaptureFailure>) -> Void)?
    ) {
        isCapturing = false
        activeProcess = nil

        let fileManager = FileManager.default
        let exists = fileManager.fileExists(atPath: outputURL.path)
        let attributes = try? fileManager.attributesOfItem(atPath: outputURL.path)
        let fileSize = (attributes?[.size] as? NSNumber)?.intValue ?? 0
        let trimmedError = errorOutput.trimmingCharacters(in: .whitespacesAndNewlines)

        // Esc cancels the interactive selection. screencapture normally exits 0
        // without writing a file; some macOS versions exit non-zero silently.
        if !exists || fileSize == 0 {
            if exists {
                try? fileManager.removeItem(at: outputURL)
            }
            if process.terminationStatus == 0 || trimmedError.isEmpty {
                completion?(.success(CaptureResult(fileURL: nil, copiedToClipboard: false, cancelled: true)))
            } else {
                showAlert(
                    title: "截图失败",
                    message: "系统截图工具返回了错误：\n\(trimmedError)\n\n如果刚授予屏幕录制权限，请退出并重新打开轻截后再试。"
                )
                completion?(.failure(.commandFailed(trimmedError)))
            }
            return
        }

        guard process.terminationStatus == 0 else {
            try? fileManager.removeItem(at: outputURL)
            let message = trimmedError.isEmpty ? "系统截图工具退出码 \(process.terminationStatus)" : trimmedError
            showAlert(title: "截图失败", message: message)
            completion?(.failure(.commandFailed(message)))
            return
        }

        var copied = false
        if copiedToClipboard {
            guard let image = NSImage(contentsOf: outputURL) else {
                if !savedToFile {
                    try? fileManager.removeItem(at: outputURL)
                }
                showAlert(title: "截图失败", message: "无法读取刚生成的截图文件。")
                completion?(.failure(.copyFailed))
                return
            }
            let pasteboard = NSPasteboard.general
            pasteboard.clearContents()
            if !pasteboard.writeObjects([image]) {
                if !savedToFile {
                    try? fileManager.removeItem(at: outputURL)
                }
                showAlert(title: "复制失败", message: "无法把截图写入剪贴板。")
                completion?(.failure(.copyFailed))
                return
            }
            copied = true
        }

        if !savedToFile {
            try? fileManager.removeItem(at: outputURL)
        }

        completion?(.success(CaptureResult(
            fileURL: savedToFile ? outputURL : nil,
            copiedToClipboard: copied,
            cancelled: false
        )))
    }

    private func showAlert(title: String, message: String) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = title
        alert.informativeText = message
        alert.addButton(withTitle: "好")
        alert.runModal()
    }
}
