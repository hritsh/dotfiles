// Bring an app to the front without the Spaces slide animation.
// If the app's window is on another Space, jump there instantly first, then
// activate the app. Usage: instant-focus "<App Name>"
import AppKit

let args = CommandLine.arguments
guard args.count == 2 else { fputs("usage: instant-focus <App Name>\n", stderr); exit(2) }
let name = args[1]

exit(focus(name))
