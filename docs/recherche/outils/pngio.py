"""Minimal PNG read/write (8-bit gray/RGB/RGBA/palette, non-interlaced), pure stdlib."""
import zlib, struct
def read(path):
    d = open(path, 'rb').read(); assert d[:8] == b'\x89PNG\r\n\x1a\n'
    p = 8; idat = b''; plte = None; trns = None
    while p < len(d):
        ln, = struct.unpack('>I', d[p:p+4]); t = d[p+4:p+8]; c = d[p+8:p+8+ln]; p += 12 + ln
        if t == b'IHDR': w, h, bd, ct, _, _, il = struct.unpack('>IIBBBBB', c)
        elif t == b'PLTE': plte = c
        elif t == b'tRNS': trns = c
        elif t == b'IDAT': idat += c
        elif t == b'IEND': break
    assert bd == 8 and il == 0, (bd, il)
    ch = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}[ct]
    raw = zlib.decompress(idat); stride = w * ch
    out = bytearray(w * h * 4); prev = bytearray(stride); q = 0
    for y in range(h):
        f = raw[q]; line = bytearray(raw[q+1:q+1+stride]); q += 1 + stride
        for i in range(stride):
            a = line[i-ch] if i >= ch else 0; b = prev[i]; c = prev[i-ch] if i >= ch else 0
            if f == 1: line[i] = (line[i] + a) & 255
            elif f == 2: line[i] = (line[i] + b) & 255
            elif f == 3: line[i] = (line[i] + ((a + b) >> 1)) & 255
            elif f == 4:
                pa, pb, pc = abs(b - c), abs(a - c), abs(a + b - 2*c)
                pr = a if pa <= pb and pa <= pc else (b if pb <= pc else c)
                line[i] = (line[i] + pr) & 255
        prev = line
        for x in range(w):
            o = (y*w + x) * 4
            if ct == 6: out[o:o+4] = line[x*4:x*4+4]
            elif ct == 2: out[o:o+3] = line[x*3:x*3+3]; out[o+3] = 255
            elif ct == 0: v = line[x]; out[o:o+4] = bytes((v, v, v, 255))
            elif ct == 4: v = line[x*2]; out[o:o+4] = bytes((v, v, v, line[x*2+1]))
            elif ct == 3:
                k = line[x]; out[o:o+3] = plte[k*3:k*3+3]; out[o+3] = trns[k] if trns and k < len(trns) else 255
    return w, h, out
def write(path, w, h, rgba):
    raw = bytearray()
    for y in range(h): raw.append(0); raw += rgba[y*w*4:(y+1)*w*4]
    def chunk(t, c): return struct.pack('>I', len(c)) + t + c + struct.pack('>I', zlib.crc32(t + c) & 0xffffffff)
    open(path, 'wb').write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 6, 0, 0, 0)) + chunk(b'IDAT', zlib.compress(bytes(raw), 9)) + chunk(b'IEND', b''))
