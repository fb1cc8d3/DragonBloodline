"""Full JVM bytecode disassembler (javap -c like). Usage: python3 -I jd.py file.class [method] [-l]
-l : list methods only. method may be a substring; 'ALL' for all."""
import struct, sys

OPS = {}
def op(code, name, size=0, kind=None):
    OPS[code] = (name, size, kind)
names0 = ("nop aconst_null iconst_m1 iconst_0 iconst_1 iconst_2 iconst_3 iconst_4 iconst_5 lconst_0 lconst_1 "
          "fconst_0 fconst_1 fconst_2 dconst_0 dconst_1").split()
for i, n in enumerate(names0): op(i, n)
op(0x10, "bipush", 1, "b"); op(0x11, "sipush", 2, "s"); op(0x12, "ldc", 1, "cp1"); op(0x13, "ldc_w", 2, "cp"); op(0x14, "ldc2_w", 2, "cp")
for i, n in enumerate("iload lload fload dload aload".split()): op(0x15 + i, n, 1, "loc")
for i, n in enumerate([f"{t}load_{k}" for t in "ilfda" for k in range(4)]): op(0x1a + i, n)
for i, n in enumerate("iaload laload faload daload aaload baload caload saload".split()): op(0x2e + i, n)
for i, n in enumerate("istore lstore fstore dstore astore".split()): op(0x36 + i, n, 1, "loc")
for i, n in enumerate([f"{t}store_{k}" for t in "ilfda" for k in range(4)]): op(0x3b + i, n)
rest = ("iastore lastore fastore dastore aastore bastore castore sastore pop pop2 dup dup_x1 dup_x2 dup2 dup2_x1 dup2_x2 swap "
        "iadd ladd fadd dadd isub lsub fsub dsub imul lmul fmul dmul idiv ldiv fdiv ddiv irem lrem frem drem ineg lneg fneg dneg "
        "ishl lshl ishr lshr iushr lushr iand land ior lor ixor lxor").split()
for i, n in enumerate(rest): op(0x4f + i, n)
op(0x84, "iinc", 2, "iinc")
conv = "i2l i2f i2d l2i l2f l2d f2i f2l f2d d2i d2l d2f i2b i2c i2s lcmp fcmpl fcmpg dcmpl dcmpg".split()
for i, n in enumerate(conv): op(0x85 + i, n)
br = "ifeq ifne iflt ifge ifgt ifle if_icmpeq if_icmpne if_icmplt if_icmpge if_icmpgt if_icmple if_acmpeq if_acmpne goto jsr".split()
for i, n in enumerate(br): op(0x99 + i, n, 2, "br")
op(0xa9, "ret", 1, "loc"); op(0xaa, "tableswitch", -1, "ts"); op(0xab, "lookupswitch", -1, "ls")
for i, n in enumerate("ireturn lreturn freturn dreturn areturn return".split()): op(0xac + i, n)
for i, n in enumerate("getstatic putstatic getfield putfield invokevirtual invokespecial invokestatic".split()): op(0xb2 + i, n, 2, "cp")
op(0xb9, "invokeinterface", 4, "cp"); op(0xba, "invokedynamic", 4, "cp"); op(0xbb, "new", 2, "cp"); op(0xbc, "newarray", 1, "b")
op(0xbd, "anewarray", 2, "cp"); op(0xbe, "arraylength"); op(0xbf, "athrow"); op(0xc0, "checkcast", 2, "cp"); op(0xc1, "instanceof", 2, "cp")
op(0xc2, "monitorenter"); op(0xc3, "monitorexit"); op(0xc4, "wide", -1, "wide"); op(0xc5, "multianewarray", 3, "cp")
op(0xc6, "ifnull", 2, "br"); op(0xc7, "ifnonnull", 2, "br"); op(0xc8, "goto_w", 4, "brw")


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
        elif t == 5: cp[i] = ("long", struct.unpack(">q", d[p + 1:p + 9])[0]); p += 9; i += 1
        elif t == 6: cp[i] = ("double", struct.unpack(">d", d[p + 1:p + 9])[0]); p += 9; i += 1
        elif t in (7, 8, 16, 19, 20): cp[i] = (t, struct.unpack(">H", d[p + 1:p + 3])[0]); p += 3
        elif t in (9, 10, 11, 12, 17, 18): cp[i] = (t, struct.unpack(">HH", d[p + 1:p + 5])); p += 5
        elif t == 15: cp[i] = (t, struct.unpack(">BH", d[p + 1:p + 4])); p += 4
        else: raise ValueError(t)
        i += 1

    def utf(k): return cp[k][1]

    def ref(k):
        t, v = cp[k]
        if t in (9, 10, 11):
            cls = utf(cp[v[0]][1]); nt = cp[v[1]][1]
            return f"{cls.split('/')[-1]}.{utf(nt[0])}{utf(nt[1]) if t != 9 else ''}"
        if t == 7: return utf(v)
        if t == 8: return repr(utf(v))
        if t in ("int", "float", "long", "double"): return f"{v}"
        if t == 18:
            return f"indy#{utf(cp[v[1]][1][0])}{utf(cp[v[1]][1][1])}"
        return str(cp[k])
    acc, this, sup = struct.unpack(">HHH", d[p:p + 6]); p += 6
    ni = struct.unpack(">H", d[p:p + 2])[0]; p += 2 + 2 * ni
    res = {}
    for section in ("fields", "methods"):
        cnt = struct.unpack(">H", d[p:p + 2])[0]; p += 2
        items = []
        for _ in range(cnt):
            acc, nm, ds, ac = struct.unpack(">HHHH", d[p:p + 8]); p += 8
            attrs = {}
            for _ in range(ac):
                an, al = struct.unpack(">HI", d[p:p + 6]); attrs[utf(an)] = d[p + 6:p + 6 + al]; p += 6 + al
            items.append((utf(nm), utf(ds), attrs, acc))
        res[section] = items
    res["super"] = utf(cp[sup][1])
    # class attributes: BootstrapMethods for indy concat recipes
    cnt = struct.unpack(">H", d[p:p + 2])[0]; p += 2
    bsm = []
    for _ in range(cnt):
        an, al = struct.unpack(">HI", d[p:p + 6]); body = d[p + 6:p + 6 + al]; p += 6 + al
        if utf(an) == "BootstrapMethods":
            q = 2
            for _ in range(struct.unpack(">H", body[0:2])[0]):
                mref, na = struct.unpack(">HH", body[q:q + 4]); q += 4
                args = [struct.unpack(">H", body[q + 2 * k:q + 2 * k + 2])[0] for k in range(na)]; q += 2 * na
                bsm.append(args)
    def ref2(k):
        t, v = cp[k]
        if t == 18 and bsm:
            args = bsm[v[0]]
            parts = []
            for a in args:
                ta, va = cp[a]
                if ta == 8: parts.append(repr(utf(va)))
                elif ta in ("int", "float", "long", "double"): parts.append(str(va))
            return f"indy#{utf(cp[v[1]][1][0])} " + ",".join(parts)
        return ref(k)
    return res, ref2, cp


