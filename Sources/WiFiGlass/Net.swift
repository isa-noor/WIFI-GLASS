import Foundation
import Darwin

// MARK: - Shell helper

enum Shell {
    /// Runs a command off the main thread and returns stdout.
    static func run(_ path: String, _ args: [String]) async -> String {
        await withCheckedContinuation { cont in
            DispatchQueue.global(qos: .utility).async {
                let p = Process()
                p.executableURL = URL(fileURLWithPath: path)
                p.arguments = args
                let pipe = Pipe()
                p.standardOutput = pipe
                p.standardError = FileHandle.nullDevice
                do { try p.run() } catch {
                    cont.resume(returning: "")
                    return
                }
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                p.waitUntilExit()
                cont.resume(returning: String(decoding: data, as: UTF8.self))
            }
        }
    }
}

// MARK: - Interface info

struct InterfaceSnapshot {
    var ipv4: String?
    var netmask: String?
    var mac: String?
    var rxBytes: UInt32 = 0
    var txBytes: UInt32 = 0
}

struct VPNInfo: Equatable {
    var interface: String
    var ip: String
}

struct PublicInfo {
    var ip: String
    var org: String?
    var city: String?
    var country: String?
}

struct SpeedResult: Codable, Equatable {
    var down: Double   // bits per second
    var up: Double     // bits per second
    var rpm: Double?
    var rtt: Double?   // ms
    var date: Date
}

