"""xpose.py fichier.x [n° de clé] [conj] : positions des articulations (par rapport au bassin) d'une animation
.x du personnage (media/anims_X/Bob/) à une clé donnée. Avec « conj » (la bonne convention pour ces fichiers,
vérifiée sur Bob_Idle : tête en haut, bras le long du corps) : Y = haut, X = côté (gauche > 0), -Z = devant.
Une unité ~ 1,84 m (corps humain de 0,98 unité, rapport docs/recherche/01). « pelvis abs » = hauteur du bassin
au-dessus du point de position du personnage."""
import re, sys, math
src = open(sys.argv[1], encoding="latin-1").read()
ki = int(sys.argv[2]) if len(sys.argv) > 2 else 0
conj = len(sys.argv) > 3 and sys.argv[3] == "conj"
# hierarchy
parent = {}; local = {}
stack = []
tok = re.finditer(r"Frame\s+(\w+)\s*\{|FrameTransformMatrix\s*\{([^}]*)\}|(\{)|(\})", src[:src.find("\nAnimationSet ")])
for m in tok:
    if m.group(1):
        parent[m.group(1)] = stack[-1] if stack and stack[-1] else None
        stack.append(m.group(1))
    elif m.group(2):
        vals = [float(v) for v in re.findall(r"-?\d+\.\d+(?:e-?\d+)?", m.group(2))]
        if stack and stack[-1] and len(vals) == 16: local[stack[-1]] = vals
    elif m.group(3):
        stack.append(None)
    elif m.group(4):
        if stack: stack.pop()
anim = src[src.find("\nAnimationSet "):]
keys = {}
for m in re.finditer(r"Animation\s*\w*\s*\{\s*\{\s*(\w+)\s*\}(.*?)\n \}", anim, re.S):
    bone, body = m.group(1), m.group(2)
    k = {}
    for km in re.finditer(r"AnimationKey\s*\w*\s*\{\s*(\d)\s*;\s*(\d+)\s*;(.*?)\}", body, re.S):
        t = int(km.group(1)); rows = re.findall(r"(\d+)\s*;\s*(\d)\s*;([^;]*);;", km.group(3))
        k[t] = [[float(v) for v in r[2].split(",")] for r in rows]
    keys[bone] = k
def qmat(w, x, y, z):
    if conj: x, y, z = -x, -y, -z
    return [[1-2*(y*y+z*z), 2*(x*y+z*w), 2*(x*z-y*w)],
            [2*(x*y-z*w), 1-2*(x*x+z*z), 2*(y*z+x*w)],
            [2*(x*z+y*w), 2*(y*z-x*w), 1-2*(x*x+y*y)]]
def mat_local(b):
    k = keys.get(b, {})
    if 0 in k and 2 in k:
        r = k[0][min(ki, len(k[0]) - 1)]; p = k[2][min(ki, len(k[2]) - 1)]
        R = qmat(*r)
        return [R[0] + [0], R[1] + [0], R[2] + [0], p + [1]]
    v = local[b]; return [v[0:4], v[4:8], v[8:12], v[12:16]]
def mul(a, b): return [[sum(a[i][k] * b[k][j] for k in range(4)) for j in range(4)] for i in range(4)]
world = {}
def W(b):
    if b in world: return world[b]
    m = mat_local(b)
    if parent.get(b): m = mul(m, W(parent[b]))
    world[b] = m; return m
names = ["Bip01_Pelvis", "Bip01_Head", "Bip01_L_Thigh", "Bip01_L_Calf", "Bip01_L_Foot", "Bip01_R_Thigh", "Bip01_R_Calf", "Bip01_R_Foot", "Bip01_L_Hand", "Bip01_R_Hand"]
nkeys = len(keys.get("Bip01_Pelvis", {}).get(0, []))
pv = W("Bip01_Pelvis")[3]
print(f"{sys.argv[1].split('/')[-1]} key {ki}/{nkeys} conj={conj}  pelvis abs {pv[0]:.3f},{pv[1]:.3f},{pv[2]:.3f}")
for n in names:
    p = W(n)[3]
    print(f"  {n:14s} {p[0]-pv[0]:7.3f} {p[1]-pv[1]:7.3f} {p[2]-pv[2]:7.3f}")
