// Icônes des moodles du dragon : fichiers par style et par taille, planche de comparaison, maquette en jeu.
//   cd outils && swiftc -O base.swift ui.swift fiche.swift jauges.swift icones.swift icones_main/main.swift -o ../bin/icones && ../bin/icones
import AppKit

let OUTI = ROOT + "/icones"
let SW = 1920, SH = 1080
let SIZES = [32, 48, 64, 96, 128]
func savePNG(_ img: CGImage, _ path: String) {
    try! NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}
func nomAffiche(_ m: Motif) -> String { m.id == "tete" ? "Tête et charges" : m.nom }
func mkdir(_ p: String) { try? FileManager.default.createDirectory(atPath: p, withIntermediateDirectories: true) }
func scaleN(_ img: CGImage, _ k: Int) -> CGImage {
    let c = Canvas(img.width * k, img.height * k)
    c.image(img, CGRect(x: 0, y: 0, width: img.width * k, height: img.height * k), nearest: true)
    return c.makeImage()
}

// ---------------------------------------------------------------- 1. fichiers (couches séparées, comme le jeu)
for st in Style.allCases {
    for sz in SIZES {
        let dir = "\(OUTI)/\(st.rawValue)/\(sz)"
        mkdir(dir)
        let (f, fr) = fonds(st, sz)
        savePNG(f, dir + "/DBL_MoodleFond.png")
        savePNG(fr, dir + "/DBL_MoodleCadre.png")
        for m in MOTIFS where m.id != "tete" { savePNG(motifLayer(m, st, sz), dir + "/DBL_Moodle_\(m.id).png") }
        for r in ["R", "N", "G", "P"] { savePNG(motifLayer(motifTete(r), st, sz), dir + "/DBL_Moodle_tete_\(r).png") }
    }
}

// ---------------------------------------------------------------- 2. planche de comparaison
let PB2 = C.px(34, 35, 32), PT2 = C.px(234, 232, 224), PS2 = C.px(172, 172, 162), PA2 = C.px(242, 200, 140)
let PW2 = 1640
let pc = Canvas(PW2, 4200, fill: PB2)
var py: CGFloat = 28
func ptitle(_ t: String, _ size: CGFloat = 32) { pc.text(t, 28, py, sys(size, bold: true), PT2); py += size + 14 }
func ppara(_ t: String) { py += pc.para(t, 28, py, CGFloat(PW2) - 56, sys(15), PS2) + 4 }
func psection(_ t: String) { pc.rect(28, py, CGFloat(PW2) - 56, 1, C.px(80, 80, 74)); py += 14; pc.text(t, 28, py, sys(24, bold: true), PA2); py += 38 }

ptitle("Moodles du dragon : 3 styles d'icônes")
ppara("Huit icônes : la tête du dragon (toujours là, avec ses charges de souffle), le lien (fidèle en vert, méfiant en jaune), essoufflé, a faim / affamé, blessé, nerveux, trop nerveux pour être monté, au nid (blessé, il s'est enfui au Creux). Les fonds suivent les états du jeu : bon, jaune, orange, rouge, rouge sombre, plus un fond neutre pour la tête.")
ppara("Taille du jeu : 48 px avec la police 1x (19 px), 64 px avec la police 2x (26 px), si « Tailles des moodles » = « selon la police » ; le jeu a aussi 32, 80, 96 et 128 px. Agrandissements nets (pixels visibles). Chaque icône est faite de trois couches, comme les moodles du jeu : un fond blanc teinté par la couleur de l'état, un cadre et le motif.")
py += 6

// --- côte à côte : l'état typique de chaque icône
psection("Côte à côte, à l'état où on les verra le plus (48 px : agrandi × 2, puis taille réelle)")
let typique: [(Motif, EtatM)] = [(motifTete("N"), .neutre), (motifLien(), .bon), (motifEndurance(), .rouge), (motifFaim(), .sombre),
                                 (motifBlesse(), .orange), (motifNerveux(), .jaune), (motifTropNerveux(), .rouge), (motifNid(), .sombre)]
