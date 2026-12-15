import sys, re, struct
exec(open('xref.py').read().split("text = [s")[0])
tx = [s for s in secs if s[0] == '.text'][0]; t = data[tx[3]:tx[3]+tx[4]]; B = tx[1]
def rx(h): return re.compile(b''.join(b'.' if x == '??' else re.escape(bytes([int(x,16)])) for x in h.split()), re.S)
loop = [m.start() for m in rx("8B 96 ?? ?? ?? ?? 8B 8E ?? ?? ?? ?? 6A 00 E8 ?? ?? ?? ?? 83 C6 08 83 C4 04 81 FE ?? ?? ?? ?? 72").finditer(t)]
pr = [m.start() for m in rx("55 8B EC 51 53 56 8B 75 08 57 56 E8 ?? ?? ?? ?? 8B D8 68 ?? ?? ?? ?? 56 89 5D FC E8").finditer(t)]
print('loop', [hex(B+x) for x in loop], 'print', [hex(B+x) for x in pr])
p = pr[0]; print('tostring bytes', t[p+0x50:p+0x54].hex(), 'target', hex(B+p+0x53+5+struct.unpack_from('<i', t, p+0x54)[0]))
l = loop[0]; seg = t[l+32:l+0x80]; i = seg.find(b'\x5e\xe9'); print('tail at', hex(B+l+32+i+1))
