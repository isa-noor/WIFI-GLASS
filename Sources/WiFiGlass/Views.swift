import SwiftUI
import AppKit

// MARK: - Palette

enum Palette {
    static let ink = Color(hex: 0x120A2E)
    static let violet = Color(hex: 0x7B2FF7)
    static let pink = Color(hex: 0xFF3D8B)
    static let cyan = Color(hex: 0x19C3FF)
    static let orange = Color(hex: 0xFF8A3D)
    static let blue = Color(hex: 0x3A5BFF)
    static let teal = Color(hex: 0x00E0B8)

    static let down = LinearGradient(colors: [cyan, Color(hex: 0x7DF9FF)], startPoint: .bottomLeading, endPoint: .topTrailing)
    static let up = LinearGradient(colors: [pink, orange], startPoint: .bottomLeading, endPoint: .topTrailing)
    static let title = LinearGradient(colors: [.white, Color(hex: 0xD9CCFF)], startPoint: .top, endPoint: .bottom)
}

// MARK: - Root

struct DashboardView: View {
    @EnvironmentObject var m: AppModel
    var scrollable = true
    /// Extra space for a window's title-bar buttons.
    var topInset: CGFloat = 0

    @ViewBuilder var primary: some View {
        LiveCard()
        SpeedCard()
        LightsRow()
        HeaderCard()
        if m.useLocation && !m.locationAuthorized { LocationHint() }
    }

    @ViewBuilder var secondary: some View {
        DetailsGrid()
        DevicesCard()
    }

    func content(wide: Bool) -> some View {
        GlassEffectContainer {
            VStack(spacing: 12) {
                if wide {
                    HStack(alignment: .top, spacing: 12) {
                        VStack(spacing: 12) { primary }
                        VStack(spacing: 12) { secondary }
                    }
                } else {
                    primary
                    secondary
                }
                FooterBar()
            }
            .padding(14)
            .padding(.top, topInset)
        }
    }

    var body: some View {
        Group {
            if scrollable {
                GeometryReader { geo in
                    ZStack(alignment: .top) {
                        LiquidBackground(accent: m.overall.color, black: m.blackTheme)
                        ScrollView(showsIndicators: false) { content(wide: geo.size.width >= 820) }
                    }
                }
            } else {
                content(wide: false)
                    .background(LiquidBackground(accent: m.overall.color, black: m.blackTheme))
            }
        }
        .environment(\.colorScheme, .dark)
    }
}

// MARK: - Background

struct LiquidBackground: View {
    var accent: Color
    var black = false

    var body: some View {
        if black {
            ZStack {
                Color.black
                RadialGradient(colors: [accent.opacity(0.16), .clear], center: .top, startRadius: 0, endRadius: 420)
            }
            .ignoresSafeArea()
        } else {
            TimelineView(.animation(minimumInterval: 1.0 / 24)) { ctx in
                let t = ctx.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 100_000)
                MeshGradient(
                    width: 3, height: 3,
                    points: [
                        p(0, 0), p(0.5 + 0.2 * sin(t * 0.31), 0), p(1, 0),
                        p(0, 0.5 + 0.2 * cos(t * 0.27)), p(0.5 + 0.22 * sin(t * 0.23), 0.5 + 0.22 * cos(t * 0.19)), p(1, 0.5 + 0.2 * sin(t * 0.29)),
                        p(0, 1), p(0.5 + 0.2 * cos(t * 0.21), 1), p(1, 1),
                    ],
                    colors: [
                        Palette.violet, Palette.ink, Palette.pink,
                        Palette.blue, Color(hex: 0x2A0F5C), Palette.orange.opacity(0.85),
                        Palette.cyan, accent.opacity(0.9), Palette.violet,
                    ]
                )
            }
            .overlay(Color.black.opacity(0.22))
            .ignoresSafeArea()
        }
    }

    private func p(_ x: Double, _ y: Double) -> SIMD2<Float> { SIMD2(Float(x), Float(y)) }
}

// MARK: - Shared bits

extension View {
    func glassCard(tint: Color? = nil, radius: CGFloat = 24, padding: CGFloat = 16) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassEffect(tint.map { Glass.regular.tint($0.opacity(0.22)) } ?? .regular,
                         in: RoundedRectangle(cornerRadius: radius, style: .continuous))
    }
}

