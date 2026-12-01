import AppKit

@discardableResult
func focus(_ name: String) -> Int32 {
    func launch() -> Int32 {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        p.arguments = ["-a", name]
        do { try p.run() } catch { return 1 }
        p.waitUntilExit()
        return p.terminationStatus
    }

    guard let app = NSWorkspace.shared.runningApplications.first(where: {
        $0.localizedName?.caseInsensitiveCompare(name) == .orderedSame
    }) else { return launch() }

    let cid = CGSMainConnectionID()
    if case .elsewhere(let place) = locate(app.processIdentifier, cid) {
        jump(to: place, cid)
    }

    // Direct activation is ~200ms faster than `open -a`; fall back to it if macOS
    // refuses (activation from a background process can be declined).
    app.activate(options: [.activateAllWindows])
    let deadline = Date().addingTimeInterval(0.15)
    while Date() < deadline {
        if NSWorkspace.shared.frontmostApplication?.processIdentifier == app.processIdentifier { return 0 }
        CFRunLoopRunInMode(.defaultMode, 0.005, false)
    }
    return launch()
}
