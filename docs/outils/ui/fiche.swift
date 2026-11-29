// Fiche du dragon : versions A (comme ISAnimalUI), B (avec barres), C (page du carnet du nid).
import AppKit

struct Dragon {
    var name = "Suie", robe = "Noir de gouffre", forme = "Massif des gouffres"
    var lien = 62, faim = 0.4, sante = 0.85, stress = 45, endurance = 80, charges = 2, chargesMax = 3
    var tired = false
}
// ---------------------------------------------------------------- mots (proposés ; textes du jeu quand ils existent)
func motLien(_ l: Int) -> String { l < 20 ? "Méfiant" : l < 40 ? "Hésitant" : l < 60 ? "Attaché" : l < 80 ? "Fidèle" : "Inséparable" }
func motFaim(_ f: Double) -> String { f < 0.25 ? "Repu" : f < 0.5 ? "Bien nourri" : f < 0.8 ? "A faim" : "Affamé" }        // IGUI_Animal_WellFed / Starving
func motSante(_ s: Double) -> String { s >= 0.75 ? "En bonne santé" : s >= 0.5 ? "Pas très en forme" : s >= 0.2 ? "Blessé" : "Mal en point" }
func motHumeur(_ st: Int) -> String { st < 30 ? "Calme" : st < 60 ? "Troublé" : st < 80 ? "Nerveux" : "Trop nerveux" }          // IGUI_Animal_Calm / Unnerved
func motEndurance(_ e: Int, _ tired: Bool) -> String {
    if tired { return "Épuisé" }
    return e >= 75 ? "Reposé" : e >= 50 ? "Essoufflé" : e >= 25 ? "Très essoufflé" : "À bout de souffle"                 // Moodles_Endurance_lvl*
}
let CARACTERE_N = "Ombrageux : s'énerve vite, à l'aise la nuit"
func pct(_ x: Double) -> String { "\(Int((x * 100).rounded())) %" }

// ---------------------------------------------------------------- avatar (image 2D du mod à la place de l'avatar 3D)
let AV_W: CGFloat = 220, AV_H: CGFloat = 140
let SPRITE = loadImage(MOD + "/textures/DragonBloodline/massif/DBL_idle_1_0.png")
let SPRITE_BOX = alphaBox(SPRITE)
func drawSpriteFit(_ c: Canvas, _ img: CGImage, _ box: CGRect, _ r: CGRect, pad: CGFloat = 6) {
    let sub = cropImage(img, box)
    let k = min((r.width - 2 * pad) / box.width, (r.height - 2 * pad) / box.height)
    let w = box.width * k, h = box.height * k
    c.image(sub, CGRect(x: r.minX + (r.width - w) / 2, y: r.maxY - pad - h, width: w, height: h))
}
func avatar(_ c: Canvas, _ x: CGFloat, _ y: CGFloat) {
    c.border(x - 2, y - 2, AV_W + 4, AV_H + 4, C(0.3, 0.3, 0.3))
    c.image(avatarGrad, CGRect(x: x, y: y, width: AV_W, height: AV_H))
    drawSpriteFit(c, SPRITE, SPRITE_BOX, CGRect(x: x, y: y, width: AV_W, height: AV_H))
}