struct GlowDot: View {
    var color: Color
    var size: CGFloat = 10
    var pulse = true

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: size, height: size)
            .shadow(color: color, radius: size * 0.6)
            .shadow(color: color.opacity(0.6), radius: size * 1.3)
            .phaseAnimator(pulse ? [1.0, 0.55] : [1.0]) { v, phase in
                v.opacity(phase)
            } animation: { _ in .easeInOut(duration: 1.2) }
    }
}

struct GradientPill: ButtonStyle {
    var colors: [Color] = [Palette.pink, Palette.violet]
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.callout.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing), in: Capsule())
            .overlay(Capsule().strokeBorder(.white.opacity(0.35), lineWidth: 0.8))
            .shadow(color: colors.first!.opacity(0.55), radius: 10, y: 3)
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.spring(duration: 0.25), value: configuration.isPressed)
    }
}

struct SectionTitle: View {
    var text: String
    var icon: String
    var body: some View {
        Label(text, systemImage: icon)
            .font(.system(.headline, design: .rounded))
            .foregroundStyle(.white)
    }
}

// MARK: - Header

struct HeaderCard: View {
    @EnvironmentObject var m: AppModel

    var subtitle: String {
        guard m.wifi.connected else { return "Connect to a Wi-Fi network" }
        return [m.wifi.band, m.wifi.channel > 0 ? "Ch \(m.wifi.channel)" : "", m.wifi.phy, m.wifi.security]
            .filter { !$0.isEmpty }.joined(separator: " · ")
    }

    var body: some View {
        HStack(spacing: 16) {
            SignalRing(quality: m.signalQuality, rssi: m.wifi.rssi, glow: m.signalLevel.color)
                .frame(width: 88, height: 88)
            VStack(alignment: .leading, spacing: 5) {
                Text(m.wifi.connected ? "CONNECTED TO" : "WI-FI")
                    .font(.caption2.weight(.heavy)).tracking(1.6)
                    .foregroundStyle(.white.opacity(0.6))
                Text(m.ssidDisplay)
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundStyle(Palette.title)
                    .lineLimit(1).minimumScaleFactor(0.5)
                Text(subtitle)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.white.opacity(0.75))
                    .lineLimit(1).minimumScaleFactor(0.8)
                HStack(spacing: 6) {
                    GlowDot(color: m.overall.color, size: 8)
                    Text("Network \(m.overall.label.lowercased())")
                        .font(.caption.weight(.bold))
                }
                .padding(.horizontal, 10).padding(.vertical, 4)
                .background(m.overall.color.opacity(0.22), in: Capsule())
                .overlay(Capsule().strokeBorder(m.overall.color.opacity(0.5), lineWidth: 0.8))
                .padding(.top, 2)
                if let v = m.vpn {
                    HStack(spacing: 5) {
                        Image(systemName: "lock.fill").font(.system(size: 9, weight: .bold))
                        Text("VPN · \(v.interface)").font(.caption2.weight(.bold))
                    }
                    .padding(.horizontal, 9).padding(.vertical, 4)
                    .background(Palette.cyan.opacity(0.25), in: Capsule())
                    .overlay(Capsule().strokeBorder(Palette.cyan.opacity(0.6), lineWidth: 0.8))
                }
            }
            Spacer(minLength: 0)
        }
        .glassCard(tint: m.overall.color, radius: 28)
    }
}

struct SignalRing: View {
    var quality: Double
    var rssi: Int
    var glow: Color

    var body: some View {
        ZStack {
            Circle().stroke(.white.opacity(0.12), lineWidth: 9)
            Circle()
                .trim(from: 0, to: max(quality, 0.02))
                .stroke(AngularGradient(colors: [Palette.cyan, Palette.violet, Palette.pink, Palette.orange, Palette.cyan], center: .center),
                        style: StrokeStyle(lineWidth: 9, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .shadow(color: glow.opacity(0.8), radius: 8)
            VStack(spacing: -2) {
                Text(rssi == 0 ? "–" : "\(rssi)")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Text("dBm").font(.caption2.weight(.semibold)).foregroundStyle(.white.opacity(0.6))
            }
        }
        .animation(.spring(duration: 0.6), value: quality)
    }
}

struct LocationHint: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "location.fill").foregroundStyle(Palette.cyan)
            Text("macOS hides the Wi-Fi name until you allow Location for WiFi Glass.")
                .font(.caption).foregroundStyle(.white.opacity(0.85))
            Spacer(minLength: 0)
            Button("Allow") { m.openLocationSettings() }
                .buttonStyle(GradientPill(colors: [Palette.cyan, Palette.blue]))
        }
        .glassCard(tint: Palette.cyan, radius: 20, padding: 12)
    }
}

