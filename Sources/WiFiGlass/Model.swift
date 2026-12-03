import SwiftUI
import AppKit
import ServiceManagement

// MARK: - Traffic-light level

enum Level: Int, Comparable {
    case unknown = -1, good = 0, fair = 1, poor = 2

    static func < (a: Level, b: Level) -> Bool { a.rawValue < b.rawValue }

    var color: Color {
        switch self {
        case .good: Color(hex: 0x34F5A0)
        case .fair: Color(hex: 0xFFD23F)
        case .poor: Color(hex: 0xFF4D6D)
        case .unknown: Color(hex: 0x9AA3B8)
        }
    }

    var nsColor: NSColor {
        switch self {
        case .good: NSColor(red: 0.20, green: 0.90, blue: 0.55, alpha: 1)
        case .fair: NSColor(red: 1.00, green: 0.78, blue: 0.15, alpha: 1)
        case .poor: NSColor(red: 1.00, green: 0.30, blue: 0.40, alpha: 1)
        case .unknown: .labelColor
        }
    }

    var label: String {
        switch self {
        case .good: "Good"
        case .fair: "Fair"
        case .poor: "Poor"
        case .unknown: "Checking"
        }
    }
}

// MARK: - Device

struct Device: Identifiable, Equatable {
    var id: String { mac ?? ip }
    var ip: String
    var mac: String?
    var hostname: String?
    var vendor: String?
    var isGateway = false
    var isSelf = false
    var isNew = false

    var isPrivateMAC: Bool {
        guard let m = mac, let b = UInt8(m.prefix(2), radix: 16) else { return false }
        return b & 0x02 != 0
    }

    var ipSortKey: UInt32 { NetInfo.ipToInt(ip) ?? 0 }

    static func cleanHost(_ h: String?) -> String? {
        guard var h, !h.isEmpty else { return nil }
        if NetInfo.ipToInt(h) != nil { return nil }
        h = String(h.split(separator: ".").first ?? Substring(h))
        h = h.replacingOccurrences(of: "-", with: " ")
        let lower = h.lowercased()
        if lower.isEmpty || lower == "localhost" || lower == "unknown" { return nil }
        return h
    }
}

enum DeviceKind {
    case router, mac, desktop, iphone, ipad, watch, phone, tv, speaker, printer, console, camera, light, plug, computer, unknown

    var symbol: String {
        switch self {
        case .router: "wifi.router"
        case .mac: "laptopcomputer"
        case .desktop: "desktopcomputer"
        case .iphone: "iphone"
        case .ipad: "ipad"
        case .watch: "applewatch"
        case .phone: "smartphone"
        case .tv: "tv"
        case .speaker: "hifispeaker.fill"
        case .printer: "printer.fill"
        case .console: "gamecontroller.fill"
        case .camera: "video.fill"
        case .light: "lightbulb.fill"
        case .plug: "powerplug.fill"
        case .computer: "pc"
        case .unknown: "questionmark"
        }
    }

    var colors: [Color] {
        switch self {
        case .router: [Color(hex: 0x00D2FF), Color(hex: 0x3A7BD5)]
        case .mac, .desktop, .computer: [Color(hex: 0xA770EF), Color(hex: 0x6A3DE8)]
        case .iphone, .ipad, .watch, .phone: [Color(hex: 0xFF5F9E), Color(hex: 0xC33CFF)]
        case .tv: [Color(hex: 0xFF9A3D), Color(hex: 0xFF4D6D)]
        case .speaker: [Color(hex: 0x43E97B), Color(hex: 0x16A085)]
        case .printer: [Color(hex: 0x89F7FE), Color(hex: 0x66A6FF)]
        case .console: [Color(hex: 0xF7971E), Color(hex: 0xFFD200)]
        case .camera, .light, .plug: [Color(hex: 0xFDC830), Color(hex: 0xF37335)]
        case .unknown: [Color(hex: 0x8E9EAB), Color(hex: 0x5B6679)]
        }
    }

