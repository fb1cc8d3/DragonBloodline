// Éléments d'interface du jeu, redessinés (mesures : voir base.swift) et icônes du dragon (dessinées ici).
import AppKit

// Barre de titre : media/ui/Panel_TitleBar.png mesurée (dégradé vertical 61 → 21 → 31), étirée sur th - 2.
let TITLE_PROFILE: [CGFloat] = [61, 54, 46, 39, 31, 26, 21, 21, 21, 21, 23, 31]
func gradientImage(_ values: [CGFloat]) -> CGImage {
    let c = Canvas(1, values.count)
    for (i, v) in values.enumerated() { c.rect(0, CGFloat(i), 1, 1, C.px(v, v, v)) }
    return c.makeImage()
}
let titleGrad = gradientImage(TITLE_PROFILE)
// Fond de l'avatar : media/ui/avatarBackgroundWhite.png (blanc en haut, gris 134 en bas) teinté à 0,4 (ISAnimalUI)
let avatarGrad: CGImage = {
    var v: [CGFloat] = []
    for y in 0..<96 { let t = max(0, min(1, (CGFloat(y) - 8) / 50)); v.append((253 + (134 - 253) * t) * 0.4) }
    return gradientImage(v)
}()

// ---------------------------------------------------------------- petits boutons de la barre de titre (18 x 18)
func btnClose(_ c: Canvas, _ x: CGFloat, _ y: CGFloat, _ s: CGFloat = 18) {
    let g = c.ctx, r = CGRect(x: x + 1.5, y: y + 1.5, width: s - 3, height: s - 3)
    g.setFillColor(C.px(224, 224, 224).cg); g.fillEllipse(in: r)
    g.setStrokeColor(BLACK.cg); g.setLineWidth(1.4); g.strokeEllipse(in: r)
    g.setLineWidth(1.5); g.setLineCap(.round)
    let m = s * 0.33
    g.move(to: CGPoint(x: x + m, y: y + m)); g.addLine(to: CGPoint(x: x + s - m, y: y + s - m))
    g.move(to: CGPoint(x: x + s - m, y: y + m)); g.addLine(to: CGPoint(x: x + m, y: y + s - m)); g.strokePath()
}
func btnInfo(_ c: Canvas, _ x: CGFloat, _ y: CGFloat, _ s: CGFloat = 18) {
    let g = c.ctx, r = CGRect(x: x + 1.5, y: y + 1.5, width: s - 3, height: s - 3)
    g.setFillColor(C.px(31, 31, 31).cg); g.fillEllipse(in: r)
    g.setStrokeColor(WHITE.cg); g.setLineWidth(1.4); g.strokeEllipse(in: r)
    g.setLineWidth(1.6); g.setLineCap(.round)
    g.move(to: CGPoint(x: x + s * 0.52, y: y + s * 0.44)); g.addLine(to: CGPoint(x: x + s * 0.45, y: y + s * 0.74)); g.strokePath()
    g.setFillColor(WHITE.cg); g.fillEllipse(in: CGRect(x: x + s * 0.5, y: y + s * 0.24, width: 2.2, height: 2.2))
}
func btnCollapse(_ c: Canvas, _ x: CGFloat, _ y: CGFloat, _ s: CGFloat = 18) {
    let g = c.ctx
    let p = CGMutablePath()
    p.addRect(CGRect(x: x + s * 0.18, y: y + s * 0.15, width: s * 0.64, height: s * 0.16))
    p.move(to: CGPoint(x: x + s * 0.5, y: y + s * 0.36)); p.addLine(to: CGPoint(x: x + s * 0.78, y: y + s * 0.62))
    p.addLine(to: CGPoint(x: x + s * 0.6, y: y + s * 0.62)); p.addLine(to: CGPoint(x: x + s * 0.6, y: y + s * 0.88))
    p.addLine(to: CGPoint(x: x + s * 0.4, y: y + s * 0.88)); p.addLine(to: CGPoint(x: x + s * 0.4, y: y + s * 0.62))
    p.addLine(to: CGPoint(x: x + s * 0.22, y: y + s * 0.62)); p.closeSubpath()
    g.addPath(p); g.setStrokeColor(BLACK.cg); g.setLineWidth(2.2); g.setLineJoin(.miter); g.strokePath()
    g.addPath(p); g.setFillColor(C.px(223, 223, 223).cg); g.fillPath()
}

