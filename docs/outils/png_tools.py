"""Petits outils PNG en Python standard (pas de Pillow sur le Mac) pour les images du README.

  python3 -I png_tools.py upscale <entrée.png> <sortie.png> [facteur=4]
      agrandit sans flou (plus proche voisin) : pour les icônes 32x32 du jeu.
  python3 -I png_tools.py sheet <sortie.png> <img1.png> <img2.png> ... [--scale 4] [--gap 16] [--bg 2b2b2b] [--cols N]
      met plusieurs images sur un fond uni (planche d'icônes), en grille de N colonnes, chacune agrandie.
      Pour vérifier une image sur les deux thèmes de GitHub : --scale 1 --bg 0d1117 puis --bg ffffff.
  python3 -I png_tools.py info <img.png> ...
      taille, profondeur, type, entrelacement et poids (lit seulement l'en-tête).

PNG lus : 1 à 16 bits, niveaux de gris / RVB / palette / avec alpha, transparence tRNS ; pas les PNG
entrelacés (réenregistrer l'image d'abord). Sortie : RVBA 8 bits. Les scripts se lancent avec python3 -I -B.
"""
import struct, sys, zlib


def read_png(path):
    data = open(path, "rb").read()
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError("pas un PNG : %s" % path)
    p = 8; idat = b""; plte = None; trns = None
    while p < len(data):
        n, typ = struct.unpack(">I4s", data[p:p + 8]); body = data[p + 8:p + 8 + n]; p += 12 + n
        if typ == b"IHDR":
            w, h, depth, ctype, _, _, inter = struct.unpack(">IIBBBBB", body)
        elif typ == b"PLTE":
            plte = body
        elif typ == b"tRNS":
            trns = body
        elif typ == b"IDAT":
            idat += body
        elif typ == b"IEND":
            break
    if inter != 0:
        raise ValueError("%s : PNG entrelacé, non géré (le réenregistrer sans entrelacement)" % path)
    chans = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}[ctype]
    bits = chans * depth
    bpp = max(1, bits // 8)                       # octets par pixel pour le filtre
    raw = zlib.decompress(idat); stride = (w * bits + 7) // 8
    rows = []; prev = bytearray(stride); q = 0
    for _ in range(h):
        f = raw[q]; line = bytearray(raw[q + 1:q + 1 + stride]); q += 1 + stride
        for i in range(stride):
            a = line[i - bpp] if i >= bpp else 0; b = prev[i]; c = prev[i - bpp] if i >= bpp else 0
            if f == 1: line[i] = (line[i] + a) & 255
            elif f == 2: line[i] = (line[i] + b) & 255
            elif f == 3: line[i] = (line[i] + (a + b) // 2) & 255
            elif f == 4:
                pa, pb, pc = abs(b - c), abs(a - c), abs(a + b - 2 * c)
                line[i] = (line[i] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
        rows.append(line); prev = line
    key = None
    if trns and ctype in (0, 2):  # couleur transparente (valeurs sur 16 bits)
        vals = struct.unpack(">%dH" % (len(trns) // 2), trns)
        key = vals[0] if ctype == 0 else tuple(vals[:3])
    px = []
    for line in rows:
        out = []
        if depth < 8:  # 1, 2 ou 4 bits : palette ou gris
            mask = (1 << depth) - 1
            samples = [(line[(x * depth) // 8] >> (8 - depth - (x * depth) % 8)) & mask for x in range(w)]
            for v in samples:
                if ctype == 3:
                    r, g, b = plte[3 * v:3 * v + 3]
                    out.append((r, g, b, trns[v] if trns and v < len(trns) else 255))
                else:
                    g8 = v * 255 // mask
                    out.append((g8, g8, g8, 0 if key == v else 255))
            px.append(out); continue
        step = depth // 8
        for x in range(w):
            s = line[x * chans * step:(x + 1) * chans * step]
            full = [int.from_bytes(s[i * step:(i + 1) * step], "big") for i in range(chans)]
            c = [v >> 8 if step == 2 else v for v in full]  # 16 bits -> octet fort
            if ctype == 6: out.append(tuple(c))
            elif ctype == 2: out.append((c[0], c[1], c[2], 0 if key == tuple(full) else 255))
            elif ctype == 0: out.append((c[0], c[0], c[0], 0 if key == full[0] else 255))
            elif ctype == 4: out.append((c[0], c[0], c[0], c[1]))
            else:
                i = full[0]; r, g, b = plte[3 * i:3 * i + 3]
                out.append((r, g, b, trns[i] if trns and i < len(trns) else 255))
        px.append(out)
    return w, h, px, ctype


def write_png(path, w, h, px):
    raw = b"".join(b"\x00" + bytes(c for p in row for c in p) for row in px)
    def chunk(t, b): return struct.pack(">I", len(b)) + t + b + struct.pack(">I", zlib.crc32(t + b) & 0xffffffff)
    open(path, "wb").write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
                           + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def scaled(px, k):
    return [[p for p in row for _ in range(k)] for row in px for _ in range(k)]


def main(argv):
    if len(argv) < 2 or argv[1] not in ("upscale", "sheet", "info"):
        sys.exit(__doc__)
    cmd = argv[1]
    if cmd == "info":
        import os
        for f in argv[2:]:
            head = open(f, "rb").read(33)
            if head[:8] != b"\x89PNG\r\n\x1a\n":
                print("%s : pas un PNG" % f); continue
            w, h, depth, ct, _, _, inter = struct.unpack(">IIBBBBB", head[16:29])
            print("%s : %dx%d, %d bits, type %d%s, %d Ko" % (f, w, h, depth, ct, ", entrelacé" if inter else "",
                                                           os.path.getsize(f) // 1024))
    elif cmd == "upscale":
        k = int(argv[4]) if len(argv) > 4 else 4
        w, h, px, _ = read_png(argv[2]); write_png(argv[3], w * k, h * k, scaled(px, k))
        print("%s -> %s (%dx%d)" % (argv[2], argv[3], w * k, h * k))
    else:
        args = argv[2:]; opts = {"--scale": "4", "--gap": "16", "--bg": "2b2b2b", "--cols": "0"}
        files = []; i = 1
        while i < len(args):
            if args[i] in opts: opts[args[i]] = args[i + 1]; i += 2
            else: files.append(args[i]); i += 1
        k, gap = int(opts["--scale"]), int(opts["--gap"])
        bg = tuple(int(opts["--bg"][j:j + 2], 16) for j in (0, 2, 4))
        imgs = [read_png(f) for f in files]
        cols = int(opts["--cols"]) or len(imgs)
        cw = max(w for w, _, _, _ in imgs) * k; ch = max(h for _, h, _, _ in imgs) * k
        if cols >= len(imgs):  # une rangée : largeurs propres
            W = sum(w for w, _, _, _ in imgs) * k + gap * (len(imgs) + 1); H = ch + 2 * gap
        else:
            rows_n = (len(imgs) + cols - 1) // cols
            W = cols * cw + gap * (cols + 1); H = rows_n * ch + gap * (rows_n + 1)
        canvas = [[bg + (255,)] * W for _ in range(H)]
        x0, y_row = gap, gap
        for n, (w, h, px, _) in enumerate(imgs):
            if cols < len(imgs):
                x0 = gap + (n % cols) * (cw + gap) + (cw - w * k) // 2
                y_row = gap + (n // cols) * (ch + gap)
            big = scaled(px, k); y0 = y_row + (ch - h * k) // 2
            for y, row in enumerate(big):
                line = canvas[y0 + y]
                for x, (r, g, b, a) in enumerate(row):
                    br, bgc, bb, _ = line[x0 + x]
                    line[x0 + x] = ((r * a + br * (255 - a)) // 255, (g * a + bgc * (255 - a)) // 255,
                                    (b * a + bb * (255 - a)) // 255, 255)
            if cols >= len(imgs):
                x0 += w * k + gap
        write_png(args[0], W, H, canvas)
        print("%s : %d images, %dx%d" % (args[0], len(imgs), W, H))


if __name__ == "__main__":
    try:
        main(sys.argv)
    except (ValueError, OSError, zlib.error) as exc:
        sys.exit("erreur : %s" % exc)
