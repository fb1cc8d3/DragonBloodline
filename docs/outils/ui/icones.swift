// Icônes des moodles du dragon : 8 motifs communs, 3 styles.
//   1 « jeu »    : comme les moodles B42 (disque, anneau sombre puis gris, fond teinté ; icône peinte, contour brun)
//   2 « creux »  : marque du Creux (pixel art sans anticrénelage, palette rouille / suie / braise des objets 0.4,
//                  contour charbon d'un pixel, petite flamme frappée dans le bord)
//   3 « ecaille »: écailles (badge en forme d'écaille, pictogramme crème plein) : se distingue d'un coup d'œil des
//                  moodles ronds du cavalier
// Chaque icône = 3 couches, comme les moodles du jeu : un fond blanc à teinter (couleur de l'état), un cadre
// (couleurs fixes) et le motif. Les motifs sont décrits une fois (chemins + couleurs), chaque style les rend.
import AppKit

// ---------------------------------------------------------------- couleurs des états
enum EtatM: String, CaseIterable { case neutre, bon, jaune, orange, rouge, sombre }
let ETAT_NOM: [EtatM: String] = [.neutre: "neutre", .bon: "bon", .jaune: "jaune", .orange: "orange", .rouge: "rouge", .sombre: "rouge sombre"]
// styles 1 et 3 : couleurs des moodles du jeu (orange mesuré sur moodle_guide.png ; les autres approchées)
let TEINTE_JEU: [EtatM: C] = [.neutre: C.px(84, 80, 76), .bon: C.px(92, 150, 58), .jaune: C.px(212, 172, 52),
                             .orange: C.px(199, 130, 28), .rouge: C.px(190, 66, 34), .sombre: C.px(130, 24, 20)]
// style 2 : les mêmes états dans la palette du Creux
let TEINTE_CREUX: [EtatM: C] = [.neutre: C.px(74, 60, 52), .bon: C.px(104, 124, 64), .jaune: C.px(206, 160, 62),
                               .orange: C.px(200, 98, 42), .rouge: C.px(164, 44, 30), .sombre: C.px(98, 28, 20)]
// palette du Creux (docs/outils/icones/style_c.py et objets Item_DBL_*.png de la 0.4)
let CHAR_ = C.px(30, 20, 18)
let PALETTE_CREUX: [C] = [C.px(30, 20, 18), C.px(42, 33, 29), C.px(58, 42, 36), C.px(74, 60, 52), C.px(94, 67, 52),
    C.px(102, 86, 75), C.px(156, 68, 40), C.px(106, 42, 26), C.px(192, 96, 58), C.px(240, 160, 64), C.px(255, 217, 138),
    C.px(200, 98, 42), C.px(230, 217, 187), C.px(205, 185, 147), C.px(158, 131, 92), C.px(59, 36, 24),
    C.px(150, 30, 24), C.px(196, 56, 40), C.px(110, 116, 126), C.px(150, 156, 164), C.px(150, 190, 220), C.px(236, 190, 60)]
func nearestCreux(_ c: C) -> C {
    var best = PALETTE_CREUX[0], bd = CGFloat.greatestFiniteMagnitude
    for p in PALETTE_CREUX {
        let d = pow(p.r - c.r, 2) * 0.30 + pow(p.g - c.g, 2) * 0.59 + pow(p.b - c.b, 2) * 0.11
        if d < bd { bd = d; best = p }
    }
    return best
}

// ---------------------------------------------------------------- motifs
enum Role { case plain, hole, accent, shine }
struct Part { let path: CGPath; let color: C; let role: Role }
struct Motif { let id: String; let nom: String; let etats: [EtatM]; let parts: [Part] }   // chemins dans le carré 0..1