enum NetInfo {
    static func snapshot(_ name: String) -> InterfaceSnapshot {
        var snap = InterfaceSnapshot()
        var ifap: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifap) == 0, let first = ifap else { return snap }
        defer { freeifaddrs(ifap) }
        var ptr: UnsafeMutablePointer<ifaddrs>? = first
        while let p = ptr {
            ptr = p.pointee.ifa_next
            guard String(cString: p.pointee.ifa_name) == name, let addr = p.pointee.ifa_addr else { continue }
            let family = Int32(addr.pointee.sa_family)
            if family == AF_INET {
                snap.ipv4 = ipString(addr)
                if let m = p.pointee.ifa_netmask { snap.netmask = ipString(m) }
            } else if family == AF_LINK {
                if let data = p.pointee.ifa_data {
                    let d = data.assumingMemoryBound(to: if_data.self).pointee
                    snap.rxBytes = d.ifi_ibytes
                    snap.txBytes = d.ifi_obytes
                }
                snap.mac = macString(addr)
            }
        }
        return snap
    }

    /// A VPN shows up as a tunnel interface (utun, ipsec, ppp, wg…) holding an IPv4 address.
    /// macOS keeps several utun interfaces for iCloud, but those only carry IPv6.
    static func vpn() -> VPNInfo? {
        var ifap: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifap) == 0, let first = ifap else { return nil }
        defer { freeifaddrs(ifap) }
        let prefixes = ["utun", "ipsec", "ppp", "tun", "tap", "wg", "gpd"]
        var ptr: UnsafeMutablePointer<ifaddrs>? = first
        while let p = ptr {
            ptr = p.pointee.ifa_next
            let name = String(cString: p.pointee.ifa_name)
            guard prefixes.contains(where: { name.hasPrefix($0) }),
                  let addr = p.pointee.ifa_addr, Int32(addr.pointee.sa_family) == AF_INET,
                  (p.pointee.ifa_flags & UInt32(IFF_UP)) != 0,
                  let ip = ipString(addr), !ip.hasPrefix("169.254") else { continue }
            return VPNInfo(interface: name, ip: ip)
        }
        return nil
    }

    static func ipString(_ sa: UnsafeMutablePointer<sockaddr>) -> String? {
        var sin = UnsafeRawPointer(sa).assumingMemoryBound(to: sockaddr_in.self).pointee
        var buf = [CChar](repeating: 0, count: Int(INET_ADDRSTRLEN))
        guard inet_ntop(AF_INET, &sin.sin_addr, &buf, socklen_t(INET_ADDRSTRLEN)) != nil else { return nil }
        return String(cString: buf)
    }

    static func macString(_ sa: UnsafeMutablePointer<sockaddr>) -> String? {
        let raw = UnsafeRawPointer(sa)
        let sdl = raw.assumingMemoryBound(to: sockaddr_dl.self).pointee
        guard sdl.sdl_alen == 6, let base = MemoryLayout<sockaddr_dl>.offset(of: \sockaddr_dl.sdl_data) else { return nil }
        let off = base + Int(sdl.sdl_nlen)
        let bytes = (0..<6).map { raw.load(fromByteOffset: off + $0, as: UInt8.self) }
        return bytes.map { String(format: "%02x", $0) }.joined(separator: ":")
    }

    static func ipToInt(_ s: String) -> UInt32? {
        var a = in_addr()
        guard inet_pton(AF_INET, s, &a) == 1 else { return nil }
        return UInt32(bigEndian: a.s_addr)
    }

    static func intToIP(_ v: UInt32) -> String {
        "\(v >> 24 & 255).\(v >> 16 & 255).\(v >> 8 & 255).\(v & 255)"
    }

    /// Every host address on the subnet (capped at a /23 so scans stay quick).
    static func hosts(ip: String, mask: String?) -> [String] {
        guard let i = ipToInt(ip) else { return [] }
        var m = mask.flatMap(ipToInt) ?? 0xFFFF_FF00
        if m < 0xFFFF_FE00 { m = 0xFFFF_FF00 }
        let net = i & m
        let bc = net | ~m
        guard bc > net + 1 else { return [] }
        return (net + 1 ..< bc).filter { $0 != i }.map(intToIP)
    }

    /// Sends one tiny UDP packet to every host. The packet itself is ignored,
    /// but it forces the Mac to ARP for each address, which fills the ARP table.
    static func poke(_ hosts: [String]) {
        let fd = socket(AF_INET, SOCK_DGRAM, 0)
        guard fd >= 0 else { return }
        defer { close(fd) }
        let payload: [UInt8] = [0]
        for h in hosts {
            var a = sockaddr_in()
            a.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
            a.sin_family = sa_family_t(AF_INET)
            a.sin_port = in_port_t(9).bigEndian
            inet_pton(AF_INET, h, &a.sin_addr)
            _ = withUnsafePointer(to: &a) {
                $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                    sendto(fd, payload, 1, 0, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
                }
            }
            usleep(1500)
        }
    }

    static func normalizeMAC(_ m: String) -> String {
        m.split(separator: ":").map { $0.count == 1 ? "0" + $0 : String($0) }.joined(separator: ":").lowercased()
    }

    /// Reads the kernel's ARP table directly (same data as `arp -an`).
    static func arpTable(interface: String) async -> [(ip: String, mac: String)] {
        await withCheckedContinuation { cont in
            DispatchQueue.global(qos: .utility).async {
                cont.resume(returning: readARP(interface: interface))
            }
        }
    }

    static func readARP(interface: String) -> [(ip: String, mac: String)] {
        var mib: [Int32] = [CTL_NET, PF_ROUTE, 0, AF_INET, NET_RT_FLAGS, 0x400 /* RTF_LLINFO */]
        var len = 0
        guard sysctl(&mib, 6, nil, &len, nil, 0) == 0, len > 0 else { return [] }
        len += len / 4
        var buf = [UInt8](repeating: 0, count: len)
        guard sysctl(&mib, 6, &buf, &len, nil, 0) == 0 else { return [] }

        var result: [(String, String)] = []
        var seen = Set<String>()
        let hdr = MemoryLayout<rt_msghdr>.size
        buf.withUnsafeBytes { raw in
            var off = 0
            while off + hdr <= len {
                let msgLen = Int(raw.loadUnaligned(fromByteOffset: off, as: UInt16.self))
                guard msgLen > 0 else { break }
                defer { off += msgLen }
                let sinOff = off + hdr
                guard sinOff + 8 <= len else { continue }
                let sinLen = Int(raw[sinOff])
                let a = (0..<4).map { raw[sinOff + 4 + $0] }
                let ip = a.map(String.init).joined(separator: ".")
                let rounded = sinLen > 0 ? (sinLen + 3) & ~3 : 4
                let sdl = sinOff + rounded
                guard sdl + 8 <= len else { continue }
                let index = raw.loadUnaligned(fromByteOffset: sdl + 2, as: UInt16.self)
                let nlen = Int(raw[sdl + 5]), alen = Int(raw[sdl + 6])
                guard alen == 6, sdl + 8 + nlen + 6 <= len else { continue } // incomplete entry
                var nameBuf = [CChar](repeating: 0, count: Int(IF_NAMESIZE) + 1)
                guard if_indextoname(UInt32(index), &nameBuf) != nil, String(cString: nameBuf) == interface else { continue }
                let macBytes = (0..<6).map { raw[sdl + 8 + nlen + $0] }
                let mac = macBytes.map { String(format: "%02x", $0) }.joined(separator: ":")
                if mac == "ff:ff:ff:ff:ff:ff" || mac.hasPrefix("01:00:5e") || mac.hasPrefix("33:33") || mac == "00:00:00:00:00:00" { continue }
                if a[3] == 255 || a[0] >= 224 || (a[0] == 169 && a[1] == 254) { continue }
                if seen.insert(ip).inserted { result.append((ip, mac)) }
            }
        }
        return result
    }

    static func reverseDNS(_ ip: String) async -> String? {
        await withCheckedContinuation { cont in
            DispatchQueue.global(qos: .utility).async {
                var sin = sockaddr_in()
                sin.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
                sin.sin_family = sa_family_t(AF_INET)
                inet_pton(AF_INET, ip, &sin.sin_addr)
                var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                let r = withUnsafePointer(to: &sin) {
                    $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                        getnameinfo($0, socklen_t(MemoryLayout<sockaddr_in>.size), &host, socklen_t(host.count), nil, 0, NI_NAMEREQD)
                    }
                }
                cont.resume(returning: r == 0 ? String(cString: host) : nil)
            }
        }
    }

    static func ping(_ host: String) async -> Double? {
        let out = await Shell.run("/sbin/ping", ["-c", "1", "-t", "2", host])
        guard let r = out.range(of: "time=") else { return nil }
        let num = out[r.upperBound...].prefix { "0123456789.".contains($0) }
        return Double(num)
    }

    /// The Wi-Fi router specifically (works even when a VPN owns the default route).
    static func gateway(interface: String) async -> String? {
        let direct = (await Shell.run("/usr/sbin/ipconfig", ["getoption", interface, "router"]))
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if ipToInt(direct) != nil { return direct }
        let out = await Shell.run("/sbin/route", ["-n", "get", "default"])
        for line in out.split(separator: "\n") {
            let t = line.trimmingCharacters(in: .whitespaces)
            if t.hasPrefix("gateway:") {
                return t.dropFirst(8).trimmingCharacters(in: .whitespaces)
            }
        }
        return nil
    }

    static func publicInfo() async -> PublicInfo? {
        if let url = URL(string: "https://ipinfo.io/json"),
           let (d, _) = try? await URLSession.shared.data(from: url),
           let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
           let ip = j["ip"] as? String {
            var org = j["org"] as? String
            if let o = org, o.hasPrefix("AS"), let sp = o.firstIndex(of: " ") {
                org = String(o[o.index(after: sp)...])
            }
            return PublicInfo(ip: ip, org: org, city: j["city"] as? String, country: j["country"] as? String)
        }
        if let url = URL(string: "https://api.ipify.org"),
           let (d, _) = try? await URLSession.shared.data(from: url) {
            let ip = String(decoding: d, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
            if !ip.isEmpty { return PublicInfo(ip: ip) }
        }
        return nil
    }

    /// Uses Apple's built-in `networkQuality` tool.
    static func speedTest() async -> SpeedResult? {
        let out = await Shell.run("/usr/bin/networkQuality", ["-c"])
        guard let d = out.data(using: .utf8),
              let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return nil }
        func num(_ k: String) -> Double? { (j[k] as? NSNumber)?.doubleValue }
        guard let dl = num("dl_throughput"), let ul = num("ul_throughput") else { return nil }
        return SpeedResult(down: dl, up: ul, rpm: num("responsiveness") ?? num("dl_responsiveness"), rtt: num("base_rtt"), date: Date())
    }
}