// MARK: - Traffic lights

struct LightsRow: View {
    @EnvironmentObject var m: AppModel

    var body: some View {
        HStack(spacing: 10) {
            TrafficLight(title: "Signal", value: m.wifi.connected ? "\(m.wifi.rssi) dBm" : "—", level: m.signalLevel)
            TrafficLight(title: "Latency", value: m.latency.map { String(format: "%.0f ms", $0) } ?? (m.latencyHistory.isEmpty ? "…" : "lost"), level: m.latencyLevel)
            TrafficLight(title: "Speed", value: m.speed.map { Fmt.bits($0.down).0 + " " + Fmt.bits($0.down).1 } ?? "…", level: m.speedLevel)
            TrafficLight(title: "Usage", value: m.usageFraction.map { String(format: "%.0f%%", min($0, 9.99) * 100) } ?? "…", level: m.usageLevel)
        }
    }
}

struct TrafficLight: View {
    var title: String
    var value: String
    var level: Level

    var body: some View {
        VStack(spacing: 8) {
            VStack(spacing: 5) {
                lamp(.poor)
                lamp(.fair)
                lamp(.good)
            }
            .padding(.vertical, 7).padding(.horizontal, 6)
            .background(.black.opacity(0.35), in: Capsule())
            VStack(spacing: 1) {
                Text(title.uppercased())
                    .font(.system(size: 9, weight: .heavy)).tracking(1)
                    .foregroundStyle(.white.opacity(0.6))
                Text(value)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1).minimumScaleFactor(0.6)
                    .contentTransition(.numericText())
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12).padding(.horizontal, 4)
        .glassEffect(.regular.tint(level.color.opacity(level == .unknown ? 0 : 0.2)),
                     in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .animation(.easeInOut(duration: 0.4), value: level)
    }

    @ViewBuilder
    private func lamp(_ l: Level) -> some View {
        if l == level {
            GlowDot(color: l.color, size: 11, pulse: l != .good)
        } else {
            Circle().fill(l.color.opacity(0.18)).frame(width: 11, height: 11)
        }
    }
}

// MARK: - Speed

struct SpeedCard: View {
    @EnvironmentObject var m: AppModel

    var footer: String {
        guard let s = m.speed else { return m.speedTesting ? "Measuring with Apple's networkQuality — about 15 seconds" : "No test yet" }
        var parts: [String] = []
        if let rpm = s.rpm { parts.append("Responsiveness \(Int(rpm)) RPM") }
        if let rtt = s.rtt { parts.append(String(format: "Idle %.0f ms", rtt)) }
        parts.append("Tested \(Fmt.ago(s.date))")
        return parts.joined(separator: " · ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SectionTitle(text: "Speed", icon: "gauge.with.dots.needle.67percent")
                Spacer()
                Button {
                    Task { await m.runSpeedTest() }
                } label: {
                    HStack(spacing: 6) {
                        if m.speedTesting {
                            ProgressView().controlSize(.mini).tint(.white)
                            Text("Testing…")
                        } else {
                            Image(systemName: "bolt.fill")
                            Text("Run test")
                        }
                    }
                }
                .buttonStyle(GradientPill())
                .disabled(m.speedTesting)
            }
            HStack(spacing: 12) {
                SpeedNumber(title: "Download", icon: "arrow.down.circle.fill", bps: m.speed?.down, style: Palette.down, level: m.speedLevel)
                SpeedNumber(title: "Upload", icon: "arrow.up.circle.fill", bps: m.speed?.up, style: Palette.up, level: m.speedLevel)
            }
            Text(footer)
                .font(.caption2).foregroundStyle(.white.opacity(0.6))
        }
        .glassCard()
    }
}

struct SpeedNumber: View {
    var title: String
    var icon: String
    var bps: Double?
    var style: LinearGradient
    var level: Level

