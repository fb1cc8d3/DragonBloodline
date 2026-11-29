"""Petites images RVB en Python standard : lecture BMP (sortie de sips), PNG, recadrage, mise à l'échelle,
flou, collage. Une image = (w, h, bytearray RVB)."""
import math, struct, zlib


class Img:
    def __init__(self, w, h, data=None, fill=(0, 0, 0)):
        self.w, self.h = w, h
        self.d = data if data is not None else bytearray(bytes(fill) * (w * h))

    def get(self, x, y):
        o = (y * self.w + x) * 3
        return self.d[o], self.d[o + 1], self.d[o + 2]

    def crop(self, x0, y0, w, h):
        out = Img(w, h)
        for y in range(h):
            yy = y0 + y
            if 0 <= yy < self.h:
                a = max(0, x0); b = min(self.w, x0 + w)
                if a < b:
                    out.d[(y * w + a - x0) * 3:(y * w + b - x0) * 3] = self.d[(yy * self.w + a) * 3:(yy * self.w + b) * 3]
        return out

    def resize(self, w, h):
        """Réduction par moyenne de boîtes (ou agrandissement au plus proche)."""
        out = Img(w, h)
        sx, sy = self.w / w, self.h / h
        for y in range(h):
            y0 = int(y * sy); y1 = max(y0 + 1, int((y + 1) * sy))
            for x in range(w):
                x0 = int(x * sx); x1 = max(x0 + 1, int((x + 1) * sx))
                r = g = b = n = 0
                for yy in range(y0, min(y1, self.h)):
                    o = (yy * self.w + x0) * 3
                    for _ in range(x0, min(x1, self.w)):
                        r += self.d[o]; g += self.d[o + 1]; b += self.d[o + 2]; n += 1; o += 3
                o = (y * w + x) * 3
                out.d[o] = r // n; out.d[o + 1] = g // n; out.d[o + 2] = b // n
        return out

    def paste_rgba(self, rgba, rw, rh, ox, oy, alpha_k=1.0):
        """Colle une image RVBA (liste de lignes de tuples ou bytearray) en (ox, oy)."""
        for y in range(rh):
            yy = oy + y
            if not 0 <= yy < self.h:
                continue
            for x in range(rw):
                xx = ox + x
                if not 0 <= xx < self.w:
                    continue
                o = (y * rw + x) * 4
                a = rgba[o + 3] / 255.0 * alpha_k
                if a <= 0:
                    continue
                q = (yy * self.w + xx) * 3
                for k in range(3):
                    self.d[q + k] = int(self.d[q + k] * (1 - a) + rgba[o + k] * a + 0.5)

    def fill_rect(self, x0, y0, w, h, col):
        for y in range(max(0, y0), min(self.h, y0 + h)):
            for x in range(max(0, x0), min(self.w, x0 + w)):
                o = (y * self.w + x) * 3
                self.d[o:o + 3] = bytes(col)

    def blit(self, other, ox, oy):
        for y in range(other.h):
            yy = oy + y
            if not 0 <= yy < self.h:
                continue
            a = max(0, ox); b = min(self.w, ox + other.w)
            if a < b:
                self.d[(yy * self.w + a) * 3:(yy * self.w + b) * 3] = other.d[(y * other.w + a - ox) * 3:(y * other.w + b - ox) * 3]

    def save_png(self, path):
        raw = bytearray()
        st = self.w * 3
        for y in range(self.h):
            raw.append(0)
            raw += self.d[y * st:(y + 1) * st]

        def chunk(t, c):
            return struct.pack(">I", len(c)) + t + c + struct.pack(">I", zlib.crc32(t + c) & 0xFFFFFFFF)
        with open(path, "wb") as f:
            f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", self.w, self.h, 8, 2, 0, 0, 0))
                    + chunk(b"IDAT", zlib.compress(bytes(raw), 6)) + chunk(b"IEND", b""))


def read_bmp(path):
    """BMP 24 bits non compressé (écrit par sips) -> Img RVB."""
    d = open(path, "rb").read()
    if d[:2] != b"BM":
        raise ValueError("pas un BMP")
    off = struct.unpack_from("<I", d, 10)[0]
    hs, w, h, planes, bpp = struct.unpack_from("<IiiHH", d, 14)
    comp = struct.unpack_from("<I", d, 30)[0]
    if bpp != 24 or comp != 0:
        raise ValueError(f"BMP {bpp} bits, compression {comp} non lus")
    top_down = h < 0
    h = abs(h)
    stride = (w * 3 + 3) & ~3
    img = Img(w, h)
    for y in range(h):
        sy = y if top_down else h - 1 - y
        row = d[off + sy * stride: off + sy * stride + w * 3]
        line = bytearray(row)
        line[0::3], line[2::3] = row[2::3], row[0::3]    # BGR -> RVB
        img.d[y * w * 3:(y + 1) * w * 3] = line
    return img