func U(_ pts: [(CGFloat, CGFloat)], close: Bool = true) -> CGPath {
    let p = CGMutablePath(); p.move(to: CGPoint(x: pts[0].0, y: pts[0].1))
    for q in pts.dropFirst() { p.addLine(to: CGPoint(x: q.0, y: q.1)) }
    if close { p.closeSubpath() }
    return p
}
func ell(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGPath { CGPath(ellipseIn: CGRect(x: x, y: y, width: w, height: h), transform: nil) }
func strokeU(_ p: CGPath, _ w: CGFloat) -> CGPath { p.copy(strokingWithWidth: w, lineCap: .round, lineJoin: .round, miterLimit: 2) }

// tête du dragon : le dessin de la marque du mod (docs/outils/icones/commun.py, carré 0..64)
let HEAD64: [(CGFloat, CGFloat)] = [(13, 62), (11, 52), (12, 43), (15, 35), (20, 28), (25, 23), (30, 19.5), (36, 18), (42, 18.5), (48, 20.5),
    (53, 23.5), (57, 26), (60.5, 28), (61.5, 30.5), (60, 32.5), (55, 33), (49, 33.5), (45, 34.5),
    (52, 37), (57, 39.5), (58, 41.5), (55, 43.5), (48, 44), (42, 44.5), (37, 46.5), (33, 50), (31, 55), (30, 62)]
let HORN1_64: [(CGFloat, CGFloat)] = [(28, 21), (20, 14.5), (11, 10.5), (3, 10.5), (10, 14), (17, 19), (22, 25)]
let HORN2_64: [(CGFloat, CGFloat)] = [(36, 19), (31, 11.5), (24, 6), (18, 4.5), (22, 9), (27, 15), (31, 21)]
let JAW64: [(CGFloat, CGFloat)] = [(45, 34.5), (52, 36.5), (56, 38.5), (51, 38), (44, 36.5)]
let SPINES64: [[(CGFloat, CGFloat)]] = [[(15.5, 35), (8, 33), (13, 40)], [(12.5, 42), (5, 42), (11.5, 48)], [(11.2, 50), (4, 52), (11.3, 56)]]
let FRILL64: [(CGFloat, CGFloat)] = [(24, 25), (17, 22.5), (13, 27), (18, 29.5)]
func s64(_ pts: [(CGFloat, CGFloat)]) -> [(CGFloat, CGFloat)] { pts.map { ($0.0 / 64, $0.1 / 64) } }

// couleurs des robes pour la tête (badge neutre)
let ROBE_TETE: [String: (C, C)] = ["R": (C.px(156, 70, 44), C.px(200, 110, 70)), "N": (C.px(56, 50, 48), C.px(96, 84, 78)),
                                   "G": (C.px(104, 112, 122), C.px(150, 158, 168)), "P": (C.px(214, 208, 196), C.px(240, 236, 226))]
func motifTete(_ robe: String = "N") -> Motif {
    let (main, light) = ROBE_TETE[robe]!
    var p: [Part] = []
    for sp in SPINES64 { p.append(Part(path: U(s64(sp)), color: C.px(40, 32, 30), role: .plain)) }
    p.append(Part(path: U(s64(FRILL64)), color: C.px(40, 32, 30), role: .plain))
    p.append(Part(path: U(s64(HORN1_64)), color: C.px(222, 212, 190), role: .plain))
    p.append(Part(path: U(s64(HORN2_64)), color: C.px(222, 212, 190), role: .plain))
    p.append(Part(path: U(s64(HEAD64)), color: main, role: .plain))
    p.append(Part(path: U(s64([(30, 21), (40, 19.5), (50, 22), (58, 27.5), (52, 26), (42, 23.5), (32, 25)])), color: light, role: .shine))
    p.append(Part(path: U(s64(JAW64)), color: C.px(24, 16, 14), role: .hole))
    p.append(Part(path: ell(37.5 / 64, 23.5 / 64, 6.5 / 64, 4.5 / 64), color: C.px(250, 170, 50), role: .accent))
    p.append(Part(path: ell(55.5 / 64, 26.4 / 64, 2.4 / 64, 2.0 / 64), color: C.px(24, 16, 14), role: .hole))
    return Motif(id: "tete", nom: "Tête et charges (\(robe))", etats: [.neutre], parts: p)
}
func motifLien() -> Motif {
    let h = CGMutablePath()
    h.move(to: CGPoint(x: 0.5, y: 0.88))
    h.addCurve(to: CGPoint(x: 0.08, y: 0.36), control1: CGPoint(x: 0.30, y: 0.72), control2: CGPoint(x: 0.06, y: 0.58))
    h.addCurve(to: CGPoint(x: 0.50, y: 0.24), control1: CGPoint(x: 0.10, y: 0.10), control2: CGPoint(x: 0.42, y: 0.08))
    h.addCurve(to: CGPoint(x: 0.92, y: 0.36), control1: CGPoint(x: 0.58, y: 0.08), control2: CGPoint(x: 0.90, y: 0.10))
    h.addCurve(to: CGPoint(x: 0.5, y: 0.88), control1: CGPoint(x: 0.94, y: 0.58), control2: CGPoint(x: 0.70, y: 0.72)); h.closeSubpath()
    // petite flamme au cœur (la marque des familles)
    let f = CGMutablePath()
    f.move(to: CGPoint(x: 0.5, y: 0.70))
    f.addCurve(to: CGPoint(x: 0.38, y: 0.52), control1: CGPoint(x: 0.42, y: 0.70), control2: CGPoint(x: 0.36, y: 0.62))
    f.addCurve(to: CGPoint(x: 0.50, y: 0.30), control1: CGPoint(x: 0.40, y: 0.42), control2: CGPoint(x: 0.50, y: 0.40))
    f.addCurve(to: CGPoint(x: 0.5, y: 0.70), control1: CGPoint(x: 0.66, y: 0.44), control2: CGPoint(x: 0.64, y: 0.70)); f.closeSubpath()
    return Motif(id: "lien", nom: "Lien (fidèle / méfiant)", etats: [.bon, .jaune], parts: [
        Part(path: h, color: C.px(196, 48, 44), role: .plain),
        Part(path: ell(0.18, 0.24, 0.16, 0.10), color: C.px(240, 130, 118), role: .shine),
        Part(path: f, color: C.px(255, 214, 110), role: .accent)])
}
func motifEndurance() -> Motif {
    // aile repliée vers le bas (fatiguée) + deux gouttes
    let fingers: [(CGFloat, CGFloat)] = [(0.86, 0.66), (0.64, 0.86), (0.40, 0.92), (0.16, 0.76)]
    let w = CGMutablePath()
    w.move(to: CGPoint(x: 0.06, y: 0.44)); w.addLine(to: CGPoint(x: 0.36, y: 0.16)); w.addLine(to: CGPoint(x: 0.82, y: 0.24))
    w.addLine(to: CGPoint(x: fingers[0].0, y: fingers[0].1))
    for i in 1..<fingers.count {
        let a = fingers[i - 1], b = fingers[i]
        w.addQuadCurve(to: CGPoint(x: b.0, y: b.1), control: CGPoint(x: (a.0 + b.0) / 2 - 0.02, y: (a.1 + b.1) / 2 - 0.16))
    }
    w.addQuadCurve(to: CGPoint(x: 0.06, y: 0.44), control: CGPoint(x: 0.04, y: 0.62)); w.closeSubpath()
    let bones = CGMutablePath()
    for f in fingers.prefix(3) { bones.move(to: CGPoint(x: 0.37, y: 0.19)); bones.addLine(to: CGPoint(x: f.0, y: f.1)) }
    bones.move(to: CGPoint(x: 0.36, y: 0.16)); bones.addLine(to: CGPoint(x: 0.82, y: 0.24))
    func drop(_ x: CGFloat, _ y: CGFloat, _ s: CGFloat) -> CGPath {
        let d = CGMutablePath(); d.move(to: CGPoint(x: x, y: y))
        d.addQuadCurve(to: CGPoint(x: x - s * 0.5, y: y + s * 0.9), control: CGPoint(x: x - s * 0.5, y: y + s * 0.45))
        d.addArc(center: CGPoint(x: x, y: y + s * 0.9), radius: s * 0.5, startAngle: .pi, endAngle: 0, clockwise: true)
        d.addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: x + s * 0.5, y: y + s * 0.45)); d.closeSubpath(); return d
    }
    return Motif(id: "endurance", nom: "Essoufflé (endurance)", etats: [.jaune, .orange, .rouge], parts: [
        Part(path: w, color: C.px(86, 76, 72), role: .plain),
        Part(path: strokeU(bones, 0.05), color: C.px(150, 138, 130), role: .hole),
        Part(path: drop(0.84, 0.02, 0.17), color: C.px(150, 200, 236), role: .accent),
        Part(path: drop(0.95, 0.30, 0.12), color: C.px(150, 200, 236), role: .accent)])
}
func motifFaim() -> Motif {
    let bone = strokeU(U([(0.52, 0.56), (0.80, 0.82)], close: false), 0.13)
    let k = CGMutablePath(); k.addPath(ell(0.72, 0.68, 0.15, 0.15)); k.addPath(ell(0.80, 0.78, 0.15, 0.15))
    let m = CGMutablePath(); m.move(to: CGPoint(x: 0.60, y: 0.62))
    m.addCurve(to: CGPoint(x: 0.08, y: 0.42), control1: CGPoint(x: 0.40, y: 0.70), control2: CGPoint(x: 0.06, y: 0.66))
    m.addCurve(to: CGPoint(x: 0.36, y: 0.06), control1: CGPoint(x: 0.08, y: 0.20), control2: CGPoint(x: 0.20, y: 0.06))
    m.addCurve(to: CGPoint(x: 0.66, y: 0.30), control1: CGPoint(x: 0.52, y: 0.06), control2: CGPoint(x: 0.64, y: 0.16))
    m.addCurve(to: CGPoint(x: 0.60, y: 0.62), control1: CGPoint(x: 0.68, y: 0.42), control2: CGPoint(x: 0.62, y: 0.50)); m.closeSubpath()
    return Motif(id: "faim", nom: "A faim / affamé", etats: [.orange, .sombre], parts: [
        Part(path: bone, color: C.px(232, 222, 200), role: .plain),
        Part(path: k, color: C.px(232, 222, 200), role: .plain),
        Part(path: m, color: C.px(170, 74, 46), role: .accent),
        Part(path: ell(0.18, 0.16, 0.18, 0.11), color: C.px(220, 134, 96), role: .shine)])
}
func motifBlesse() -> Motif {
    // écaille fendue, une goutte de sang
    let sc = CGMutablePath(); sc.move(to: CGPoint(x: 0.46, y: 0.94))
    sc.addCurve(to: CGPoint(x: 0.08, y: 0.36), control1: CGPoint(x: 0.22, y: 0.80), control2: CGPoint(x: 0.08, y: 0.58))
    sc.addCurve(to: CGPoint(x: 0.84, y: 0.36), control1: CGPoint(x: 0.10, y: 0.02), control2: CGPoint(x: 0.82, y: 0.02))
    sc.addCurve(to: CGPoint(x: 0.46, y: 0.94), control1: CGPoint(x: 0.86, y: 0.58), control2: CGPoint(x: 0.70, y: 0.80)); sc.closeSubpath()
    let crack = strokeU(U([(0.34, 0.12), (0.48, 0.34), (0.38, 0.48), (0.54, 0.66), (0.46, 0.84)], close: false), 0.07)
    let d = CGMutablePath(); d.move(to: CGPoint(x: 0.80, y: 0.50))
    d.addQuadCurve(to: CGPoint(x: 0.71, y: 0.80), control: CGPoint(x: 0.70, y: 0.68))
    d.addArc(center: CGPoint(x: 0.80, y: 0.80), radius: 0.09, startAngle: .pi, endAngle: 0, clockwise: true)
    d.addQuadCurve(to: CGPoint(x: 0.80, y: 0.50), control: CGPoint(x: 0.90, y: 0.68)); d.closeSubpath()
    return Motif(id: "blesse", nom: "Blessé", etats: [.orange, .rouge, .sombre], parts: [
        Part(path: sc, color: C.px(108, 112, 120), role: .plain),
        Part(path: ell(0.20, 0.14, 0.26, 0.14), color: C.px(160, 166, 176), role: .shine),
        Part(path: crack, color: C.px(24, 16, 14), role: .hole),
        Part(path: d, color: C.px(200, 30, 26), role: .accent)])
}
func motifNerveux() -> Motif {
    let eye = CGMutablePath(); eye.move(to: CGPoint(x: 0.04, y: 0.66)); eye.addQuadCurve(to: CGPoint(x: 0.96, y: 0.58), control: CGPoint(x: 0.50, y: 0.26))
    eye.addQuadCurve(to: CGPoint(x: 0.04, y: 0.66), control: CGPoint(x: 0.50, y: 1.02)); eye.closeSubpath()
    let brow = strokeU(U([(0.06, 0.22), (0.40, 0.30), (0.78, 0.40)], close: false), 0.11)
    let puff = CGMutablePath(); puff.addPath(ell(0.74, 0.02, 0.15, 0.15)); puff.addPath(ell(0.86, 0.12, 0.12, 0.12))
    return Motif(id: "nerveux", nom: "Nerveux", etats: [.jaune, .orange], parts: [
        Part(path: eye, color: C.px(236, 190, 52), role: .plain),
        Part(path: ell(0.44, 0.44, 0.12, 0.42), color: C.px(24, 16, 14), role: .hole),
        Part(path: brow, color: C.px(40, 30, 26), role: .hole),
        Part(path: puff, color: C.px(190, 186, 180), role: .accent)])
}
func motifTropNerveux() -> Motif {
    let saddle = CGMutablePath()
    saddle.move(to: CGPoint(x: 0.08, y: 0.22)); saddle.addLine(to: CGPoint(x: 0.22, y: 0.24))
    saddle.addQuadCurve(to: CGPoint(x: 0.70, y: 0.38), control: CGPoint(x: 0.42, y: 0.58))
    saddle.addLine(to: CGPoint(x: 0.76, y: 0.16)); saddle.addLine(to: CGPoint(x: 0.92, y: 0.18))
    saddle.addLine(to: CGPoint(x: 0.88, y: 0.56)); saddle.addQuadCurve(to: CGPoint(x: 0.10, y: 0.54), control: CGPoint(x: 0.48, y: 0.74))
    saddle.closeSubpath()
    let flap = CGMutablePath()
    flap.move(to: CGPoint(x: 0.28, y: 0.58)); flap.addLine(to: CGPoint(x: 0.66, y: 0.58)); flap.addLine(to: CGPoint(x: 0.62, y: 0.86))
    flap.addQuadCurve(to: CGPoint(x: 0.32, y: 0.86), control: CGPoint(x: 0.47, y: 0.92)); flap.closeSubpath()
    let ring = CGMutablePath(); ring.addEllipse(in: CGRect(x: 0.02, y: 0.02, width: 0.96, height: 0.96))
    let ringS = ring.copy(strokingWithWidth: 0.08, lineCap: .butt, lineJoin: .round, miterLimit: 2)
    let bar = strokeU(U([(0.16, 0.16), (0.84, 0.84)], close: false), 0.08)
    return Motif(id: "trop_nerveux", nom: "Trop nerveux pour être monté", etats: [.rouge, .sombre], parts: [
        Part(path: flap, color: C.px(150, 112, 72), role: .plain),
        Part(path: saddle, color: C.px(206, 168, 116), role: .plain),
        Part(path: ell(0.30, 0.30, 0.28, 0.07), color: C.px(236, 206, 160), role: .shine),
        Part(path: ringS, color: C.px(220, 40, 30), role: .accent),
        Part(path: bar, color: C.px(220, 40, 30), role: .accent)])
}
func motifNid() -> Motif {
    // le Creux : une gueule de grotte, deux yeux de braise dans le noir
    let rock = CGMutablePath(); rock.move(to: CGPoint(x: 0.02, y: 0.92)); rock.addLine(to: CGPoint(x: 0.08, y: 0.50))
    rock.addQuadCurve(to: CGPoint(x: 0.50, y: 0.08), control: CGPoint(x: 0.14, y: 0.10))
    rock.addQuadCurve(to: CGPoint(x: 0.92, y: 0.46), control: CGPoint(x: 0.86, y: 0.10))
    rock.addLine(to: CGPoint(x: 0.98, y: 0.92)); rock.closeSubpath()
    let mouth = CGMutablePath(); mouth.move(to: CGPoint(x: 0.22, y: 0.92)); mouth.addLine(to: CGPoint(x: 0.24, y: 0.58))
    mouth.addQuadCurve(to: CGPoint(x: 0.76, y: 0.56), control: CGPoint(x: 0.50, y: 0.24)); mouth.addLine(to: CGPoint(x: 0.80, y: 0.92)); mouth.closeSubpath()
    let eyes = CGMutablePath(); eyes.addPath(ell(0.36, 0.62, 0.11, 0.07)); eyes.addPath(ell(0.54, 0.62, 0.11, 0.07))
    return Motif(id: "nid", nom: "Au nid, blessé", etats: [.sombre, .neutre], parts: [
        Part(path: rock, color: C.px(126, 118, 108), role: .plain),
        Part(path: ell(0.20, 0.16, 0.30, 0.12), color: C.px(170, 162, 150), role: .shine),
        Part(path: mouth, color: C.px(18, 12, 10), role: .hole),
        Part(path: eyes, color: C.px(255, 170, 40), role: .accent)])
}
let MOTIFS: [Motif] = [motifTete(), motifLien(), motifEndurance(), motifFaim(), motifBlesse(), motifNerveux(), motifTropNerveux(), motifNid()]

