// Jauges du dragon monté : A texte enrichi, B petites barres sous le nom, C icônes façon moodles dans un coin.
import AppKit

// Place du texte actuel au-dessus du cavalier sur le fond (là où le jeu l'avait écrit sur la photo).
let LX: CGFloat = 948, LY: CGFloat = 152

struct Etat { var endurance = 80, faim = 0.4, sante = 0.85, stress = 45, charges = 2, chargesMax = 3, feuBloque = false }
let NORMAL = Etat()
let ALERTE = Etat(endurance: 18, faim: 0.86, sante: 0.85, stress: 45, charges: 2, chargesMax: 3, feuBloque: true)

// ---------------------------------------------------------------- A : texte actuel enrichi
func partsA(_ e: Etat) -> [(String, C)] {
    let sep = ("  -  ", PARCH)
    var p: [(String, C)] = [("Suie (Noir de gouffre)", PARCH), sep]
    p.append(("endurance \(e.endurance) %", e.endurance < 25 ? PARCH_ALERT : PARCH))
    p.append(sep)
    p.append(e.feuBloque ? ("pas de feu", PARCH_ALERT) : ("feu \(e.charges)/\(e.chargesMax)", PARCH))
    if e.faim >= 0.8 { p.append(sep); p.append(("affamé", PARCH_ALERT)) } else if e.faim >= 0.5 { p.append(sep); p.append(("a faim", PARCH)) }
    if e.sante < 0.5 { p.append(sep); p.append(("blessé", PARCH_ALERT)) }
    if e.stress >= 60 { p.append(sep); p.append(("nerveux", e.stress >= 80 ? PARCH_ALERT : PARCH)) }
    return p
}
@discardableResult
func jaugeA(_ c: Canvas, _ e: Etat) -> CGRect {
    let parts = partsA(e)
    let total = parts.reduce(CGFloat(0)) { $0 + textW($1.0, SMALL) }
    var x = (LX - total / 2).rounded()
    for (s, col) in parts { c.textShadow(s, x, LY, SMALL, col.al(0.95)); x += textW(s, SMALL) }
    return CGRect(x: LX - total / 2, y: LY, width: total, height: SMALL.lineH)
}