    var body: some View {
        let f = bps.map(Fmt.bits)
        VStack(alignment: .leading, spacing: 2) {
            Label(title, systemImage: icon)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.7))
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(f?.0 ?? "—")
                    .font(.system(size: 36, weight: .heavy, design: .rounded))
                    .foregroundStyle(style)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Text(f?.1 ?? "")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white.opacity(0.6))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

// MARK: - Details grid

struct DetailsGrid: View {
    @EnvironmentObject var m: AppModel

    var provider: String {
        guard let p = m.publicInfo else { return "…" }
        return [p.org, p.city].compactMap { $0 }.joined(separator: " · ").ifEmpty("—")
    }

    var body: some View {
        let cols = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]
        LazyVGrid(columns: cols, spacing: 10) {
            InfoTile(icon: "laptopcomputer", title: "Local IP", value: m.localIP ?? "—", colors: [Palette.violet, Palette.blue], copy: true)
            InfoTile(icon: "globe", title: "Public IP", value: m.publicInfo?.ip ?? "…", colors: [Palette.cyan, Palette.blue], copy: true)
            InfoTile(icon: "wifi.router", title: "Router", value: m.gateway ?? "—", colors: [Palette.teal, Palette.cyan], copy: true)
            InfoTile(icon: "building.2.fill", title: m.vpn == nil ? "Provider" : "Provider (via VPN)", value: m.publicInfo?.org ?? "…", colors: [Palette.orange, Palette.pink])
            InfoTile(icon: m.vpn == nil ? "lock.open.fill" : "lock.shield.fill", title: "VPN",
                     value: m.vpn.map { "On · \($0.ip)" } ?? "Off",
                     colors: m.vpn == nil ? [Color(hex: 0x8E9EAB), Color(hex: 0x5B6679)] : [Palette.cyan, Palette.teal], copy: m.vpn != nil)
            InfoTile(icon: "mappin.and.ellipse", title: m.vpn == nil ? "Location (by IP)" : "VPN exit location",
                     value: m.publicInfo.map { [$0.city, $0.country].compactMap { $0 }.joined(separator: ", ").ifEmpty("—") } ?? "…",
                     colors: [Palette.pink, Palette.orange])
            InfoTile(icon: "antenna.radiowaves.left.and.right", title: "Channel",
                     value: m.wifi.channel > 0 ? ["\(m.wifi.channel)", m.wifi.width].filter { !$0.isEmpty }.joined(separator: " · ") : "—",
                     colors: [Palette.pink, Palette.violet])
            InfoTile(icon: "speedometer", title: "Link rate", value: m.wifi.txRate > 0 ? String(format: "%.0f Mbps", m.wifi.txRate) : "—",
                     colors: [Color(hex: 0xFDC830), Palette.orange])
            InfoTile(icon: "waveform.path.ecg", title: "Noise · SNR",
                     value: m.wifi.connected ? "\(m.wifi.noise) dBm · \(m.wifi.rssi - m.wifi.noise) dB" : "—",
                     colors: [Palette.teal, Color(hex: 0x43E97B)])
            InfoTile(icon: "arrow.triangle.swap", title: "Router ping",
                     value: m.routerLatency.map { String(format: "%.0f ms", $0) } ?? "—",
                     colors: [Palette.blue, Palette.violet])
        }
    }
}

struct InfoTile: View {
    var icon: String
    var title: String
    var value: String
    var colors: [Color]
    var copy = false
    @StateObject private var ui = UIFlag()
    private var copied: Bool { ui.on }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing),
                            in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .shadow(color: colors[0].opacity(0.5), radius: 6, y: 2)
            VStack(alignment: .leading, spacing: 1) {
                Text(copied ? "Copied!" : title)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(copied ? Palette.teal : .white.opacity(0.6))
                Text(value)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .lineLimit(1).minimumScaleFactor(0.6)
                    .monospacedDigit()
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .contentShape(Rectangle())
        .onTapGesture {
            guard copy, value != "—", value != "…" else { return }
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(value, forType: .string)
            withAnimation { ui.on = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { withAnimation { ui.on = false } }
        }
        .help(copy ? "Click to copy" : "")
    }
}

// MARK: - Live activity