// ---------------------------------------------------------------- ISCollapsableWindow (sans titre, comme ISAnimalUI)
let TH: CGFloat = 20                       // titleBarHeight = max(16, FONT_HGT_SMALL + 1)
func collapsableWindow(_ c: Canvas, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, title: String? = nil, info: Bool = true) {
    // prerender
    c.rect(x, y, w, TH, WIN_BG)
    c.image(titleGrad, CGRect(x: x + 2, y: y + 1, width: w - 4, height: TH - 2))
    c.border(x, y, w, TH, BORDER)
    c.rect(x, y + TH, w, h - TH, WIN_BG)
    if let t = title { c.textCentre(t, x + w / 2, y + 1, SMALL, WHITE) }
    btnClose(c, x + 1, y + 1)
    if info { btnInfo(c, x + 1 + 18 + 5, y + 1) }        // buttonOffset = 1 + (5 - taille de police réelle) * 2
    btnCollapse(c, x + w - 1 - 18, y + 1)
    // render
    c.border(x, y, w, h, BORDER)
}
// ISButton (Renommer, Nourrir) : fond noir, bord blanc à 10 %, texte blanc centré, hauteur FONT_HGT_SMALL
func gameButton(_ c: Canvas, _ x: CGFloat, _ y: CGFloat, _ title: String, w: CGFloat = 70) -> CGFloat {
    let ww = max(w, textW(title, SMALL) + 10)
    c.rect(x, y, ww, SMALL.lineH, C(0, 0, 0, 1))
    c.border(x, y, ww, SMALL.lineH, C(1, 1, 1, 0.1))
    c.textCentre(title, x + ww / 2, y, SMALL, WHITE)
    return ww
}
// ISUIElement:drawProgressBar : partie faite en couleur, reste en gris 0,15
func progressBar(_ c: Canvas, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ f: CGFloat, _ fg: C) {
    var done = (w * max(0, min(1, f))).rounded(.down)
    if f > 0 { done = max(done, 1) }
    c.rect(x, y, done, h, fg)
    c.rect(x + done, y, w - done, h, BAR_BG)
}

// ---------------------------------------------------------------- icônes du dragon (vectorielles, dessinées ici)
// Chaque icône se dessine dans un carré (x, y, s) ; contour sombre comme les icônes des moodles du jeu.
let INK_OUT = C.px(28, 22, 20)
func strokeFill(_ g: CGContext, _ p: CGPath, _ fill: C, _ lw: CGFloat, out: C = INK_OUT) {
    g.addPath(p); g.setStrokeColor(out.cg); g.setLineWidth(lw); g.setLineJoin(.round); g.strokePath()
    g.addPath(p); g.setFillColor(fill.cg); g.fillPath()
}
func pt(_ x: CGFloat, _ y: CGFloat, _ s: CGFloat, _ u: CGFloat, _ v: CGFloat) -> CGPoint { CGPoint(x: x + u * s, y: y + v * s) }

