// Dragon Bloodline 0.5 : maquettes d'interface (fiche du dragon, jauges du dragon monté).
// Base : toile, couleurs, polices calibrées sur le jeu, éléments d'interface du jeu redessinés d'après les valeurs
// mesurées dans le code Lua (ISCollapsableWindow, ISButton, ISAnimalUI, ISUIElement.drawProgressBar, ISHutchUI) et
// dans les textures (mesurées seulement, aucune n'est copiée : tout est redessiné ici).
import AppKit
import CoreText
import ImageIO

// Dossiers (aucun chemin personnel) : DBL_UI_DIR = dossier de travail (maquettes/, icones/, et fonts/ avec
// NotoSans-Regular.ttf et NotoSans-Bold.ttf, police libre OFL, à télécharger : pas dans le dépôt) ; par défaut
// ./dragon_ui. Le mod est lu dans ce dépôt (chemin de ce fichier à la compilation), ou dans DBL_MOD_MEDIA.
let ENV = ProcessInfo.processInfo.environment
let ROOT = ENV["DBL_UI_DIR"] ?? (FileManager.default.currentDirectoryPath + "/dragon_ui")
let REPO = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().deletingLastPathComponent().path        // docs/outils/ui/base.swift -> dépôt
let MOD = ENV["DBL_MOD_MEDIA"] ?? (REPO + "/mod/Contents/mods/DragonBloodline/42/media")
// Fond des écrans de maquette : DBL_UI_FOND (une image 1920 x 1080 à soi), sinon un fond neutre uni. Une capture
// d'écran de joueur reste privée : jamais dans le dépôt ni dans le README.
let FOND_NEUTRE = C.px(58, 60, 56)
func fondEcran() -> CGImage? { ENV["DBL_UI_FOND"].map { loadImage($0) } }
let SRGB = CGColorSpace(name: CGColorSpace.sRGB)!

// ---------------------------------------------------------------- couleurs (0-1, comme le jeu)
struct C { var r, g, b, a: CGFloat
    init(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) { self.r = r; self.g = g; self.b = b; self.a = a }
    static func px(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> C { C(r / 255, g / 255, b / 255, a) }
    var cg: CGColor { CGColor(colorSpace: SRGB, components: [r, g, b, a])! }
    var opaque: C { C(r, g, b, 1) }
    func al(_ a: CGFloat) -> C { C(r, g, b, a) }
}
let WHITE = C(1, 1, 1), BLACK = C(0, 0, 0)
let BORDER = C(0.4, 0.4, 0.4)                 // ISCollapsableWindow.borderColor
let WIN_BG = C(0, 0, 0, 0.8)                  // ISCollapsableWindow.backgroundColor
let VALUE = C(1, 1, 1, 0.5)                   // ISAnimalUI : valeurs en blanc à 50 %
let ALERT = C(1, 0.2, 0.2)                    // ISAnimalUI : alertes en rouge
let PARCH = C(1.0, 0.92, 0.75)                // DBL_Ride.drawLabel : couleur parchemin
let PARCH_ALERT = C(1.0, 0.45, 0.3)           // DBL_Ride.drawLabel : rouge orangé
let BAR_GREEN = C(0, 0.6, 0, 0.7), BAR_ORANGE = C(1, 0.3, 0, 0.7), BAR_RED = C(1, 0, 0, 0.7)   // ISHutchUI
let BAR_BG = C(0.15, 0.15, 0.15, 1)           // ISUIElement.drawProgressBar
let BAR_FIRE = C(1, 0.62, 0.12, 0.8)          // proposé pour les charges du souffle

// ---------------------------------------------------------------- polices
func registerFont(_ path: String) {
    var err: Unmanaged<CFError>?
    CTFontManagerRegisterFontsForURL(URL(fileURLWithPath: path) as CFURL, .process, &err)
}
let FONTS_OK: Bool = { registerFont(ROOT + "/fonts/NotoSans-Regular.ttf"); registerFont(ROOT + "/fonts/NotoSans-Bold.ttf"); return true }()

struct F { let ct: CTFont; var kern: CGFloat; let stroke: CGFloat; let base: CGFloat; let lineH: CGFloat }
func attrs(_ f: F, _ c: C) -> [NSAttributedString.Key: Any] {
    var a: [NSAttributedString.Key: Any] = [
        NSAttributedString.Key(kCTFontAttributeName as String): f.ct,
        NSAttributedString.Key(kCTForegroundColorAttributeName as String): c.cg,
        NSAttributedString.Key(kCTKernAttributeName as String): f.kern]
    if f.stroke != 0 {
        a[NSAttributedString.Key(kCTStrokeWidthAttributeName as String)] = f.stroke
        a[NSAttributedString.Key(kCTStrokeColorAttributeName as String)] = c.cg
    }
    return a
}
func line(_ s: String, _ f: F, _ c: C) -> CTLine { CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: attrs(f, c))) }
func textW(_ s: String, _ f: F) -> CGFloat {
    if s.isEmpty { return 0 }
    return CGFloat(CTLineGetTypographicBounds(line(s, f, WHITE), nil, nil, nil)) - f.kern
}
// Police du jeu (1x) : Noto Sans SemiBold ; Small : hauteur de ligne 19, ligne de base 14, « H » 9 px ;
// Medium : 29, 22, « H » 15 px (media/fonts/EN/1x/zomboidSmall.fnt, zomboidMedium.fnt). Ici Noto Sans Regular avec un
// léger trait (≈ demi-gras) et un crénage réglé pour retrouver les largeurs du jeu (avances entières du .fnt).
func calibrated(_ name: String, _ size: CGFloat, _ stroke: CGFloat, base: CGFloat, lineH: CGFloat, sample: String, target: CGFloat) -> F {
    _ = FONTS_OK
    var f = F(ct: CTFontCreateWithName(name as CFString, size, nil), kern: 0, stroke: stroke, base: base, lineH: lineH)
    let w0 = textW(sample, f)
    f.kern = (target - w0) / CGFloat(sample.count)
    return f
}
let SMALL = calibrated("NotoSans-Regular", 13, -3.0, base: 14, lineH: 19,
                       sample: "Suie (Noir de gouffre)  -  endurance 80 %  -  feu 1/3", target: 293)
