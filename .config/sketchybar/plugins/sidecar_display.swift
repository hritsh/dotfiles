// Print the CGDirectDisplayID of the Sidecar (iPad) screen; exit 1 if none.
// system_profiler doesn't always list Sidecar, and its arrangement number moves
// when other displays (AirPlay, monitors) connect, so look it up by name.
import AppKit

for screen in NSScreen.screens where screen.localizedName.hasPrefix("Sidecar") {
    if let id = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID {
        print(id)
        exit(0)
    }
}
exit(1)
