import sys, struct
exec(open('xref.py').read().split("text = [s")[0])
def va2off(va):
    for n, v, vs, ro, rs in secs:
        if v <= va < v + rs: return ro + va - v
def cstr(va):
    o = va2off(va)
    if o is None: return None
    e = data.find(b'\0', o)
    s = data[o:e]
    return s.decode() if s and all(32 <= c < 127 for c in s) and e - o < 80 else None
tx = [s for s in secs if s[0] == '.text'][0]
def isfn(v): return tx[1] <= v < tx[1] + tx[2]
def scan(start):
    a = start
    while True:
        n, f = struct.unpack_from('<II', data, va2off(a - 8))
        if cstr(n) and isfn(f): a -= 8
        else: break
    first = a; cnt = 0
    while True:
        n, f = struct.unpack_from('<II', data, va2off(a))
        if cstr(n) and isfn(f): cnt += 1; a += 8
        else: break
    return first, cnt, struct.unpack_from('<II', data, va2off(a))
for s in sys.argv[2:]:
    first, cnt, end = scan(int(s, 16))
    names = [cstr(struct.unpack_from('<I', data, va2off(first + 8*i))[0]) for i in range(cnt)]
    print(hex(first), cnt, 'end', [hex(x) for x in end], names[:4], '...', names[-3:])
    tdata = data[tx[3]:tx[3] + tx[4]]
    j = tdata.find(struct.pack('<I', first)); refs = []
    while j >= 0: refs.append((hex(tx[1] + j - 1), format(tdata[j-1], '02x'))); j = tdata.find(struct.pack('<I', first), j + 1)
    print('  code refs', refs[:6])