// ---------------------------------------------------------------- outils de pixels
func bytes(_ c: Canvas) -> (UnsafeMutablePointer<UInt8>, Int) {
    (c.ctx.data!.bindMemory(to: UInt8.self, capacity: c.ctx.bytesPerRow * c.h), c.ctx.bytesPerRow)
}
// contour d'un pixel (voisinage 4) autour des pixels opaques d'une couche
func outline1(_ c: Canvas, _ col: C, _ thr: UInt8 = 100) {
    let (d, bpr) = bytes(c)
    var add: [(Int, Int)] = []
    for y in 0..<c.h { for x in 0..<c.w where d[y * bpr + x * 4 + 3] < thr {
        for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
            let nx = x + dx, ny = y + dy
            if nx >= 0 && ny >= 0 && nx < c.w && ny < c.h && d[ny * bpr + nx * 4 + 3] >= thr { add.append((x, y)); break }
        }
    } }
    for (x, y) in add { let p = y * bpr + x * 4
        d[p] = UInt8(col.r * 255); d[p + 1] = UInt8(col.g * 255); d[p + 2] = UInt8(col.b * 255); d[p + 3] = 255 }
}
// pixel art : éclaircit le pixel du haut de chaque forme (lumière venant d'en haut), sauf le charbon
func topLight(_ c: Canvas) {
    let (d, bpr) = bytes(c)
    var hits: [Int] = []
    for y in 1..<c.h { for x in 0..<c.w {
        let p = y * bpr + x * 4, q = (y - 1) * bpr + x * 4
        if d[p + 3] == 255 && d[q + 3] == 0 && Int(d[p]) + Int(d[p + 1]) + Int(d[p + 2]) > 120 { hits.append(p) }
    } }
    for p in hits { for k in 0..<3 { d[p + k] = UInt8(min(255, Int(d[p + k]) * 5 / 4 + 12)) } }
}
// seuil d'alpha : pixels nets (pixel art)
func hardAlpha(_ c: Canvas) {
    let (d, bpr) = bytes(c)
    for y in 0..<c.h { for x in 0..<c.w { let p = y * bpr + x * 4
        if d[p + 3] >= 128 { let a = Double(d[p + 3]) / 255
            for k in 0..<3 { d[p + k] = UInt8(min(255, Double(d[p + k]) / a)) }; d[p + 3] = 255 }
        else { d[p] = 0; d[p + 1] = 0; d[p + 2] = 0; d[p + 3] = 0 } } }
}

