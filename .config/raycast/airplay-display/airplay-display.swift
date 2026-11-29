// airplay-display <name prefix> [connect|disconnect|toggle]
// Connects or disconnects an AirPlay screen as an extended display by pressing
// the rows of the Screen Mirroring menu through Accessibility (no private APIs).
// Needs the Screen Mirroring item in the menu bar (Control Center settings).
import AppKit

func attr(_ e: AXUIElement, _ a: String) -> AnyObject? {
    var v: AnyObject?
    AXUIElementCopyAttributeValue(e, a as CFString, &v)
    return v
}
func all(_ e: AXUIElement, _ depth: Int = 0, into out: inout [AXUIElement]) {
    out.append(e)
    guard depth < 10 else { return }
    for c in attr(e, kAXChildrenAttribute) as? [AXUIElement] ?? [] { all(c, depth + 1, into: &out) }
}
func elements(_ bundle: String) -> [AXUIElement] {
    var out = [AXUIElement]()
    for app in NSRunningApplication.runningApplications(withBundleIdentifier: bundle) {
        all(AXUIElementCreateApplication(app.processIdentifier), into: &out)
    }
    return out
}
func id(_ e: AXUIElement) -> String { attr(e, "AXIdentifier") as? String ?? "" }
func desc(_ e: AXUIElement) -> String { attr(e, kAXDescriptionAttribute) as? String ?? "" }
func role(_ e: AXUIElement) -> String { attr(e, kAXRoleAttribute) as? String ?? "" }
func press(_ e: AXUIElement) { AXUIElementPerformAction(e, kAXPressAction as CFString) }
func wait(_ seconds: Double, until done: () -> Bool) -> Bool {
    let deadline = Date().addingTimeInterval(seconds)
    while Date() < deadline {
        if done() { return true }
        usleep(50_000)
    }
    return done()
}
func fail(_ message: String) -> Never { print(message); exit(1) }

let args = CommandLine.arguments
guard args.count > 1 else { fail("usage: airplay-display <name> [connect|disconnect|toggle]") }
let name = args[1].lowercased()
let action = args.count > 2 ? args[2] : "toggle"
guard AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary) else {
    fail("Needs Accessibility permission")
}

let menuOpen = { elements("com.apple.controlcenter").contains { id($0) == "screen-mirroring-device-list" } }
guard let extra = elements("com.apple.MenuBarAgent").first(where: { id($0) == "com.apple.menuextra.screen-mirroring" })
        ?? elements("com.apple.controlcenter").first(where: { id($0) == "com.apple.menuextra.screen-mirroring" }) else {
    fail("Add Screen Mirroring to the menu bar (System Settings → Control Center)")
}
if !menuOpen() { press(extra) }
defer { if menuOpen() { press(extra) } } // close the menu again

// The device's checkbox, e.g. id "screen-mirroring-device-AirPlay:…", description "HY300-Pro-Plus".
func device() -> AXUIElement? {
    elements("com.apple.controlcenter").first {
        role($0) == "AXCheckBox" && id($0).hasPrefix("screen-mirroring-device-AirPlay:") && desc($0).lowercased().hasPrefix(name)
    }
}
guard wait(3, until: { device() != nil }), let row = device() else { fail("\(args[1]) not found") }
let rowID = id(row)
let siblings = { elements("com.apple.controlcenter").filter { id($0) == rowID } }
let stop = { siblings().first { role($0) == "AXButton" && desc($0).hasPrefix("Stop") } }
let connected = stop() != nil
let title = desc(row)

if connected, action != "connect" {
    press(stop()!)
    print("\(title) disconnected")
} else if !connected, action != "disconnect" {
    press(row)
    // Some screens ask how to connect; pick extended.
    _ = wait(8) {
        if let extend = siblings().first(where: { role($0) == "AXCheckBox" && desc($0) == "Use As Extended Display" }) {
            if (attr(extend, kAXValueAttribute) as? Int) != 1 { press(extend) }
        }
        return stop() != nil
    }
    print(stop() != nil ? "\(title) connected" : "Connecting to \(title)…")
} else {
    print("\(title) already \(connected ? "connected" : "disconnected")")
}
