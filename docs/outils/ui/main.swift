// Point d'entrée : écrans 1920 x 1080, agrandissements et planches.
//   swiftc -O base.swift ui.swift fiche.swift jauges.swift main.swift -o ../bin/maquettes && ../bin/maquettes
import AppKit

let OUT = ROOT + "/maquettes"
try? FileManager.default.createDirectory(atPath: OUT, withIntermediateDirectories: true)
let FOND = fondEcran()
let SW = 1920, SH = 1080
func screen() -> Canvas {
    let c = Canvas(SW, SH, fill: FOND_NEUTRE)
    if let f = FOND { c.image(f, CGRect(x: 0, y: 0, width: SW, height: SH)) }
    return c
}
func zoom(_ img: CGImage, _ k: Int) -> CGImage {
    let c = Canvas(img.width * k, img.height * k)
    c.image(img, CGRect(x: 0, y: 0, width: img.width * k, height: img.height * k), nearest: true)
    return c.makeImage()
}
func save(_ img: CGImage, _ path: String) {
    try! NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}
func grow(_ r: CGRect, _ m: CGFloat) -> CGRect {
    r.insetBy(dx: -m, dy: -m).intersection(CGRect(x: 0, y: 0, width: SW, height: SH)).integral
}

// ---------------------------------------------------------------- fiches
let suie = Dragon()
typealias FicheFn = (Canvas, CGFloat, CGFloat, Dragon, Int) -> CGRect
let fiches: [(String, FicheFn)] = [("A", { ficheA($0, $1, $2, $3, $4) }), ("B", { ficheB($0, $1, $2, $3, $4) }), ("C", { ficheC($0, $1, $2, $3, $4) })]
var ficheScreens: [String: CGImage] = [:]
var ficheWins: [String: CGImage] = [:]      // clé "A1", "A4"…
for (v, fn) in fiches {
    for lvl in [1, 4, 5] {
        let c = screen()
        let r = fn(c, 100, 100, suie, lvl)     // ISAnimalUI : getPlayerScreenLeft + 100, getPlayerScreenTop + 100
        let img = c.makeImage()
        ficheWins["\(v)\(lvl)"] = cropImage(img, grow(r, 3))
        if lvl == 4 {
            ficheScreens[v] = img
            save(img, OUT + "/fiche_\(v)_ecran_1920.png")
            save(zoom(cropImage(img, grow(r, 3)), 2), OUT + "/fiche_\(v)_x2.png")
        }
        save(ficheWins["\(v)\(lvl)"]!, OUT + "/fiche_\(v)_niv\(lvl)_x1.png")
    }
}

// ---------------------------------------------------------------- jauges
typealias JaugeFn = (Canvas, Etat) -> CGRect
let jauges: [(String, JaugeFn, Int)] = [("A", { jaugeA($0, $1) }, 2), ("B", { jaugeB($0, $1) }, 3), ("C", { jaugeC($0, $1) }, 2)]
var jaugeScreens: [String: CGImage] = [:]
var jaugeZooms: [String: CGImage] = [:]
var jaugeZone: [String: CGRect] = [:]
for (v, fn, k) in jauges {
    var rects: [CGRect] = []
    var imgs: [CGImage] = []
    for (name, e) in [("vol", NORMAL), ("alerte", ALERTE)] {
        let c = screen()
        rects.append(fn(c, e))
        let img = c.makeImage()
        imgs.append(img)
        jaugeScreens["\(v)_\(name)"] = img
        save(img, OUT + "/jauges_\(v)_\(name)_1920.png")
    }
    let u = grow(rects[0].union(rects[1]), v == "C" ? 14 : 12)
    jaugeZone[v] = u
    for (i, name) in ["vol", "alerte"].enumerated() {
        let z = zoom(cropImage(imgs[i], u), k)
        jaugeZooms["\(v)_\(name)"] = z
        save(z, OUT + "/jauges_\(v)_\(name)_x\(k).png")
    }
}
print("ok")

