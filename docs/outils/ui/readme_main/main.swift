// Images du README, section « S'occuper de ton dragon » : la fiche du dragon (B) et ses moodles (C) avec la ligne
// au-dessus du cavalier (A), sur un fond neutre (jamais une capture de joueur). Tout vient du mod : textes de
// Translate/FR/IG_UI.json, icônes de media/ui/DragonBloodline/Moodles/48 (style « Écailles », fond teinté comme le
// fait DBL_Moodles.lua), image 2D du dragon pour l'avatar, couleurs des barres de DBL_Care.lua (Care.TONES),
// mise en page de DBL_Care.lua (fiche) et DBL_Moodles.lua (colonne, onglet des charges, flèche, bulle).
//   cd docs/outils/ui && swiftc -O base.swift ui.swift fiche.swift jauges.swift icones.swift readme_main/main.swift \
//       -o /tmp/dbl_readme && /tmp/dbl_readme
// Sortie : docs/images/soins_fiche.png et docs/images/soins_moodles.png (ou DBL_README_OUT).
// Version anglaise (README anglais, 0.6.1) : DBL_README_LANG=EN → textes de Translate/EN, soins_fiche.en.png et
// soins_moodles.en.png. Sans DBL_README_LANG : français, images identiques à celles d'avant.
import AppKit

let OUTR = ENV["DBL_README_OUT"] ?? (REPO + "/docs/images")
let LANG = ENV["DBL_README_LANG"] ?? "FR"
let SUFFIX = LANG == "FR" ? "" : "." + LANG.lowercased()
// textes écrits par le jeu lui-même (boutons de la fiche : ContextMenu_RenameBag, ContextMenu_Feed du jeu) et légendes
let FIXED: [String: [String: String]] = [
    "FR": ["rename": "Renommer", "feed": "Nourrir", "inflight": "En vol, à bout de souffle et affamé (taille réelle) :",
           "above": "Au-dessus du cavalier :"],
    "EN": ["rename": "Rename", "feed": "Feed", "inflight": "In flight, spent and starving (actual size):",
           "above": "Above the rider:"],
]
func FX(_ k: String) -> String { FIXED[LANG]?[k] ?? FIXED["FR"]![k]! }
func savePNG2(_ img: CGImage, _ path: String) {
    try! NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}

// ---------------------------------------------------------------- textes du mod (getText : %1, %2 ; %% -> %)
let TR: [String: String] = {
    let data = try! Data(contentsOf: URL(fileURLWithPath: MOD + "/lua/shared/Translate/" + LANG + "/IG_UI.json"))
    return (try! JSONSerialization.jsonObject(with: data)) as! [String: String]
}()
func T(_ key: String, _ args: String...) -> String {
    guard var s = TR[key] else { fatalError("texte absent : " + key) }
    for (i, a) in args.enumerated() { s = s.replacingOccurrences(of: "%\(i + 1)", with: a) }
    return s.replacingOccurrences(of: "%%", with: "%")
}
func pctS(_ v: Double) -> String { T("IGUI_DBL_SheetPercent", String(Int((v * 100).rounded()))) }

// ---------------------------------------------------------------- le dragon montré (état choisi pour voir les trois couleurs)
// Suie, Noir de gouffre (Massif des gouffres), lien 62, faim 0,62 (a faim), santé 0,85, stress 45, endurance 0,8,
// souffle 2/3, lu par un cavalier de niveau 5 (chiffres, crans des paliers et caractère de la robe).
let NAME = T("IGUI_DBL_DragonName2"), ROBE = T("IGUI_DBL_Robe_N"), SHAPE = T("IGUI_DBL_Shape_massif")
let BOND = 62.0, HUNGER = 0.62, HEALTH = 0.85, STRESS = 45.0, STAMINA = 0.8, CHARGES = 2, CHARGES_MAX = 3, LEVEL = 5

// Couleurs des barres (DBL_Care.lua, Care.TONES = ISHutchUI)
let TONE: [String: C] = ["ok": C(0, 0.6, 0, 0.7), "warn": C(1, 0.3, 0, 0.7), "bad": C(1, 0, 0, 0.7)]
let FIRE = C(1, 0.62, 0.12, 0.8)

