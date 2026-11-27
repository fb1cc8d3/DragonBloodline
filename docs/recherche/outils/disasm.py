"""Désassembleur minimal : affiche les appels et constantes d'une méthode d'un .class."""
import struct, sys

def parse(path):
    d = open(path, "rb").read()
    p = 8
    n = struct.unpack(">H", d[p:p + 2])[0]; p += 2
    cp = [None] * n
    i = 1
    while i < n:
        t = d[p]
        if t == 1:
            l = struct.unpack(">H", d[p + 1:p + 3])[0]; cp[i] = ("utf8", d[p + 3:p + 3 + l].decode("utf8", "replace")); p += 3 + l
        elif t == 3: cp[i] = ("int", struct.unpack(">i", d[p + 1:p + 5])[0]); p += 5
        elif t == 4: cp[i] = ("float", struct.unpack(">f", d[p + 1:p + 5])[0]); p += 5
        elif t in (5, 6): cp[i] = ("long", 0); p += 9; i += 1
        elif t in (7, 8, 16, 19, 20): cp[i] = (t, struct.unpack(">H", d[p + 1:p + 3])[0]); p += 3
        elif t in (9, 10, 11, 12, 17, 18): cp[i] = (t, struct.unpack(">HH", d[p + 1:p + 5])); p += 5
        elif t == 15: cp[i] = (t, None); p += 4
        else: raise ValueError(t)
        i += 1
    def utf(k): return cp[k][1]
    def ref(k):
        t, v = cp[k]
        if t in (9, 10, 11):
            cls = utf(cp[v[0]][1]); nt = cp[v[1]][1]
            return f"{cls.split('/')[-1]}.{utf(nt[0])}"
        if t == 7: return utf(v)
        if t == 8: return repr(utf(v))
        if t in ("int", "float"): return str(v)
        if t == 18: return f"indy#{utf(cp[v[1]][1][0])}"
        return str(cp[k])
    p += 6
    ni = struct.unpack(">H", d[p:p + 2])[0]; p += 2 + 2 * ni
    for section in range(2):  # champs puis méthodes
        cnt = struct.unpack(">H", d[p:p + 2])[0]; p += 2
        items = []
        for _ in range(cnt):
            acc, nm, ds, ac = struct.unpack(">HHHH", d[p:p + 8]); p += 8
            attrs = {}
            for _ in range(ac):
                an, al = struct.unpack(">HI", d[p:p + 6]); attrs[utf(an)] = d[p + 6:p + 6 + al]; p += 6 + al
            items.append((utf(nm), utf(ds), attrs))
        if section == 1:
            return items, ref
        fields = items

def disasm(code_attr, ref):
    code_len = struct.unpack(">I", code_attr[4:8])[0]
    c = code_attr[8:8 + code_len]
    i = 0
    out = []
    while i < len(c):
        op = c[i]
        if op == 0x10: out.append(f"{i}: bipush {struct.unpack('>b', c[i+1:i+2])[0]}"); i += 2
        elif op == 0x11: out.append(f"{i}: sipush {struct.unpack('>h', c[i+1:i+3])[0]}"); i += 3
        elif op == 0x12: out.append(f"{i}: ldc {ref(c[i+1])}"); i += 2
        elif op in (0x13, 0x14): out.append(f"{i}: ldc {ref(struct.unpack('>H', c[i+1:i+3])[0])}"); i += 3
        elif 0x02 <= op <= 0x08: out.append(f"{i}: iconst {op - 3}"); i += 1
        elif op in (0x15, 0x16, 0x17, 0x18, 0x19, 0x36, 0x37, 0x38, 0x39, 0x3a, 0xa9, 0xbc): i += 2
        elif op == 0x84: i += 3
        elif 0x99 <= op <= 0xa8 or op in (0xc6, 0xc7): out.append(f"{i}: jump->{i + struct.unpack('>h', c[i+1:i+3])[0]}"); i += 3
        elif op in (0xc8, 0xc9): i += 5
        elif op in (0xb2, 0xb3, 0xb4, 0xb5): out.append(f"{i}: field {ref(struct.unpack('>H', c[i+1:i+3])[0])}"); i += 3
        elif op in (0xb6, 0xb7, 0xb8): out.append(f"{i}: call {ref(struct.unpack('>H', c[i+1:i+3])[0])}"); i += 3
        elif op in (0xb9, 0xba): out.append(f"{i}: call {ref(struct.unpack('>H', c[i+1:i+3])[0])}"); i += 5
        elif op in (0xbb, 0xbd, 0xc0, 0xc1): i += 3
        elif op == 0xc5: i += 4
        elif op == 0xc4:
            i += 6 if c[i + 1] == 0x84 else 4
        elif op == 0xaa:
            j = (i + 4) & ~3; lo, hi = struct.unpack(">ii", c[j + 4:j + 12]); i = j + 12 + 4 * (hi - lo + 1)
        elif op == 0xab:
            j = (i + 4) & ~3; np_ = struct.unpack(">i", c[j + 4:j + 8])[0]; i = j + 8 + 8 * np_
        else: i += 1
    return out

if __name__ == "__main__":
    methods, ref = parse(sys.argv[1])
    for name, desc, attrs in methods:
        if name == sys.argv[2]:
            print("==", name, desc)
            for line in disasm(attrs["Code"], ref):
                print("  ", line)
