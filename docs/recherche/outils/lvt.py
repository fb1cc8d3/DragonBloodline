"""lvt.py <class> <method>: print LocalVariableTable (param names) and LineNumberTable presence"""
import os, sys, struct
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'jd.py')).read().split('if __name__')[0])
res, ref, cp = parse(sys.argv[1])
for nm, ds, a, acc in res['methods']:
    if nm != sys.argv[2] or 'Code' not in a: continue
    c = a['Code']
    code_len = struct.unpack('>I', c[4:8])[0]
    p = 8 + code_len
    exc = struct.unpack('>H', c[p:p+2])[0]; p += 2 + 8 * exc
    na = struct.unpack('>H', c[p:p+2])[0]; p += 2
    print('==', nm, ds)
    for _ in range(na):
        an, al = struct.unpack('>HI', c[p:p+6]); name = cp[an][1]; body = c[p+6:p+6+al]; p += 6 + al
        if name == 'LocalVariableTable':
            n = struct.unpack('>H', body[:2])[0]
            vs = []
            for i in range(n):
                st, ln, ni, di, idx = struct.unpack('>HHHHH', body[2+10*i:12+10*i])
                vs.append((idx, cp[ni][1], cp[di][1], st))
            for v in sorted(set((x[0], x[1], x[2]) for x in vs)): print('   ', v)
        else:
            print('  attr', name)
