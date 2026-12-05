"""Image des quatre robes du README (docs/images/robes.png) : R1, N3, G1, P3 en vol plané, fond neutre, avec le
nom de chaque robe, sa chance et ce qu'elle change. Aucune capture d'écran : seulement les rendus sur fond neutre
de robes_planches.py (panels), assemblés par planche.swift (macOS).

  python3 -I -B docs/outils/robes/robes.py . mod      (0.7 : les textures du mod ; avant : prep, puis paint R1 N3 G1 P3)
  python3 -I -B docs/outils/robes/robes_planches.py panels R1 N3 G1 P3
  python3 -I -B docs/outils/robes/image_readme.py docs/images/robes.png
"""
import json, os, struct, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import chemins as C   # noqa: E402

W0, H0 = 546, 414     # taille des rendus « vol » jusqu'à la 0.7.0 ; lue dans les rendus (robes_planches.boxes, 66 px
                      # par case : le dragon de la 0.7 est un peu plus grand, ses rendus aussi)
PAD, LAB = 16, 64
ROBES = [
    ("R1", "Rouille des collines", "40 % des dragons - endurance qui baisse 20 % moins vite"),
    ("N3", "Noir de gouffre", "30 % - souffle : portée + 15 %, 1 zombie de plus ; endurance 10 % plus courte"),
    ("G1", "Gris de rivière", "25 % - vitesse + 15 % ; endurance 10 % plus courte"),
    ("P3", "Pie calcaire", "5 % (rare) - 4 charges de souffle au lieu de 3"),
]


def png_size(path):
    with open(path, "rb") as f:
        head = f.read(24)
    return struct.unpack(">II", head[16:24])


def main(out):
    global W0, H0
    W0, H0 = png_size(os.path.join(C.WORK, "rendus", ROBES[0][0] + "_vol.png"))
    items = []
    for k, (rid, name, txt) in enumerate(ROBES):
        x = PAD + (k % 2) * (W0 + PAD)
        y = PAD + (k // 2) * (H0 + LAB + PAD)
        items.append({"img": os.path.join(C.WORK, "rendus", rid + "_vol.png"), "x": x, "y": y, "w": W0, "h": H0})
        items.append({"text": name, "x": x + 6, "y": y + H0 + 6, "size": 22, "bold": True, "color": [240, 236, 226],
                      "width": W0 - 12})
        items.append({"text": txt, "x": x + 6, "y": y + H0 + 34, "size": 15, "color": [215, 212, 204], "width": W0 - 12})
    spec = {"out": os.path.abspath(out), "w": 2 * W0 + 3 * PAD, "h": 2 * (H0 + LAB) + 3 * PAD, "bg": [58, 60, 56],
            "items": items}
    sp = os.path.join(C.WORK, "planches", "robes_readme.json")
    with open(sp, "w", encoding="utf-8") as f:
        json.dump(spec, f, ensure_ascii=False)
    subprocess.run(["swift", os.path.join(HERE, "planche.swift"), sp], check=True)


if __name__ == "__main__":
    main(sys.argv[1])