func iconWing(_ g: CGContext, _ x: CGFloat, _ y: CGFloat, _ s: CGFloat, _ fill: C = C.px(70, 62, 60)) {
    // aile de chauve-souris : bord d'attaque droit, quatre doigts, membrane festonnée
    let P = { (u: CGFloat, v: CGFloat) in pt(x, y, s, u, v) }
    let fingers: [(CGFloat, CGFloat)] = [(0.95, 0.52), (0.70, 0.80), (0.42, 0.92), (0.14, 0.74)]
    let p = CGMutablePath()
    p.move(to: P(0.06, 0.42)); p.addLine(to: P(0.40, 0.10)); p.addLine(to: P(0.98, 0.10))
    p.addLine(to: P(fingers[0].0, fingers[0].1))
    for i in 1..<fingers.count {
        let a = fingers[i - 1], b = fingers[i]
        p.addQuadCurve(to: P(b.0, b.1), control: P((a.0 + b.0) / 2 - 0.02, (a.1 + b.1) / 2 - 0.20))
    }
    p.addQuadCurve(to: P(0.06, 0.42), control: P(0.04, 0.62)); p.closeSubpath()
    strokeFill(g, p, fill, max(1.1, s * 0.06))
    g.setStrokeColor(INK_OUT.cg); g.setLineWidth(max(0.9, s * 0.045)); g.setLineCap(.round)
    for f in fingers.prefix(3) { g.move(to: P(0.40, 0.12)); g.addLine(to: P(f.0, f.1)) }
    g.strokePath()
}
func iconMeat(_ g: CGContext, _ x: CGFloat, _ y: CGFloat, _ s: CGFloat) {
    let P = { (u: CGFloat, v: CGFloat) in pt(x, y, s, u, v) }
    let bone = CGMutablePath()
    bone.move(to: P(0.50, 0.52)); bone.addLine(to: P(0.80, 0.80))
    let boneS = bone.copy(strokingWithWidth: s * 0.13, lineCap: .round, lineJoin: .round, miterLimit: 1)
    let knob = CGMutablePath()
    knob.addEllipse(in: CGRect(origin: P(0.74, 0.70), size: CGSize(width: s * 0.13, height: s * 0.13)))
    knob.addEllipse(in: CGRect(origin: P(0.80, 0.78), size: CGSize(width: s * 0.13, height: s * 0.13)))
    strokeFill(g, boneS, C.px(238, 228, 205), max(1.2, s * 0.06)); strokeFill(g, knob, C.px(238, 228, 205), max(1.2, s * 0.06))
    let meat = CGMutablePath()
    meat.move(to: P(0.56, 0.62))
    meat.addCurve(to: P(0.12, 0.38), control1: P(0.36, 0.72), control2: P(0.10, 0.62))
    meat.addCurve(to: P(0.46, 0.10), control1: P(0.14, 0.14), control2: P(0.32, 0.06))
    meat.addCurve(to: P(0.56, 0.62), control1: P(0.70, 0.16), control2: P(0.72, 0.46)); meat.closeSubpath()
    strokeFill(g, meat, C.px(166, 78, 52), max(1.2, s * 0.06))
    g.setFillColor(C.px(214, 128, 92).cg); g.fillEllipse(in: CGRect(origin: P(0.24, 0.20), size: CGSize(width: s * 0.16, height: s * 0.10)))
}
func iconHeart(_ g: CGContext, _ x: CGFloat, _ y: CGFloat, _ s: CGFloat) {
    let P = { (u: CGFloat, v: CGFloat) in pt(x, y, s, u, v) }
    let p = CGMutablePath()
    p.move(to: P(0.5, 0.86))
    p.addCurve(to: P(0.10, 0.36), control1: P(0.30, 0.70), control2: P(0.08, 0.56))
    p.addCurve(to: P(0.50, 0.26), control1: P(0.12, 0.12), control2: P(0.42, 0.10))
    p.addCurve(to: P(0.90, 0.36), control1: P(0.58, 0.10), control2: P(0.88, 0.12))
    p.addCurve(to: P(0.5, 0.86), control1: P(0.92, 0.56), control2: P(0.70, 0.70)); p.closeSubpath()
    strokeFill(g, p, C.px(200, 52, 48), max(1.2, s * 0.06))
    g.setFillColor(C.px(238, 120, 110).cg); g.fillEllipse(in: CGRect(origin: P(0.24, 0.28), size: CGSize(width: s * 0.14, height: s * 0.10)))
}
func iconFlame(_ g: CGContext, _ x: CGFloat, _ y: CGFloat, _ s: CGFloat, dim: Bool = false) {
    let P = { (u: CGFloat, v: CGFloat) in pt(x, y, s, u, v) }
    let p = CGMutablePath()
    p.move(to: P(0.50, 0.92))
    p.addCurve(to: P(0.20, 0.56), control1: P(0.30, 0.92), control2: P(0.16, 0.76))
    p.addCurve(to: P(0.46, 0.06), control1: P(0.22, 0.34), control2: P(0.44, 0.28))
    p.addCurve(to: P(0.64, 0.40), control1: P(0.56, 0.20), control2: P(0.56, 0.34))
    p.addCurve(to: P(0.74, 0.26), control1: P(0.70, 0.36), control2: P(0.72, 0.30))
    p.addCurve(to: P(0.50, 0.92), control1: P(0.92, 0.56), control2: P(0.80, 0.92)); p.closeSubpath()
    strokeFill(g, p, dim ? C.px(120, 110, 104) : C.px(246, 140, 30), max(1.1, s * 0.06))
    let q = CGMutablePath()
    q.move(to: P(0.50, 0.86))
    q.addCurve(to: P(0.36, 0.64), control1: P(0.40, 0.86), control2: P(0.34, 0.76))
    q.addCurve(to: P(0.52, 0.40), control1: P(0.38, 0.52), control2: P(0.48, 0.50))
    q.addCurve(to: P(0.50, 0.86), control1: P(0.70, 0.58), control2: P(0.66, 0.86)); q.closeSubpath()
    g.addPath(q); g.setFillColor((dim ? C.px(170, 162, 156) : C.px(255, 222, 90)).cg); g.fillPath()
}
func iconBandage(_ g: CGContext, _ x: CGFloat, _ y: CGFloat, _ s: CGFloat) {
    let P = { (u: CGFloat, v: CGFloat) in pt(x, y, s, u, v) }
    for ang in [CGFloat.pi / 4, -CGFloat.pi / 4] {
        let r = CGRect(x: -s * 0.38, y: -s * 0.12, width: s * 0.76, height: s * 0.24)
        var t = CGAffineTransform(translationX: x + s / 2, y: y + s / 2).rotated(by: ang)
        let p = CGPath(roundedRect: r, cornerWidth: s * 0.1, cornerHeight: s * 0.1, transform: &t)
        strokeFill(g, p, C.px(236, 222, 190), max(1.2, s * 0.06))
    }
    g.setFillColor(C.px(190, 40, 40).cg); g.fillEllipse(in: CGRect(origin: P(0.42, 0.42), size: CGSize(width: s * 0.16, height: s * 0.16)))
}
func iconEye(_ g: CGContext, _ x: CGFloat, _ y: CGFloat, _ s: CGFloat) {
    let P = { (u: CGFloat, v: CGFloat) in pt(x, y, s, u, v) }
    let eye = CGMutablePath()
    eye.move(to: P(0.08, 0.58)); eye.addQuadCurve(to: P(0.92, 0.50), control: P(0.50, 0.18))
    eye.addQuadCurve(to: P(0.08, 0.58), control: P(0.50, 0.92)); eye.closeSubpath()
    strokeFill(g, eye, C.px(236, 190, 52), max(1.2, s * 0.06))
    let pupil = CGMutablePath()
    pupil.addEllipse(in: CGRect(origin: P(0.44, 0.32), size: CGSize(width: s * 0.12, height: s * 0.48)))
    g.addPath(pupil); g.setFillColor(C.px(20, 16, 14).cg); g.fillPath()
    g.setStrokeColor(INK_OUT.cg); g.setLineWidth(max(1.6, s * 0.09)); g.setLineCap(.round)
    g.move(to: P(0.12, 0.20)); g.addLine(to: P(0.70, 0.30)); g.strokePath()
}
func iconDragonHead(_ g: CGContext, _ x: CGFloat, _ y: CGFloat, _ s: CGFloat) {
    let P = { (u: CGFloat, v: CGFloat) in pt(x, y, s, u, v) }
    let horn = CGMutablePath()
    horn.move(to: P(0.30, 0.34)); horn.addQuadCurve(to: P(0.06, 0.04), control: P(0.10, 0.26))
    horn.addQuadCurve(to: P(0.42, 0.28), control: P(0.26, 0.14)); horn.closeSubpath()
    strokeFill(g, horn, C.px(214, 204, 186), max(1.1, s * 0.05))
    let p = CGMutablePath()
    p.move(to: P(0.16, 0.86)); p.addLine(to: P(0.22, 0.46)); p.addQuadCurve(to: P(0.50, 0.28), control: P(0.30, 0.30))
    p.addLine(to: P(0.92, 0.46)); p.addLine(to: P(0.94, 0.56)); p.addLine(to: P(0.64, 0.62))
    p.addLine(to: P(0.80, 0.70)); p.addLine(to: P(0.52, 0.72)); p.addQuadCurve(to: P(0.40, 0.92), control: P(0.42, 0.80))
    p.closeSubpath()
    strokeFill(g, p, C.px(58, 52, 50), max(1.2, s * 0.06))
    g.setFillColor(C.px(240, 150, 40).cg); g.fillEllipse(in: CGRect(origin: P(0.48, 0.40), size: CGSize(width: s * 0.10, height: s * 0.07)))
    g.setFillColor(C.px(200, 110, 40).cg)
    for (u, v) in [(0.30, 0.62), (0.26, 0.74), (0.36, 0.52)] { g.fillEllipse(in: CGRect(origin: P(CGFloat(u), CGFloat(v)), size: CGSize(width: s * 0.06, height: s * 0.05))) }
}
func iconFace(_ g: CGContext, _ x: CGFloat, _ y: CGFloat, _ s: CGFloat) {      // moodle de cavalier (exemple)
    let P = { (u: CGFloat, v: CGFloat) in pt(x, y, s, u, v) }
    let p = CGMutablePath(); p.addEllipse(in: CGRect(origin: P(0.14, 0.14), size: CGSize(width: s * 0.72, height: s * 0.72)))
    strokeFill(g, p, C.px(236, 200, 150), max(1.2, s * 0.06))
    g.setFillColor(INK_OUT.cg)
    g.fillEllipse(in: CGRect(origin: P(0.34, 0.38), size: CGSize(width: s * 0.08, height: s * 0.10)))
    g.fillEllipse(in: CGRect(origin: P(0.58, 0.38), size: CGSize(width: s * 0.08, height: s * 0.10)))
    g.setStrokeColor(INK_OUT.cg); g.setLineWidth(max(1.2, s * 0.05))
    g.move(to: P(0.36, 0.68)); g.addQuadCurve(to: P(0.64, 0.66), control: P(0.50, 0.60)); g.strokePath()
}