    static func guess(device d: Device, name: String, hit: BonjourHit?) -> DeviceKind {
        if d.isGateway { return .router }
        if d.isSelf { return .mac }
        let model = (hit?.model ?? "").lowercased()
        let types = hit?.types ?? []
        let text = [name, model, d.vendor ?? "", d.hostname ?? ""].joined(separator: " ").lowercased()
        func has(_ words: String...) -> Bool { words.contains { text.contains($0) } }

        if model.hasPrefix("iphone") || has("iphone") { return .iphone }
        if model.hasPrefix("ipad") || has("ipad") { return .ipad }
        if model.hasPrefix("watch") || has("apple watch") { return .watch }
        if model.hasPrefix("appletv") || has("apple tv", "appletv") { return .tv }
        if model.hasPrefix("audioaccessory") || has("homepod") { return .speaker }
        if model.hasPrefix("macbook") || has("macbook") { return .mac }
        if model.hasPrefix("mac") || model.hasPrefix("imac") || has("imac", "mac mini", "mac studio", "mac pro") { return .desktop }
        if types.contains("_ipp") || types.contains("_printer") || has("printer", "epson", "brother", "canon", "laserjet", "officejet") { return .printer }
        if has("xbox", "playstation", "nintendo", "ps5", "ps4", "sony interactive") { return .console }
        if types.contains("_googlecast") || types.contains("_androidtvremote2") || types.contains("_amzn-wplay") || has("tv", "chromecast", "roku", "fire tv", "bravia", "vizio", "hisense", "tcl") { return .tv }
        if types.contains("_sonos") || types.contains("_spotify-connect") || types.contains("_raop") || has("sonos", "speaker", "echo", "bose", "amazon") { return .speaker }
        if has("camera", "ring", "arlo", "wyze", "eufy", "hikvision", "reolink", "nest cam") { return .camera }
        if has("hue", "lifx", "nanoleaf", "philips lighting", "signify", "bulb") { return .light }
        if has("tuya", "espressif", "shelly", "meross", "tp-link", "plug", "smart") || types.contains("_hap") || types.contains("_matter") { return .plug }
        if has("android", "galaxy", "pixel", "oneplus", "xiaomi", "huawei", "oppo", "motorola", "samsung") { return .phone }
        if has("apple") { return .iphone }
        if types.contains("_smb") || types.contains("_workstation") || types.contains("_ssh") || has("desktop", "laptop", "pc", "intel", "dell", "lenovo", "hp", "asus", "microsoft", "raspberry") { return .computer }
        return .unknown
    }
}

// MARK: - App model

@MainActor
final class AppModel: ObservableObject {
    static let shared = AppModel()
    @Published var wifi = WiFiInfo()
    @Published var locationAuthorized = true
    @Published var localIP: String?
    @Published var netmask: String?
    @Published var mac: String?
    @Published var gateway: String?
    @Published var publicInfo: PublicInfo?

    @Published var rxRate = 0.0   // bytes / sec
    @Published var txRate = 0.0
    @Published var rxHistory = Array(repeating: 0.0, count: 60)
    @Published var txHistory = Array(repeating: 0.0, count: 60)

    @Published var latency: Double?
    @Published var routerLatency: Double?
    @Published var latencyHistory: [Double?] = []

    @Published var speed: SpeedResult?
    @Published var speedTesting = false

    @Published var devices: [Device] = []
    @Published var bonjour: [String: BonjourHit] = [:]
    @Published var scanning = false
    @Published var lastScan: Date?
    @Published var vpn: VPNInfo?
    @Published var wifiChanging = false

    // Settings
    @Published var blackTheme = false { didSet { defaults.set(blackTheme, forKey: "blackTheme") } }
    @Published var autoSpeedMinutes = 60 { didSet { defaults.set(autoSpeedMinutes, forKey: "autoSpeedMinutes") } }
    @Published var useLocation = true {
        didSet {
            defaults.set(useLocation, forKey: "useLocation")
            if useLocation {
                if location.undetermined { location.request() }
                else if !location.authorized { openLocationSettings() }
            }
        }
    }
    private var changingUntil = Date.distantPast
    private var disconnectedSince: Date?
    @Published var localNetworkBlocked = false
    @Published var customNames: [String: String] = [:]

