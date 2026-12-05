// instant-space N: show Mission Control desktop N (counted across displays, like
// SketchyBar's space ids) without the slide. Exits 1 if N doesn't exist.
import AppKit

guard CommandLine.arguments.count > 1, let n = Int(CommandLine.arguments[1]), n >= 1 else { exit(2) }
let cid = CGSMainConnectionID()
var count = 0
for display in CGSCopyManagedDisplaySpaces(cid) as? [[String: Any]] ?? [] {
    let uuid = display["Display Identifier"] as? String ?? ""
    let current = (display["Current Space"] as? [String: Any])?["ManagedSpaceID"] as? UInt64
    // N counts desktops; the switcher's index counts full-screen Spaces too.
    for (i, space) in (display["Spaces"] as? [[String: Any]] ?? []).enumerated() {
        guard (space["type"] as? Int) == 0 else { continue }
        count += 1
        guard count == n, let id = space["ManagedSpaceID"] as? UInt64 else { continue }
        if id == current { exit(0) }
        exit(jump(to: Place(space: id, display: uuid, index: i, current: false), cid) ? 0 : 1)
    }
}
exit(1)
