import AppKit

AppSettings.registerDefaults()

let application = NSApplication.shared
let appDelegate = AppDelegate()
application.delegate = appDelegate
application.run()