struct LiveCard: View {
    @EnvironmentObject var m: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionTitle(text: "Live", icon: "waveform")
                Spacer()
                HStack(spacing: 10) {
                    Label(Fmt.rate(m.rxRate), systemImage: "arrow.down")
                        .foregroundStyle(Palette.cyan)
                    Label(Fmt.rate(m.txRate), systemImage: "arrow.up")
                        .foregroundStyle(Palette.pink)
                }
                .font(.caption.weight(.bold)).monospacedDigit()
            }
            ZStack {
                Sparkline(values: m.rxHistory, colors: [Palette.cyan, Palette.blue])
                Sparkline(values: m.txHistory, colors: [Palette.pink, Palette.orange], scaleTo: m.rxHistory.max())
            }
            .frame(height: 76)
            HStack {
                Text("This Mac · last 60 s").font(.caption2).foregroundStyle(.white.opacity(0.55))
                Spacer()
                Text(String(format: "Internet ping · %.0f%% loss", m.packetLoss * 100))
                    .font(.caption2).foregroundStyle(.white.opacity(0.55))
            }
            Sparkline(values: m.latencyHistory.map { $0 ?? 0 }, colors: [m.latencyLevel.color, Palette.teal], fill: false)
                .frame(height: 26)
        }
        .glassCard()
    }
}

struct Sparkline: View {
    var values: [Double]
    var colors: [Color]
    var scaleTo: Double? = nil
    var fill = true

    var body: some View {
        GeometryReader { geo in
            let maxV = max(scaleTo ?? 0, values.max() ?? 0, 1)
            let pts: [CGPoint] = values.enumerated().map { i, v in
                CGPoint(x: geo.size.width * CGFloat(i) / CGFloat(max(values.count - 1, 1)),
                        y: geo.size.height * (1 - CGFloat(v / maxV) * 0.92))
            }
            let line = Path { p in
                guard let f = pts.first else { return }
                p.move(to: f)
                for pt in pts.dropFirst() { p.addLine(to: pt) }
            }
            ZStack {
                if fill {
                    Path { p in
                        guard let f = pts.first, let l = pts.last else { return }
                        p.move(to: CGPoint(x: f.x, y: geo.size.height))
                        for pt in pts { p.addLine(to: pt) }
                        p.addLine(to: CGPoint(x: l.x, y: geo.size.height))
                        p.closeSubpath()
                    }
                    .fill(LinearGradient(colors: [colors[0].opacity(0.45), colors[0].opacity(0)], startPoint: .top, endPoint: .bottom))
                }
                line.stroke(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing),
                            style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                    .shadow(color: colors[0].opacity(0.7), radius: 4)
            }
        }
    }
}

// MARK: - Devices

struct DevicesCard: View {
    @EnvironmentObject var m: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                SectionTitle(text: "Devices", icon: "dot.radiowaves.left.and.right")
                Text("\(m.devices.count)")
                    .font(.system(.subheadline, design: .rounded).weight(.heavy))
                    .monospacedDigit()
                    .padding(.horizontal, 9).padding(.vertical, 2)
                    .background(LinearGradient(colors: [Palette.pink, Palette.violet], startPoint: .leading, endPoint: .trailing), in: Capsule())
                Spacer()
                if let d = m.lastScan, !m.scanning {
                    Text(Fmt.ago(d)).font(.caption2).foregroundStyle(.white.opacity(0.55))
                }
                Button {
                    Task { await m.scan() }
                } label: {
                    if m.scanning {
                        ProgressView().controlSize(.mini).tint(.white)
                    } else {
                        Image(systemName: "arrow.clockwise")
                    }
                }
                .buttonStyle(GradientPill(colors: [Palette.cyan, Palette.blue]))
                .disabled(m.scanning)
                .help("Scan again")
            }

            if m.localNetworkBlocked && !m.scanning {
                HStack(spacing: 10) {
                    Image(systemName: "lock.shield.fill").foregroundStyle(Palette.orange)
                    Text("Turn on Local Network for WiFi Glass so it can see other devices.")
                        .font(.caption).foregroundStyle(.white.opacity(0.85))
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    Button("Open") { m.openLocalNetworkSettings() }
                        .buttonStyle(GradientPill(colors: [Palette.orange, Palette.pink]))
                }
                .padding(10)
                .background(Palette.orange.opacity(0.15), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            if m.devices.isEmpty {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small).tint(.white)
                    Text(m.scanning ? "Scanning your network…" : "Waiting for a network…")
                        .font(.callout).foregroundStyle(.white.opacity(0.7))
                }
                .padding(.vertical, 8)
            }

            ForEach(m.devices) { d in
                DeviceRow(device: d)
            }

            Text("Names come from Bonjour, your router and each Wi-Fi chip's maker. Phones using a private Wi-Fi address can't be identified, so tap the pencil to name them.")
                .font(.caption2).foregroundStyle(.white.opacity(0.5))
                .fixedSize(horizontal: false, vertical: true)
        }
        .glassCard()
    }
}