let MEDIUM = calibrated("NotoSans-Regular", 21, -2.5, base: 22, lineH: 29, sample: "Suie (Noir de gouffre)", target: 195)
// Écriture à la main : en jeu, UIFont.SdfCaveat (Caveat, comme le Carnet du nid du mod) ; ici Bradley Hand (macOS).
func hand(_ size: CGFloat) -> F { F(ct: CTFontCreateWithName("BradleyHandITCTT-Bold" as CFString, size, nil), kern: -0.3, stroke: 0, base: size * 1.0, lineH: size * 1.32) }
// Légendes des planches (pas du jeu)
func sys(_ size: CGFloat, bold: Bool = false) -> F {
    let ns = bold ? NSFont.boldSystemFont(ofSize: size) : NSFont.systemFont(ofSize: size)
    return F(ct: ns as CTFont, kern: 0, stroke: 0, base: ceil(ns.ascender), lineH: ceil(size * 1.3))
}

// ---------------------------------------------------------------- toile (origine en haut à gauche)
final class Canvas {
    let w: Int, h: Int
    let ctx: CGContext
    init(_ w: Int, _ h: Int, fill: C? = nil) {
        self.w = w; self.h = h
        ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: SRGB,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.translateBy(x: 0, y: CGFloat(h)); ctx.scaleBy(x: 1, y: -1)
        ctx.setShouldSmoothFonts(false)
        ctx.setAllowsFontSmoothing(false)
        ctx.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
        ctx.interpolationQuality = .high
        if let f = fill { rect(0, 0, CGFloat(w), CGFloat(h), f) }
    }
    // drawRect du jeu : rectangle plein, sans anticrénelage
    func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ c: C) {
        ctx.setShouldAntialias(false); ctx.setFillColor(c.cg); ctx.fill(CGRect(x: x, y: y, width: w, height: h)); ctx.setShouldAntialias(true)
    }
    // drawRectBorder du jeu : cadre de 1 px
    func border(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ c: C) {
        rect(x, y, w, 1, c); rect(x, y + h - 1, w, 1, c); rect(x, y + 1, 1, h - 2, c); rect(x + w - 1, y + 1, 1, h - 2, c)
    }
    func image(_ img: CGImage, _ r: CGRect, alpha: CGFloat = 1, nearest: Bool = false) {
        ctx.saveGState(); ctx.setAlpha(alpha); ctx.interpolationQuality = nearest ? .none : .high
        ctx.translateBy(x: r.minX, y: r.maxY); ctx.scaleBy(x: 1, y: -1)
        ctx.draw(img, in: CGRect(x: 0, y: 0, width: r.width, height: r.height)); ctx.restoreGState()
    }
    // texte : (x, y) = haut de la ligne, comme drawText du jeu ; alpha appliqué au texte entier
    func text(_ s: String, _ x: CGFloat, _ y: CGFloat, _ f: F, _ c: C) {
        if s.isEmpty { return }
        ctx.saveGState(); ctx.setAlpha(c.a); ctx.beginTransparencyLayer(auxiliaryInfo: nil)
        ctx.textPosition = CGPoint(x: x, y: y + f.base)
        CTLineDraw(line(s, f, c.opaque), ctx)
        ctx.endTransparencyLayer(); ctx.restoreGState()
    }
    func textRight(_ s: String, _ x: CGFloat, _ y: CGFloat, _ f: F, _ c: C) { text(s, x - textW(s, f), y, f, c) }
    func textCentre(_ s: String, _ x: CGFloat, _ y: CGFloat, _ f: F, _ c: C) { text(s, (x - textW(s, f) / 2).rounded(), y, f, c) }
    // texte avec ombre noire d'un pixel (dessiné deux fois, possible avec DrawString du jeu)
    func textShadow(_ s: String, _ x: CGFloat, _ y: CGFloat, _ f: F, _ c: C, shadow: CGFloat = 0.8) {
        text(s, x + 1, y + 1, f, C(0, 0, 0, shadow)); text(s, x, y, f, c)
    }
    // texte enroulé dans une largeur ; renvoie la hauteur
    @discardableResult
    func para(_ s: String, _ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ f: F, _ c: C, lineH: CGFloat? = nil) -> CGFloat {
        let lh = lineH ?? f.lineH
        var yy = y
        for p in s.components(separatedBy: "\n") {
            var cur = ""
            for wd in p.split(separator: " ", omittingEmptySubsequences: false) {
                let t = cur.isEmpty ? String(wd) : cur + " " + wd
                if textW(t, f) > width && !cur.isEmpty { text(cur, x, yy, f, c); yy += lh; cur = String(wd) } else { cur = t }
            }
            text(cur, x, yy, f, c); yy += lh
        }
        return yy - y
    }
    func makeImage() -> CGImage { ctx.makeImage()! }
    func save(_ path: String) {
        let rep = NSBitmapImageRep(cgImage: makeImage())
        try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
    }
}

func loadImage(_ path: String) -> CGImage {
    guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
          let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else { fatalError("image manquante " + path) }
    return img
}
func cropImage(_ img: CGImage, _ r: CGRect) -> CGImage { img.cropping(to: r)! }
// boîte utile (alpha > 8) d'une image
func alphaBox(_ img: CGImage) -> CGRect {
    let c = Canvas(img.width, img.height)
    c.ctx.clear(CGRect(x: 0, y: 0, width: img.width, height: img.height))
    c.image(img, CGRect(x: 0, y: 0, width: img.width, height: img.height))
    let bpr = c.ctx.bytesPerRow
    let d = c.ctx.data!.bindMemory(to: UInt8.self, capacity: bpr * img.height)
    var x0 = img.width, y0 = img.height, x1 = 0, y1 = 0
    for y in 0..<img.height { for x in 0..<img.width where d[y * bpr + x * 4 + 3] > 8 {
        x0 = min(x0, x); x1 = max(x1, x); y0 = min(y0, y); y1 = max(y1, y) } }
    return CGRect(x: x0, y: y0, width: x1 - x0 + 1, height: y1 - y0 + 1)
}
