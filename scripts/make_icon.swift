import AppKit

// Draws the app icon: a glossy, colourful rounded square with a Wi-Fi glyph.
let outDir = CommandLine.arguments[1]
try? FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)

func c(_ hex: UInt32, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 255) / 255, green: CGFloat((hex >> 8) & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: a)
}

func render(_ px: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let S = CGFloat(px)
    let inset = S * 0.098
    let r = NSRect(x: inset, y: inset, width: S - 2 * inset, height: S - 2 * inset)
    let shape = NSBezierPath(roundedRect: r, xRadius: r.width * 0.225, yRadius: r.width * 0.225)

    // soft drop shadow
    NSGraphicsContext.saveGraphicsState()
    let sh = NSShadow(); sh.shadowColor = c(0x000000, 0.35); sh.shadowBlurRadius = S * 0.025; sh.shadowOffset = NSSize(width: 0, height: -S * 0.012)
    sh.set(); c(0x2A0F5C).setFill(); shape.fill()
    NSGraphicsContext.restoreGraphicsState()

    NSGraphicsContext.saveGraphicsState()
    shape.addClip()
    NSGradient(colors: [c(0x3A1C9E), c(0x7B2FF7), c(0xFF3D8B), c(0xFF8A3D)])!.draw(in: r, angle: -55)
    // colour blobs
    func blob(_ color: NSColor, _ x: CGFloat, _ y: CGFloat, _ rad: CGFloat) {
        let p = NSPoint(x: r.minX + r.width * x, y: r.minY + r.height * y)
        NSGradient(colors: [color, color.withAlphaComponent(0)])!.draw(fromCenter: p, radius: 0, toCenter: p, radius: r.width * rad, options: [])
    }
    blob(c(0x19C3FF, 0.9), 0.15, 0.85, 0.55)
    blob(c(0x34F5A0, 0.55), 0.85, 0.12, 0.45)
    // glass highlight
    NSGradient(colors: [NSColor.white.withAlphaComponent(0), NSColor.white.withAlphaComponent(0), NSColor.white.withAlphaComponent(0.32)],
               atLocations: [0, 0.45, 1], colorSpace: .sRGB)!
        .draw(in: r, angle: 90)
    NSGraphicsContext.restoreGraphicsState()

    // rim
    NSColor.white.withAlphaComponent(0.35).setStroke()
    shape.lineWidth = max(1, S * 0.006)
    shape.stroke()

    // glyph with glow
    let cfg = NSImage.SymbolConfiguration(pointSize: S * 0.40, weight: .bold).applying(.init(paletteColors: [.white]))
    if let sym = NSImage(systemSymbolName: "wifi", accessibilityDescription: nil)?.withSymbolConfiguration(cfg) {
        let sz = sym.size
        NSGraphicsContext.saveGraphicsState()
        let g = NSShadow(); g.shadowColor = c(0xFFFFFF, 0.7); g.shadowBlurRadius = S * 0.04; g.set()
        sym.draw(in: NSRect(x: (S - sz.width) / 2, y: (S - sz.height) / 2 - S * 0.01, width: sz.width, height: sz.height))
        NSGraphicsContext.restoreGraphicsState()
    }
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

let specs: [(String, Int)] = [
    ("icon_16x16", 16), ("icon_16x16@2x", 32), ("icon_32x32", 32), ("icon_32x32@2x", 64),
    ("icon_128x128", 128), ("icon_128x128@2x", 256), ("icon_256x256", 256), ("icon_256x256@2x", 512),
    ("icon_512x512", 512), ("icon_512x512@2x", 1024),
]
for (name, px) in specs {
    try! render(px).write(to: URL(fileURLWithPath: "\(outDir)/\(name).png"))
}
