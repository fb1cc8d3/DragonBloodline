"""api.py Class.method [Class.method ...] : signatures Umbrella (paramètres) ; Class = nom court."""
import os, re, sys
ROOT = os.path.expanduser("~/Documents/Dev/Repo/Projet/KnoxVisitor-RayGun/tools/Umbrella/library")
idx = {}
for d, _, fs in os.walk(ROOT):
    for f in fs:
        if f.endswith(".lua"): idx.setdefault(f[:-4], []).append(os.path.join(d, f))
for q in sys.argv[1:]:
    cls, _, m = q.partition(".")
    found = False
    for p in idx.get(cls, []):
        lines = open(p, encoding="utf-8", errors="replace").read().split("\n")
        for i, l in enumerate(lines):
            if re.match(rf"function (__)?{re.escape(cls)}[:.]{re.escape(m)}\(", l):
                params = [x.strip() for x in lines[max(0, i - 12):i] if x.startswith("---@param") or x.startswith("---@return")]
                # garder seulement les ---@ juste au-dessus
                j = i - 1; block = []
                while j >= 0 and lines[j].startswith("---"): block.insert(0, lines[j]); j -= 1
                print(f"{cls}.{m}: {l.strip()}  ||  " + " ; ".join(b[4:] for b in block if b.startswith("---@")))
                found = True
    if not found: print(f"{q}: ABSENT")
