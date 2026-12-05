import AppKit

// Baro lives only in the menu bar: no Dock icon, no main window.
// `--selftest` prints what this Mac reports and quits; `--render <folder>` draws the RAM
// panel and both icon styles into PNG files.
if CommandLine.arguments.contains("--selftest") {
    SelfTest.run()
    exit(0)
}
if let index = CommandLine.arguments.firstIndex(of: "--render"), index + 1 < CommandLine.arguments.count {
    MainActor.assumeIsolated { SelfTest.render(to: CommandLine.arguments[index + 1]) }
    exit(0)
}
// `--check-update` reads the release feed once and prints what it found (with
// `--test-update-feed <url>`, another feed): a check of the feed without opening the menu.
if CommandLine.arguments.contains("--check-update") {
    SelfTest.checkUpdate()
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
// `--dock` adds a Dock icon for testing: screen-testing tools only list apps that have one.
app.setActivationPolicy(CommandLine.arguments.contains("--dock") ? .regular : .accessory)
app.run()