// ---------------------------------------------------------------- planches
let PB = C.px(34, 35, 32), PT = C.px(234, 232, 224), PS = C.px(172, 172, 162), PA = C.px(242, 200, 140)
let PW = 1580
func thumb(_ img: CGImage, mark: CGRect? = nil) -> CGImage {
    let c = Canvas(768, 432); c.image(img, CGRect(x: 0, y: 0, width: 768, height: 432))
    if let m = mark {     // repère de la zone agrandie
        let r = CGRect(x: m.minX * 0.4 - 4, y: m.minY * 0.4 - 4, width: m.width * 0.4 + 8, height: m.height * 0.4 + 8).integral
        c.border(r.minX, r.minY, r.width, r.height, C.px(255, 214, 80)); c.border(r.minX + 1, r.minY + 1, r.width - 2, r.height - 2, C.px(255, 214, 80))
    }
    return c.makeImage()
}
final class Board {
    let c: Canvas
    var y: CGFloat = 28
    init(_ h: Int) { c = Canvas(PW, h, fill: PB) }
    func title(_ t: String, _ sub: [String]) {
        c.text(t, 28, y, sys(32, bold: true), PT); y += 46
        for s in sub { y += c.para(s, 28, y, CGFloat(PW) - 56, sys(16), PS) }
        y += 18
    }
    func section(_ t: String, _ lines: [String]) {
        c.rect(28, y, CGFloat(PW) - 56, 1, C.px(80, 80, 74)); y += 16
        c.text(t, 28, y, sys(25, bold: true), PA); y += 38
        for s in lines { y += c.para(s, 28, y, CGFloat(PW) - 56, sys(15), PT) + 2 }
        y += 12
    }
    // images posées côte à côte avec une légende au-dessus ; renvoie la hauteur
    func row(_ items: [(String, CGImage, CGFloat)], gap: CGFloat = 24) {
        var x: CGFloat = 28, hmax: CGFloat = 0
        for (cap, img, k) in items {
            let w = CGFloat(img.width) * k, h = CGFloat(img.height) * k
            c.text(cap, x, y, sys(15, bold: true), PS)
            c.image(img, CGRect(x: x, y: y + 24, width: w, height: h), nearest: k >= 1)
            c.border(x - 1, y + 23, w + 2, h + 2, C.px(90, 90, 84))
            x += w + gap; hmax = max(hmax, h + 24)
        }
        y += hmax + 22
    }
    func save(_ path: String) {
        let img = c.makeImage().cropping(to: CGRect(x: 0, y: 0, width: PW, height: Int(y) + 10))!
        try! NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
    }
}

// ----- planche « fiche »
let bf = Board(4200)
bf.title("Fiche du dragon : 3 versions", [
    "Exemple : Suie, Noir de gouffre (forme « Massif des gouffres ») ; lien 62, faim 0,4, santé 0,85, humeur (stress) 45, endurance 80 %, souffle 2 charges sur 3, cavalier Dressage de dragon 4. Chaque version est montrée au niveau 1 (des mots), 4 (des chiffres, l'exemple) et 5 (en plus, le caractère de la robe).",
    "Écran du jeu 1920 × 1080, police du jeu 1x (Small 19 px, Medium 29 px). Les fenêtres sont à la taille réelle : 1 pixel ici = 1 pixel à l'écran. Fond : ta capture recadrée, dragon repeint en Noir de gouffre (page privée seulement). Fenêtre posée là où le jeu ouvre la fiche des animaux (100, 100).",
])
let ficheNotes: [String: (String, [String])] = [
    "A": ("A - Comme la fiche des animaux du jeu", [
        "Copie d'ISAnimalUI : fenêtre déplaçable et repliable (manette comprise), image du dragon à gauche, lignes « étiquette  valeur » (valeur en blanc à 50 %, alerte en rouge), boutons Renommer et Nourrir. Le joueur la reconnaît tout de suite ; c'est la plus simple à coder.",
        "À coder : ISCollapsableWindowJoypad + drawTextRight/drawText + 2 ISButton ; image 2D du mod (pas d'avatar 3D). Facile. Limite : rien ne se lit d'un coup d'œil, tout est à lire.",
    ]),
    "B": ("B - La même avec des barres", [
        "Même fenêtre, mais lien, satiété, santé, calme et endurance en barres comme le poulailler du jeu (ISHutchUI : 200 × 19 px, vert, orange, rouge, texte dans la barre) ; le souffle en 3 cases. Toutes les barres « pleines = bien ». Niveau 1 : barres par quarts, sans chiffres ; niveau 5 : encoches aux seuils (lien 20/40/60/80, faim 0,5/0,8, santé 0,5, humeur 60/80, endurance 25 et 30 %).",
        "À coder : A + drawProgressBar du jeu (déjà dans ISUIElement). Facile. Limite : une barre donne une valeur même au niveau 1 (d'où les quarts) ; « satiété » et « calme » renversent la faim et l'humeur du plan.",
    ]),
    "C": ("C - Une page du carnet du nid", [
        "Tu continues le Carnet du nid trouvé en 0.4 : même papier, même marge rouge, écriture à la main (police SdfCaveat du jeu en vrai ; ici une police de macOS qui lui ressemble), croquis du dragon tiré de son image 2D. Niveau 1 : des phrases hésitantes et une rature ; dès le niveau 3 des chiffres au crayon dans la marge ; niveau 5 : le caractère, à l'encre rouge.",
        "À coder : la fenêtre des imprimés du jeu (PZAPI UI.PrintMedia, déjà utilisée par le mod pour ses papiers) avec une page composée en Lua à l'ouverture (texture + textes). Moyen. Limites : pas de boutons dans la page (Nourrir, Caresser, Renommer restent au clic droit), pas de mise à jour en direct (on rouvre), plus grande (540 × 681 contre 680 × 306) ; textes à traduire phrase par phrase.",
    ]),
]
for (v, _) in fiches {
    let (t, lines) = ficheNotes[v]!
    bf.section(t, lines)
    bf.row([("Écran 1920 × 1080 (réduit à 40 %)", thumb(ficheScreens[v]!), 1),
            ("Dressage 4 (l'exemple) : des chiffres - taille réelle", ficheWins["\(v)4"]!, 1)])
    bf.row([("Dressage 1 : des mots", ficheWins["\(v)1"]!, 1),
            ("Dressage 5 : en plus, le caractère de la robe", ficheWins["\(v)5"]!, 1)])
}
bf.save(OUT + "/planche_fiche.png")