// ---------------------------------------------------------------- A : comme la fiche des animaux du jeu
struct Row { let label: String; let value: String; var alert = false }
func rowsA(_ d: Dragon, _ lvl: Int) -> [Row] {
    let n = lvl >= 3
    var r: [Row] = [Row(label: "Robe", value: d.robe), Row(label: "Forme", value: d.forme)]
    var lien = motLien(d.lien)
    if n { lien += " (\(d.lien)/100)" }
    if lvl >= 5 { lien += " : accepte un passager" }
    r.append(Row(label: "Lien", value: lien, alert: d.lien < 20))
    r.append(Row(label: "Faim", value: motFaim(d.faim) + (n ? " (\(pct(d.faim)))" : ""), alert: d.faim >= 0.8))
    r.append(Row(label: "Santé", value: motSante(d.sante) + (n ? " (\(pct(d.sante)))" : ""), alert: d.sante < 0.5))
    r.append(Row(label: "Humeur", value: motHumeur(d.stress) + (n ? " (\(d.stress)/100)" : ""), alert: d.stress >= 80))
    r.append(Row(label: "Endurance", value: motEndurance(d.endurance, d.tired) + (n ? " (\(d.endurance) %)" : ""), alert: d.endurance < 25 || d.tired))
    r.append(Row(label: "Souffle", value: lvl < 2 ? "Pas encore pour toi (Dressage 2)" : "\(d.charges) charges sur \(d.chargesMax)"))
    r.append(Row(label: "Cavalier", value: "Dressage de dragon, niveau \(lvl)"))
    if lvl >= 5 { r.append(Row(label: "Caractère", value: CARACTERE_N)) }
    return r
}
// renvoie le rectangle de la fenêtre
@discardableResult
func ficheA(_ c: Canvas, _ x0: CGFloat, _ y0: CGFloat, _ d: Dragon, _ lvl: Int) -> CGRect {
    let rows = rowsA(d, lvl)
    let avX: CGFloat = 25, avY = TH + 10
    var labW: CGFloat = 0; for r in rows { labW = max(labW, textW(r.label, SMALL)) }
    let xOff = (avX + AV_W + 37 + labW).rounded()
    let btnOffset: CGFloat = 210                                     // ISAnimalUI.btnOffset
    let w = max(680, xOff + btnOffset + 70 + 10)
    var y = avY + MEDIUM.lineH + 10
    y += CGFloat(rows.count) * (SMALL.lineH + 4)
    let h = max(avY + AV_H + 30, y + 30)
    collapsableWindow(c, x0, y0, w, h)
    avatar(c, x0 + avX, y0 + avY)
    // nom souligné, police moyenne
    let nx = x0 + avX + AV_W + 30
    c.text(d.name, nx, y0 + avY, MEDIUM, WHITE)
    c.rect(nx, y0 + avY + MEDIUM.lineH, textW(d.name, MEDIUM) + 2, 1, BORDER)
    gameButton(c, x0 + xOff + btnOffset, y0 + avY + 4, "Renommer")
    y = y0 + avY + MEDIUM.lineH + 10
    for r in rows {
        c.textRight(r.label, x0 + xOff, y, SMALL, WHITE)
        c.text(r.value, x0 + xOff + 10, y, SMALL, r.alert ? ALERT : VALUE)
        if r.label == "Faim" { gameButton(c, x0 + xOff + btnOffset, y + 2, "Nourrir") }
        y += SMALL.lineH + 4
    }
    return CGRect(x: x0, y: y0, width: w, height: h)
}

