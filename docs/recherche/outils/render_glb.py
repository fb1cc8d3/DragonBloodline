"""Tiny pure-Python skinned GLB renderer (untrusted input, read-only).
python3 -I render_glb.py <file.glb> <out.png> [anim_name_substring] [time] [size]
Ortho camera: 30 deg elevation, 45 deg azimuth (PZ-like iso). Flat Lambert shading, z-buffer."""
import json, struct, sys, math, zlib

sys.path = [p for p in sys.path if p]  # no cwd
path, out = sys.argv[1], sys.argv[2]
anim_sel = sys.argv[3] if len(sys.argv) > 3 else None
t_sel = float(sys.argv[4]) if len(sys.argv) > 4 else 0.0
SIZE = int(sys.argv[5]) if len(sys.argv) > 5 else 360

data = open(path, "rb").read()
off = 12
js = None; binc = b""
while off < len(data):
    clen, ctype = struct.unpack_from("<II", data, off)
    chunk = data[off + 8: off + 8 + clen]
    if ctype == 0x4E4F534A: js = json.loads(chunk)
    elif ctype == 0x004E4942: binc = chunk
    off += 8 + clen

CS = {5120: 1, 5121: 1, 5122: 2, 5123: 2, 5125: 4, 5126: 4}
TN = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
FM = {5126: "f", 5125: "I", 5123: "H", 5121: "B", 5122: "h", 5120: "b"}

def acc(i):
    a = js["accessors"][i]; bv = js["bufferViews"][a["bufferView"]]
    n = TN[a["type"]]; cs = CS[a["componentType"]]
    st = bv.get("byteStride", n * cs); base = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    f = "<" + FM[a["componentType"]] * n
    res = [struct.unpack_from(f, binc, base + k * st) for k in range(a["count"])]
    if a.get("normalized") and a["componentType"] in (5121, 5123):
        m = 255.0 if a["componentType"] == 5121 else 65535.0
        res = [tuple(x / m for x in r) for r in res]
    return res

def mat_mul(a, b):  # column-major 4x4 lists
    r = [0.0] * 16
    for c in range(4):
        for rr in range(4):
            r[c * 4 + rr] = sum(a[k * 4 + rr] * b[c * 4 + k] for k in range(4))
    return r

def trs(t, q, s):
    x, y, z, w = q
    m = [1 - 2*(y*y+z*z), 2*(x*y+z*w), 2*(x*z-y*w), 0,
         2*(x*y-z*w), 1 - 2*(x*x+z*z), 2*(y*z+x*w), 0,
         2*(x*z+y*w), 2*(y*z-x*w), 1 - 2*(x*x+y*y), 0,
         0, 0, 0, 1]
    for c in range(3):
        for rr in range(3): m[c*4+rr] *= s[c]
    m[12], m[13], m[14] = t
    return m

def xf(m, v):
    return (m[0]*v[0]+m[4]*v[1]+m[8]*v[2]+m[12], m[1]*v[0]+m[5]*v[1]+m[9]*v[2]+m[13], m[2]*v[0]+m[6]*v[1]+m[10]*v[2]+m[14])

nodes = js["nodes"]
local = []
for n in nodes:
    local.append([list(n.get("translation", [0,0,0])), list(n.get("rotation", [0,0,0,1])), list(n.get("scale", [1,1,1]))])

# animation sampling
if anim_sel:
    an = next((a for a in js.get("animations", []) if anim_sel.lower() in (a.get("name") or "").lower()), None)
    if an:
        for ch in an["channels"]:
            smp = an["samplers"][ch["sampler"]]
            times = [x[0] for x in acc(smp["input"])]
            vals = acc(smp["output"])
            if smp.get("interpolation") == "CUBICSPLINE":
                vals = vals[1::3]
            t = min(max(t_sel, times[0]), times[-1])
            k = 0
            while k + 1 < len(times) and times[k + 1] < t: k += 1
            k2 = min(k + 1, len(times) - 1)
            u = 0 if k2 == k or times[k2] == times[k] else (t - times[k]) / (times[k2] - times[k])
            v = [a + (b - a) * u for a, b in zip(vals[k], vals[k2])]
            if ch["target"]["path"] == "rotation":
                l = math.sqrt(sum(x*x for x in v)) or 1; v = [x / l for x in v]
            idx = {"translation": 0, "rotation": 1, "scale": 2}.get(ch["target"]["path"])
            if idx is not None and "node" in ch["target"]:
                local[ch["target"]["node"]][idx] = v
        print("anim", an.get("name"), "t", t_sel)

