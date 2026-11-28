"""Images animées en Python standard (pas de Pillow, pas de ffmpeg) pour les README de mods.

  python3 -I gif_writer.py gif  <sortie.gif> <délai_ms> <img1.png> <img2.png> ... [--matte 808080] [--dither] [--colors 255]
  python3 -I gif_writer.py apng <sortie.png> <délai_ms> <img1.png> <img2.png> ... [--colors 256]
  python3 -I gif_writer.py pulse <icône.png> <sortie.gif|.png> [--scale 4] [--frames 16] [--ms 70]
      démo : l'icône « respire » (lueur et taille qui pulsent), fond transparent.
  python3 -I gif_writer.py info <fichier.gif|.png>     nombre d'images, taille, délais
  python3 -I gif_writer.py selftest [dossier]           encode puis redécode, vérifie pixel à pixel

GIF : 256 couleurs au plus (palette commune calculée par coupe médiane), transparence tout-ou-rien ;
les bords semi-transparents sont mélangés à la couleur --matte (gris moyen par défaut : lisible sur
fond clair et sombre). APNG : PNG animé, millions de couleurs et vraie transparence (bords lisses) ;
--colors 256 le passe en palette avec transparence par couleur (3 à 4 fois plus léger).
Une image = liste de lignes de tuples (r, g, b, a), comme png_tools.py.
"""
import struct, sys, zlib

# ---------------------------------------------------------------- PNG (lecture) ---------------