// ---------------------------------------------------------------- B : la même avec des barres (ISHutchUI)
enum BarKind { case text(String), bar(Double, String, C, [Double]), fire(Int, Int, String, Bool) }
func colUp(_ f: Double, _ warn: Double, _ bad: Double) -> C { f < bad ? BAR_RED : f < warn ? BAR_ORANGE : BAR_GREEN }
func rowsB(_ d: Dragon, _ lvl: Int) -> [(String, BarKind)] {
    let n = lvl >= 3
    func q(_ f: Double) -> Double { n ? f : (f * 4).rounded() / 4 }       // niveau < 3 : par quarts, sans chiffres
    let ticks = lvl >= 5
    let lien = Double(d.lien) / 100, sat = 1 - d.faim, calme = 1 - Double(d.stress) / 100, end = Double(d.endurance) / 100
    var r: [(String, BarKind)] = [("Robe", .text(d.robe)), ("Forme", .text(d.forme))]
    r.append(("Lien", .bar(q(lien), motLien(d.lien) + (n ? "  \(d.lien)" : ""), colUp(lien, 0.4, 0.2), ticks ? [0.2, 0.4, 0.6, 0.8] : [])))
    r.append(("Satiété", .bar(q(sat), motFaim(d.faim) + (n ? "  \(pct(sat))" : ""), colUp(sat, 0.5, 0.2), ticks ? [0.2, 0.5] : [])))
    r.append(("Santé", .bar(q(d.sante), motSante(d.sante) + (n ? "  \(pct(d.sante))" : ""), colUp(d.sante, 0.5, 0.2), ticks ? [0.5] : [])))
    r.append(("Calme", .bar(q(calme), motHumeur(d.stress) + (n ? "  \(pct(calme))" : ""), colUp(calme, 0.4, 0.2), ticks ? [0.2, 0.4] : [])))
    r.append(("Endurance", .bar(q(end), motEndurance(d.endurance, d.tired) + (n ? "  \(d.endurance) %" : ""), colUp(end, 0.5, 0.25), ticks ? [0.25, 0.3] : [])))
    r.append(("Souffle", .fire(d.charges, d.chargesMax, lvl < 2 ? "pas encore pour toi" : "\(d.charges) / \(d.chargesMax)", lvl >= 2)))
    r.append(("Cavalier", .text("Dressage de dragon, niveau \(lvl)")))
    if lvl >= 5 { r.append(("Caractère", .text(CARACTERE_N))) }
    return r
}
let BAR_W: CGFloat = 200                                             // PROGRESS_WIDTH d'ISHutchUI
@discardableResult
func ficheB(_ c: Canvas, _ x0: CGFloat, _ y0: CGFloat, _ d: Dragon, _ lvl: Int) -> CGRect {
    let rows = rowsB(d, lvl)
    let avX: CGFloat = 25, avY = TH + 10
    var labW: CGFloat = 0; for r in rows { labW = max(labW, textW(r.0, SMALL)) }
    let xOff = (avX + AV_W + 37 + labW).rounded()
    let btnOffset: CGFloat = 220
    let w = max(680, xOff + btnOffset + 70 + 10)
    var y = avY + MEDIUM.lineH + 10 + CGFloat(rows.count) * (SMALL.lineH + 4)
    let h = max(avY + AV_H + 30, y + 30)
    collapsableWindow(c, x0, y0, w, h)
    avatar(c, x0 + avX, y0 + avY)
    let nx = x0 + avX + AV_W + 30
    c.text(d.name, nx, y0 + avY, MEDIUM, WHITE)
    c.rect(nx, y0 + avY + MEDIUM.lineH, textW(d.name, MEDIUM) + 2, 1, BORDER)
    gameButton(c, x0 + xOff + btnOffset, y0 + avY + 4, "Renommer")
    y = y0 + avY + MEDIUM.lineH + 10
    let bx = x0 + xOff + 10
    for (label, k) in rows {
        c.textRight(label, x0 + xOff, y, SMALL, WHITE)
        switch k {
        case .text(let v):
            c.text(v, bx, y, SMALL, VALUE)
        case .bar(let f, let t, let col, let ticks):
            progressBar(c, bx, y, BAR_W, SMALL.lineH, CGFloat(f), col)
            for tk in ticks { let tx = (bx + BAR_W * CGFloat(tk)).rounded(); c.rect(tx, y, 1, 4, C(1, 1, 1, 0.7)); c.rect(tx, y + SMALL.lineH - 4, 1, 4, C(1, 1, 1, 0.7)) }
            c.text(t, bx + 7, y, SMALL, WHITE)
        case .fire(let n, let m, let t, let on):
            let gap: CGFloat = 4, cw = ((BAR_W - gap * CGFloat(m - 1)) / CGFloat(m)).rounded(.down)
            if !on { progressBar(c, bx, y, BAR_W, SMALL.lineH, 0, BAR_FIRE) }
            else { for i in 0..<m {
                let cx = bx + CGFloat(i) * (cw + gap)
                progressBar(c, cx, y, cw, SMALL.lineH, i < n ? 1 : 0, BAR_FIRE)
            } }
            c.text(t, bx + 7, y, SMALL, on ? WHITE : VALUE)
        }
        if label == "Satiété" { gameButton(c, x0 + xOff + btnOffset, y, "Nourrir") }
        y += SMALL.lineH + 4
    }
    return CGRect(x: x0, y: y0, width: w, height: h)
}

