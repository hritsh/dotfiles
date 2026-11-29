// sidecar-display          print the CGDirectDisplayID of the Sidecar (iPad) screen
// sidecar-display extended exit 0 if another external screen (e.g. an AirPlay
//                          projector) is extending the desktop, not mirroring it
// Exits 1 when there's no such screen. system_profiler doesn't always list
// Sidecar, and display numbers move as screens connect, so look them up by name.
import AppKit

let extended = CommandLine.arguments.dropFirst().first == "extended"
for screen in NSScreen.screens {
    guard let id = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID else { continue }
    let sidecar = screen.localizedName.hasPrefix("Sidecar")
    if extended {
        // A mirrored screen isn't listed separately, so any other screen here is extending.
        if !sidecar && CGDisplayIsBuiltin(id) == 0 { exit(0) }
    } else if sidecar {
        print(id)
        exit(0)
    }
}
exit(1)
