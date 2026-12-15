import sys, struct
data = open(sys.argv[1], 'rb').read()
pe = struct.unpack_from('<I', data, 0x3c)[0]
nsec = struct.unpack_from('<H', data, pe + 6)[0]
optsz = struct.unpack_from('<H', data, pe + 20)[0]
base = struct.unpack_from('<I', data, pe + 24 + 28)[0]
secs = []
for i in range(nsec):
    o = pe + 24 + optsz + i * 40
    name = data[o:o+8].rstrip(b'\0').decode()
    vsize, va, rsize, roff = struct.unpack_from('<IIII', data, o + 8)
    secs.append((name, va + base, vsize, roff, rsize))
def off2va(off):
    for n, va, vs, ro, rs in secs:
        if ro <= off < ro + rs: return va + off - ro
text = [s for s in secs if s[0] == '.text'][0]
tdata = data[text[3]:text[3] + text[4]]
for s in sys.argv[2:]:
    i = data.find(s.encode() + b'\0')
    while i > 0 and data[i-1] != 0: i = data.find(s.encode() + b'\0', i + 1)
    if i < 0: print(s, 'not found'); continue
    va = off2va(i)
    refs = []
    j = tdata.find(struct.pack('<I', va))
    while j >= 0:
        refs.append(hex(text[1] + j - 1) + ':' + format(tdata[j-1], '02x'))
        j = tdata.find(struct.pack('<I', va), j + 1)
    print(s, hex(va), refs[:6])
