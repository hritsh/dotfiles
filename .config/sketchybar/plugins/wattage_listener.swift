// Resident wattage meter: keeps the SMC connection open, reads system power every 3 s, and
// updates the bar over SketchyBar's mach port only when the label changes. Pauses while the
// displays sleep and exits with the bar. Replaces bash + wattsec-cli + awk + sketchybar per tick.
// Usage: wattage-listener <item name> <bar pid>
import AppKit

let args = CommandLine.arguments
guard args.count == 3, let barPID = Int32(args[2]) else { exit(1) }
let item = args[1]

let owner = DispatchSource.makeProcessSource(identifier: barPID, eventMask: .exit, queue: .main)
owner.setEventHandler { exit(0) }
owner.resume()

func bar(_ arguments: [String]) {
    var message = [UInt8]()
    for a in arguments { message += Array(a.utf8); message.append(0) }
    message.append(0)
    _ = message.withUnsafeBufferPointer { p in
        p.baseAddress!.withMemoryRebound(to: CChar.self, capacity: p.count) { sbar_send($0, UInt32(p.count)) }
    }
}

var lastLabel = ""
func tick() {
    // A failed read shows a dash instead of a fake 0.00W.
    let label = SMC.shared.getValue("PSTR").map { String(format: "%.2fW", $0) } ?? "—W"
    guard label != lastLabel else { return }
    lastLabel = label
    bar(["--set", item, "label=\(label)"])
}

let timer = DispatchSource.makeTimerSource(queue: .main)
// The leeway lets macOS batch this wakeup with others; the reading still lands every ~3 s.
timer.schedule(deadline: .now(), repeating: .seconds(3), leeway: .milliseconds(300))
timer.setEventHandler(handler: tick)
timer.resume()

var paused = false
let center = NSWorkspace.shared.notificationCenter
for name in [NSWorkspace.screensDidSleepNotification, NSWorkspace.willSleepNotification] {
    center.addObserver(forName: name, object: nil, queue: .main) { _ in
        if !paused { timer.suspend(); paused = true }
    }
}
for name in [NSWorkspace.screensDidWakeNotification, NSWorkspace.didWakeNotification] {
    center.addObserver(forName: name, object: nil, queue: .main) { _ in
        if paused { timer.resume(); paused = false; tick() }
    }
}

RunLoop.main.run()