def disasm(code_attr, ref):
    code_len = struct.unpack(">I", code_attr[4:8])[0]
    c = code_attr[8:8 + code_len]
    i = 0
    out = []
    while i < len(c):
        o = c[i]
        name, size, kind = OPS.get(o, (f"op{o:#x}", 0, None))
        s = f"{i:5d}: {name}"
        if kind == "b": s += f" {struct.unpack('>b', c[i+1:i+2])[0]}"
        elif kind == "s": s += f" {struct.unpack('>h', c[i+1:i+3])[0]}"
        elif kind == "cp1": s += f" {ref(c[i+1])}"
        elif kind == "cp": s += f" {ref(struct.unpack('>H', c[i+1:i+3])[0])}"
        elif kind == "loc": s += f" {c[i+1]}"
        elif kind == "iinc": s += f" {c[i+1]} {struct.unpack('>b', c[i+2:i+3])[0]}"
        elif kind == "br": s += f" -> {i + struct.unpack('>h', c[i+1:i+3])[0]}"
        elif kind == "brw": s += f" -> {i + struct.unpack('>i', c[i+1:i+5])[0]}"
        if kind == "ts":
            q = (i + 4) & ~3
            dflt, lo, hi = struct.unpack(">iii", c[q:q + 12])
            tg = [i + struct.unpack(">i", c[q + 12 + 4 * k:q + 16 + 4 * k])[0] for k in range(hi - lo + 1)]
            s += f" [{lo}..{hi}] {tg} default->{i + dflt}"
            size = q + 12 + 4 * (hi - lo + 1) - i - 1
        elif kind == "ls":
            q = (i + 4) & ~3
            dflt, np_ = struct.unpack(">ii", c[q:q + 8])
            pr = [struct.unpack(">ii", c[q + 8 + 8 * k:q + 16 + 8 * k]) for k in range(np_)]
            s += " {" + ", ".join(f"{a}->{i + b}" for a, b in pr) + f"}} default->{i + dflt}"
            size = q + 8 + 8 * np_ - i - 1
        elif kind == "wide":
            o2 = c[i + 1]
            size = 5 if o2 == 0x84 else 3
            s += f" {OPS[o2][0]} {struct.unpack('>H', c[i+2:i+4])[0]}"
        out.append(s)
        i += 1 + size
    return out


def main():
    path = sys.argv[1]
    res, ref, cp = parse(path)
    if len(sys.argv) > 2 and sys.argv[2] == "-l":
        print("super:", res["super"])
        for nm, ds, attrs, acc in res["fields"]:
            print("F", nm, ds)
        for nm, ds, attrs, acc in res["methods"]:
            print("M", nm, ds)
        return
    want = sys.argv[2] if len(sys.argv) > 2 else "ALL"
    exact = want.startswith("=")
    if exact: want = want[1:]
    for nm, ds, attrs, acc in res["methods"]:
        if want == "ALL" or (nm == want if exact else want in nm):
            print(f"=== {nm}{ds}")
            if "Code" in attrs:
                print("\n".join(disasm(attrs["Code"], ref)))

if __name__ == "__main__":
    main()