// ---------------------------------------------------------------- C : page du carnet du nid (fenêtre des imprimés)
// Même papier que le Carnet du nid du mod (Print_Media.json : cadre 0,30/0,27/0,22, papier 0,90/0,88/0,80, marge
// rouge à x 52, encre 0,16 à 90 %, police SdfCaveat). Le croquis vient de l'image 2D du mod.
func inkSketch(_ img: CGImage, _ box: CGRect, _ w: Int, _ h: Int) -> CGImage {
    let c = Canvas(w, h, fill: WHITE)
    drawSpriteFit(c, img, box, CGRect(x: 0, y: 0, width: w, height: h), pad: 3)
    let bi = c.ctx.bytesPerRow
    let d = c.ctx.data!.bindMemory(to: UInt8.self, capacity: bi * h)
    var v = [Double](repeating: 1, count: w * h)
    for y in 0..<h { for x in 0..<w { let i = y * bi + x * 4
        v[y * w + x] = (0.299 * Double(d[i]) + 0.587 * Double(d[i + 1]) + 0.114 * Double(d[i + 2])) / 255 } }
    let out = Canvas(w, h)
    let bo = out.ctx.bytesPerRow
    let o = out.ctx.data!.bindMemory(to: UInt8.self, capacity: bo * h)
    for y in 1..<(h - 1) {
        for x in 1..<(w - 1) {
            func V(_ dx: Int, _ dy: Int) -> Double { v[(y + dy) * w + x + dx] }
            let gx = V(1, -1) + 2 * V(1, 0) + V(1, 1) - V(-1, -1) - 2 * V(-1, 0) - V(-1, 1)
            let gy = V(-1, 1) + 2 * V(0, 1) + V(1, 1) - V(-1, -1) - 2 * V(0, -1) - V(1, -1)
            let e = min(1, sqrt(gx * gx + gy * gy) * 1.5)
            let shade = max(0, min(1, (1 - V(0, 0)) - 0.25)) * 0.42
            // hachures légères dans les ombres
            let hatch = ((x + y) % 4 == 0) ? max(0, (1 - V(0, 0)) - 0.55) * 0.9 : 0
            let a = min(1, e * 0.95 + shade + hatch)
            let p = y * bo + x * 4
            o[p] = UInt8(58 * a); o[p + 1] = UInt8(44 * a); o[p + 2] = UInt8(36 * a); o[p + 3] = UInt8(255 * a)   // prémultiplié
        }
    }
    return out.makeImage()
}
let SKETCH = inkSketch(SPRITE, SPRITE_BOX, 184, 108)
let INK = C(0.16, 0.16, 0.16, 0.9), PENCIL = C(0.33, 0.34, 0.40, 0.85), RED_INK = C(0.62, 0.12, 0.10, 0.9)

