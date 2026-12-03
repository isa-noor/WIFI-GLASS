import SwiftUI
import AppKit

/// Renders each part of the app (with demo data) to PNG files for documentation.
@MainActor
enum Screenshots {
    static func renderAll(model m: AppModel, to dir: String) {
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        func save<V: View>(_ name: String, _ view: V) {
            let r = ImageRenderer(content: view.environmentObject(m).environment(\.colorScheme, .dark))
            r.scale = 2
            if let tiff = r.nsImage?.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff),
               let png = rep.representation(using: .png, properties: [:]) {
                try? png.write(to: URL(fileURLWithPath: "\(dir)/\(name).png"))
            }
        }
        func section<V: View>(_ v: V, width: CGFloat = 420) -> some View {
            GlassEffectContainer { v }
                .padding(16)
                .frame(width: width)
                .background(LiquidBackground(accent: m.overall.color, black: m.blackTheme))
        }

        m.blackTheme = false
        m.loadDemo(.good)
        save("01-full-dashboard", DashboardView(scrollable: false).frame(width: 420))
        save("02-live-activity", section(LiveCard()))
        save("03-speed-test", section(SpeedCard()))
        save("04-traffic-lights-good", section(LightsRow()))
        save("05-network-card", section(HeaderCard()))
        save("06-network-details", section(DetailsGrid()))
        save("08-devices", section(DevicesCard()))

        m.loadDemo(.fair)
        save("04-traffic-lights-fair", section(LightsRow()))
        m.loadDemo(.poor)
        save("04-traffic-lights-poor", section(LightsRow()))

        m.loadDemo(.vpn)
        save("07-vpn-detection", section(VStack(spacing: 12) { HeaderCard(); DetailsGrid() }))

        m.loadDemo(.good)
        m.blackTheme = true
        save("09-black-theme", DashboardView(scrollable: false).frame(width: 420))
        save("10-settings", SettingsView())
        m.blackTheme = false
        save("10-settings-colourful", SettingsView())

        // Menu bar icon states
        func icon(_ s: DemoScenario, pulse: Int = 0) -> NSImage { m.loadDemo(s); return m.statusImage(pulseStep: pulse) }
        let states: [(String, NSImage)] = [
            ("Good", icon(.good)), ("Fair", icon(.fair)), ("Poor", icon(.poor)),
        ]
        let sweep = (1...4).map { icon(.good, pulse: $0) }
        save("11-menu-bar-icon", HStack(spacing: 28) {
            ForEach(0..<states.count, id: \.self) { i in
                VStack(spacing: 8) {
                    Image(nsImage: states[i].1).scaleEffect(2.2).frame(width: 50, height: 40)
                    Text(states[i].0).font(.caption.weight(.semibold)).foregroundStyle(.white)
                }
            }
            Divider().frame(height: 50).overlay(.white.opacity(0.3))
            VStack(spacing: 8) {
                HStack(spacing: 10) {
                    ForEach(0..<sweep.count, id: \.self) { i in
                        Image(nsImage: sweep[i]).scaleEffect(2.2).frame(width: 46, height: 40)
                    }
                }
                Text("Wi-Fi changing (animates)").font(.caption.weight(.semibold)).foregroundStyle(.white)
            }
        }
        .padding(24)
        .background(LiquidBackground(accent: Level.good.color)))

        // App icon
        save("12-app-icon", Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 512, height: 512))
        m.loadDemo(.good)
    }
}