func word(_ v: Double, _ steps: [(Double, String)]) -> String {
    for (lim, k) in steps where v < lim { return T(k) }
    return T(steps.last!.1)
}
// mêmes seuils que Dragon.sheetData (DBL_Dragon.lua)
struct Bar { let label: String; let frac: Double; let tone: String; let text: String; let ticks: [Double] }
let bars: [Bar] = [
    Bar(label: T("IGUI_DBL_Bar_Bond"), frac: BOND / 100, tone: BOND < 20 ? "bad" : BOND < 40 ? "warn" : "ok",
        text: word(BOND, [(20, "IGUI_DBL_Bond_Wary"), (40, "IGUI_DBL_Bond_Familiar"), (60, "IGUI_DBL_Bond_Attached"),
                          (80, "IGUI_DBL_Bond_Loyal"), (101, "IGUI_DBL_Bond_Inseparable")]) + "  " + String(Int(BOND)),
        ticks: [0.2, 0.4, 0.6, 0.8]),
    Bar(label: T("IGUI_DBL_Bar_Satiety"), frac: 1 - HUNGER, tone: HUNGER > 0.8 ? "bad" : HUNGER > 0.5 ? "warn" : "ok",
        text: word(HUNGER, [(0.25, "IGUI_DBL_Hunger_Full"), (0.5 + 1e-9, "IGUI_DBL_Hunger_Peckish"),
                            (0.8 + 1e-9, "IGUI_DBL_Hunger_Hungry"), (2, "IGUI_DBL_Hunger_Starving")]) + "  " + pctS(1 - HUNGER),
        ticks: [0.2, 0.5]),
    Bar(label: T("IGUI_DBL_Bar_Health"), frac: HEALTH, tone: HEALTH < 0.2 ? "bad" : HEALTH < 0.5 ? "warn" : "ok",
        text: word(HEALTH, [(0.2, "IGUI_DBL_Health_Bad"), (0.5, "IGUI_DBL_Health_Hurt"), (0.8, "IGUI_DBL_Health_Scratched"),
                            (2, "IGUI_DBL_Health_Fine")]) + "  " + pctS(HEALTH), ticks: [0.5]),
    Bar(label: T("IGUI_DBL_Bar_Calm"), frac: 1 - STRESS / 100, tone: STRESS > 80 ? "bad" : STRESS > 60 ? "warn" : "ok",
        text: word(STRESS, [(30, "IGUI_DBL_Mood_Calm"), (60 + 1e-9, "IGUI_DBL_Mood_Uneasy"), (80 + 1e-9, "IGUI_DBL_Mood_Nervous"),
                            (101, "IGUI_DBL_Mood_Frantic")]) + "  " + pctS(1 - STRESS / 100), ticks: [0.2, 0.4]),
    Bar(label: T("IGUI_DBL_Bar_Stamina"), frac: STAMINA, tone: STAMINA <= 0.25 ? "bad" : STAMINA < 0.5 ? "warn" : "ok",
        text: T(STAMINA <= 0.25 ? "IGUI_DBL_Stamina_Spent" : STAMINA < 0.5 ? "IGUI_DBL_Stamina_VeryWinded"
                : STAMINA < 0.75 ? "IGUI_DBL_Stamina_Winded" : "IGUI_DBL_Stamina_Rested") + "  " + pctS(STAMINA),
        ticks: [0.25, 0.3]),
]

