"""xscan.py dossier : pour chaque animation .x du dossier (media/anims_X/Bob), pose à la clé 0 : écart des
genoux, écart des pieds, hauteur et avance des pieds par rapport au bassin, hauteur de la tête, hauteur du
bassin (convention de xpose.py). Trié par écart des genoux : sert à chercher une pose « à califourchon »."""
import os, sys, subprocess, re
d = sys.argv[1]
src_code = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "xpose.py")).read()
out = []
for f in sorted(os.listdir(d)):
    if not f.endswith(".x"): continue
    try:
        g = {"__name__": "x"}
        sys.argv = ["x", os.path.join(d, f), "0", "conj"]
        import io, contextlib
        buf = io.StringIO()
        with contextlib.redirect_stdout(buf): exec(src_code, g)
        W = g["W"]; pv = W("Bip01_Pelvis")[3]
        def rel(n): p = W(n)[3]; return (p[0]-pv[0], p[1]-pv[1], p[2]-pv[2])
        lk, rk, lf, rf, hd = rel("Bip01_L_Calf"), rel("Bip01_R_Calf"), rel("Bip01_L_Foot"), rel("Bip01_R_Foot"), rel("Bip01_Head")
        out.append((lk[0]-rk[0], lf[0]-rf[0], (lf[1]+rf[1])/2, -(lf[2]+rf[2])/2, hd[1], pv[1], f))
    except Exception as e:
        pass
out.sort(reverse=True)
print("kneeSpread footSpread footY footFwd headY pelvisAbsY file")
for o in out[:40]:
    print("%7.3f %7.3f %7.3f %7.3f %6.3f %6.3f %s" % o)