    private let location = LocationGate()
    private let browser = BonjourBrowser()
    private var known: [String: Double] = [:]
    private var lastRx: UInt32?
    private var lastTx: UInt32?
    private var lastSample = Date()
    private var timers: [Timer] = []
    private var lastSSIDKey: String?
    private var tick = 0

    private let defaults = UserDefaults.standard

    init() {
        // Demo mode: fictional data for screenshots. Nothing real is read or saved.
        if CommandLine.arguments.contains("--demo") {
            loadDemo(.good)
            return
        }
        customNames = defaults.dictionary(forKey: "customNames") as? [String: String] ?? [:]
        known = defaults.dictionary(forKey: "knownDevices") as? [String: Double] ?? [:]
        if let d = defaults.data(forKey: "lastSpeed"), let s = try? JSONDecoder().decode(SpeedResult.self, from: d) {
            speed = s
        }

        location.onChange = { [weak self] ok in
            Task { @MainActor in
                self?.locationAuthorized = ok
                self?.refreshWiFi()
            }
        }
        blackTheme = defaults.bool(forKey: "blackTheme")
        autoSpeedMinutes = defaults.object(forKey: "autoSpeedMinutes") as? Int ?? 60
        useLocation = defaults.object(forKey: "useLocation") as? Bool ?? true
        locationAuthorized = location.authorized || location.undetermined
        if useLocation { location.request() }
        vpn = NetInfo.vpn()

        browser.onUpdate = { [weak self] hits in
            Task { @MainActor in self?.bonjour = hits }
        }
        browser.start()

        refreshWiFi()
        sampleThroughput()

        timers.append(Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.everySecond() }
        })

        Task {
            await VendorDB.shared.load()
            await refreshAddresses()
            await pingNow()
            await scan()
            // The first scan often runs before macOS grants Local Network access — try again shortly.
            try? await Task.sleep(for: .seconds(12))
            await scan()
            if speed == nil || Date().timeIntervalSince(speed!.date) > 3600 {
                await runSpeedTest()
            }
        }
    }

    // MARK: Timers

    private func everySecond() {
        tick += 1
        refreshWiFi()
        sampleThroughput()
        if tick % 5 == 0 { Task { await pingNow() } }
        if tick % 30 == 0 { Task { await refreshAddresses(publicToo: tick % 600 == 0) } }
        if tick % 120 == 0 { Task { await scan() } }
        if tick % 3 == 0 {
            let v = NetInfo.vpn()
            if v != vpn {
                vpn = v
                markChanging() // VPN on/off changes the route — refresh what we know
                Task { await refreshAddresses(publicToo: true) }
            }
        }
        if autoSpeedMinutes > 0, tick % (autoSpeedMinutes * 60) == 0 { Task { await runSpeedTest() } }
        let changing = Date() < changingUntil
            || (wifi.powerOn && !wifi.connected && Date().timeIntervalSince(disconnectedSince ?? .distantPast) < 20)
        if changing != wifiChanging { wifiChanging = changing }
    }

    private func refreshWiFi() {
        let w = WiFiInfo.read()
        if w != wifi { wifi = w }
        let key = "\(w.ssid ?? "")|\(w.connected)"
        if !w.connected { if disconnectedSince == nil { disconnectedSince = Date() } } else { disconnectedSince = nil }
        if lastSSIDKey != nil, key != lastSSIDKey {
            // Network changed — start fresh
            markChanging()
            Task {
                await refreshAddresses(publicToo: true)
                devices = []
                browser.restart()
                await scan()
            }
        }
        lastSSIDKey = key
    }

    private func markChanging() {
        changingUntil = Date().addingTimeInterval(6)
        wifiChanging = true
    }

    private func sampleThroughput() {
        let snap = NetInfo.snapshot(wifi.interfaceName)
        let now = Date()
        let dt = max(now.timeIntervalSince(lastSample), 0.2)
        func delta(_ new: UInt32, _ old: UInt32?) -> Double {
            guard let old else { return 0 }
            return new >= old ? Double(new - old) : Double(UInt64(new) + (1 << 32) - UInt64(old))
        }
        let rx = delta(snap.rxBytes, lastRx) / dt
        let tx = delta(snap.txBytes, lastTx) / dt
        lastRx = snap.rxBytes
        lastTx = snap.txBytes
        lastSample = now
        rxRate = rx
        txRate = tx
        rxHistory = Array((rxHistory + [rx]).suffix(60))
        txHistory = Array((txHistory + [tx]).suffix(60))
        if snap.ipv4 != localIP {
            if localIP != nil { markChanging() }
            localIP = snap.ipv4
        }
        if snap.netmask != netmask { netmask = snap.netmask }
        if snap.mac != mac { mac = snap.mac }
    }

    func refreshAddresses(publicToo: Bool = true) async {
        gateway = await NetInfo.gateway(interface: wifi.interfaceName)
        if publicToo || publicInfo == nil {
            if let p = await NetInfo.publicInfo() { publicInfo = p }
        }
    }

    func pingNow() async {
        async let internet = NetInfo.ping("1.1.1.1")
        let gw = gateway
        async let router: Double? = gw != nil ? NetInfo.ping(gw!) : nil
        let (i, r) = await (internet, router)
        latency = i
        routerLatency = r
        latencyHistory = Array((latencyHistory + [i]).suffix(30))
    }

    func runSpeedTest() async {
        guard !speedTesting, wifi.connected else { return }
        speedTesting = true
        defer { speedTesting = false }
        if let r = await NetInfo.speedTest() {
            withAnimation(.spring(duration: 0.6)) { speed = r }
            if let d = try? JSONEncoder().encode(r) { defaults.set(d, forKey: "lastSpeed") }
        }
    }

    // MARK: Device scan

    func scan() async {
        guard !scanning, let ip = localIP else { return }
        scanning = true
        defer { scanning = false }

        let hosts = NetInfo.hosts(ip: ip, mask: netmask)
        await Task.detached {
            NetInfo.poke(hosts)
            usleep(600_000)
            NetInfo.poke(hosts)
        }.value
        try? await Task.sleep(for: .seconds(2))

        let entries = await NetInfo.arpTable(interface: wifi.interfaceName)
        // macOS hides the neighbour table entirely until Local Network access is granted.
        localNetworkBlocked = entries.isEmpty
        let names: [String: String] = await withTaskGroup(of: (String, String?).self) { g in
            for e in entries { g.addTask { (e.ip, await NetInfo.reverseDNS(e.ip)) } }
            var out: [String: String] = [:]
            for await (ip, n) in g { if let n { out[ip] = n } }
            return out
        }

        let baselineExists = !known.isEmpty
        let now = Date().timeIntervalSince1970
        // Skip our own address (added separately below) and any duplicate hardware addresses.
        var seenIDs = Set<String>([mac ?? ip])
        let filtered = entries.filter { $0.ip != ip && seenIDs.insert($0.mac).inserted }
        var list: [Device] = filtered.map { e in
            Device(ip: e.ip, mac: e.mac, hostname: names[e.ip], vendor: VendorDB.shared.lookup(e.mac), isGateway: e.ip == gateway)
        }
        list.append(Device(ip: ip, mac: mac, hostname: Host.current().localizedName, vendor: "Apple", isSelf: true))

        for i in list.indices {
            let key = list[i].id
            if known[key] == nil {
                list[i].isNew = baselineExists && !list[i].isSelf
                known[key] = now
            }
        }
        defaults.set(known, forKey: "knownDevices")

        list.sort {
            if $0.isGateway != $1.isGateway { return $0.isGateway }
            if $0.isSelf != $1.isSelf { return $0.isSelf }
            return $0.ipSortKey < $1.ipSortKey
        }
        withAnimation(.snappy) { devices = list }
        lastScan = Date()
    }

    // MARK: Naming

    func name(for d: Device) -> String {
        if let c = customNames[d.id], !c.isEmpty { return c }
        if d.isSelf { return d.hostname ?? "This Mac" }
        if let b = bonjour[d.ip]?.name, !b.isEmpty { return b }
        if let h = Device.cleanHost(d.hostname) { return h }
        if d.isGateway { return "Router" }
        if let v = d.vendor { return "\(v) device" }
        return d.isPrivateMAC ? "Private device" : "Unknown device"
    }

    func kind(for d: Device) -> DeviceKind {
        DeviceKind.guess(device: d, name: name(for: d), hit: bonjour[d.ip])
    }

    func rename(_ d: Device, to newName: String) {
        let t = newName.trimmingCharacters(in: .whitespaces)
        if t.isEmpty { customNames[d.id] = nil } else { customNames[d.id] = t }
        defaults.set(customNames, forKey: "customNames")
    }

    // MARK: Traffic lights

    var signalQuality: Double {
        guard wifi.connected else { return 0 }
        return min(max(Double(wifi.rssi + 90) / 60, 0), 1)
    }

    var signalLevel: Level {
        guard wifi.connected else { return .poor }
        if wifi.rssi >= -60 { return .good }
        if wifi.rssi >= -72 { return .fair }
        return .poor
    }

    var packetLoss: Double {
        let recent = latencyHistory.suffix(12)
        guard !recent.isEmpty else { return 0 }
        return Double(recent.filter { $0 == nil }.count) / Double(recent.count)
    }

    var latencyLevel: Level {
        if latencyHistory.isEmpty { return .unknown }
        if packetLoss > 0.25 { return .poor }
        guard let l = latency else { return .fair }
        if packetLoss > 0.08 { return .fair }
        if l < 40 { return .good }
        if l < 100 { return .fair }
        return .poor
    }

    var speedLevel: Level {
        guard let s = speed else { return .unknown }
        let dl = s.down / 1_000_000, ul = s.up / 1_000_000
        if dl >= 100 && ul >= 10 { return .good }
        if dl >= 25 { return .fair }
        return .poor
    }

    var usageFraction: Double? {
        guard let s = speed, s.down > 0, s.up > 0 else { return nil }
        return max(rxRate * 8 / s.down, txRate * 8 / s.up)
    }

    var usageLevel: Level {
        guard let f = usageFraction else { return .unknown }
        if f < 0.5 { return .good }
        if f < 0.85 { return .fair }
        return .poor
    }

    var overall: Level {
        guard wifi.connected else { return .poor }
        return [signalLevel, latencyLevel, speedLevel, usageLevel].filter { $0 != .unknown }.max() ?? .unknown
    }

    var ssidDisplay: String {
        guard wifi.connected else { return wifi.powerOn ? "Not connected" : "Wi-Fi is off" }
        guard useLocation else { return "Wi-Fi" }
        return wifi.ssid ?? (locationAuthorized ? "Hidden network" : "Wi-Fi")
    }

    /// Menu bar icon: bars follow signal strength, colour follows overall health.
    /// While Wi-Fi is changing, `pulseStep` 1…4 sweeps the bars in blue.
    func statusImage(pulseStep: Int) -> NSImage {
        let name = (wifi.connected || pulseStep > 0) ? "wifi" : "wifi.slash"
        let value: Double
        let color: NSColor?
        if pulseStep > 0 {
            value = Double(pulseStep - 1) / 3
            color = NSColor(red: 0.25, green: 0.62, blue: 1.0, alpha: 1)
        } else {
            let q = signalQuality
            value = q >= 0.6 ? 1 : q >= 0.35 ? 0.67 : 0.34
            color = overall == .unknown ? nil : overall.nsColor
        }
        var cfg = NSImage.SymbolConfiguration(pointSize: 15, weight: .semibold)
        if let color { cfg = cfg.applying(.init(paletteColors: [color])) }
        guard let sym = NSImage(systemSymbolName: name, variableValue: value, accessibilityDescription: "WiFi Glass")?
            .withSymbolConfiguration(cfg) else { return NSImage() }
        guard color != nil else { sym.isTemplate = true; return sym }
        // Flatten to a bitmap so the menu bar keeps our colour instead of tinting it.
        let img = NSImage(size: sym.size, flipped: false) { r in sym.draw(in: r); return true }
        img.isTemplate = false
        return img
    }

    var launchAtLogin: Bool { SMAppService.mainApp.status == .enabled }

    func setLaunchAtLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            NSLog("WiFi Glass: login item change failed: \(error.localizedDescription)")
        }
        objectWillChange.send()
    }

    func openLocalNetworkSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_LocalNetwork") {
            NSWorkspace.shared.open(url)
        }
    }

    func openLocationSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_LocationServices") {
            NSWorkspace.shared.open(url)
        }
    }
}