// ---------------------------------------------------------------- moodle (B42 : disque, anneau sombre puis gris)
// Couleurs mesurées : anneau (39,39,39) puis (136,135,134), fond orange (199,130,28) sur media/ui/Moodles/moodle_guide.png ;
// les autres niveaux suivent les anciens fonds Moodle_Bkg_Good/Bad_1-4 (UI.pack) : approximations.
let MOOD_GOOD = C.px(92, 150, 58), MOOD_BAD1 = C.px(212, 172, 52), MOOD_BAD2 = C.px(199, 130, 28)
let MOOD_BAD3 = C.px(190, 66, 34), MOOD_BAD4 = C.px(146, 26, 22), MOOD_NEUTRAL = C.px(70, 66, 62)
func moodle(_ c: Canvas, _ x: CGFloat, _ y: CGFloat, _ s: CGFloat, _ bg: C, _ icon: (CGContext, CGFloat, CGFloat, CGFloat) -> Void) {
    let g = c.ctx
    g.setFillColor(C.px(39, 39, 39).cg); g.fillEllipse(in: CGRect(x: x, y: y, width: s, height: s))
    g.setFillColor(C.px(136, 135, 134).cg); g.fillEllipse(in: CGRect(x: x + 1, y: y + 1, width: s - 2, height: s - 2))
    g.setFillColor(bg.cg); g.fillEllipse(in: CGRect(x: x + 2.2, y: y + 2.2, width: s - 4.4, height: s - 4.4))
    // léger reflet en haut
    g.saveGState(); g.addEllipse(in: CGRect(x: x + 2.2, y: y + 2.2, width: s - 4.4, height: s - 4.4)); g.clip()
    g.setFillColor(C(1, 1, 1, 0.10).cg); g.fillEllipse(in: CGRect(x: x + s * 0.12, y: y + s * 0.02, width: s * 0.76, height: s * 0.42))
    g.restoreGState()
    let k = s * 0.66
    icon(g, x + (s - k) / 2, y + (s - k) / 2, k)
}
func chevronDown(_ c: Canvas, _ x: CGFloat, _ y: CGFloat, _ col: C) {    // tendance (comme Moodle_chevron_down)
    let g = c.ctx, p = CGMutablePath()
    p.move(to: CGPoint(x: x, y: y)); p.addLine(to: CGPoint(x: x + 5, y: y + 5)); p.addLine(to: CGPoint(x: x + 10, y: y))
    let st = p.copy(strokingWithWidth: 3, lineCap: .square, lineJoin: .miter, miterLimit: 4)
    strokeFill(g, st, col, 1.6, out: BLACK)
}
