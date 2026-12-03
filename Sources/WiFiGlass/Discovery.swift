import Foundation
import Darwin

// MARK: - Bonjour (mDNS) — friendly names for Apple gear, TVs, speakers, printers

struct BonjourHit: Equatable {
    var name: String
    var priority: Int
    var model: String?
    var types: Set<String> = []
}

final class BonjourBrowser: NSObject, NetServiceBrowserDelegate, NetServiceDelegate {
    static let types: [String] = [
        "_companion-link._tcp.", "_airplay._tcp.", "_raop._tcp.", "_googlecast._tcp.",
        "_spotify-connect._tcp.", "_ipp._tcp.", "_printer._tcp.", "_hap._tcp.", "_smb._tcp.",
        "_sonos._tcp.", "_amzn-wplay._tcp.", "_rdlink._tcp.", "_ssh._tcp.", "_homekit._tcp.",
        "_matter._tcp.", "_androidtvremote2._tcp.", "_workstation._tcp.", "_sleep-proxy._udp.",
    ]

    private var browsers: [NetServiceBrowser] = []
    private var pending: Set<NetService> = []
    private(set) var hits: [String: BonjourHit] = [:]
    var onUpdate: (([String: BonjourHit]) -> Void)?

    func start() {
        guard browsers.isEmpty else { return }
        for t in Self.types {
            let b = NetServiceBrowser()
            b.delegate = self
            b.searchForServices(ofType: t, inDomain: "local.")
            browsers.append(b)
        }
    }

    func restart() {
        browsers.forEach { $0.stop() }
        browsers.removeAll()
        pending.removeAll()
        start()
    }

    func netServiceBrowser(_ browser: NetServiceBrowser, didFind service: NetService, moreComing: Bool) {
        pending.insert(service)
        service.delegate = self
        service.resolve(withTimeout: 5)
    }

    func netService(_ sender: NetService, didNotResolve errorDict: [String: NSNumber]) {
        pending.remove(sender)
    }

    func netServiceDidResolveAddress(_ s: NetService) {
        defer { pending.remove(s) }
        var ips: [String] = []
        for data in s.addresses ?? [] {
            data.withUnsafeBytes { raw in
                guard raw.count >= MemoryLayout<sockaddr_in>.size else { return }
                var sin = raw.loadUnaligned(as: sockaddr_in.self)
                guard sin.sin_family == sa_family_t(AF_INET) else { return }
                var buf = [CChar](repeating: 0, count: Int(INET_ADDRSTRLEN))
                if inet_ntop(AF_INET, &sin.sin_addr, &buf, socklen_t(INET_ADDRSTRLEN)) != nil {
                    ips.append(String(cString: buf))
                }
            }
        }
        guard !ips.isEmpty else { return }

        var txt: [String: String] = [:]
        if let d = s.txtRecordData() {
            for (k, v) in NetService.dictionary(fromTXTRecord: d) {
                txt[k.lowercased()] = String(decoding: v, as: UTF8.self)
            }
        }

        var name = s.name
        if s.type.hasPrefix("_raop"), let at = name.firstIndex(of: "@") {
            name = String(name[name.index(after: at)...])
        }
        if let fn = txt["fn"], !fn.isEmpty { name = fn }
        if s.type.hasPrefix("_workstation"), let br = name.range(of: " [") {
            name = String(name[..<br.lowerBound])
        }

        let priority: Int
        switch s.type {
        case let t where t.hasPrefix("_companion-link"): priority = 0
        case let t where t.hasPrefix("_airplay"), let t where t.hasPrefix("_googlecast"): priority = 1
        case let t where t.hasPrefix("_raop"), let t where t.hasPrefix("_smb"): priority = 2
        case let t where t.hasPrefix("_sleep-proxy"): priority = 9
        default: priority = 4
        }
        if s.type.hasPrefix("_sleep-proxy") {
            // names look like "70-35-60-63.1 Living Room" — strip the prefix
            if let sp = name.firstIndex(of: " ") { name = String(name[name.index(after: sp)...]) }
        }
        let model = txt["model"] ?? txt["md"] ?? txt["am"]
        let shortType = s.type.components(separatedBy: ".").first ?? s.type

        for ip in ips {
            var hit = hits[ip] ?? BonjourHit(name: name, priority: priority, model: model)
            if priority < hit.priority { hit.name = name; hit.priority = priority }
            if hit.model == nil { hit.model = model }
            hit.types.insert(shortType)
            hits[ip] = hit
        }
        onUpdate?(hits)
    }
}

// MARK: - Vendor lookup from the first half of a MAC address

@MainActor
final class VendorDB {
    static let shared = VendorDB()
    private var table: [String: String] = [:]

    private var fileURL: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("WiFiGlass", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("vendors.txt")
    }

    func lookup(_ mac: String?) -> String? {
        guard let mac else { return nil }
        let key = mac.replacingOccurrences(of: ":", with: "").prefix(6).uppercased()
        return table[String(key)]
    }

    func load() async {
        let url = fileURL
        let attrs = try? FileManager.default.attributesOfItem(atPath: url.path)
        let age = (attrs?[.modificationDate] as? Date).map { Date().timeIntervalSince($0) } ?? .infinity
        if age > 60 * 24 * 3600 {
            if let src = URL(string: "https://www.wireshark.org/download/automated/data/manuf"),
               let (d, r) = try? await URLSession.shared.data(from: src),
               (r as? HTTPURLResponse)?.statusCode == 200, d.count > 100_000 {
                try? d.write(to: url)
            }
        }
        let parsed: [String: String] = await Task.detached {
            guard let text = try? String(contentsOf: url, encoding: .utf8) else { return [:] }
            return Self.parse(text)
        }.value
        if !parsed.isEmpty { table = parsed }
    }

    nonisolated static func parse(_ text: String) -> [String: String] {
        var t: [String: String] = [:]
        t.reserveCapacity(40_000)
        for line in text.split(separator: "\n") {
            if line.hasPrefix("#") { continue }
            let cols = line.split(separator: "\t", omittingEmptySubsequences: false)
                .map { $0.trimmingCharacters(in: .whitespaces) }
            guard cols.count >= 2 else { continue }
            let pfx = cols[0]
            if pfx.contains("/") { continue }
            let hex = pfx.replacingOccurrences(of: ":", with: "").uppercased()
            guard hex.count == 6 else { continue }
            let long = cols.count >= 3 ? cols[2] : ""
            t[hex] = clean(long.isEmpty ? cols[1] : long)
        }
        return t
    }

    nonisolated static func clean(_ s: String) -> String {
        var n = s
        if let c = n.firstIndex(of: ",") { n = String(n[..<c]) }
        for suffix in [" Inc.", " Inc", " Corporation", " Corp.", " Corp", " Co.", " Ltd.", " Ltd", " Limited", " GmbH", " LLC", " Technologies", " Technology", " Electronics"] {
            if n.hasSuffix(suffix) { n = String(n.dropLast(suffix.count)) }
        }
        return n.trimmingCharacters(in: .whitespaces)
    }
}
