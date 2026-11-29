"""Lecture seule d'un texture pack PZ (.pack, en-tete PZPK v1).
Format observe (octets du fichier) : 'PZPK', int32 version, int32 nbPages ; par page : chaine (int32 lg + octets),
int32 nbEntrees, int32 alpha ; par entree : chaine nom, x, y, w, h, ox, oy, fw, fh (int32 LE) ; puis int32 taille + PNG.
  python3 -I packread.py list <fichier.pack> [filtre]
  python3 -I packread.py extract <fichier.pack> <dossier_sortie> <nom1> [nom2 ...]   (decoupe chaque image, taille pleine fw x fh)
"""
import struct, sys, os, zlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

def parse(path):
    d = open(path, 'rb').read()
    assert d[:4] == b'PZPK', 'pas un pack PZPK'
    ver, npages = struct.unpack_from('<ii', d, 4); p = 12
    pages = []
    def s():
        nonlocal p
        n, = struct.unpack_from('<i', d, p); p += 4
        v = d[p:p+n].decode('latin-1'); p += n; return v
    for _ in range(npages):
        name = s(); n, alpha = struct.unpack_from('<ii', d, p); p += 8
        ents = []
        for _ in range(n):
            en = s(); vals = struct.unpack_from('<8i', d, p); p += 32
            ents.append((en,) + vals)
        if ver >= 1:
            ln, = struct.unpack_from('<i', d, p); p += 4
            png = d[p:p+ln]; p += ln
        else:
            q = d.index(b'\xef\xbe\xad\xde', p); png = d[p:q]; p = q + 4
        pages.append((name, ents, png))
    return pages

if __name__ == '__main__':
    cmd = sys.argv[1]; pk = sys.argv[2]
    pages = parse(pk)
    if cmd == 'list':
        flt = sys.argv[3].lower() if len(sys.argv) > 3 else ''
        for pname, ents, png in pages:
            for e in ents:
                if flt in e[0].lower(): print(pname, *e)
    elif cmd == 'extract':
        from png_rw import decode_bytes, write
        out = sys.argv[3]; want = set(sys.argv[4:])
        for pname, ents, png in pages:
            hit = [e for e in ents if e[0] in want]
            if not hit: continue
            W, H, px = decode_bytes(png)
            for (en, x, y, w, h, ox, oy, fw, fh) in hit:
                buf = bytearray(fw * fh * 4)
                for j in range(h):
                    for i in range(w):
                        si = ((y + j) * W + x + i) * 4; di = ((oy + j) * fw + ox + i) * 4
                        buf[di:di+4] = px[si:si+4]
                write(os.path.join(out, en + '.png'), fw, fh, buf)
                print('ok', en, fw, fh, 'trim', w, h, 'off', ox, oy)
