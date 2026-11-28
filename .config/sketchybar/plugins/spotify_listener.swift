// Forwards Spotify's playback notification to SketchyBar exactly once per change.
// SketchyBar's own notification events stack an extra observer on every --reload.
import Foundation

var ownerSource: DispatchSourceProcess?

func trigger(_ info: [AnyHashable: Any]) {
    let state = (info["Player State"] as? String) ?? ""
    let name = (info["Name"] as? String) ?? ""
    let artist = (info["Artist"] as? String) ?? ""
    let p = Process()
    p.executableURL = URL(fileURLWithPath: "/opt/homebrew/bin/sketchybar")
    p.arguments = ["--trigger", "spotify_change", "PLAYER_STATE=\(state)", "TRACK=\(name) - \(artist)"]
    try? p.run()
}

// Exit with the bar that started us (pid passed as the first argument).
if CommandLine.arguments.count > 1, let bar = Int32(CommandLine.arguments[1]) {
    let owner = DispatchSource.makeProcessSource(identifier: bar, eventMask: .exit, queue: .main)
    owner.setEventHandler { exit(0) }
    owner.resume()
    withExtendedLifetime(owner) {}
    ownerSource = owner
}

DistributedNotificationCenter.default().addObserver(
    forName: NSNotification.Name("com.spotify.client.PlaybackStateChanged"), object: nil, queue: .main
) { note in trigger(note.userInfo ?? [:]) }
RunLoop.main.run()
