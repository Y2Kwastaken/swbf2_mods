"""List the scr_ chunks (name, size) in a ucfb .lvl; -x DIR extracts bodies."""
import sys, struct, os
def walk(b, s, e):
    p = s
    while p + 8 <= e:
        t = b[p:p+4]; n = struct.unpack_from('<I', b, p+4)[0]
        if p + 8 + n > e: break
        yield t, p+8, p+8+n
        p += 8 + ((n+3) & ~3)
out = None; args = sys.argv[1:]
if args[0] == '-x': out = args[1]; args = args[2:]
for f in args:
    b = open(f,'rb').read()
    print('==', f, len(b))
    def allc(s0, e0):
        for t, s, e in walk(b, s0, e0):
            if t == b'lvl_':
                for x in allc(s+8, e): yield x
            else: yield t, s, e
    for t, s, e in allc(8, 8+struct.unpack_from('<I', b, 4)[0]):
        if t != b'scr_': continue
        d = {x: b[y:z] for x, y, z in walk(b, s, e)}
        nm = d.get(b'NAME', b'?').split(b'\0')[0].decode('latin1')
        body = d.get(b'BODY', b'')
        print('  %-28s %7d  info=%s' % (nm, len(body), d.get(b'INFO', b'').hex()))
        if out:
            os.makedirs(out, exist_ok=True)
            open(os.path.join(out, nm + '.luac'), 'wb').write(body)