// ---------------------------------------------------------------- 1. la fiche (DBL_Care.lua : S:prerender, S:render)
enum Line { case text(String, String), bar(Bar), breath }
var lines: [Line] = [.text(T("IGUI_DBL_Bar_Robe"), ROBE), .text(T("IGUI_DBL_Bar_Shape"), SHAPE)]
for b in bars { lines.append(.bar(b)) }
lines.append(.breath)
lines.append(.text(T("IGUI_DBL_Bar_Rider"), T("IGUI_DBL_Bar_RiderLevel", String(LEVEL))))
lines.append(.text(T("IGUI_DBL_Bar_Temper"), T("IGUI_DBL_Temper_moody")))
func labelOf(_ l: Line) -> String {
    switch l { case .text(let a, _): return a; case .bar(let b): return b.label; case .breath: return T("IGUI_DBL_Bar_Breath") }
}
let M = 24                                           // marge autour de la fenêtre (fond neutre)
let avX: CGFloat = 25, avY = TH + 10
var labW: CGFloat = 0
for l in lines { labW = max(labW, textW(labelOf(l), SMALL)) }
let xOff = (avX + AV_W + 37 + labW).rounded()
let btnX = xOff + BAR_W + 20
let winW = max(680, btnX + 70 + 10)
let rowsH = CGFloat(lines.count) * (SMALL.lineH + 4)
let winH = max(avY + AV_H + 30, avY + MEDIUM.lineH + 10 + rowsH + 30)
let fc = Canvas(Int(winW) + 2 * M, Int(winH) + 2 * M, fill: FOND_NEUTRE)
let x0 = CGFloat(M), y0 = CGFloat(M)
collapsableWindow(fc, x0, y0, winW, winH)
avatar(fc, x0 + avX, y0 + avY)
let nx = x0 + avX + AV_W + 30
fc.text(NAME, nx, y0 + avY, MEDIUM, WHITE)
fc.rect(nx, y0 + avY + MEDIUM.lineH, textW(NAME, MEDIUM) + 2, 1, BORDER)
gameButton(fc, x0 + btnX, y0 + avY + 4, FX("rename"))
var y = y0 + avY + MEDIUM.lineH + 10
let bx = x0 + xOff + 10
for l in lines {
    fc.textRight(labelOf(l), x0 + xOff, y, SMALL, WHITE)
    switch l {
    case .text(_, let v):
        fc.text(v, bx, y, SMALL, VALUE)
    case .bar(let b):
        progressBar(fc, bx, y, BAR_W, SMALL.lineH, CGFloat(b.frac), TONE[b.tone]!)
        for t in b.ticks {
            let tx = (bx + BAR_W * CGFloat(t)).rounded()
            fc.rect(tx, y, 1, 4, C(1, 1, 1, 0.7)); fc.rect(tx, y + SMALL.lineH - 4, 1, 4, C(1, 1, 1, 0.7))
        }
        fc.text(b.text, bx + 7, y, SMALL, WHITE)
        if b.label == T("IGUI_DBL_Bar_Satiety") { gameButton(fc, x0 + btnX, y, FX("feed")) }
    case .breath:
        let cw = ((BAR_W - 4 * CGFloat(CHARGES_MAX - 1)) / CGFloat(CHARGES_MAX)).rounded(.down)
        for k in 0..<CHARGES_MAX { progressBar(fc, bx + CGFloat(k) * (cw + 4), y, cw, SMALL.lineH, k < CHARGES ? 1 : 0, FIRE) }
        fc.text("\(CHARGES) / \(CHARGES_MAX)", bx + 7, y, SMALL, WHITE)
    }
    y += SMALL.lineH + 4
}
try? FileManager.default.createDirectory(atPath: OUTR, withIntermediateDirectories: true)
savePNG2(fc.makeImage(), OUTR + "/soins_fiche" + SUFFIX + ".png")

// ---------------------------------------------------------------- 2. moodles du mod (3 couches : fond teinté, cadre, motif)
let DIR = MOD + "/ui/DragonBloodline/Moodles/48"
// DBL_Moodles.lua : M.TONES et M.HEAD
let MTONE: [String: (CGFloat, CGFloat, CGFloat)] = ["neutral": (0.33, 0.31, 0.30), "good": (0.36, 0.59, 0.23),
    "bad1": (0.83, 0.67, 0.20), "bad2": (0.78, 0.51, 0.11), "bad3": (0.75, 0.26, 0.13), "bad4": (0.51, 0.09, 0.08)]