// MARK: - Formatting

enum Fmt {
    static func bits(_ bps: Double) -> (String, String) {
        let m = bps / 1_000_000
        if m >= 1000 { return (String(format: "%.2f", m / 1000), "Gbps") }
        if m >= 100 { return (String(format: "%.0f", m), "Mbps") }
        return (String(format: "%.1f", m), "Mbps")
    }

    static func rate(_ b: Double) -> String {
        if b < 1000 { return String(format: "%.0f B/s", b) }
        if b < 1000 * 1024 { return String(format: "%.0f KB/s", b / 1024) }
        return String(format: "%.1f MB/s", b / 1024 / 1024)
    }

    static func ago(_ d: Date) -> String {
        if Date().timeIntervalSince(d) < 60 { return "just now" }
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .short
        return f.localizedString(for: d, relativeTo: Date())
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }
}

// MARK: - Demo data (made-up network used for screenshots)

enum DemoScenario { case good, fair, poor, vpn }

extension AppModel {
    func loadDemo(_ scenario: DemoScenario) {
        var w = WiFiInfo()
        w.interfaceName = "en0"; w.powerOn = true; w.connected = true
        w.ssid = "Home-5G"; w.noise = -92; w.txRate = 1200
        w.channel = 36; w.band = "5 GHz"; w.width = "80 MHz"; w.phy = "Wi-Fi 6"; w.security = "WPA3"
        locationAuthorized = true
        localIP = "192.168.1.20"; netmask = "255.255.255.0"; mac = "a4:83:e7:10:20:30"
        gateway = "192.168.1.1"
        publicInfo = PublicInfo(ip: "203.0.113.42", org: "Example Broadband", city: "London", country: "GB")
        vpn = nil

        func wave(_ base: Double, _ amp: Double, _ seed: Double) -> [Double] {
            (0..<60).map { i in
                let x = Double(i)
                return max(0, base + amp * sin(x / 4 + seed) + amp * 0.6 * sin(x / 1.7 + seed * 2) + (i % 13 == 0 ? amp * 1.8 : 0))
            }
        }
        var latencies: [Double?] = (0..<30).map { 16 + 5 * sin(Double($0) / 3) }

        switch scenario {
        case .good, .vpn:
            w.rssi = -52
            rxHistory = wave(2_200_000, 900_000, 0.3); txHistory = wave(300_000, 150_000, 1.1)
            speed = SpeedResult(down: 412_000_000, up: 48_000_000, rpm: 1450, rtt: 14, date: Date().addingTimeInterval(-240))
            routerLatency = 3
        case .fair:
            w.rssi = -68
            rxHistory = wave(4_500_000, 1_200_000, 0.3); txHistory = wave(600_000, 200_000, 1.1)
            latencies = (0..<30).map { 72 + 12 * sin(Double($0) / 3) }
            latencies[25] = nil
            speed = SpeedResult(down: 60_000_000, up: 8_000_000, rpm: 420, rtt: 38, date: Date().addingTimeInterval(-600))
            routerLatency = 9
        case .poor:
            w.rssi = -80
            rxHistory = wave(1_400_000, 300_000, 0.3); txHistory = wave(200_000, 80_000, 1.1)
            latencies = (0..<30).map { 150 + 40 * sin(Double($0) / 3) }
            for i in [19, 22, 25, 28] { latencies[i] = nil }
            speed = SpeedResult(down: 12_000_000, up: 2_000_000, rpm: 90, rtt: 95, date: Date().addingTimeInterval(-900))
            routerLatency = 41
        }
        if scenario == .vpn {
            vpn = VPNInfo(interface: "utun4", ip: "10.8.0.2")
            publicInfo = PublicInfo(ip: "198.51.100.17", org: "Example VPN Service", city: "Amsterdam", country: "NL")
        }
        wifi = w
        rxRate = rxHistory.last ?? 0
        txRate = txHistory.last ?? 0
        latencyHistory = latencies
        latency = latencies.last ?? nil

        customNames = [:]
        let apple = "Apple"
        devices = [
            Device(ip: "192.168.1.1", mac: "10:0c:6b:00:00:01", hostname: nil, vendor: "Netgear", isGateway: true),
            Device(ip: "192.168.1.20", mac: "a4:83:e7:10:20:30", hostname: "MacBook Pro", vendor: apple, isSelf: true),
            Device(ip: "192.168.1.23", mac: "f0:18:98:00:00:23", vendor: apple),
            Device(ip: "192.168.1.24", mac: "d0:03:4b:00:00:24", vendor: apple),
            Device(ip: "192.168.1.31", mac: "48:a6:b8:00:00:31", vendor: "Sonos"),
            Device(ip: "192.168.1.35", mac: "00:80:77:00:00:35", vendor: "Brother Industries"),
            Device(ip: "192.168.1.40", mac: "6a:2f:11:00:00:40", vendor: nil),
            Device(ip: "192.168.1.42", mac: "24:0a:c4:00:00:42", vendor: "Espressif"),
            Device(ip: "192.168.1.47", mac: "f0:18:98:00:00:47", vendor: apple),
            Device(ip: "192.168.1.52", mac: "00:d9:d1:00:00:52", vendor: "Sony Interactive Entertainment"),
            Device(ip: "192.168.1.58", mac: "8c:77:12:00:00:58", vendor: "Samsung Electronics"),
            Device(ip: "192.168.1.61", mac: "00:17:88:00:00:61", vendor: "Signify"),
            Device(ip: "192.168.1.66", mac: "3c:22:fb:00:00:66", vendor: nil, isNew: true),
        ]
        bonjour = [
            "192.168.1.23": BonjourHit(name: "Alex's iPhone", priority: 0, model: "iPhone17,1", types: ["_companion-link"]),
            "192.168.1.24": BonjourHit(name: "Living Room", priority: 1, model: "AppleTV14,1", types: ["_airplay"]),
            "192.168.1.31": BonjourHit(name: "Kitchen", priority: 2, model: nil, types: ["_sonos", "_raop"]),
            "192.168.1.35": BonjourHit(name: "Office Printer", priority: 4, model: "HL-L2350DW", types: ["_ipp"]),
            "192.168.1.47": BonjourHit(name: "Sam's iPad", priority: 0, model: "iPad14,1", types: ["_companion-link"]),
            "192.168.1.52": BonjourHit(name: "PlayStation 5", priority: 4, model: nil, types: []),
            "192.168.1.61": BonjourHit(name: "Hue Bridge", priority: 4, model: "BSB002", types: ["_hap"]),
        ]
        lastScan = Date()
        scanning = false
        speedTesting = false
        localNetworkBlocked = false
    }
}