struct DeviceRow: View {
    @EnvironmentObject var m: AppModel
    var device: Device
    @StateObject private var ui = RowState()
    private var editing: Bool { ui.editing }
    @FocusState private var focused: Bool

    var subtitle: String {
        var parts = [device.ip]
        if let model = m.bonjour[device.ip]?.model, !model.isEmpty { parts.append(model) }
        if let v = device.vendor, !m.name(for: device).hasPrefix(v) { parts.append(v) }
        if device.vendor == nil && device.isPrivateMAC { parts.append("Private address") }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        let kind = m.kind(for: device)
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(LinearGradient(colors: kind.colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                Image(systemName: kind.symbol)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .frame(width: 36, height: 36)
            .shadow(color: kind.colors[0].opacity(0.55), radius: 7, y: 2)

            VStack(alignment: .leading, spacing: 2) {
                if editing {
                    TextField("Name this device", text: $ui.draft)
                        .textFieldStyle(.plain)
                        .font(.callout.weight(.semibold))
                        .focused($focused)
                        .onSubmit(save)
                } else {
                    HStack(spacing: 6) {
                        Text(m.name(for: device))
                            .font(.callout.weight(.semibold))
                            .lineLimit(1)
                        if device.isGateway { Badge(text: "ROUTER", color: Palette.cyan) }
                        if device.isSelf { Badge(text: "THIS MAC", color: Palette.violet) }
                        if device.isNew { Badge(text: "NEW", color: Palette.pink) }
                    }
                }
                Text(subtitle)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.55))
                    .lineLimit(1)
                    .textSelection(.enabled)
            }
            Spacer(minLength: 0)
            Button {
                if editing { save() } else {
                    ui.draft = m.customNames[device.id] ?? m.name(for: device)
                    ui.editing = true
                    focused = true
                }
            } label: {
                Image(systemName: editing ? "checkmark.circle.fill" : "pencil")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(editing ? Palette.teal : .white.opacity(0.6))
                    .frame(width: 26, height: 26)
                    .background(.white.opacity(0.08), in: Circle())
            }
            .buttonStyle(.plain)
            .help("Rename")
        }
        .padding(10)
        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(.white.opacity(0.08), lineWidth: 0.8))
    }

    private func save() {
        m.rename(device, to: ui.draft)
        ui.editing = false
    }
}

struct Badge: View {
    var text: String
    var color: Color
    var body: some View {
        Text(text)
            .font(.system(size: 8.5, weight: .heavy)).tracking(0.6)
            .padding(.horizontal, 6).padding(.vertical, 2)
            .foregroundStyle(.white)
            .background(color.opacity(0.75), in: Capsule())
    }
}

// MARK: - Footer

struct FooterBar: View {
    var body: some View {
        HStack(spacing: 8) {
            Text("WiFi Glass")
                .font(.system(.caption, design: .rounded).weight(.bold))
                .foregroundStyle(Palette.title)
            Spacer()
            Button { AppActions.openWindow() } label: { Image(systemName: "macwindow.badge.plus") }
                .buttonStyle(.glass).help("Open in a new window")
            Button { AppActions.openSettings() } label: { Image(systemName: "gearshape.fill") }
                .buttonStyle(.glass).help("Settings")
            Button { NSApplication.shared.terminate(nil) } label: { Image(systemName: "power") }
                .buttonStyle(.glass).help("Quit")
        }
        .padding(.horizontal, 4)
    }
}

// MARK: - Settings

struct SettingsView: View {
    @EnvironmentObject var m: AppModel

