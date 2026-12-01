// Background helper: whenever an app becomes active (Cmd-Tab, Dock, a notification,
// a link...) and none of its windows are on a Space that's showing, jump to its
// most recent window's Space instantly. Pair it with macOS's own switch turned off:
//   defaults write com.apple.dock workspaces-auto-swoosh -bool false; killall Dock
// Event driven only: it sleeps until macOS posts an activation.
import AppKit

let cid = CGSMainConnectionID()
// Accessibility is needed to post the swipe; ask once, then keep checking per event.
_ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)

// Swiping to a Space (an empty one especially) makes macOS hand focus to some app,
// often Finder. That isn't a switch to that app, so following it would bounce
// straight back. Skip activations that land with or just after a Space change.
var knownSpaces = currentSpaces(cid)
var lastSpaceChange = Date.distantPast
var focusing = false
let center = NSWorkspace.shared.notificationCenter
let spaceObserver = center.addObserver(
    forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main
) { _ in
    knownSpaces = currentSpaces(cid)
    lastSpaceChange = Date()
}

let observer = center.addObserver(
    forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
) { note in
    let spaces = currentSpaces(cid)
    let swiped = spaces != knownSpaces || Date().timeIntervalSince(lastSpaceChange) < 0.5
    knownSpaces = spaces
    guard !focusing, !swiped, AXIsProcessTrusted(),
          let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
          app.activationPolicy == .regular,
          case .elsewhere(let place) = locate(app.processIdentifier, cid) else { return }
    jump(to: place, cid)
    // Our own jump isn't a swipe; don't let it mask the next Cmd-Tab.
    knownSpaces = currentSpaces(cid)
    lastSpaceChange = .distantPast
}
startFocusServer { name in
    focusing = true
    defer {
        focusing = false
        knownSpaces = currentSpaces(cid)
    }
    focus(name)
}
withExtendedLifetime((spaceObserver, observer)) {
    RunLoop.main.run()
}
