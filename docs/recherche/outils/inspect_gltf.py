"""Inspect a .glb or .gltf file (untrusted data): meshes, tris, skins, animations, images.
Run with: python3 -I inspect_gltf.py <file>"""
import json, struct, sys, os, base64

COMP_SIZE = {5120: 1, 5121: 1, 5122: 2, 5123: 2, 5125: 4, 5126: 4}
TYPE_N = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
FMT = {5126: "f", 5125: "I", 5123: "H", 5121: "B"}


def load(path):
    data = open(path, "rb").read()
    if data[:4] == b"glTF":
        _, ver, length = struct.unpack_from("<4sII", data, 0)
        off = 12
        js = None
        binc = b""
        while off < len(data):
            clen, ctype = struct.unpack_from("<II", data, off)
            chunk = data[off + 8: off + 8 + clen]
            if ctype == 0x4E4F534A:
                js = json.loads(chunk.decode("utf-8"))
            elif ctype == 0x004E4942:
                binc = chunk
            off += 8 + clen
        return js, [binc], os.path.dirname(path)
    js = json.loads(data.decode("utf-8"))
    bufs = []
    base = os.path.dirname(os.path.abspath(path))
    for b in js.get("buffers", []):
        uri = b.get("uri", "")
        if uri.startswith("data:"):
            bufs.append(base64.b64decode(uri.split(",", 1)[1]))
        else:
            p = os.path.normpath(os.path.join(base, uri))
            if not p.startswith(base):
                print("  ! buffer uri escapes dir:", uri)
                bufs.append(b"")
                continue
            bufs.append(open(p, "rb").read() if os.path.exists(p) else b"")
    return js, bufs, base


def read_accessor(js, bufs, idx):
    a = js["accessors"][idx]
    bv = js["bufferViews"][a["bufferView"]]
    buf = bufs[bv.get("buffer", 0)]
    n = TYPE_N[a["type"]]
    cs = COMP_SIZE[a["componentType"]]
    stride = bv.get("byteStride", n * cs)
    start = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    out = []
    fmt = "<" + FMT[a["componentType"]] * n
    for i in range(a["count"]):
        out.append(struct.unpack_from(fmt, buf, start + i * stride))
    return out


def main(path):
    js, bufs, base = load(path)
    print("FILE", path, os.path.getsize(path), "bytes")
    print("asset", js.get("asset"))
    print("extensionsUsed", js.get("extensionsUsed"))
    total_tris = 0
    total_verts = 0
    for mi, m in enumerate(js.get("meshes", [])):
        mt = 0
        mv = 0
        attrs = set()
        for p in m["primitives"]:
            mode = p.get("mode", 4)
            attrs |= set(p["attributes"].keys())
            vc = js["accessors"][p["attributes"]["POSITION"]]["count"]
            mv += vc
            if "indices" in p:
                ic = js["accessors"][p["indices"]]["count"]
            else:
                ic = vc
            if mode == 4:
                mt += ic // 3
        total_tris += mt
        total_verts += mv
        print(f"  mesh[{mi}] {m.get('name')!r} prims={len(m['primitives'])} verts={mv} tris={mt} attrs={sorted(attrs)} morphTargets={len(m['primitives'][0].get('targets', []))}")
    print("TOTAL tris", total_tris, "verts", total_verts)
    # node -> mesh instances
    inst = [n for n in js.get("nodes", []) if "mesh" in n]
    print("mesh node instances:", [(n.get("name"), n["mesh"], n.get("skin")) for n in inst])
    for si, s in enumerate(js.get("skins", [])):
        names = [js["nodes"][j].get("name") for j in s["joints"]]
        print(f"  skin[{si}] {s.get('name')!r} joints={len(names)}")
        print("    ", names)
    print("materials:", [(m.get("name"), list(m.get("pbrMetallicRoughness", {}).keys()), m.get("pbrMetallicRoughness", {}).get("baseColorFactor")) for m in js.get("materials", [])])
    for ii, im in enumerate(js.get("images", [])):
        size = None
        if "bufferView" in im:
            bv = js["bufferViews"][im["bufferView"]]
            b = bufs[bv.get("buffer", 0)][bv.get("byteOffset", 0): bv.get("byteOffset", 0) + bv["byteLength"]]
            dim = None
            if b[:8] == b"\x89PNG\r\n\x1a\n":
                dim = struct.unpack(">II", b[16:24])
            print(f"  image[{ii}] {im.get('name')!r} mime={im.get('mimeType')} bytes={len(b)} png_dims={dim}")
        else:
            print(f"  image[{ii}] {im.get('name')!r} uri={im.get('uri')}")
    for ai, an in enumerate(js.get("animations", [])):
        dur = 0.0
        targets = set()
        for s in an["samplers"]:
            acc = js["accessors"][s["input"]]
            if "max" in acc:
                dur = max(dur, acc["max"][0])
        for c in an["channels"]:
            targets.add(c["target"].get("path"))
        print(f"  anim[{ai}] {an.get('name')!r} dur={dur:.3f}s channels={len(an['channels'])} paths={sorted(targets)}")
    # bounding box from accessor min/max of POSITION (mesh space)
    mins = [1e9] * 3
    maxs = [-1e9] * 3
    for m in js.get("meshes", []):
        for p in m["primitives"]:
            a = js["accessors"][p["attributes"]["POSITION"]]
            if "min" in a:
                for k in range(3):
                    mins[k] = min(mins[k], a["min"][k])
                    maxs[k] = max(maxs[k], a["max"][k])
    print("POSITION bbox (mesh space)", [round(x, 3) for x in mins], [round(x, 3) for x in maxs])
    # count vertex influences
    for m in js.get("meshes", []):
        for p in m["primitives"][:1]:
            if "WEIGHTS_0" in p["attributes"]:
                try:
                    w = read_accessor(js, bufs, p["attributes"]["WEIGHTS_0"])
                    mx = max(sum(1 for x in v if x > 1e-4) for v in w)
                    print(f"  {m.get('name')!r}: max influences per vertex = {mx}, WEIGHTS_1={'WEIGHTS_1' in p['attributes']}")
                except Exception as e:
                    print("  weights read err", e)


if __name__ == "__main__":
    for f in sys.argv[1:]:
        main(f)
        print()
