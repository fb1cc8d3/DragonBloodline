// Fond des maquettes, tiré de la capture PRIVÉE du joueur (jamais pour le dépôt) :
//   swiftc -O fond.swift -o fond && ./fond photo.png sortie_1920.png [masque.png]
// 1. efface l'ancien texte au-dessus du cavalier, le curseur et le coin de la fenêtre de débogage (copie d'une
//    bande voisine, bords adoucis) ;
// 2. repeint le dragon monté (rouge sur la photo, d'avant les robes) en Noir de gouffre (gris charbon chaud),
//    pour qu'il corresponde à « Suie (Noir de gouffre) » des maquettes ; le dragon sauvage à gauche reste Rouille ;
// 3. recadre en 16/9 et met à 1920 x 1080 (le monde paraît plus gros qu'au zoom par défaut ; l'interface, dessinée
//    ensuite, est à la taille réelle).
import AppKit
import ImageIO

let args = CommandLine.arguments
let srcImg = CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithURL(URL(fileURLWithPath: args[1]) as CFURL, nil)!, 0, nil)!
let W = srcImg.width, H = srcImg.height
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4, space: cs,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
ctx.draw(srcImg, in: CGRect(x: 0, y: 0, width: W, height: H))
let buf = ctx.data!.bindMemory(to: UInt8.self, capacity: W * H * 4)   // rangée 0 = haut de l'image

func px(_ x: Int, _ y: Int) -> Int { (y * W + x) * 4 }

// copie le rectangle (x, y, w, h) depuis (x + dx, y + dy), avec un bord adouci de f pixels
func patch(_ x0: Int, _ y0: Int, _ w: Int, _ h: Int, _ dx: Int, _ dy: Int, _ f: Double) {
    var copy = [UInt8](repeating: 0, count: w * h * 4)
    for y in 0..<h { for x in 0..<w { for c in 0..<4 { copy[(y * w + x) * 4 + c] = buf[px(x0 + x + dx, y0 + y + dy) + c] } } }
    for y in 0..<h {
        for x in 0..<w {
            let d = Double(min(min(x, w - 1 - x), min(y, h - 1 - y)))
            let a = min(1.0, (d + 0.5) / f)
            let p = px(x0 + x, y0 + y)
            for c in 0..<3 {
                let v = Double(copy[(y * w + x) * 4 + c]) * a + Double(buf[p + c]) * (1 - a)
                buf[p + c] = UInt8(max(0, min(255, v.rounded())))
            }
        }
    }
}
patch(575, 410, 348, 44, 0, -36, 6)      // ancien texte « Suie ? endurance 80 % ? feu 1/3 »
patch(728, 300, 70, 66, -80, 0, 8)       // curseur (main)
patch(0, 1108, 300, 50, 0, -52, 8)       // haut de la fenêtre de débogage

// repeint en Noir de gouffre
var mask = [UInt8](repeating: 0, count: W * H)
func inside(_ x: Int, _ y: Int) -> Bool {
    if x < 338 || x > 1450 || y > 1195 { return false }
    if y < (x < 600 ? 615 : 560) { return false }
    if x >= 714 && x <= 750 && y >= 732 && y <= 770 { return false }    // tête du cavalier
    if x >= 668 && x <= 709 && y >= 756 && y <= 810 { return false }    // bras du cavalier
    if x >= 450 && x <= 506 && y >= 1020 && y <= 1064 { return false }  // cheveux roux d'un zombie
    if x >= 265 && x <= 405 && y >= 1080 && y <= 1195 { return false }  // zombie en feu
    return true
}
func hsv(_ p: Int) -> (Double, Double, Double, Double, Double, Double) {
    let r = Double(buf[p]) / 255, g = Double(buf[p + 1]) / 255, b = Double(buf[p + 2]) / 255
    let mx = max(r, g, b), mn = min(r, g, b)
    let s = mx > 0 ? (mx - mn) / mx : 0
    var h = 0.0
    if mx - mn > 1e-6 {
        if mx == r { h = 60 * ((g - b) / (mx - mn)) } else if mx == g { h = 60 * ((b - r) / (mx - mn) + 2) } else { h = 60 * ((r - g) / (mx - mn) + 4) }
    }
    if h < 0 { h += 360 }
    return (h, s, mx, r, g, b)
}
func paint(_ p: Int, _ a: Double, _ r: Double, _ g: Double, _ b: Double) {
    let L = (0.299 * r + 0.587 * g + 0.114 * b) * 255
    let n = 12 + L * 0.40
    let nr = n * 1.07, ng = n * 0.97, nb = n * 0.93
    buf[p] = UInt8(max(0, min(255, (nr * a + Double(buf[p]) * (1 - a)).rounded())))
    buf[p + 1] = UInt8(max(0, min(255, (ng * a + Double(buf[p + 1]) * (1 - a)).rounded())))
    buf[p + 2] = UInt8(max(0, min(255, (nb * a + Double(buf[p + 2]) * (1 - a)).rounded())))
}
for y in 0..<H {
    for x in 0..<W {
        if !inside(x, y) { continue }
        let p = px(x, y)
        let (h, s, v, r, g, b) = hsv(p)
        if v < 0.06 { continue }
        var a = 0.0
        if h >= 338 || h <= 18 { a = 1 }
        else if h > 18 && h <= 26 { a = (26 - h) / 8 }
        else if h >= 250 && h < 338 { a = min(1.0, (h - 250) / 40) * (v < 0.6 ? 1 : 0.5) }
        a *= min(1.0, max(0.0, (s - 0.20) / 0.14))
        if a <= 0 { continue }
        paint(p, a, r, g, b)
        mask[y * W + x] = UInt8(a * 255)
    }
}
// liseré : pixels voisins (2 px) d'un pixel repeint, teinte rouge-orangé ou violette peu saturée
var fringe = [UInt8](repeating: 0, count: W * H)
for y in 2..<(H - 2) {
    for x in 2..<(W - 2) {
        if mask[y * W + x] > 100 || !inside(x, y) { continue }
        var near = false
        for dy in -2...2 { for dx in -2...2 where mask[(y + dy) * W + x + dx] > 160 { near = true } }
        if !near { continue }
        let (h, s, _, _, _, _) = hsv(px(x, y))
        if (h >= 285 || h <= 50) && s > 0.12 { fringe[y * W + x] = 1 }
    }
}
for y in 0..<H {
    for x in 0..<W where fringe[y * W + x] == 1 {
        let p = px(x, y)
        let (_, _, _, r, g, b) = hsv(p)
        paint(p, 0.85, r, g, b)
        mask[y * W + x] = 200
    }
}
let full = ctx.makeImage()!

// recadrage 16/9 et mise à l'échelle
let crop = full.cropping(to: CGRect(x: 0, y: 300, width: 1512, height: 850))!
let out = CGContext(data: nil, width: 1920, height: 1080, bitsPerComponent: 8, bytesPerRow: 0, space: cs,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
out.interpolationQuality = .high
out.draw(crop, in: CGRect(x: 0, y: 0, width: 1920, height: 1080))
let rep = NSBitmapImageRep(cgImage: out.makeImage()!)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: args[2]))
if args.count > 3 {
    let mctx = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W, space: CGColorSpaceCreateDeviceGray(),
                         bitmapInfo: CGImageAlphaInfo.none.rawValue)!
    let mb = mctx.data!.bindMemory(to: UInt8.self, capacity: W * H)
    for i in 0..<(W * H) { mb[i] = mask[i] }
    try! NSBitmapImageRep(cgImage: mctx.makeImage()!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: args[3]))
}
print("fond", args[2])