func stains(_ c: Canvas, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
    var seed: UInt64 = 12345
    func rnd() -> CGFloat { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return CGFloat((seed >> 33) % 10000) / 10000 }
    for _ in 0..<7 {
        let cx = x + rnd() * w, cy = y + rnd() * h, big = 10 + rnd() * 26
        for _ in 0..<9 {
            let r = big * (0.4 + rnd() * 0.7), ox = (rnd() - 0.5) * big * 1.6, oy = (rnd() - 0.5) * big * 1.2
            c.ctx.setFillColor(C(0.55, 0.40, 0.22, 0.018 + rnd() * 0.02).cg)
            c.ctx.fillEllipse(in: CGRect(x: cx + ox - r, y: cy + oy - r * 0.8, width: 2 * r, height: 1.6 * r))
        }
    }
    c.ctx.setStrokeColor(C(0.45, 0.32, 0.18, 0.10).cg); c.ctx.setLineWidth(3)
    c.ctx.strokeEllipse(in: CGRect(x: x + w * 0.62, y: y + h * 0.80, width: 92, height: 80))   // trace de tasse
}
struct Entry { let label: String; let text: String; let margin: String; var strike: String? = nil; var red = false }
func entriesC(_ d: Dragon, _ lvl: Int) -> [Entry] {
    if lvl < 3 {
        return [
            Entry(label: "Lien", text: "il me suit. Je crois qu'il m'aime bien.", margin: ""),
            Entry(label: "Ventre", text: "ça a l'air d'aller.", margin: ""),
            Entry(label: "Santé", text: "il a l'air en forme.", margin: ""),
            Entry(label: "Humeur", text: "il a peur ? Non : il gronde. Pas content.", margin: "", strike: "il a peur ?"),
            Entry(label: "Souffle", text: "il ne crache pas pour moi. Pas encore.", margin: ""),
            Entry(label: "Moi", text: "je débute (Dressage 1).", margin: ""),
        ]
    }
    var e = [
        Entry(label: "Lien", text: "fidèle. Il vient au premier sifflet." + (lvl >= 5 ? " Il prend un passager. À 80, il viendra de plus loin." : ""), margin: "\(d.lien)"),
        Entry(label: "Ventre", text: "mangé hier soir, ça tient.", margin: "4/10"),
        Entry(label: "Santé", text: "une écaille fendue au flanc, rien de grave.", margin: "85"),
        Entry(label: "Humeur", text: "troublé, il gronde si les morts approchent.", margin: "\(d.stress)"),
        Entry(label: "Souffle", text: "endurance 80, encore 2 feux sur 3.", margin: "2/3"),
        Entry(label: "Moi", text: "Dressage de dragon, niveau \(lvl).", margin: ""),
    ]
    if lvl >= 5 {
        e.append(Entry(label: "Caractère", text: "ombrageux. Nerveux le jour, tranquille la nuit : le sortir après le coucher du soleil.", margin: "", red: true))
    }
    return e
}
let PAGE_W: CGFloat = 500, PAGE_H: CGFloat = 580
func carnetPage(_ c: Canvas, _ x: CGFloat, _ y: CGFloat, _ d: Dragon, _ lvl: Int) {
    let w = PAGE_W, h = PAGE_H
    c.rect(x, y, w, h, C(0.30, 0.27, 0.22))
    c.rect(x + 4, y + 4, w - 8, h - 8, C(0.90, 0.88, 0.80))
    stains(c, x + 4, y + 4, w - 8, h - 8)
    c.rect(x + 52, y + 4, 2, h - 8, C(0.80, 0.35, 0.35, 0.6))
    // croquis et légende
    c.image(SKETCH, CGRect(x: x + w - 14 - 184, y: y + 24, width: 184, height: 108))
    c.text(lvl < 3 ? "le premier soir" : "croqué au nid", x + w - 14 - 128, y + 134, hand(15), PENCIL)
    // titre
    c.text(d.name, x + 64, y + 30, hand(38), INK)
    c.rect(x + 64, y + 30 + 46, textW(d.name, hand(38)) + 10, 2, C(0.16, 0.16, 0.16, 0.7))
    c.text(lvl < 3 ? "un noir, un gros" : "noir de gouffre, massif", x + 64, y + 86, hand(19), INK)
    // entrées
    let f = hand(18), lf = hand(19)
    var yy = y + 176
    let tx = x + 64, tw = w - 64 - 26
    for e in entriesC(d, lvl) {
        let lab = e.label + " : "
        let lw = textW(lab, lf)
        c.text(lab, tx, yy, lf, e.red ? RED_INK : INK)
        if !e.margin.isEmpty { c.textRight(e.margin, x + 48, yy + 2, hand(17), PENCIL) }
        // première ligne après l'étiquette, la suite sous l'étiquette
        var first = "", rest = ""
        var words = e.text.split(separator: " ").map(String.init)
        while !words.isEmpty {
            let t = first.isEmpty ? words[0] : first + " " + words[0]
            if textW(t, f) > tw - lw { break }
            first = t; words.removeFirst()
        }
        rest = words.joined(separator: " ")
        c.text(first, tx + lw, yy + 1, f, e.red ? RED_INK : INK)
        if let s = e.strike, first.hasPrefix(s) {
            let sw = textW(s, f)
            c.ctx.setStrokeColor(INK.cg); c.ctx.setLineWidth(1.6)
            c.ctx.move(to: CGPoint(x: tx + lw - 2, y: yy + 14)); c.ctx.addLine(to: CGPoint(x: tx + lw + sw + 2, y: yy + 11)); c.ctx.strokePath()
        }
        yy += 26
        if !rest.isEmpty { yy += c.para(rest, tx + 14, yy + 1, tw - 14, f, e.red ? RED_INK : INK, lineH: 25) }
        yy += 8
    }
    // pied de page : rappel des gestes (menu clic droit sur le dragon)
    let foot = lvl < 3 ? "Viande crue ou cuite. Lui parler doucement." : "Nourrir : viande crue ou cuite (1 kg = 1/10 de faim).\nCaresser : une fois par heure."
    c.para(foot, tx, y + h - 64, tw, hand(16), PENCIL, lineH: 21)
}
// fenêtre des imprimés du jeu (PZAPI UI.PrintMedia : barre de 20, corps sombre, boutons du bas 40, bas 9)
@discardableResult
func ficheC(_ c: Canvas, _ x0: CGFloat, _ y0: CGFloat, _ d: Dragon, _ lvl: Int) -> CGRect {
    let w = PAGE_W + 40, barH: CGFloat = 20, bottom: CGFloat = 40, foot: CGFloat = 9
    let h = barH + 20 + PAGE_H + 12 + bottom + foot
    c.rect(x0, y0, w, h, C(0, 0, 0, 0.85))
    c.image(titleGrad, CGRect(x: x0, y: y0, width: w, height: barH))
    c.border(x0, y0, w, barH, BORDER)
    c.textCentre("Suie - carnet du nid", x0 + w / 2, y0 + 1, SMALL, WHITE)
    btnClose(c, x0 + 2, y0 + 1)
    btnCollapse(c, x0 + w - 20, y0 + 1)
    carnetPage(c, x0 + 20, y0 + barH + 20, d, lvl)
    // boutons du bas : « texte seul » (carnet) comme les imprimés du jeu
    let by = y0 + barH + 20 + PAGE_H + 12
    let bx = x0 + w - 6 - 36
    c.border(bx, by + 2, 36, 36, C(1, 1, 1, 0.25))
    let g = c.ctx
    g.setFillColor(C.px(40, 36, 34).cg); g.fill(CGRect(x: bx + 8, y: by + 8, width: 20, height: 24))
    g.setFillColor(C.px(226, 220, 200).cg); g.fill(CGRect(x: bx + 11, y: by + 10, width: 15, height: 20))
    g.setFillColor(C.px(200, 90, 40).cg); g.fill(CGRect(x: bx + 11, y: by + 10, width: 2, height: 20))
    c.text("texte seul", bx - 8 - textW("texte seul", SMALL), by + 10, SMALL, VALUE)
    c.image(titleGrad, CGRect(x: x0, y: y0 + h - foot, width: w, height: foot))
    c.border(x0, y0, w, h, BORDER)
    return CGRect(x: x0, y: y0, width: w, height: h)
}