let HEADT: [String: (CGFloat, CGFloat, CGFloat)] = ["R": (0.61, 0.27, 0.17), "N": (0.27, 0.25, 0.24), "G": (0.38, 0.42, 0.48),
                                                    "P": (0.70, 0.67, 0.61)]
// drawTextureScaled(t, x, y, w, h, a, r, g, b) : la couleur multiplie la texture
func tinted(_ img: CGImage, _ t: (CGFloat, CGFloat, CGFloat)) -> CGImage {
    let w = img.width, h = img.height
    let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: SRGB,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))
    let p = ctx.data!.bindMemory(to: UInt8.self, capacity: w * h * 4)
    for i in 0..<(w * h) {
        p[i * 4] = UInt8(CGFloat(p[i * 4]) * t.0); p[i * 4 + 1] = UInt8(CGFloat(p[i * 4 + 1]) * t.1)
        p[i * 4 + 2] = UInt8(CGFloat(p[i * 4 + 2]) * t.2)
    }
    return ctx.makeImage()!
}
let FOND_M = loadImage(DIR + "/DBL_MoodleFond.png"), CADRE_M = loadImage(DIR + "/DBL_MoodleCadre.png")
func moodleImg(_ file: String, _ tone: (CGFloat, CGFloat, CGFloat)) -> CGImage {
    let c = Canvas(48, 48)
    c.image(tinted(FOND_M, tone), CGRect(x: 0, y: 0, width: 48, height: 48))
    c.image(CADRE_M, CGRect(x: 0, y: 0, width: 48, height: 48))
    c.image(loadImage(DIR + "/" + file), CGRect(x: 0, y: 0, width: 48, height: 48))
    return c.makeImage()
}
func title(_ key: String) -> String { T(key).components(separatedBy: " / ")[0] }
// les huit icônes, à l'état où on les voit le plus (ordre de la colonne)
let icons: [(String, String, String)] = [
    ("DBL_Moodle_tete_N.png", "neutral", T("IGUI_DBL_Bar_Breath")),
    ("DBL_Moodle_endurance.png", "bad2", title("IGUI_DBL_Moodle_Stamina_2")),
    ("DBL_Moodle_faim.png", "bad4", title("IGUI_DBL_Moodle_Hunger_2")),
    ("DBL_Moodle_blesse.png", "bad2", title("IGUI_DBL_Moodle_Hurt_1")),
    ("DBL_Moodle_nerveux.png", "bad1", title("IGUI_DBL_Moodle_Nervous")),
    ("DBL_Moodle_trop_nerveux.png", "bad3", title("IGUI_DBL_Moodle_TooNervous")),
    ("DBL_Moodle_lien.png", "good", title("IGUI_DBL_Moodle_Bond_Loyal")),
    ("DBL_Moodle_nid.png", "bad4", title("IGUI_DBL_Moodle_Fled").replacingOccurrences(of: " (%1 h)", with: "")),
]
let PT3 = C.px(234, 232, 224), PS3 = C.px(172, 172, 162)
let MW = 1060, MH = 470
let mc = Canvas(MW, MH, fill: FOND_NEUTRE)
// a) les huit icônes agrandies × 2 avec leur nom
for (i, (file, tone, name)) in icons.enumerated() {
    let x = 24 + CGFloat(i) * 128
    let img = moodleImg(file, file.hasPrefix("DBL_Moodle_tete") ? HEADT["N"]! : MTONE[tone]!)
    mc.image(img, CGRect(x: x + 16, y: 20, width: 96, height: 96), nearest: true)
    mc.textCentre(name, x + 64, 124, sys(13), PT3)
}
// b) la colonne en vol, taille réelle (interface 1x, moodles de 48 px) : dragon essoufflé et affamé, bulle d'aide
func column(_ c: Canvas, _ colX: CGFloat, _ topY: CGFloat) {
    let ms: CGFloat = 48, step = ms + (ms / 8).rounded(.down), fh = SMALL.lineH
    c.textShadow(NAME, (colX + ms / 2 - textW(NAME, SMALL) / 2).rounded(), topY - fh - 3, SMALL, PARCH.al(0.9))
    let list: [(String, String, String)] = [("DBL_Moodle_tete_N.png", "neutral", ""), ("DBL_Moodle_endurance.png", "bad3", ""),
                                            ("DBL_Moodle_faim.png", "bad4", "IGUI_DBL_Moodle_Hunger_2"), ("DBL_Moodle_lien.png", "good", "")]
    var tipY: CGFloat = 0
    for (k, (file, tone, tip)) in list.enumerated() {
        let yy = topY + CGFloat(k) * step
        c.image(moodleImg(file, k == 0 ? HEADT["N"]! : MTONE[tone]!), CGRect(x: colX, y: yy, width: ms, height: ms))
        if k == 0 {                                   // onglet des charges : « 0/3 » grisé, il ne crache plus de feu
            let txt = "0/\(CHARGES_MAX)", tw = textW(txt, SMALL) + 8, tx = colX + ms - tw + 10, ty = yy + ms - 14
            c.rect(tx, ty, tw, fh, C(0, 0, 0, 0.8)); c.border(tx, ty, tw, fh, C(0.4, 0.4, 0.4))
            c.text(txt, tx + 4, ty, SMALL, C(0.6, 0.6, 0.6))
        }
        if tip != "" { tipY = yy; c.rect(colX - 14, yy + ms / 2 - 2, 10, 5, C(0.9, 0.24, 0.16)) }   // flèche : il vient d'empirer
    }
    // bulle (DBL_Moodles.lua : titre blanc, lignes grises d'environ 28 caractères, 24 px à gauche de la colonne)
    let parts = T("IGUI_DBL_Moodle_Hunger_2").components(separatedBy: " / ")
    var out: [String] = [], cur = ""
    for w in parts[1].split(separator: " ").map(String.init) {
        if !cur.isEmpty && cur.count + 1 + w.count > 28 { out.append(cur); cur = w } else { cur = cur.isEmpty ? w : cur + " " + w }
    }
    if !cur.isEmpty { out.append(cur) }
    var w = textW(parts[0], SMALL)
    for l in out { w = max(w, textW(l, SMALL)) }
    w += 16
    let h = CGFloat(out.count + 1) * fh + 10, bxx = colX - 24 - w, by = tipY + 4
    c.rect(bxx, by, w, h, C(0, 0, 0, 0.75))
    c.text(parts[0], bxx + 8, by + 5, SMALL, WHITE)
    for (k, l) in out.enumerated() { c.text(l, bxx + 8, by + 5 + CGFloat(k + 1) * fh, SMALL, C(0.8, 0.8, 0.8)) }
}
mc.text(FX("inflight"), 24, 182, sys(14, bold: true), PS3)
column(mc, 250, 236)
// c) la ligne au-dessus du cavalier (DBL_Ride.drawLabel) : parchemin, rouge orangé pour ce qui est grave
let pieces: [(String, Bool)] = [(T("IGUI_DBL_LabelName", NAME, ROBE), false), (T("IGUI_DBL_LabelStamina", "18"), true),
                                (T("IGUI_DBL_LabelNoFire"), true), (T("IGUI_DBL_LabelStarving"), true)]
var lx: CGFloat = 480
let ly: CGFloat = 300
mc.text(FX("above"), 480, 182, sys(14, bold: true), PS3)
for (k, (s, alert)) in pieces.enumerated() {
    if k > 0 { mc.textShadow("  -  ", lx, ly, SMALL, PARCH.al(0.9)); lx += textW("  -  ", SMALL) }
    mc.textShadow(s, lx, ly, SMALL, (alert ? PARCH_ALERT : PARCH).al(0.9)); lx += textW(s, SMALL)
}
savePNG2(mc.makeImage(), OUTR + "/soins_moodles" + SUFFIX + ".png")
print("README : soins_fiche\(SUFFIX).png \(fc.w)x\(fc.h), soins_moodles\(SUFFIX).png \(MW)x\(MH) dans " + OUTR)
