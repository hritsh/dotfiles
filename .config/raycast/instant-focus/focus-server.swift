import Foundation

// One request per connection. Only the current macOS user may submit one.
func startFocusServer(_ handle: @escaping (String) -> Void) {
    let directory = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent(".cache/raycast", isDirectory: true)
    let path = directory.appendingPathComponent("focus.sock").path
    var address = sockaddr_un()
    address.sun_family = sa_family_t(AF_UNIX)
    let bytes = Array(path.utf8CString)
    guard bytes.count <= MemoryLayout.size(ofValue: address.sun_path) else { return }
    withUnsafeMutableBytes(of: &address.sun_path) { $0.copyBytes(from: bytes.map(UInt8.init(bitPattern:))) }

    let listener = socket(AF_UNIX, SOCK_STREAM, 0)
    guard listener >= 0 else { return }
    // launchd runs one helper at a time. Clear its socket after a restart.
    unlink(path)
    let bound = withUnsafePointer(to: &address) {
        $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
            bind(listener, $0, socklen_t(MemoryLayout<sockaddr_un>.size))
        }
    }
    guard bound == 0, chmod(path, 0o600) == 0, listen(listener, 8) == 0 else {
        close(listener)
        return
    }

    DispatchQueue.global(qos: .userInitiated).async {
        while true {
            let client = accept(listener, nil, nil)
            if client < 0 {
                if errno == EINTR { continue }
                close(listener)
                return
            }
            let name = readFocusRequest(client)
            close(client)
            if let name {
                DispatchQueue.main.sync { handle(name) }
            }
        }
    }
}

private func readFocusRequest(_ client: Int32) -> String? {
    var user: uid_t = 0
    var group: gid_t = 0
    guard getpeereid(client, &user, &group) == 0, user == getuid() else { return nil }
    var timeout = timeval(tv_sec: 0, tv_usec: 250_000)
    setsockopt(client, SOL_SOCKET, SO_RCVTIMEO, &timeout, socklen_t(MemoryLayout<timeval>.size))
    var noSignal: Int32 = 1
    setsockopt(client, SOL_SOCKET, SO_NOSIGPIPE, &noSignal, socklen_t(MemoryLayout<Int32>.size))
    var request = [UInt8]()
    var buffer = [UInt8](repeating: 0, count: 256)
    while request.count < 256 {
        let count = read(client, &buffer, buffer.count)
        guard count > 0 else { return nil }
        request.append(contentsOf: buffer.prefix(count))
        if let newline = request.firstIndex(of: 10) {
            guard newline > 0, newline < 256,
                  let name = String(bytes: request[..<newline], encoding: .utf8) else { return nil }
            guard "OK\n".withCString({ write(client, $0, 3) }) == 3 else { return nil }
            return name
        }
    }
    return nil
}
