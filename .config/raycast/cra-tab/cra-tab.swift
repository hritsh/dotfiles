// cra-tab N: select the Nth tab of Cra's active space (favorites come first), then bring Cra
// forward with instant-focus. Builds the Apple Event by hand (codes from Cra.sdef): loading the
// AppleScript runtime or starting osascript costs more than the event itself.
import Foundation

guard CommandLine.arguments.count > 1, let n = Int32(CommandLine.arguments[1]), n > 0 else {
    FileHandle.standardError.write("usage: cra-tab N\n".data(using: .utf8)!); exit(2)
}

func code(_ s: String) -> FourCharCode { s.utf8.reduce(0) { $0 << 8 | FourCharCode($1) } }

/// An object specifier: `want` selected by `form`/`data` inside `container` (nil = the application).
func spec(_ want: String, _ form: String, _ data: NSAppleEventDescriptor, in container: NSAppleEventDescriptor?) -> NSAppleEventDescriptor {
    let d = NSAppleEventDescriptor.record().coerce(toDescriptorType: code("obj "))!
    d.setDescriptor(NSAppleEventDescriptor(typeCode: code(want)), forKeyword: code("want"))
    d.setDescriptor(NSAppleEventDescriptor(enumCode: code(form)), forKeyword: code("form"))
    d.setDescriptor(data, forKeyword: code("seld"))
    d.setDescriptor(container ?? NSAppleEventDescriptor.null(), forKeyword: code("from"))
    return d
}

let window = spec("WiND", "indx", NSAppleEventDescriptor(int32: 1), in: nil)            // front window
let space = spec("prop", "prop", NSAppleEventDescriptor(typeCode: code("acSp")), in: window) // active space
let tab = spec("tAbB", "indx", NSAppleEventDescriptor(int32: n), in: space)              // tab N

let event = NSAppleEventDescriptor(eventClass: code("CrSe"), eventID: code("lect"),
                                   targetDescriptor: NSAppleEventDescriptor(bundleIdentifier: "dk.kildahl.cra"),
                                   returnID: AEReturnID(kAutoGenerateReturnID), transactionID: AETransactionID(kAnyTransactionID))
event.setParam(tab, forKeyword: code("----"))
do { _ = try event.sendEvent(options: [.noReply], timeout: 2) }
catch { FileHandle.standardError.write("cra-tab: \(error)\n".data(using: .utf8)!) }

let focus = "\(NSHomeDirectory())/.config/raycast/instant-focus/run.sh"
execv(focus, [strdup(focus), strdup("Cra"), nil])