// ---------------------------------------------------------------- rendu d'un motif dans une boîte (x, y, s)
enum Style: String, CaseIterable { case jeu, creux, ecaille }
let STYLE_NOM: [Style: String] = [.jeu: "1 - Fidèle aux moodles B42", .creux: "2 - Marque du Creux", .ecaille: "3 - Écailles"]
func place(_ p: CGPath, _ x: CGFloat, _ y: CGFloat, _ s: CGFloat) -> CGPath {
    var t = CGAffineTransform(translationX: x, y: y).scaledBy(x: s, y: s); return p.copy(using: &t)!
}
func lighter(_ c: C, _ k: CGFloat) -> C { C(min(1, c.r * k), min(1, c.g * k), min(1, c.b * k), c.a) }
func drawMotif(_ cv: Canvas, _ m: Motif, _ style: Style, _ x: CGFloat, _ y: CGFloat, _ s: CGFloat, size: Int) {
    let g = cv.ctx
    switch style {
    case .jeu:
        // contour brun (sous les couleurs), puis couleurs avec un léger dégradé, reflets
        let lw = max(1.3, CGFloat(size) * 0.032)
        for pt in m.parts where pt.role != .shine {
            g.addPath(place(pt.path, x, y, s)); g.setStrokeColor(C.px(52, 34, 26).cg); g.setLineWidth(lw * 2); g.setLineJoin(.round); g.strokePath()
        }
        for pt in m.parts where pt.role != .shine {
            let pp = place(pt.path, x, y, s), bb = pp.boundingBox
            g.saveGState(); g.addPath(pp); g.clip()
            let grad = CGGradient(colorsSpace: SRGB, colors: [lighter(pt.color, 1.16).cg, lighter(pt.color, 0.82).cg] as CFArray, locations: [0, 1])!
            g.drawLinearGradient(grad, start: CGPoint(x: bb.midX, y: bb.minY), end: CGPoint(x: bb.midX, y: bb.maxY), options: [])
            g.restoreGState()
        }
        for pt in m.parts where pt.role == .shine { g.addPath(place(pt.path, x, y, s)); g.setFillColor(pt.color.al(0.85).cg); g.fillPath() }
    case .creux:
        // pixel art : couleurs de la palette, sans anticrénelage, contour charbon d'un pixel
        let layer = Canvas(cv.w, cv.h)
        layer.ctx.setShouldAntialias(false)
        for pt in m.parts where pt.role != .shine { layer.ctx.addPath(place(pt.path, x, y, s)); layer.ctx.setFillColor(nearestCreux(pt.color).cg); layer.ctx.fillPath() }
        hardAlpha(layer)
        topLight(layer)
        outline1(layer, CHAR_)
        cv.image(layer.makeImage(), CGRect(x: 0, y: 0, width: cv.w, height: cv.h), nearest: true)
    case .ecaille:
        // pictogramme : silhouette crème, trous sombres, une couleur d'accent
        let lw = max(1.4, CGFloat(size) * 0.036)
        let dark = C.px(34, 28, 26)
        for pt in m.parts where pt.role == .plain || pt.role == .accent {
            g.addPath(place(pt.path, x, y, s)); g.setStrokeColor(dark.cg); g.setLineWidth(lw * 2); g.setLineJoin(.round); g.strokePath()
        }
        for pt in m.parts where pt.role == .plain { g.addPath(place(pt.path, x, y, s)); g.setFillColor(C.px(246, 238, 220).cg); g.fillPath() }
        for pt in m.parts where pt.role == .hole { g.addPath(place(pt.path, x, y, s)); g.setFillColor(dark.cg); g.fillPath() }
        for pt in m.parts where pt.role == .accent { g.addPath(place(pt.path, x, y, s)); g.setFillColor(pt.color.cg); g.fillPath() }
    }
}