// ----- planche « jauges »
let bj = Board(4600)
bj.title("Jauges du dragon monté : 3 versions, en vol et en alerte", [
    "En vol : endurance 80 %, faim 0,4, souffle 2/3, lien 62 (fidèle). Alerte : endurance 18 % (sous 25 %) et affamé (faim 0,86 : au-dessus de 0,8, il ne souffle plus et refuse de décoller).",
    "Écrans 1920 × 1080 réduits à 40 %, puis agrandissements nets (× 2, × 3 pour B) de la zone utile. Interface à la taille réelle (police 1x, moodles de 48 px) ; le fond est ta capture agrandie, le monde y paraît donc plus gros qu'au zoom par défaut. Aujourd'hui : « Suie (Noir de gouffre)  -  endurance 80 %  -  feu 1/3 » en parchemin, toute la ligne en rouge orangé sous 25 %.",
])
let jaugeNotes: [String: (String, [String])] = [
    "A": ("A - Le texte actuel, enrichi", [
        "La même ligne au-dessus du cavalier, avec une ombre d'un pixel (lisible sur l'herbe claire) ; chaque morceau prend sa couleur : seuls « endurance 18 % », « pas de feu », « affamé » passent en rouge orangé. Mots ajoutés seulement quand ça compte : « a faim », « affamé », « blessé », « nerveux ».",
        "À coder : 10 lignes dans DBL_Ride.drawLabel (DrawString par morceau, MeasureStringX). Très facile, rien de nouveau à dessiner. Limites : ligne longue en alerte (375 px), à lire plutôt qu'à voir ; suit le cavalier (zoom), donc bouge avec lui.",
    ]),
    "B": ("B - Le nom et trois petites barres", [
        "Sous le nom : endurance (aile), satiété (viande) et souffle (une case par charge), dans le style de la petite barre d'action que le jeu met au-dessus du personnage (cadre noir et blanc, 96 × 9 px). En alerte : barres rouges au cadre rouge (elles clignoteraient), cases du souffle grisées.",
        "À coder : un petit ISUIElement sans fond, placé chaque image au-dessus du cavalier (isoToScreenX/Y), qui dessine le nom, des rectangles et 3 petites icônes 13 px du mod. Facile. Limites : petit (lisible mais serré), santé et humeur absentes (une 4e barre n'apparaîtrait qu'en cas de problème) ; à 13 px les icônes se devinent plus qu'elles ne se lisent.",
    ]),
    "C": ("C - Des moodles du dragon dans le coin", [
        "Une colonne à gauche des moodles du cavalier, sous le nom du dragon : en haut, sa tête et ses charges (toujours là) ; dessous, un moodle par besoin, seulement quand il pose problème (endurance < 75 %, faim > 0,5, santé < 0,5, humeur > 60), couleurs du jeu (jaune, orange, rouge, rouge sombre ; vert pour le lien fort), flèche de tendance, et la bulle d'aide au survol, comme les moodles du jeu. Le visage jaune, à droite, figure un moodle du cavalier (pour la place).",
        "À coder : un ISUIElement du mod (les moodles du jeu sont en Java, on ne peut pas en ajouter) + 6 icônes 48 px à dessiner (ici provisoires) + bulles. Moyen. Limites : se confond avec les moodles du cavalier si on lit vite (d'où le nom au-dessus) ; prend de la place à droite quand le cavalier a beaucoup de moodles ; survol à la souris seulement (à la manette, pas de bulle).",
    ]),
]
for (v, _, k) in jauges {
    let (t, lines) = jaugeNotes[v]!
    bj.section(t, lines)
    bj.row([("En vol (cadre jaune : zone agrandie dessous)", thumb(jaugeScreens["\(v)_vol"]!, mark: jaugeZone[v]), 1),
            ("Alerte : endurance 18 %, affamé", thumb(jaugeScreens["\(v)_alerte"]!, mark: jaugeZone[v]), 1)])
    let zv = jaugeZooms["\(v)_vol"]!, za = jaugeZooms["\(v)_alerte"]!
    if zv.width + za.width + 24 <= PW - 56 {
        bj.row([("En vol, agrandi × \(k)", zv, 1), ("Alerte, agrandi × \(k)", za, 1)])
    } else {
        bj.row([("En vol, agrandi × \(k)", zv, 1)]); bj.row([("Alerte, agrandi × \(k)", za, 1)])
    }
    if v == "C" {
        bj.c.text("Les six moodles du dragon (icônes provisoires, dessinées pour la maquette) :", 28, bj.y, sys(15, bold: true), PS)
        bj.y += 28
        legendeMoodles(bj.c, 28, bj.y)
        bj.y += MS + 34
    }
}
bj.save(OUT + "/planche_jauges.png")
print("planches ok")