def read_png(path):
    """Renvoie (w, h, px) avec px[y][x] = (r, g, b, a). PNG 8 bits non entrelacé."""
    data = open(path, "rb").read()
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError("pas un PNG : %s" % path)
    p = 8; idat = b""; plte = trns = None
    while p < len(data):
        n, typ = struct.unpack(">I4s", data[p:p + 8]); body = data[p + 8:p + 8 + n]; p += 12 + n
        if typ == b"IHDR": w, h, depth, ctype, _, _, inter = struct.unpack(">IIBBBBB", body)
        elif typ == b"PLTE": plte = body
        elif typ == b"tRNS": trns = body
        elif typ == b"IDAT": idat += body
        elif typ == b"IEND": break
    if depth != 8 or inter:
        raise ValueError("%s : PNG 8 bits non entrelacé seulement" % path)
    bpp = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}[ctype]
    raw = zlib.decompress(idat); stride = w * bpp; prev = bytearray(stride); q = 0; px = []
    for _ in range(h):
        f = raw[q]; line = bytearray(raw[q + 1:q + 1 + stride]); q += 1 + stride
        if f:
            for i in range(stride):
                a = line[i - bpp] if i >= bpp else 0; b = prev[i]; c = prev[i - bpp] if i >= bpp else 0
                if f == 1: line[i] = (line[i] + a) & 255
                elif f == 2: line[i] = (line[i] + b) & 255
                elif f == 3: line[i] = (line[i] + (a + b) // 2) & 255
                else:
                    pa, pb, pc = abs(b - c), abs(a - c), abs(a + b - 2 * c)
                    line[i] = (line[i] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
        prev = line; row = []
        for x in range(w):
            s = line[x * bpp:(x + 1) * bpp]
            if ctype == 6: row.append(tuple(s))
            elif ctype == 2: row.append((s[0], s[1], s[2], 255))
            elif ctype == 0: row.append((s[0], s[0], s[0], 255))
            elif ctype == 4: row.append((s[0], s[0], s[0], s[1]))
            else:
                i = s[0]; r, g, b = plte[3 * i:3 * i + 3]
                row.append((r, g, b, trns[i] if trns and i < len(trns) else 255))
        px.append(row)
    return w, h, px


def _chunk(t, b):
    return struct.pack(">I", len(b)) + t + b + struct.pack(">I", zlib.crc32(t + b) & 0xffffffff)


def write_png(path, px):
    h, w = len(px), len(px[0])
    raw = b"".join(b"\x00" + bytes(c for p in row for c in p) for row in px)
    open(path, "wb").write(b"\x89PNG\r\n\x1a\n" + _chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
                           + _chunk(b"IDAT", zlib.compress(raw, 9)) + _chunk(b"IEND", b""))

# ---------------------------------------------------------------- palette ----------------------

def median_cut(hist, n):
    """hist : {couleur (tuple de k canaux) : nombre}. Renvoie au plus n couleurs moyennes."""
    boxes = [list(hist.items())]
    while len(boxes) < n:
        best = None; score = -1
        for bi, box in enumerate(boxes):
            if len(box) < 2: continue
            k = len(box[0][0])
            rng = [max(c[i] for c, _ in box) - min(c[i] for c, _ in box) for i in range(k)]
            s = max(rng) * (sum(m for _, m in box) ** 0.5)
            if s > score: score, best, axis = s, bi, rng.index(max(rng))
        if best is None or score <= 0: break
        box = sorted(boxes.pop(best), key=lambda cm: cm[0][axis])
        tot = sum(m for _, m in box); acc = 0; cut = 1
        for i, (_, m) in enumerate(box):
            acc += m
            if acc >= tot / 2: cut = max(1, min(len(box) - 1, i + 1)); break
        boxes += [box[:cut], box[cut:]]
    pal = []
    for box in boxes:
        tot = sum(m for _, m in box); k = len(box[0][0])
        pal.append(tuple(int(round(sum(c[i] * m for c, m in box) / tot)) for i in range(k)))
    return pal


class Quantizer:
    """Associe chaque couleur à l'entrée la plus proche de la palette (cache sur 6 bits par canal)."""
    def __init__(self, pal):
        self.pal = pal; self.cache = {}

    def index(self, c):
        key = tuple(v >> 2 for v in c)
        i = self.cache.get(key)
        if i is None:
            best = 1 << 30
            for j, p in enumerate(self.pal):
                d = 0
                for a, b in zip(c, p): d += (a - b) * (a - b)
                if d < best: best, i = d, j
            self.cache[key] = i
        return i

# ---------------------------------------------------------------- GIF --------------------------

def lzw_encode(indices, min_size):
    """Compression LZW du GIF (codes de longueur variable, poids faible d'abord)."""
    clear = 1 << min_size; eoi = clear + 1
    out = bytearray(); bits = 0; nbits = 0
    size = min_size + 1; nxt = eoi + 1; table = {}
    def emit(code):
        nonlocal bits, nbits
        bits |= code << nbits; nbits += size
        while nbits >= 8:
            out.append(bits & 255); bits >>= 8; nbits -= 8
    emit(clear)
    it = iter(indices); w = next(it)
    for k in it:
        key = (w << 8) | k
        code = table.get(key)
        if code is not None:
            w = code; continue
        emit(w)
        table[key] = nxt; nxt += 1
        if nxt - 1 == (1 << size) and size < 12:
            size += 1
        if nxt == 4096:                      # table pleine : on repart de zéro
            emit(clear); table = {}; size = min_size + 1; nxt = eoi + 1
        w = k
    emit(w); emit(eoi)
    if nbits: out.append(bits & 255)
    return bytes(out)


def _subblocks(b):
    return b"".join(bytes([len(b[i:i + 255])]) + b[i:i + 255] for i in range(0, len(b), 255)) + b"\x00"


def _bbox(frame, test):
    ys = [y for y, row in enumerate(frame) if any(test(p) for p in row)]
    if not ys: return 0, 0, 1, 1
    xs = [x for row in frame[ys[0]:ys[-1] + 1] for x, p in enumerate(row) if test(p)]
    return min(xs), ys[0], max(xs) + 1, ys[-1] + 1


def pad_frames(frames, anchors=None):
    """Met des images de tailles différentes sur un cadre commun. anchors[i] = (ax, ay) : point de
    l'image i qui doit rester fixe (ex. la selle d'un sprite) ; par défaut le centre."""
    if anchors is None and len({(len(f), len(f[0])) for f in frames}) == 1:
        return frames
    if anchors is None:
        anchors = [(len(f[0]) / 2, len(f) / 2) for f in frames]
    left = max(ax for ax, _ in anchors); top = max(ay for _, ay in anchors)
    W = int(left + max(len(f[0]) - ax for f, (ax, _) in zip(frames, anchors)) + 1)
    H = int(top + max(len(f) - ay for f, (_, ay) in zip(frames, anchors)) + 1)
    out = []
    for f, (ax, ay) in zip(frames, anchors):
        ox, oy = int(round(left - ax)), int(round(top - ay))
        c = [[(0, 0, 0, 0)] * W for _ in range(H)]
        for y, row in enumerate(f):
            if 0 <= y + oy < H: c[y + oy][ox:ox + len(row)] = row[:max(0, W - ox)]
        out.append([r[:W] for r in c])
    return out


def write_gif(path, frames, delay_ms=80, loop=0, matte=(128, 128, 128), dither=False, colors=255, alpha_cut=96):
    """frames : liste d'images RVBA (tailles différentes : centrées, voir pad_frames). delay_ms : nombre ou liste."""
    frames = pad_frames(frames)
    h, w = len(frames[0]), len(frames[0][0])
    delays = delay_ms if isinstance(delay_ms, (list, tuple)) else [delay_ms] * len(frames)
    transparent = any(p[3] < alpha_cut for f in frames for row in f for p in row)
    def flat(p):                              # mélange les bords semi-transparents avec matte
        r, g, b, a = p
        if a == 255: return (r, g, b)
        return tuple((c * a + m * (255 - a)) // 255 for c, m in zip((r, g, b), matte))
    hist = {}
    step = max(1, (w * h * len(frames)) // 200000)   # échantillon pour la palette
    n = 0
    for f in frames:
        for row in f:
            for p in row:
                n += 1
                if n % step or p[3] < alpha_cut: continue
                c = flat(p); key = (c[0] & 0xfc, c[1] & 0xfc, c[2] & 0xfc)
                hist[key] = hist.get(key, 0) + 1
    ncol = max(2, min(colors, 255 if transparent else 256))
    pal = median_cut(hist or {(0, 0, 0): 1}, ncol)
    q = Quantizer(pal); off = 1 if transparent else 0
    allpal = ([(0, 0, 0)] if transparent else []) + pal
    bitsz = max(1, (len(allpal) - 1).bit_length()); tsize = 1 << bitsz
    allpal += [(0, 0, 0)] * (tsize - len(allpal))
    bayer = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
    out = bytearray(b"GIF89a" + struct.pack("<HHBBB", w, h, 0xF0 | (bitsz - 1), 0, 0))
    out += bytes(c for p in allpal for c in p)
    out += b"\x21\xFF\x0BNETSCAPE2.0\x03\x01" + struct.pack("<H", loop) + b"\x00"
    prev = None
    for fi, f in enumerate(frames):
        idx = []
        for y, row in enumerate(f):
            line = []
            for x, p in enumerate(row):
                if transparent and p[3] < alpha_cut: line.append(0); continue
                c = flat(p)
                if dither:
                    d = (bayer[y & 3][x & 3] - 7.5) * 1.2
                    c = tuple(min(255, max(0, int(v + d))) for v in c)
                line.append(q.index(c) + off)
            idx.append(line)
        if transparent:                       # chaque image efface la précédente (disposition 2)
            x0, y0, x1, y1 = _bbox(idx, lambda i: i != 0); disposal = 2
        elif prev is None:
            x0, y0, x1, y1 = 0, 0, w, h; disposal = 1
        else:                                 # fond opaque : seulement la zone qui change
            diff = [[a != b for a, b in zip(r1, r2)] for r1, r2 in zip(idx, prev)]
            x0, y0, x1, y1 = _bbox(diff, bool); disposal = 1
        if fi == 0 and not transparent: x0, y0, x1, y1 = 0, 0, w, h
        prev = idx
        sub = [i for row in idx[y0:y1] for i in row[x0:x1]]
        packed = (disposal << 2) | (1 if transparent else 0)
        out += b"\x21\xF9\x04" + struct.pack("<BHB", packed, max(2, round(delays[fi] / 10)), 0) + b"\x00"
        out += b"\x2C" + struct.pack("<HHHHB", x0, y0, x1 - x0, y1 - y0, 0)
        mins = max(2, bitsz)
        out += bytes([mins]) + _subblocks(lzw_encode(sub, mins))
    out += b"\x3B"
    open(path, "wb").write(out)
    return len(out)


def read_gif(path):
    """Décodeur GIF minimal (pour l'auto-test) : renvoie (w, h, [images RVBA composées], délais ms)."""
    d = open(path, "rb").read(); assert d[:6] in (b"GIF89a", b"GIF87a")
    w, h, pk, bg, _ = struct.unpack("<HHBBB", d[6:13]); p = 13
    gct = None
    if pk & 0x80:
        n = 2 << (pk & 7); gct = d[p:p + 3 * n]; p += 3 * n
    canvas = [[(0, 0, 0, 0)] * w for _ in range(h)]; frames = []; delays = []
    gce = (0, 0, None)
    while True:
        b = d[p]; p += 1
        if b == 0x3B: break
        if b == 0x21:
            label = d[p]; p += 1
            if label == 0xF9:
                _, pk2, dl, ti = struct.unpack("<BBHB", d[p:p + 5])
                gce = ((pk2 >> 2) & 7, dl, ti if pk2 & 1 else None)
            while d[p]: p += d[p] + 1
            p += 1; continue
        x0, y0, fw, fh, pk3 = struct.unpack("<HHHHB", d[p:p + 9]); p += 9
        pal = gct
        if pk3 & 0x80:
            n = 2 << (pk3 & 7); pal = d[p:p + 3 * n]; p += 3 * n
        mins = d[p]; p += 1; data = bytearray()
        while d[p]: data += d[p + 1:p + 1 + d[p]]; p += d[p] + 1
        p += 1
        # décodage LZW
        clear = 1 << mins; eoi = clear + 1; size = mins + 1
        table = [bytes([i]) for i in range(clear)] + [b"", b""]
        bitpos = 0; out = bytearray(); prevs = None; nbits = len(data) * 8
        acc = int.from_bytes(data, "little")
        while bitpos + size <= nbits:
            code = (acc >> bitpos) & ((1 << size) - 1); bitpos += size
            if code == clear:
                table = table[:clear + 2]; size = mins + 1; prevs = None; continue
            if code == eoi: break
            if code < len(table): s = table[code]; entry = s
            else: s = prevs + prevs[:1]
            out += s
            if prevs is not None:
                table.append(prevs + s[:1])
                if len(table) == (1 << size) and size < 12: size += 1
            prevs = s
        disposal, dl, ti = gce
        before = [row[:] for row in canvas]
        for i, ci in enumerate(out[:fw * fh]):
            if ci == ti: continue
            yy, xx = y0 + i // fw, x0 + i % fw
            canvas[yy][xx] = (pal[3 * ci], pal[3 * ci + 1], pal[3 * ci + 2], 255)
        frames.append([row[:] for row in canvas]); delays.append(dl * 10)
        if disposal == 2:
            for yy in range(y0, y0 + fh): canvas[yy][x0:x0 + fw] = [(0, 0, 0, 0)] * fw
        elif disposal == 3:
            canvas = before
        gce = (0, 0, None)
    return w, h, frames, delays

# ---------------------------------------------------------------- APNG -------------------------

def write_apng(path, frames, delay_ms=80, loop=0, colors=0):
    """PNG animé (APNG) : vraie transparence. colors=256 : version en palette, plus légère."""
    frames = pad_frames(frames)
    h, w = len(frames[0]), len(frames[0][0])
    delays = delay_ms if isinstance(delay_ms, (list, tuple)) else [delay_ms] * len(frames)
    pal = None
    if colors:
        hist = {}
        step = max(1, (w * h * len(frames)) // 200000); n = 0
        for f in frames:
            for row in f:
                for p in row:
                    n += 1
                    if n % step: continue
                    key = (0, 0, 0, 0) if p[3] == 0 else (p[0] & 0xfc, p[1] & 0xfc, p[2] & 0xfc, p[3] & 0xf0 | 0x0f if p[3] < 255 else 255)
                    hist[key] = hist.get(key, 0) + 1
        pal = [(0, 0, 0, 0)] + [c for c in median_cut(hist, colors - 1) if c != (0, 0, 0, 0)]
        q = Quantizer(pal)
    out = bytearray(b"\x89PNG\r\n\x1a\n")
    out += _chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 3 if pal else 6, 0, 0, 0))
    out += _chunk(b"acTL", struct.pack(">II", len(frames), loop))
    if pal:
        out += _chunk(b"PLTE", bytes(c for p in pal for c in p[:3]))
        out += _chunk(b"tRNS", bytes(p[3] for p in pal))
    seq = 0
    for fi, f in enumerate(frames):
        if fi == 0: x0, y0, x1, y1 = 0, 0, w, h
        else: x0, y0, x1, y1 = _bbox(f, lambda p: p[3] > 0)
        rows = [row[x0:x1] for row in f[y0:y1]]
        if pal:
            raw = b"".join(b"\x00" + bytes(0 if p[3] == 0 else q.index(p) for p in row) for row in rows)
        else:
            raw = b"".join(b"\x00" + bytes(c for p in row for c in p) for row in rows)
        out += _chunk(b"fcTL", struct.pack(">IIIIIHHBB", seq, x1 - x0, y1 - y0, x0, y0,
                                            int(delays[fi]), 1000, 1, 0)); seq += 1
        z = zlib.compress(raw, 9)
        if fi == 0: out += _chunk(b"IDAT", z)
        else: out += _chunk(b"fdAT", struct.pack(">I", seq) + z); seq += 1
    out += _chunk(b"IEND", b"")
    open(path, "wb").write(out)
    return len(out)


def info(path):
    d = open(path, "rb").read()
    if d[:3] == b"GIF":
        w, h, frames, delays = read_gif(path)
        return "%s : GIF %dx%d, %d images, délais %s ms, %d octets" % (path, w, h, len(frames), sorted(set(delays)), len(d))
    p = 8; n = 0; w = h = 0; actl = None
    while p < len(d):
        ln, t = struct.unpack(">I4s", d[p:p + 8])
        if t == b"IHDR": w, h = struct.unpack(">II", d[p + 8:p + 16])
        if t == b"acTL": actl = struct.unpack(">II", d[p + 8:p + 16])
        if t == b"fcTL": n += 1
        p += 12 + ln
    kind = "APNG %d images (boucle %s)" % (actl[0], "infinie" if actl[1] == 0 else actl[1]) if actl else "PNG fixe"
    return "%s : %s %dx%d, %d octets" % (path, kind, w, h, len(d))

# ---------------------------------------------------------------- démo et tests ----------------

def upscale(px, k):
    return [[p for p in row for _ in range(k)] for row in px for _ in range(k)]


def pulse_frames(px, scale=4, nframes=16):
    """L'icône grossit un peu et s'entoure d'une lueur de sa propre couleur, en boucle."""
    import math
    h, w = len(px), len(px[0]); big = upscale(px, scale)
    H, W = h * scale, w * scale; pad = scale * 4; CW, CH = W + 2 * pad, H + 2 * pad
    opaque = [p for row in px for p in row if p[3] > 128]
    glow = tuple(sum(p[i] for p in opaque) // max(1, len(opaque)) for i in range(3))
    glow = tuple(min(255, int(c * 1.4 + 40)) for c in glow)
    # masque flou de la silhouette (flou par boîte, deux passes)
    mask = [[0.0] * CW for _ in range(CH)]
    for y in range(H):
        for x in range(W):
            mask[y + pad][x + pad] = big[y][x][3] / 255.0
    r = scale * 2
    for _ in range(2):
        mask = [[sum(row[max(0, x - r):x + r + 1]) / (2 * r + 1) for x in range(CW)] for row in mask]
        cols = list(zip(*mask))
        cols = [[sum(c[max(0, y - r):y + r + 1]) / (2 * r + 1) for y in range(CH)] for c in cols]
        mask = [list(t) for t in zip(*cols)]
    frames = []
    for i in range(nframes):
        t = (1 - math.cos(2 * math.pi * i / nframes)) / 2       # 0 -> 1 -> 0
        s = 1.0 + 0.08 * t; strength = 0.25 + 0.75 * t
        img = []
        for y in range(CH):
            row = []
            for x in range(CW):
                a = min(1.0, mask[y][x] * 1.6) * strength
                # échantillon de l'icône agrandie de s, centrée
                sx = (x - CW / 2) / s + W / 2; sy = (y - CH / 2) / s + H / 2
                ix, iy = int(sx), int(sy)
                if 0 <= ix < W and 0 <= iy < H and big[iy][ix][3]:
                    pr, pg, pb, pa = big[iy][ix]; fa = pa / 255.0
                    lit = 1.0 + 0.25 * t
                    c = [min(255, pr * lit), min(255, pg * lit), min(255, pb * lit)]
                    oa = fa + a * (1 - fa)
                    col = tuple(int((c[k] * fa + glow[k] * a * (1 - fa)) / oa) for k in range(3))
                    row.append(col + (int(oa * 255),))
                else:
                    row.append(glow + (int(a * 200),))
            img.append(row)
        frames.append(img)
    return frames


def selftest(d="selftest_out"):
    import random, os
    os.makedirs(d, exist_ok=True)
    random.seed(1)
    W, H = 40, 30
    frames = []
    for i in range(5):                                       # dégradés + zone transparente qui bouge
        f = [[((x * 6 + i * 9) % 256, (y * 8) % 256, (x * y + i * 30) % 256, 0 if (x - 8 * i) % 40 < 6 else 255)
              for x in range(W)] for y in range(H)]
        frames.append(f)
    g = os.path.join(d, "t.gif"); write_gif(g, frames, 100, colors=255)
    w, h, dec, delays = read_gif(g)
    assert (w, h, len(dec)) == (W, H, 5) and delays == [100] * 5, (w, h, len(dec), delays)
    worst = 0
    for f, df in zip(frames, dec):
        for r1, r2 in zip(f, df):
            for a, b in zip(r1, r2):
                if a[3] < 96: assert b[3] == 0, (a, b); continue
                assert b[3] == 255
                worst = max(worst, max(abs(x - y) for x, y in zip(a[:3], b[:3])))
    # LZW longue (> 4096 codes : remise à zéro de la table) avec données aléatoires
    big = [[(random.randrange(256), random.randrange(256), random.randrange(256), 255) for x in range(200)] for y in range(200)]
    g2 = os.path.join(d, "t2.gif"); write_gif(g2, [big], 100, colors=16)
    _, _, dec2, _ = read_gif(g2)
    pal16 = set(p for row in dec2[0] for p in row)
    assert len(pal16) <= 16, len(pal16)
    a = os.path.join(d, "t.png"); write_apng(a, frames, 100)
    print("selftest ok : GIF relu pixel à pixel (écart max %d sur 255 dû à la palette), table LZW pleine ok, %s" % (worst, info(a)))


def main(argv):
    if len(argv) < 2: sys.exit(__doc__)
    cmd, args = argv[1], argv[2:]
    opts = {}
    rest = []
    i = 0
    while i < len(args):
        if args[i] == "--dither": opts["dither"] = True; i += 1
        elif args[i].startswith("--"): opts[args[i][2:]] = args[i + 1]; i += 2
        else: rest.append(args[i]); i += 1
    if cmd == "selftest": selftest(*rest)
    elif cmd == "info":
        for f in rest: print(info(f))
    elif cmd in ("gif", "apng"):
        out, ms, files = rest[0], int(rest[1]), rest[2:]
        frames = [read_png(f)[2] for f in files]
        if cmd == "gif":
            m = opts.get("matte", "808080"); matte = tuple(int(m[j:j + 2], 16) for j in (0, 2, 4))
            n = write_gif(out, frames, ms, matte=matte, dither=opts.get("dither", False), colors=int(opts.get("colors", 255)))
        else:
            n = write_apng(out, frames, ms, colors=int(opts.get("colors", 0)))
        print("%s : %d images, %d octets" % (out, len(frames), n))
    elif cmd == "pulse":
        src, out = rest
        _, _, px = read_png(src)
        frames = pulse_frames(px, int(opts.get("scale", 4)), int(opts.get("frames", 16)))
        ms = int(opts.get("ms", 70))
        n = write_apng(out, frames, ms, colors=256) if out.endswith(".png") else write_gif(out, frames, ms)
        print("%s : %d images, %d octets" % (out, len(frames), n))
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv)