// ---------------------------------------------------------------- fonds : remplissage à teinter + cadre fixe
// Renvoie (remplissage blanc/gris à multiplier par la couleur de l'état, cadre) pour une taille donnée.
func ecaillePath(_ s: CGFloat, inset: CGFloat = 0) -> CGPath {
    let p = CGMutablePath(), i = inset
    p.move(to: CGPoint(x: s * 0.5, y: s * 0.98 - i))
    p.addCurve(to: CGPoint(x: s * 0.04 + i, y: s * 0.42), control1: CGPoint(x: s * 0.26, y: s * 0.86 - i), control2: CGPoint(x: s * 0.04 + i, y: s * 0.66))
    p.addCurve(to: CGPoint(x: s * 0.96 - i, y: s * 0.42), control1: CGPoint(x: s * 0.04 + i, y: s * 0.02 + i), control2: CGPoint(x: s * 0.96 - i, y: s * 0.02 + i))
    p.addCurve(to: CGPoint(x: s * 0.5, y: s * 0.98 - i), control1: CGPoint(x: s * 0.96 - i, y: s * 0.66), control2: CGPoint(x: s * 0.74, y: s * 0.86 - i))
    p.closeSubpath(); return p
}
func fonds(_ style: Style, _ size: Int) -> (CGImage, CGImage) {
    let s = CGFloat(size)
    let fill = Canvas(size, size), frame = Canvas(size, size)
    switch style {
    case .jeu:
        // comme _Moodles_BGsolid (blanc, bas légèrement plus sombre) et _Moodles_BGoutline (anneaux)
        let k = s / 48
        let inner = CGRect(x: 2.2 * k, y: 2.2 * k, width: s - 4.4 * k, height: s - 4.4 * k)
        fill.ctx.setFillColor(C.px(242, 242, 242).cg); fill.ctx.fillEllipse(in: inner)
        fill.ctx.saveGState(); fill.ctx.addEllipse(in: inner); fill.ctx.clip()
        fill.ctx.setFillColor(WHITE.cg); fill.ctx.fillEllipse(in: CGRect(x: s * 0.06, y: -s * 0.05, width: s * 0.88, height: s * 0.70))
        fill.ctx.restoreGState()
        let ring = CGMutablePath(); ring.addEllipse(in: CGRect(x: 0, y: 0, width: s, height: s)); ring.addEllipse(in: inner)
        frame.ctx.addPath(ring); frame.ctx.setFillColor(C.px(39, 39, 39).cg); frame.ctx.fillPath(using: .evenOdd)
        let ring2 = CGMutablePath(); ring2.addEllipse(in: CGRect(x: 1 * k, y: 1 * k, width: s - 2 * k, height: s - 2 * k)); ring2.addEllipse(in: inner)
        frame.ctx.addPath(ring2); frame.ctx.setFillColor(C.px(136, 135, 134).cg); frame.ctx.fillPath(using: .evenOdd)
    case .creux:
        // disque net ; bord de fer (rouille sombre / braise / rouille sombre), contour charbon, flamme frappée en bas
        let (fd, fb) = bytes(fill), (rd, rb) = bytes(frame)
        let c = s / 2, R = s / 2 - 0.5
        let rim = max(3, (s * 0.10).rounded())
        for y in 0..<size { for x in 0..<size {
            let d = hypot(CGFloat(x) + 0.5 - c, CGFloat(y) + 0.5 - c)
            if d > R { continue }
            let p = y * rb + x * 4, q = y * fb + x * 4
            var col: C? = nil
            if d > R - 1 { col = CHAR_ }
            else if d > R - rim { let t = (R - d) / rim
                col = t < 0.34 ? C.px(106, 42, 26) : t < 0.67 ? C.px(200, 98, 42) : C.px(106, 42, 26) }
            else if d > R - rim - 1 { col = CHAR_ }
            if let cc = col { rd[p] = UInt8(cc.r * 255); rd[p + 1] = UInt8(cc.g * 255); rd[p + 2] = UInt8(cc.b * 255); rd[p + 3] = 255 }
            else {
                // remplissage : blanc, un peu plus sombre en bas à droite (pixels nets, 2 tons)
                let ex = (CGFloat(x) + 0.5 - c) / (s * 0.40), ey = (CGFloat(y) + 0.5 - c * 0.80) / (s * 0.34)
                let v: UInt8 = ex * ex + ey * ey > 1 ? 228 : 255
                fd[q] = v; fd[q + 1] = v; fd[q + 2] = v; fd[q + 3] = 255
            }
        } }
        // flamme du Creux (style_c.py FLAME5 / FLAME7) frappée dans le bord, en bas
        let fl = size >= 64 ? ["...o...", "...oo..", "..ooo..", "..oooo.", ".ooiooo", ".oiiioo", "ooiiioo", ".ooooo."] : ["..o..", "..oo.", ".ooo.", "ooioo", "oiiio", ".ooo."]
        let fw = fl[0].count, fh = fl.count
        let ox = Int(c) - fw / 2, oy = size - Int(rim) - fh + 1
        for (j, row) in fl.enumerated() { for (i, ch) in row.enumerated() where ch != "." {
            let x = ox + i, y = oy + j, p = y * rb + x * 4
            let cc = ch == "o" ? C.px(240, 160, 64) : C.px(255, 217, 138)
            rd[p] = UInt8(cc.r * 255); rd[p + 1] = UInt8(cc.g * 255); rd[p + 2] = UInt8(cc.b * 255); rd[p + 3] = 255
        } }
        // reflet : trois pixels clairs en haut à gauche du bord
        for (dx, dy) in [(-0.28, -0.36), (-0.34, -0.30), (-0.38, -0.22)] {
            let x = Int(c + CGFloat(dx) * s), y = Int(c + CGFloat(dy) * s), p = y * rb + x * 4
            rd[p] = 255; rd[p + 1] = 217; rd[p + 2] = 138; rd[p + 3] = 255
        }
    case .ecaille:
        let path = ecaillePath(s)
        fill.ctx.saveGState(); fill.ctx.addPath(path); fill.ctx.clip()
        let grad = CGGradient(colorsSpace: SRGB, colors: [C.px(255, 255, 255).cg, C.px(214, 214, 214).cg] as CFArray, locations: [0, 1])!
        fill.ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: s), options: [])
        fill.ctx.restoreGState()
        let k = s / 48
        frame.ctx.addPath(path); frame.ctx.setStrokeColor(C.px(30, 26, 24).cg); frame.ctx.setLineWidth(2.4 * k); frame.ctx.strokePath()
        // reflet de corne le long du haut
        let shine = CGMutablePath()
        shine.addArc(center: CGPoint(x: s * 0.5, y: s * 0.46), radius: s * 0.33, startAngle: .pi * 1.12, endAngle: .pi * 1.42, clockwise: false)
        frame.ctx.saveGState(); frame.ctx.addPath(ecaillePath(s, inset: 2 * k)); frame.ctx.clip()
        frame.ctx.addPath(shine); frame.ctx.setStrokeColor(C(1, 1, 1, 0.5).cg); frame.ctx.setLineWidth(1.6 * k); frame.ctx.setLineCap(.round); frame.ctx.strokePath()
        frame.ctx.restoreGState()
        // nervure centrale discrète
        frame.ctx.setStrokeColor(C(0, 0, 0, 0.16).cg); frame.ctx.setLineWidth(1.2 * k)
        frame.ctx.move(to: CGPoint(x: s * 0.5, y: s * 0.80)); frame.ctx.addLine(to: CGPoint(x: s * 0.5, y: s * 0.93)); frame.ctx.strokePath()
    }
    return (fill.makeImage(), frame.makeImage())
}
// boîte du motif dans le badge
func motifBox(_ style: Style, _ size: Int) -> (CGFloat, CGFloat, CGFloat) {
    let s = CGFloat(size)
    switch style {
    case .jeu: let k = (s * 0.64).rounded(); return (((s - k) / 2).rounded(), ((s - k) / 2).rounded(), k)
    case .creux: let k = (s * 0.60).rounded(); return (((s - k) / 2).rounded(), ((s - k) / 2).rounded() - 1, k)
    case .ecaille: let k = (s * 0.56).rounded(); return (((s - k) / 2).rounded(), (s * 0.14).rounded(), k)
    }
}
// couche du motif seule (transparente), à la taille du badge
func motifLayer(_ m: Motif, _ style: Style, _ size: Int) -> CGImage {
    let c = Canvas(size, size)
    let (x, y, k) = motifBox(style, size)
    drawMotif(c, m, style, x, y, k, size: size)
    return c.makeImage()
}
// fond teinté : remplissage multiplié par la couleur (comme drawTexture(r, g, b) du jeu)
func tinted(_ img: CGImage, _ col: C) -> CGImage {
    let c = Canvas(img.width, img.height)
    c.image(img, CGRect(x: 0, y: 0, width: img.width, height: img.height), nearest: true)
    c.ctx.setBlendMode(.multiply); c.ctx.setFillColor(col.cg); c.ctx.fill(CGRect(x: 0, y: 0, width: img.width, height: img.height))
    c.ctx.setBlendMode(.destinationIn); c.image(img, CGRect(x: 0, y: 0, width: img.width, height: img.height), nearest: true)
    return c.makeImage()
}
func teinte(_ style: Style, _ e: EtatM) -> C { style == .creux ? TEINTE_CREUX[e]! : TEINTE_JEU[e]! }
// style 3 : le badge de la tête prend la couleur de la robe (le motif, lui, reste crème)
let ROBE_ECAILLE: [String: C] = ["R": C.px(156, 70, 44), "N": C.px(70, 64, 62), "G": C.px(96, 108, 122), "P": C.px(178, 170, 156)]
// icône complète (aperçu) : fond teinté + cadre + motif
func icone(_ m: Motif, _ style: Style, _ e: EtatM, _ size: Int) -> CGImage {
    let (f, fr) = fonds(style, size)
    let c = Canvas(size, size)
    let r = CGRect(x: 0, y: 0, width: size, height: size)
    var col = teinte(style, e)
    if style == .ecaille && e == .neutre && m.id == "tete" { col = ROBE_ECAILLE[m.nom.hasSuffix(")") ? String(m.nom.dropLast().suffix(1)) : "N"]! }
    c.image(tinted(f, col), r, nearest: true)
    c.image(fr, r, nearest: true)
    c.image(motifLayer(m, style, size), r, nearest: true)
    return c.makeImage()
}