world = [None] * len(nodes)
parent = {}
for i, n in enumerate(nodes):
    for c in n.get("children", []): parent[c] = i
def wm(i):
    if world[i] is None:
        m = trs(*local[i])
        world[i] = mat_mul(wm(parent[i]), m) if i in parent else m
    return world[i]

# PNG decode (8-bit RGB/RGBA/palette-less)
def png_decode(b):
    assert b[:8] == b"\x89PNG\r\n\x1a\n"
    p = 8; idat = b""; plte = None; trns = None
    while p < len(b):
        ln, = struct.unpack(">I", b[p:p+4]); ty = b[p+4:p+8]; d = b[p+8:p+8+ln]; p += 12 + ln
        if ty == b"IHDR": w, h, bd, ct = struct.unpack(">IIBB", d[:10])
        elif ty == b"PLTE": plte = d
        elif ty == b"tRNS": trns = d
        elif ty == b"IDAT": idat += d
    raw = zlib.decompress(idat)
    ch = {2: 3, 6: 4, 3: 1, 0: 1, 4: 2}[ct]
    bpp = ch if bd == 8 else 1
    stride = w * ch if bd == 8 else (w * bd + 7) // 8
    rows = []; prev = bytearray(stride); q = 0
    for y in range(h):
        f = raw[q]; line = bytearray(raw[q+1:q+1+stride]); q += 1 + stride
        for x in range(stride):
            a = line[x-bpp] if x >= bpp else 0; c = prev[x-bpp] if x >= bpp else 0; up = prev[x]
            if f == 1: line[x] = (line[x] + a) & 255
            elif f == 2: line[x] = (line[x] + up) & 255
            elif f == 3: line[x] = (line[x] + (a + up) // 2) & 255
            elif f == 4:
                pp = a + up - c; pa, pb, pc = abs(pp-a), abs(pp-up), abs(pp-c)
                line[x] = (line[x] + (a if pa <= pb and pa <= pc else up if pb <= pc else c)) & 255
        rows.append(line); prev = line
    px = []
    for y in range(h):
        r = []
        for x in range(w):
            if ct == 3:
                if bd == 8: i = rows[y][x]
                else:
                    per = 8 // bd; byte = rows[y][x // per]; sh = 8 - bd * (x % per + 1); i = (byte >> sh) & ((1 << bd) - 1)
                r.append(tuple(plte[i*3:i*3+3]))
            elif ct in (2, 6): r.append(tuple(rows[y][x*ch:x*ch+3]))
            else: r.append((rows[y][x*ch],) * 3)
        px.append(r)
    return w, h, px

tex = {}
def material_color(mi):
    if mi is None: return ((200, 200, 200), None)
    m = js["materials"][mi]; pbr = m.get("pbrMetallicRoughness", {})
    f = pbr.get("baseColorFactor", [1, 1, 1, 1])
    lin2s = lambda c: int(255 * (c ** (1/2.2)))
    col = tuple(lin2s(c) for c in f[:3])
    t = pbr.get("baseColorTexture")
    if t is not None:
        img = js["textures"][t["index"]]["source"]
        if img not in tex:
            im = js["images"][img]; bv = js["bufferViews"][im["bufferView"]]
            b = binc[bv.get("byteOffset", 0): bv.get("byteOffset", 0) + bv["byteLength"]]
            tex[img] = png_decode(b) if b[:4] == b"\x89PNG" else None
        return (col, tex[img])
    return (col, None)

tris = []
for ni, n in enumerate(nodes):
    if "mesh" not in n: continue
    mesh = js["meshes"][n["mesh"]]
    skin = js["skins"][n["skin"]] if "skin" in n else None
    if skin:
        ibm = acc(skin["inverseBindMatrices"])
        jm = [mat_mul(wm(j), list(ibm[k])) for k, j in enumerate(skin["joints"])]
    for p in mesh["primitives"]:
        pos = acc(p["attributes"]["POSITION"])
        uv = acc(p["attributes"]["TEXCOORD_0"]) if "TEXCOORD_0" in p["attributes"] else None
        if skin and "JOINTS_0" in p["attributes"]:
            J = acc(p["attributes"]["JOINTS_0"]); W = acc(p["attributes"]["WEIGHTS_0"])
            P = []
            for v, jj, ww in zip(pos, J, W):
                s = [0.0, 0.0, 0.0]; tw = sum(ww) or 1
                for j, w in zip(jj, ww):
                    if w > 0:
                        q = xf(jm[j], v); s = [s[0]+q[0]*w/tw, s[1]+q[1]*w/tw, s[2]+q[2]*w/tw]
                P.append(s)
        else:
            m = wm(ni); P = [xf(m, v) for v in pos]
        idx = [i[0] for i in acc(p["indices"])] if "indices" in p else list(range(len(P)))
        col, tx = material_color(p.get("material"))
        for k in range(0, len(idx) - 2, 3):
            a, b, c = idx[k], idx[k+1], idx[k+2]
            cc = col
            if tx and uv:
                w_, h_, px = tx
                u0 = (uv[a][0] + uv[b][0] + uv[c][0]) / 3; v0 = (uv[a][1] + uv[b][1] + uv[c][1]) / 3
                cc = px[min(h_-1, max(0, int((v0 % 1) * h_)))][min(w_-1, max(0, int((u0 % 1) * w_)))]
            tris.append((P[a], P[b], P[c], cc))

# camera: azimuth 45 deg, elevation 30 deg, ortho
az, el = math.radians(45), math.radians(30)
def cam(v):
    x, y, z = v  # glTF: Y up
    xr = x * math.cos(az) - z * math.sin(az); zr = x * math.sin(az) + z * math.cos(az)
    yc = y * math.cos(el) - zr * math.sin(el); depth = y * math.sin(el) + zr * math.cos(el)
    return xr, yc, depth
proj = [(cam(a), cam(b), cam(c), col) for a, b, c, col in tris]
xs = [p[0] for t in proj for p in t[:3]]; ys = [p[1] for t in proj for p in t[:3]]
minx, maxx, miny, maxy = min(xs), max(xs), min(ys), max(ys)
sc = (SIZE - 20) / max(maxx - minx, maxy - miny)
W = H = SIZE
zb = [[-1e30] * W for _ in range(H)]; img = [[(235, 235, 230)] * W for _ in range(H)]
L = (0.4, 0.8, 0.45); ln = math.sqrt(sum(x*x for x in L)); L = tuple(x / ln for x in L)
for (a, b, c, col), (A, B, C, _) in zip(proj, tris):
    # normal in world
    u = [B[i]-A[i] for i in range(3)]; v = [C[i]-A[i] for i in range(3)]
    nrm = (u[1]*v[2]-u[2]*v[1], u[2]*v[0]-u[0]*v[2], u[0]*v[1]-u[1]*v[0]); nl = math.sqrt(sum(x*x for x in nrm)) or 1
    d = abs(sum(nrm[i]*L[i] for i in range(3)) / nl); shade = 0.45 + 0.55 * d
    cc = tuple(min(255, int(ch * shade)) for ch in col)
    pts = [((p[0]-minx)*sc+10, H-((p[1]-miny)*sc+10), p[2]) for p in (a, b, c)]
    x0 = max(0, int(min(p[0] for p in pts))); x1 = min(W-1, int(max(p[0] for p in pts))+1)
    y0 = max(0, int(min(p[1] for p in pts))); y1 = min(H-1, int(max(p[1] for p in pts))+1)
    (ax, ay, az_), (bx, by, bz), (cx, cy, cz) = pts
    den = (by-cy)*(ax-cx) + (cx-bx)*(ay-cy)
    if abs(den) < 1e-12: continue
    for yy in range(y0, y1+1):
        for xx in range(x0, x1+1):
            px_, py_ = xx+0.5, yy+0.5
            w1 = ((by-cy)*(px_-cx) + (cx-bx)*(py_-cy)) / den
            w2 = ((cy-ay)*(px_-cx) + (ax-cx)*(py_-cy)) / den
            w3 = 1 - w1 - w2
            if w1 < 0 or w2 < 0 or w3 < 0: continue
            z = w1*az_ + w2*bz + w3*cz
            if z > zb[yy][xx]:
                zb[yy][xx] = z; img[yy][xx] = cc

raw = b"".join(b"\x00" + bytes(c for p in row for c in p) for row in img)
def chunk(t, d): return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
open(out, "wb").write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", W, H, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))
print("wrote", out, "tris", len(tris))
