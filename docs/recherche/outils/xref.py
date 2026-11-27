"""Find classes/methods whose bytecode references a string/member. Usage: python3 -I xref.py ROOT needle [needle2...]
Prints Class.method for every method whose code references a constant containing needle (member name or string)."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import jd

root = sys.argv[1]
needles = sys.argv[2:]
for dp, dn, fn in os.walk(root):
    for f in fn:
        if not f.endswith(".class"):
            continue
        p = os.path.join(dp, f)
        raw = open(p, "rb").read()
        if not any(n.split(' ')[-1].split('.')[-1].split('(')[0].strip("'").encode() in raw for n in needles):
            continue
        try:
            res, ref, cp = jd.parse(p)
        except Exception as e:
            print("ERR", p, e); continue
        for nm, ds, attrs, acc in res["methods"]:
            if "Code" not in attrs:
                continue
            lines = jd.disasm(attrs["Code"], ref)
            hits = [l for l in lines if any(n in l for n in needles)]
            if hits:
                print(f"{p[len(root)+1:-6]}.{nm}: " + " | ".join(h.split(': ', 1)[1] for h in hits[:4]))
