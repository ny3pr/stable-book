// Renders the 1024x1024 app icon. Usage: swift scripts/make_icon.swift <output.png>
import AppKit

let size: CGFloat = 1024
let space = CGColorSpaceCreateDeviceRGB()
let ctx = CGContext(
    data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8, bytesPerRow: 0,
    space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!

let bg = CGGradient(colorsSpace: space, colors: [
    CGColor(red: 0.67, green: 0.43, blue: 0.24, alpha: 1),
    CGColor(red: 0.36, green: 0.21, blue: 0.11, alpha: 1),
] as CFArray, locations: [0, 1])!
ctx.drawLinearGradient(bg, start: CGPoint(x: 0, y: size), end: CGPoint(x: size, y: 0), options: [])

let center = CGPoint(x: size / 2, y: size / 2 + 55)
let radius: CGFloat = 270
let shoe = CGMutablePath()
shoe.addArc(center: center, radius: radius, startAngle: 150 * .pi / 180, endAngle: 30 * .pi / 180, clockwise: false)

// Soft shadow, then gold body, then a lighter inner highlight.
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 28, color: CGColor(gray: 0, alpha: 0.45))
ctx.setStrokeColor(CGColor(red: 0.93, green: 0.72, blue: 0.24, alpha: 1))
ctx.setLineWidth(150)
ctx.setLineCap(.round)
ctx.addPath(shoe)
ctx.strokePath()
ctx.restoreGState()

ctx.setStrokeColor(CGColor(red: 1.0, green: 0.87, blue: 0.5, alpha: 0.55))
ctx.setLineWidth(26)
ctx.setLineCap(.round)
ctx.addArc(center: center, radius: radius + 38, startAngle: 150 * .pi / 180, endAngle: 30 * .pi / 180, clockwise: false)
ctx.strokePath()

// Nail holes
ctx.setFillColor(CGColor(red: 0.36, green: 0.21, blue: 0.11, alpha: 1))
for deg in [170.0, 205, 240, 300, 335, 370] {
    let a = deg * .pi / 180
    let p = CGPoint(x: center.x + radius * cos(a), y: center.y + radius * sin(a))
    ctx.fillEllipse(in: CGRect(x: p.x - 17, y: p.y - 17, width: 34, height: 34))
}

// Star in the opening
let star = CGMutablePath()
let sc = CGPoint(x: size / 2, y: center.y + 40)
for i in 0..<10 {
    let r: CGFloat = i % 2 == 0 ? 110 : 48
    let a = CGFloat.pi / 2 + CGFloat(i) * .pi / 5
    let pt = CGPoint(x: sc.x + r * cos(a), y: sc.y + r * sin(a))
    i == 0 ? star.move(to: pt) : star.addLine(to: pt)
}
star.closeSubpath()
ctx.setFillColor(CGColor(red: 0.99, green: 0.93, blue: 0.7, alpha: 1))
ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 14, color: CGColor(gray: 0, alpha: 0.4))
ctx.addPath(star)
ctx.fillPath()

let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