// légendes des colonnes
for (i, (m, _)) in typique.enumerated() {
    pc.para(nomAffiche(m), 260 + CGFloat(i) * 104, py, 98, sys(12), PS2, lineH: 15)
}
py += 34
for st in Style.allCases {
    pc.text(STYLE_NOM[st]!, 28, py + 36, sys(17, bold: true), PT2)
    for (i, (m, e)) in typique.enumerated() {
        pc.image(scaleN(icone(m, st, e, 48), 2), CGRect(x: 260 + CGFloat(i) * 104, y: py, width: 96, height: 96), nearest: true)
        pc.image(icone(m, st, e, 48), CGRect(x: 1124 + CGFloat(i) * 60, y: py + 24, width: 48, height: 48), nearest: true)
    }
    py += 112
}
pc.text("taille réelle →", 1124, py - 8, sys(12), PS2)
py += 14

// --- détail de chaque style
let notes: [Style: [String]] = [
    .jeu: ["Comme les moodles B42 : disque, anneau sombre puis gris (mesurés), fond blanc légèrement plus sombre en bas, teinté par l'état ; motif peint avec un contour brun, petit dégradé et reflet. En jeu, le fond et le cadre peuvent être ceux du jeu (media/ui/Moodles/<taille>/_Moodles_BGsolid.png et _Moodles_BGoutline.png, teintés par drawTexture) : seuls les motifs sont à fournir.",
           "Pour : rien ne détonne, le joueur lit tout de suite « un moodle ». Contre : on peut confondre ceux du dragon avec les siens (d'où le nom au-dessus de la colonne et la tête en premier)."],
    .creux: ["La marque du Creux : pixel art net, palette des objets de la 0.4 (rouille, suie, braise, os), contour charbon d'un pixel, bord de fer rouille et braise, petite flamme des familles frappée en bas du bord. Le centre du disque prend la couleur de l'état, dans la même palette (olive, ocre, braise, rouge rouille, sang séché).",
             "Pour : dans la famille des objets et de l'histoire, se distingue des moodles du jeu. Contre : le pixel art supporte mal les tailles intermédiaires (32 px rudimentaire ; 64 et plus, bien) ; les couleurs d'état sont moins vives que celles du jeu."],
    .ecaille: ["Écailles : le badge a la forme d'une écaille du dragon (pointe en bas, reflet de corne), le motif est un pictogramme crème plein, avec une seule couleur d'accent (sang, braise, goutte). Mêmes couleurs d'état que le jeu.",
               "Pour : on sait d'un coup d'œil que ce sont les moodles du dragon (forme différente des disques du cavalier) ; pictogrammes lisibles même à 32 px. Contre : moins « jeu » ; une forme de badge nouvelle à faire accepter."],
]
let etatsCols = EtatM.allCases
for st in Style.allCases {
    psection("Style " + STYLE_NOM[st]!)
    for n in notes[st]! { ppara(n) }
    py += 6
    // en-têtes des colonnes
    for (j, e) in etatsCols.enumerated() { pc.textCentre(ETAT_NOM[e]!, 200 + CGFloat(j) * 104 + 48, py, sys(13, bold: true), PS2) }
    pc.text("taille réelle (48 px)", 860, py, sys(13, bold: true), PS2)
    py += 22
    let gridTop = py
    for (i, m) in MOTIFS.enumerated() {
        let y = gridTop + CGFloat(i) * 104
        pc.para(nomAffiche(m), 28, y + 30, 160, sys(13), PT2, lineH: 17)
        for (j, e) in etatsCols.enumerated() {
            let x = 200 + CGFloat(j) * 104
            pc.image(scaleN(icone(m, st, e, 48), 2), CGRect(x: x, y: y, width: 96, height: 96), nearest: true)
            if m.etats.contains(e) { pc.rect(x + 18, y + 98, 60, 3, PA2) }         // états réellement utilisés
            pc.image(icone(m, st, e, 48), CGRect(x: 860 + CGFloat(j) * 54, y: y + 24, width: 48, height: 48), nearest: true)
        }
    }
    // têtes selon la robe et tailles du jeu
    let rx: CGFloat = 1210
    pc.text("La tête selon la robe (48 px, × 2)", rx, gridTop, sys(13, bold: true), PS2)
    for (k, r) in ["R", "N", "G", "P"].enumerated() {
        pc.image(scaleN(icone(motifTete(r), st, .neutre, 48), 2), CGRect(x: rx + CGFloat(k % 2) * 104, y: gridTop + 22 + CGFloat(k / 2) * 104, width: 96, height: 96), nearest: true)
    }
    pc.text("Rouille, Noir / Gris, Pie", rx, gridTop + 230, sys(12), PS2)
    pc.text("Tailles du jeu (taille réelle)", rx, gridTop + 270, sys(13, bold: true), PS2)
    var yy = gridTop + 294
    for sz in [32, 48, 64, 96] {
        let fs = CGFloat(sz)
        pc.text("\(sz) px" + (sz == 48 ? " (1x)" : sz == 64 ? " (2x)" : ""), rx, yy + CGFloat(sz) / 2 - 8, sys(12), PS2)
        pc.image(icone(motifFaim(), st, .sombre, sz), CGRect(x: rx + 90, y: yy, width: fs, height: fs), nearest: true)
        pc.image(icone(motifEndurance(), st, .rouge, sz), CGRect(x: rx + 100 + fs, y: yy, width: fs, height: fs), nearest: true)
        pc.image(icone(motifTete("N"), st, .neutre, sz), CGRect(x: rx + 110 + 2 * fs, y: yy, width: fs, height: fs), nearest: true)
        yy += CGFloat(sz) + 12
    }
    py = gridTop + CGFloat(MOTIFS.count) * 104 + 10
    pc.text("trait doré : états où l'icône apparaît vraiment", 200, py, sys(12), PS2)
    py += 30
}
let planche = pc.makeImage().cropping(to: CGRect(x: 0, y: 0, width: PW2, height: Int(py) + 10))!
savePNG(planche, ROOT + "/maquettes/planche_icones.png")

