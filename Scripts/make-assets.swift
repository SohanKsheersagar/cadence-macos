import AppKit

let root = URL(fileURLWithPath: CommandLine.arguments[1])
let assets = root.appendingPathComponent("Assets")
try FileManager.default.createDirectory(at: assets, withIntermediateDirectories: true)
let charcoal = NSColor(srgbRed: 0.055, green: 0.063, blue: 0.071, alpha: 1)
let panel = NSColor(srgbRed: 0.085, green: 0.095, blue: 0.105, alpha: 1)
let mint = NSColor(srgbRed: 0.65, green: 0.82, blue: 0.72, alpha: 1)
let white = NSColor(srgbRed: 0.88, green: 0.90, blue: 0.89, alpha: 1)
let grey = NSColor(srgbRed: 0.46, green: 0.50, blue: 0.51, alpha: 1)
func bitmap(_ width: Int, _ height: Int, draw: () -> Void, to url: URL) throws {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    draw()
    NSGraphicsContext.restoreGraphicsState()
    try rep.representation(using: .png, properties: [:])!.write(to: url)
}
func text(_ value: String, x: CGFloat, y: CGFloat, size: CGFloat, color: NSColor = white, weight: NSFont.Weight = .regular, width: CGFloat = 1500) {
    let style = NSMutableParagraphStyle(); style.lineSpacing = 6
    (value as NSString).draw(in: NSRect(x: x, y: 2160 - y - size * 2.8, width: width, height: size * 2.8), withAttributes: [.font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color, .paragraphStyle: style])
}
func line(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat) {
    NSColor.white.withAlphaComponent(0.09).setFill(); NSRect(x: x, y: 2160-y, width: width, height: 1).fill()
}
try bitmap(3840, 2160, draw: {
    charcoal.setFill(); NSRect(x: 0, y: 0, width: 3840, height: 2160).fill()
    mint.setFill(); NSBezierPath(ovalIn: NSRect(x: 220, y: 2160-208, width: 42, height: 42)).fill()
    text("cadence", x: 286, y: 152, size: 44, color: white, weight: .medium)
    text("A STEADY DAY. A CLEAR MIND.", x: 220, y: 296, size: 19, color: grey, weight: .medium)
    text("Consistency compounds.", x: 220, y: 370, size: 100, weight: .light, width: 3000)
    line(220, 600, 3380)
    text("01  /  THE FIRST HALF", x: 220, y: 660, size: 19, color: mint, weight: .medium)
    text("02  /  THE SECOND HALF", x: 1430, y: 660, size: 19, color: mint, weight: .medium)
    text("03  /  TODAY'S PRIORITIES", x: 2690, y: 660, size: 19, color: mint, weight: .medium)
    let first = [("7:00 – 7:15 AM", "Wake up & freshen up"), ("7:15 – 8:15 AM", "Workout"), ("8:15 – 8:45 AM", "Shower & breakfast"), ("8:45 – 11:30 AM", "Python + FastAPI"), ("11:30 AM – 12:00 PM", "Break"), ("12:00 – 1:30 PM", "System Design"), ("1:30 – 2:30 PM", "Lunch & rest"), ("2:30 – 5:00 PM", "BHEL preparation")]
    let second = [("5:00 – 5:15 PM", "Break"), ("5:15 – 6:30 PM", "Backend project"), ("6:30 – 7:00 PM", "Refresh"), ("7:00 – 8:00 PM", "Applications & referrals"), ("8:00 – 9:00 PM", "Dinner & family"), ("9:00 – 10:30 PM", "Gaming / light revision"), ("10:30 – 11:00 PM", "Wind down"), ("11:00 PM – 7:00 AM", "Sleep")]
    for (column, list) in [first, second].enumerated() {
        let x: CGFloat = column == 0 ? 220 : 1430
        for (index, row) in list.enumerated() {
            let y = CGFloat(758 + index * 137)
            text(row.0, x: x, y: y, size: 20, color: grey)
            text(row.1, x: x, y: y + 40, size: 31, weight: .regular, width: 1120)
        }
    }
    for index in 0..<3 {
        let y = CGFloat(800 + index * 240)
        text(String(format: "%02d", index + 1), x: 2690, y: y, size: 28, color: grey, weight: .light)
        line(2780, y + 60, 770)
    }
    text("Protect your rest.\nReturn with intention.", x: 2690, y: 1590, size: 36, color: grey, weight: .light, width: 900)
    line(220, 1960, 3380)
    text("DEFAULT DAILY PLAN  ·  ASIA / KOLKATA", x: 220, y: 2000, size: 17, color: grey)
    text("GAMING  MON / WED / FRI / SUN     ·     SUNDAY: REVIEW & RECHARGE", x: 1430, y: 2000, size: 17, color: grey, width: 2200)
}, to: assets.appendingPathComponent("Cadence-Wallpaper-4K.png"))
try bitmap(1024, 1024, draw: {
    charcoal.setFill(); NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: 1024, height: 1024), xRadius: 220, yRadius: 220).fill()
    panel.setFill(); NSBezierPath(roundedRect: NSRect(x: 40, y: 40, width: 944, height: 944), xRadius: 185, yRadius: 185).fill()
    let circle = NSBezierPath(ovalIn: NSRect(x: 245, y: 245, width: 534, height: 534))
    mint.setStroke(); circle.lineWidth = 32; circle.stroke()
    NSGraphicsContext.saveGraphicsState(); circle.addClip()
    mint.setFill(); NSRect(x: 245, y: 245, width: 267, height: 534).fill()
    NSGraphicsContext.restoreGraphicsState()
}, to: assets.appendingPathComponent("AppIcon.png"))
print("Generated 3840 × 2160 wallpaper and 1024 × 1024 icon")
let png = try Data(contentsOf: assets.appendingPathComponent("AppIcon.png"))
func uint32(_ value: Int) -> Data { var v = UInt32(value).bigEndian; return withUnsafeBytes(of: &v) { Data($0) } }
var icns = Data("icns".utf8); icns.append(uint32(png.count + 16))
icns.append(Data("ic10".utf8)); icns.append(uint32(png.count + 8)); icns.append(png)
try icns.write(to: assets.appendingPathComponent("AppIcon.icns"))
assert(icns.count == png.count + 16)
