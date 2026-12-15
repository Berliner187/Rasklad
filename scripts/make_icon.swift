import AppKit
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

func rgb(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

func makeContext(_ size: CGFloat) -> CGContext {
    let ctx = CGContext(data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8,
                        bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.translateBy(x: 0, y: size)
    ctx.scaleBy(x: 1, y: -1)
    return ctx
}

func drawBackground(_ ctx: CGContext, top: UInt32, bottom: UInt32, size: CGFloat) {
    let pad: CGFloat = size * 0.09765625   // 50 / 512
    let radius: CGFloat = size * 0.1796875 // 92 / 512
    let rect = CGRect(x: pad, y: pad, width: size - pad * 2, height: size - pad * 2)
    let path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
    ctx.saveGState()
    ctx.addPath(path)
    ctx.clip()
    let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                          colors: [rgb(top), rgb(bottom)] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: rect.minY), end: CGPoint(x: 0, y: rect.maxY), options: [])
    ctx.restoreGState()
    ctx.saveGState()
    ctx.addPath(path)
    ctx.setStrokeColor(rgb(0xFFFFFF, 0.10))
    ctx.setLineWidth(size * 0.009765625) // 5 / 512
    ctx.strokePath()
    ctx.restoreGState()
}

func fillCell(_ ctx: CGContext, _ col: Int, _ row: Int, _ ox: CGFloat, _ oy: CGFloat, _ cell: CGFloat, _ color: CGColor, inset: CGFloat = 0.6) {
    let rect = CGRect(x: ox + CGFloat(col) * cell + inset, y: oy + CGFloat(row) * cell + inset,
                      width: cell - inset * 2, height: cell - inset * 2)
    ctx.setFillColor(color)
    ctx.fill(rect)
}

func drawGlyph(_ ctx: CGContext, _ rows: [String], ox: CGFloat, oy: CGFloat, cell: CGFloat, color: CGColor, col0: Int, row0: Int) {
    for (r, line) in rows.enumerated() {
        for (c, ch) in line.enumerated() where ch == "1" {
            fillCell(ctx, col0 + c, row0 + r, ox, oy, cell, color)
        }
    }
}

let size: CGFloat = CommandLine.arguments.count > 1 ? CGFloat(Double(CommandLine.arguments[1])!) : 1024
let outPath = CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : "AppIcon-1024.png"

let glyphE = ["1111111","1000000","1000000","1111100","1000000","1000000","1000000","1111111"]
let ctx = makeContext(size)
let k = size / 1024.0
let cell: CGFloat = 34 * k
let ox: CGFloat = 121 * k
let oy: CGFloat = 121 * k

drawBackground(ctx, top: 0x2B2445, bottom: 0x12101C, size: size)

// тень
drawGlyph(ctx, glyphE, ox: ox + cell * 0.25, oy: oy + cell * 0.25, cell: cell, color: rgb(0x000000, 0.35), col0: 8, row0: 10)
// буква Ё
drawGlyph(ctx, glyphE, ox: ox, oy: oy, cell: cell, color: rgb(0xFFC83D), col0: 8, row0: 10)
// глаза-точки
for ex in [8, 12] {
    for r in 0..<3 {
        for c in 0..<3 {
            let isPupil = (r == 1 && c == 1)
            fillCell(ctx, ex + c, 5 + r, ox, oy, cell, isPupil ? rgb(0x12101C) : rgb(0xFFFFFF))
        }
    }
}
// щёчки
fillCell(ctx, 5, 14, ox, oy, cell, rgb(0xFF6F91, 0.55))
fillCell(ctx, 6, 14, ox, oy, cell, rgb(0xFF6F91, 0.55))
fillCell(ctx, 16, 14, ox, oy, cell, rgb(0xFF6F91, 0.55))
fillCell(ctx, 17, 14, ox, oy, cell, rgb(0xFF6F91, 0.55))

guard let img = ctx.makeImage(),
      let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: outPath) as CFURL, UTType.png.identifier as CFString, 1, nil)
else { fatalError("cannot create image") }
CGImageDestinationAddImage(dest, img, nil)
CGImageDestinationFinalize(dest)
print("saved", outPath)