// ---------------------------------------------------------------- B : nom + petites barres (style de la barre d'action
// au-dessus du personnage : media/ui BuildBar_Bkg / BuildBar_Bar, cadre noir puis blanc, intérieur noir, vert)
func smallBar(_ c: Canvas, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ f: CGFloat, _ fill: C, _ shine: C, frame: C = WHITE) {
    c.rect(x + 1, y, w - 2, 1, BLACK); c.rect(x + 1, y + h - 1, w - 2, 1, BLACK)
    c.rect(x, y + 1, 1, h - 2, BLACK); c.rect(x + w - 1, y + 1, 1, h - 2, BLACK)
    c.border(x + 1, y + 1, w - 2, h - 2, frame)
    c.rect(x + 2, y + 2, w - 4, h - 4, BLACK)
    let fw = ((w - 4) * max(0, min(1, f))).rounded()
    if fw > 0 { c.rect(x + 2, y + 2, fw, h - 4, fill); c.rect(x + 2, y + 2, fw, 1, shine) }
}
let SB_GREEN = (C.px(81, 160, 43), C.px(120, 236, 64)), SB_ORANGE = (C.px(222, 140, 30), C.px(255, 200, 90))
let SB_RED = (C.px(206, 40, 30), C.px(255, 110, 90)), SB_FIRE = (C.px(240, 140, 28), C.px(255, 214, 96))
let SB_GREY = (C.px(128, 122, 118), C.px(168, 162, 158))
func sbCol(_ f: Double, _ warn: Double, _ bad: Double) -> (C, C) { f < bad ? SB_RED : f < warn ? SB_ORANGE : SB_GREEN }
@discardableResult
func jaugeB(_ c: Canvas, _ e: Etat) -> CGRect {
    let barW: CGFloat = 96, barH: CGFloat = 9, icon: CGFloat = 13, pitch: CGFloat = 13
    let totalW = icon + 4 + barW
    let x = (LX - totalW / 2).rounded()
    c.textShadow("Suie", (LX - textW("Suie", SMALL) / 2).rounded(), LY, SMALL, PARCH.al(0.95))
    var y = LY + SMALL.lineH + 1
    let g = c.ctx
    // endurance
    let end = Double(e.endurance) / 100
    let ce = sbCol(end, 0.5, 0.25)
    iconWing(g, x, y - 2, icon, C.px(150, 150, 150))
    smallBar(c, x + icon + 4, y, barW, barH, CGFloat(end), ce.0, ce.1, frame: end < 0.25 ? C.px(255, 70, 50) : WHITE)
    y += pitch
    // satiété
    let sat = 1 - e.faim
    let cs = sbCol(sat, 0.5, 0.2)
    iconMeat(g, x, y - 2, icon)
    smallBar(c, x + icon + 4, y, barW, barH, CGFloat(sat), cs.0, cs.1, frame: sat < 0.2 ? C.px(255, 70, 50) : WHITE)
    y += pitch
    // feu : une case par charge
    iconFlame(g, x, y - 2, icon, dim: e.feuBloque)
    let gap: CGFloat = 3, cw = ((barW - gap * CGFloat(e.chargesMax - 1)) / CGFloat(e.chargesMax)).rounded(.down)
    for i in 0..<e.chargesMax {
        let col = e.feuBloque ? SB_GREY : SB_FIRE
        smallBar(c, x + icon + 4 + CGFloat(i) * (cw + gap), y, cw, barH, i < e.charges ? 1 : 0, col.0, col.1)
    }
    return CGRect(x: x, y: LY, width: totalW, height: y + barH - LY)
}

