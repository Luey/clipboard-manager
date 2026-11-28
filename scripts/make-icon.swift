// Renders the app icon (option 3, "clipboard clock") into an .iconset directory.
// Usage: swift scripts/make-icon.swift <output.iconset>
import AppKit

func color(_ hex: UInt32) -> CGColor {
    CGColor(red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
}

/// Draws the icon on a 1024×1024 canvas. Artwork coordinates are a 100×100 grid
/// (y pointing down) mapped into Apple's 824px icon body, leaving room for the shadow.
func drawIcon(_ ctx: CGContext, pixels: CGFloat) {
    let scale = pixels / 1024
    let unit: CGFloat = 8.24
    let inset: CGFloat = 100
    func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
        CGRect(x: inset + x * unit, y: inset + y * unit, width: w * unit, height: h * unit)
    }
    func roundRect(_ r: CGRect, _ radius: CGFloat) -> CGPath {
        CGPath(roundedRect: r, cornerWidth: radius * unit, cornerHeight: radius * unit, transform: nil)
    }
    func circle(_ cx: CGFloat, _ cy: CGFloat, _ radius: CGFloat) -> CGPath {
        CGPath(ellipseIn: rect(cx - radius, cy - radius, radius * 2, radius * 2), transform: nil)
    }

    ctx.saveGState()
    ctx.scaleBy(x: scale, y: scale)
    ctx.translateBy(x: 0, y: 1024)
    ctx.scaleBy(x: 1, y: -1) // y down, like the SVG sketch

    // Background squircle with a soft drop shadow and a teal gradient.
    let body = roundRect(rect(0, 0, 100, 100), 23)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -10 * scale), blur: 28 * scale,
                  color: CGColor(gray: 0, alpha: 0.35))
    ctx.addPath(body)
    ctx.setFillColor(color(0x0F766E))
    ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(body)
    ctx.clip()
    let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                              colors: [color(0x2DD4BF), color(0x0D9488), color(0x0F766E)] as CFArray,
                              locations: [0, 0.55, 1])!
    ctx.drawLinearGradient(gradient, start: CGPoint(x: 512, y: inset),
                           end: CGPoint(x: 512, y: 1024 - inset), options: [])
    ctx.restoreGState()

    // Clipboard board, clip and text lines.
    ctx.setFillColor(color(0xFFFFFF))
    ctx.addPath(roundRect(rect(18, 20, 44, 58), 6)); ctx.fillPath()
    ctx.setFillColor(color(0x99F6E4))
    ctx.addPath(roundRect(rect(30, 13, 20, 12), 4)); ctx.fillPath()
    ctx.setFillColor(color(0x5EEAD4))
    ctx.addPath(roundRect(rect(26, 36, 26, 4), 2)); ctx.fillPath()
    ctx.addPath(roundRect(rect(26, 45, 18, 4), 2)); ctx.fillPath()
    ctx.addPath(roundRect(rect(26, 54, 12, 4), 2)); ctx.fillPath()

    // Clock badge: dark ring, white face, hands.
    ctx.setFillColor(color(0x0F766E))
    ctx.addPath(circle(66, 66, 20)); ctx.fillPath()
    ctx.setFillColor(color(0xFFFFFF))
    ctx.addPath(circle(66, 66, 16)); ctx.fillPath()
    ctx.setStrokeColor(color(0x0F766E))
    ctx.setLineWidth(3.5 * unit)
    ctx.setLineCap(.round)
    ctx.move(to: CGPoint(x: inset + 66 * unit, y: inset + 66 * unit))
    ctx.addLine(to: CGPoint(x: inset + 66 * unit, y: inset + 56 * unit))
    ctx.move(to: CGPoint(x: inset + 66 * unit, y: inset + 66 * unit))
    ctx.addLine(to: CGPoint(x: inset + 73 * unit, y: inset + 70 * unit))
    ctx.strokePath()

    ctx.restoreGState()
}

let args = CommandLine.arguments
guard args.count == 2 else {
    FileHandle.standardError.write("usage: make-icon.swift <output.iconset>\n".data(using: .utf8)!)
    exit(1)
}
let outDir = URL(fileURLWithPath: args[1])
try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

for base in [16, 32, 128, 256, 512] {
    for factor in [1, 2] {
        let pixels = base * factor
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
                                   bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                   colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        let context = NSGraphicsContext(bitmapImageRep: rep)!
        drawIcon(context.cgContext, pixels: CGFloat(pixels))
        context.flushGraphics()
        let name = factor == 1 ? "icon_\(base)x\(base).png" : "icon_\(base)x\(base)@2x.png"
        try rep.representation(using: .png, properties: [:])!.write(to: outDir.appendingPathComponent(name))
    }
}
print("Wrote \(outDir.path)")