// ---------------------------------------------------------------- 3. maquette en jeu (coin haut droit, alerte)
let FOND2 = fondEcran()
let SMALL2X = calibrated("NotoSans-Regular", 18, -3.0, base: 19, lineH: 26,
                         sample: "Suie (Noir de gouffre)  -  endurance 80 %  -  feu 1/3", target: 403)
// moodle du cavalier (exemple, toujours au style du jeu)
func playerMoodle(_ c: Canvas, _ x: CGFloat, _ y: CGFloat, _ s: CGFloat) { moodle(c, x, y, s, MOOD_BAD1) { g, x, y, s in iconFace(g, x, y, s) } }
// colonne du dragon : nom, tête + charges, essoufflé, affamé, fidèle ; bulle d'aide sur « affamé »
@discardableResult
func colonne(_ c: Canvas, _ st: Style, _ ms: Int, _ font: F, alerte: Bool) -> CGRect {
    let s = CGFloat(ms), gap = (s / 8).rounded(.down)
    let playerX = CGFloat(SW) - 20 - s, dragonX = playerX - 12 - s, y0: CGFloat = 100
    playerMoodle(c, playerX, y0, s)
    c.textShadow("Suie", (dragonX + s / 2 - textW("Suie", font) / 2).rounded(), y0 - font.lineH - 3, font, PARCH.al(0.95))
    var y = y0
    var items: [(Motif, EtatM)] = [(motifTete("N"), .neutre)]
    if alerte { items += [(motifEndurance(), .rouge), (motifFaim(), .sombre)] }
    items.append((motifLien(), .bon))
    var tipY: CGFloat = 0
    for (i, (m, e)) in items.enumerated() {
        c.image(icone(m, st, e, ms), CGRect(x: dragonX, y: y, width: s, height: s), nearest: true)
        if i == 0 {
            let tab = alerte ? "2/3" : "2/3"
            let tw = textW(tab, font) + font.lineH * 0.9
            let tx = dragonX + s - tw + 10, ty = y + s - font.lineH + 4
            c.rect(tx, ty, tw, font.lineH, C(0, 0, 0, 0.8)); c.border(tx, ty, tw, font.lineH, BORDER)
            iconFlame(c.ctx, tx + 1, ty + 3, font.lineH * 0.68, dim: alerte)
            c.text(tab, tx + font.lineH * 0.8, ty, font, alerte ? C(0.6, 0.6, 0.6) : WHITE)
        }
        if m.id == "endurance" { chevronDown(c, dragonX - 14, y + s / 2 - 3, C.px(230, 60, 40)) }
        if m.id == "faim" { tipY = y }
        y += s + gap
    }
    var r = CGRect(x: dragonX - 18, y: y0 - font.lineH - 6, width: playerX + s - dragonX + 24, height: y - y0 + font.lineH + 10)
    if alerte {
        let lines = ["Il ne crache plus de feu", "et refuse de décoller.", "Pose-toi et nourris-le."]
        var w = textW("Suie est affamé", font); for l in lines { w = max(w, textW(l, font)) }; w += 16
        let h = CGFloat(lines.count + 1) * font.lineH + 10, x = dragonX - 24 - w, yy = tipY + 4
        c.rect(x, yy, w, h, C(0, 0, 0, 0.75))
        c.text("Suie est affamé", x + 8, yy + 5, font, WHITE)
        for (i, l) in lines.enumerated() { c.text(l, x + 8, yy + 5 + CGFloat(i + 1) * font.lineH, font, C(0.8, 0.8, 0.8)) }
        r = r.union(CGRect(x: x, y: yy, width: w, height: h))
    }
    return r.insetBy(dx: -8, dy: -6).integral
}
let jc = Canvas(PW2, 3000, fill: PB2)
var jy: CGFloat = 28
jc.text("Moodles du dragon en jeu : les 3 styles, en alerte", 28, jy, sys(32, bold: true), PT2); jy += 48
jy += jc.para("Coin haut droit de l'écran 1920 × 1080, dragon essoufflé (18 %) et affamé, bulle d'aide au survol de « affamé ». À droite, un moodle du cavalier (exemple, style du jeu). Interface 1x (police 19 px, moodles 48 px) à la taille réelle, puis agrandie × 2 ; puis interface 2x (police 26 px, moodles 64 px), taille réelle. Fond : DBL_UI_FOND, sinon un fond neutre.", 28, jy, CGFloat(PW2) - 56, sys(15), PS2) + 16
for st in Style.allCases {
    jc.rect(28, jy, CGFloat(PW2) - 56, 1, C.px(80, 80, 74)); jy += 14
    jc.text("Style " + STYLE_NOM[st]!, 28, jy, sys(24, bold: true), PA2); jy += 40
    let s1 = Canvas(SW, SH, fill: FOND_NEUTRE); if let f = FOND2 { s1.image(f, CGRect(x: 0, y: 0, width: SW, height: SH)) }
    let r1 = colonne(s1, st, 48, SMALL, alerte: true)
    let full1 = s1.makeImage()
    savePNG(full1, ROOT + "/maquettes/icones_\(st.rawValue)_jeu_1920.png")
    let crop1 = full1.cropping(to: r1)!
    let s2 = Canvas(SW, SH, fill: FOND_NEUTRE); if let f = FOND2 { s2.image(f, CGRect(x: 0, y: 0, width: SW, height: SH)) }
    let r2 = colonne(s2, st, 64, SMALL2X, alerte: true)
    let crop2 = s2.makeImage().cropping(to: r2)!
    let s3 = Canvas(SW, SH, fill: FOND_NEUTRE); if let f = FOND2 { s3.image(f, CGRect(x: 0, y: 0, width: SW, height: SH)) }
    let r3 = colonne(s3, st, 48, SMALL, alerte: false)
    let crop3 = s3.makeImage().cropping(to: r3)!
    savePNG(scaleN(crop1, 2), ROOT + "/maquettes/icones_\(st.rawValue)_jeu_x2.png")
    var x: CGFloat = 28
    let row: [(String, CGImage)] = [("En vol (1x)", crop3), ("Alerte (1x), taille réelle", crop1), ("Alerte (1x), agrandi × 2", scaleN(crop1, 2)), ("Alerte, interface 2x", crop2)]
    var hmax: CGFloat = 0
    for (cap, img) in row {
        jc.text(cap, x, jy, sys(14, bold: true), PS2)
        jc.image(img, CGRect(x: x, y: jy + 22, width: CGFloat(img.width), height: CGFloat(img.height)), nearest: true)
        jc.border(x - 1, jy + 21, CGFloat(img.width) + 2, CGFloat(img.height) + 2, C.px(90, 90, 84))
        x += CGFloat(img.width) + 22; hmax = max(hmax, CGFloat(img.height) + 22)
    }
    jy += hmax + 30
}
savePNG(jc.makeImage().cropping(to: CGRect(x: 0, y: 0, width: PW2, height: Int(jy) + 10))!, ROOT + "/maquettes/planche_icones_jeu.png")
print("icones ok", Int(py), Int(jy))
