"""find_ref.py <substring> [nameFilter]: list class.method whose bytecode contains substring"""
import os, sys
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'jd.py')).read().split('if __name__')[0])
pat = sys.argv[1]; flt = sys.argv[2] if len(sys.argv) > 2 else ''
base = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'jarx')
for root, _, fs in os.walk(base):
    for f in fs:
        p = os.path.join(root, f)
        if flt and flt not in p: continue
        try: res, ref, cp = parse(p)
        except Exception: continue
        for nm, ds, a, acc in res['methods']:
            if 'Code' not in a: continue
            try: ls = disasm(a['Code'], ref)
            except Exception: continue
            if any(pat in l for l in ls): print(p[len(base)+1:], nm)