// ---------------------------------------------------------------- C : icônes de besoins façon moodles, en haut à droite
let MS: CGFloat = 48                                   // taille des moodles « selon la police » à 1x (hypothèse)
let PLAYER_X: CGFloat = 1920 - 20 - MS, DRAGON_X: CGFloat = 1920 - 20 - MS - 12 - MS, MOOD_Y: CGFloat = 100
func tooltip(_ c: Canvas, _ right: CGFloat, _ y: CGFloat, _ title: String, _ lines: [String]) -> CGRect {
    var w = textW(title, SMALL)
    for l in lines { w = max(w, textW(l, SMALL)) }
    w += 16
    let h = CGFloat(lines.count + 1) * SMALL.lineH + 10
    let x = right - w
    c.rect(x, y, w, h, C(0, 0, 0, 0.75))
    c.text(title, x + 8, y + 5, SMALL, WHITE)
    for (i, l) in lines.enumerated() { c.text(l, x + 8, y + 5 + CGFloat(i + 1) * SMALL.lineH, SMALL, C(0.8, 0.8, 0.8)) }
    return CGRect(x: x, y: y, width: w, height: h)
}
@discardableResult
func jaugeC(_ c: Canvas, _ e: Etat, tip: Bool = true) -> CGRect {
    // moodle du cavalier (exemple, pour la place) : colonne de droite
    moodle(c, PLAYER_X, MOOD_Y, MS, MOOD_BAD1) { g, x, y, s in iconFace(g, x, y, s) }
    // colonne du dragon, à gauche de celle du cavalier, avec son nom
    c.textShadow("Suie", (DRAGON_X + MS / 2 - textW("Suie", SMALL) / 2).rounded(), MOOD_Y - SMALL.lineH - 3, SMALL, PARCH.al(0.95))
    var y = MOOD_Y
    // 1. le dragon et ses charges (toujours là)
    moodle(c, DRAGON_X, y, MS, MOOD_NEUTRAL) { g, x, yy, s in iconDragonHead(g, x, yy, s) }
    let tab = "\(e.charges)/\(e.chargesMax)"
    let tw = textW(tab, SMALL) + 18
    let tx = DRAGON_X + MS - tw + 10, ty = y + MS - 14
    c.rect(tx, ty, tw, SMALL.lineH, C(0, 0, 0, 0.8)); c.border(tx, ty, tw, SMALL.lineH, BORDER)
    iconFlame(c.ctx, tx + 1, ty + 3, 13, dim: e.feuBloque)
    c.text(tab, tx + 15, ty, SMALL, e.feuBloque ? C(0.6, 0.6, 0.6) : WHITE)
    y += MS + 6
    var tipY: CGFloat? = nil
    // 2. endurance (seulement sous 75 %)
    if e.endurance < 75 {
        let col = e.endurance < 25 ? MOOD_BAD3 : e.endurance < 50 ? MOOD_BAD2 : MOOD_BAD1
        moodle(c, DRAGON_X, y, MS, col) { g, x, yy, s in iconWing(g, x, yy, s) }
        chevronDown(c, DRAGON_X - 14, y + MS / 2 - 3, C.px(230, 60, 40))
        y += MS + 6
    }
    // 3. faim (seulement au-dessus de 0,5)
    if e.faim >= 0.5 {
        let col = e.faim >= 0.8 ? MOOD_BAD4 : MOOD_BAD2
        moodle(c, DRAGON_X, y, MS, col) { g, x, yy, s in iconMeat(g, x, yy, s) }
        tipY = y
        y += MS + 6
    }
    if e.sante < 0.5 { moodle(c, DRAGON_X, y, MS, e.sante < 0.2 ? MOOD_BAD4 : MOOD_BAD2) { g, x, yy, s in iconBandage(g, x, yy, s) }; y += MS + 6 }
    if e.stress >= 60 { moodle(c, DRAGON_X, y, MS, e.stress >= 80 ? MOOD_BAD3 : MOOD_BAD1) { g, x, yy, s in iconEye(g, x, yy, s) }; y += MS + 6 }
    // 4. bon moodle : lien fort (vert)
    moodle(c, DRAGON_X, y, MS, MOOD_GOOD) { g, x, yy, s in iconHeart(g, x, yy, s) }
    y += MS
    var r = CGRect(x: DRAGON_X - 16, y: MOOD_Y - SMALL.lineH - 3, width: PLAYER_X + MS - DRAGON_X + 16, height: y - MOOD_Y + SMALL.lineH + 3)
    if tip, let ty2 = tipY {
        r = r.union(tooltip(c, DRAGON_X - 24, ty2 + 4, "Suie est affamé", ["Il ne crache plus de feu", "et refuse de décoller.", "Pose-toi et nourris-le."]))
    }
    return r
}
// légende : tous les moodles du dragon
func legendeMoodles(_ c: Canvas, _ x: CGFloat, _ y: CGFloat) {
    let items: [(String, C, (CGContext, CGFloat, CGFloat, CGFloat) -> Void)] = [
        ("Suie, feu", MOOD_NEUTRAL, { g, x, y, s in iconDragonHead(g, x, y, s) }),
        ("Fidèle", MOOD_GOOD, { g, x, y, s in iconHeart(g, x, y, s) }),
        ("Essoufflé", MOOD_BAD2, { g, x, y, s in iconWing(g, x, y, s) }),
        ("Affamé", MOOD_BAD4, { g, x, y, s in iconMeat(g, x, y, s) }),
        ("Blessé", MOOD_BAD2, { g, x, y, s in iconBandage(g, x, y, s) }),
        ("Nerveux", MOOD_BAD1, { g, x, y, s in iconEye(g, x, y, s) }),
    ]
    for (i, it) in items.enumerated() {
        let xx = x + CGFloat(i) * 92
        moodle(c, xx + 22, y, MS, it.1, it.2)
        c.textCentre(it.0, xx + 46, y + MS + 4, sys(14), C(0.85, 0.85, 0.82))
    }
}