    var body: some View {
        ZStack {
            LiquidBackground(accent: m.overall.color, black: m.blackTheme)
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    Image(nsImage: NSApp.applicationIconImage)
                        .resizable().frame(width: 48, height: 48)
                    VStack(alignment: .leading, spacing: 0) {
                        Text("WiFi Glass").font(.system(.title2, design: .rounded).weight(.bold)).foregroundStyle(Palette.title)
                        Text("Settings").font(.callout).foregroundStyle(.white.opacity(0.65))
                    }
                }
                .padding(.bottom, 2)

                group("Appearance") {
                    ThemePicker(black: $m.blackTheme)
                }

                group("General") {
                    Toggle("Open at login", isOn: Binding(get: { m.launchAtLogin }, set: { m.setLaunchAtLogin($0) }))
                    Toggle("Show Wi-Fi name (uses Location)", isOn: $m.useLocation)
                    HStack {
                        Text("Automatic speed test")
                        Spacer()
                        Picker("", selection: $m.autoSpeedMinutes) {
                            Text("Off").tag(0)
                            Text("Every 30 min").tag(30)
                            Text("Every hour").tag(60)
                            Text("Every 3 hours").tag(180)
                        }
                        .labelsHidden()
                        .fixedSize()
                    }
                }
                .toggleStyle(GlassSwitch())

                group("Menu bar") {
                    Text("The Wi-Fi icon turns green, amber or red with your network's health. Its bars show signal strength and sweep blue while Wi-Fi is switching. Right-click it for this menu.")
                        .font(.caption).foregroundStyle(.white.opacity(0.75))
                        .fixedSize(horizontal: false, vertical: true)
                }

                HStack {
                    Button { AppActions.showAbout() } label: { Label("About WiFi Glass", systemImage: "info.circle") }
                        .buttonStyle(.glass)
                    Spacer()
                    Text("Version \(AppInfo.version)").font(.caption2).foregroundStyle(.white.opacity(0.5))
                }
            }
            .padding(20)
            .padding(.top, 18)
        }
        .frame(width: 420)
        .fixedSize(horizontal: false, vertical: true)
        .environment(\.colorScheme, .dark)
    }

    private func group<C: View>(_ title: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased())
                .font(.system(size: 10, weight: .heavy)).tracking(1.4)
                .foregroundStyle(.white.opacity(0.6))
            content()
        }
        .glassCard(radius: 20, padding: 14)
    }
}

struct GlassSwitch: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack {
            configuration.label
            Spacer(minLength: 8)
            ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                Capsule()
                    .fill(configuration.isOn
                          ? AnyShapeStyle(LinearGradient(colors: [Palette.pink, Palette.violet], startPoint: .leading, endPoint: .trailing))
                          : AnyShapeStyle(Color.white.opacity(0.15)))
                    .overlay(Capsule().strokeBorder(.white.opacity(0.25), lineWidth: 0.8))
                    .frame(width: 44, height: 26)
                Circle()
                    .fill(.white)
                    .frame(width: 22, height: 22)
                    .padding(2)
                    .shadow(color: .black.opacity(0.3), radius: 2, y: 1)
            }
            .shadow(color: configuration.isOn ? Palette.pink.opacity(0.5) : .clear, radius: 6)
            .contentShape(Capsule())
            .onTapGesture {
                withAnimation(.spring(duration: 0.25)) { configuration.isOn.toggle() }
            }
        }
    }
}

struct ThemePicker: View {
    @Binding var black: Bool

    var body: some View {
        HStack(spacing: 4) {
            option("Colourful", icon: "paintpalette.fill", value: false)
            option("Black", icon: "moon.fill", value: true)
        }
        .padding(3)
        .background(.white.opacity(0.1), in: Capsule())
    }

    private func option(_ title: String, icon: String, value: Bool) -> some View {
        let selected = black == value
        return Button {
            withAnimation(.spring(duration: 0.3)) { black = value }
        } label: {
            Label(title, systemImage: icon)
                .font(.callout.weight(.semibold))
                .foregroundStyle(.white.opacity(selected ? 1 : 0.65))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7)
                .background {
                    if selected {
                        Capsule().fill(LinearGradient(colors: value ? [Color(hex: 0x3A3A4A), Color(hex: 0x111118)] : [Palette.pink, Palette.violet],
                                                      startPoint: .leading, endPoint: .trailing))
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

enum AppInfo {
    static var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"
    }
}

extension String {
    func ifEmpty(_ fallback: String) -> String { isEmpty ? fallback : self }
}

// Small state holders (the command-line toolchain lacks the @State macro plugin)
final class UIFlag: ObservableObject { @Published var on = false }
final class RowState: ObservableObject {
    @Published var editing = false
    @Published var draft = ""
}
