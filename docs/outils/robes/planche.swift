// Assemble une planche (images + textes) décrite en JSON :
//   swift planche.swift spec.json
// spec = {"out": "x.png", "jpg": "x.jpg" (facultatif), "w": 1800, "h": 1200, "bg": [r,g,b],
//         "items": [{"img": "a.png", "x": 0, "y": 0, "w": 600, "h": 400},
//                   {"text": "…", "x": 10, "y": 10, "size": 18, "bold": true, "color": [r,g,b], "width": 580},
//                   {"rect": [r,g,b], "x": 0, "y": 0, "w": 10, "h": 10}]}
// Coordonnées : origine en haut à gauche, en pixels.
import AppKit

let specPath = CommandLine.arguments[1]
let data = try! Data(contentsOf: URL(fileURLWithPath: specPath))
let spec = try! JSONSerialization.jsonObject(with: data) as! [String: Any]
let W = spec["w"] as! Int, H = spec["h"] as! Int
func col(_ a: Any?, _ d: [Double]) -> NSColor {
    let c = (a as? [Double]) ?? d
    return NSColor(deviceRed: c[0] / 255, green: c[1] / 255, blue: c[2] / 255, alpha: c.count > 3 ? c[3] : 1)
}
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: W, pixelsHigh: H, bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                           bytesPerRow: 0, bitsPerPixel: 0)!
rep.size = NSSize(width: W, height: H)
NSGraphicsContext.saveGraphicsState()
let ctx = NSGraphicsContext(bitmapImageRep: rep)!
ctx.imageInterpolation = .high
NSGraphicsContext.current = ctx
col(spec["bg"], [40, 40, 40]).setFill()
NSRect(x: 0, y: 0, width: W, height: H).fill()
for it in spec["items"] as! [[String: Any]] {
    let x = (it["x"] as? Double) ?? 0, y = (it["y"] as? Double) ?? 0
    if let r = it["rect"] {
        let w = it["w"] as! Double, h = it["h"] as! Double
        col(r, [0, 0, 0]).setFill()
        NSRect(x: x, y: Double(H) - y - h, width: w, height: h).fill()
    } else if let p = it["img"] as? String {
        guard let im = NSImage(contentsOfFile: p) else { print("image manquante", p); continue }
        let w = (it["w"] as? Double) ?? Double(im.size.width), h = (it["h"] as? Double) ?? Double(im.size.height)
        im.draw(in: NSRect(x: x, y: Double(H) - y - h, width: w, height: h), from: .zero, operation: .sourceOver,
                fraction: 1.0)
    } else if let t = it["text"] as? String {
        let size = (it["size"] as? Double) ?? 16
        let bold = (it["bold"] as? Bool) ?? false
        let font = bold ? NSFont.boldSystemFont(ofSize: size) : NSFont.systemFont(ofSize: size)
        let width = (it["width"] as? Double) ?? Double(W) - x
        let para = NSMutableParagraphStyle(); para.lineBreakMode = .byWordWrapping
        let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: col(it["color"], [235, 235, 230]),
                                                     .paragraphStyle: para]
        let s = NSAttributedString(string: t, attributes: attrs)
        let r = s.boundingRect(with: NSSize(width: width, height: 2000), options: [.usesLineFragmentOrigin])
        s.draw(with: NSRect(x: x, y: Double(H) - y - ceil(r.height), width: width, height: ceil(r.height)),
               options: [.usesLineFragmentOrigin])
    }
}
NSGraphicsContext.restoreGraphicsState()
let out = spec["out"] as! String
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
if let j = spec["jpg"] as? String {
    try! rep.representation(using: .jpeg, properties: [.compressionFactor: 0.86])!.write(to: URL(fileURLWithPath: j))
}
print("planche", out, W, H)
