import sys, struct
exec(open('xref.py').read().split("text = [s")[0])
want = [int(a, 16) for a in sys.argv[2:]]
for w in want:
    pat = struct.pack('<I', w); hits = []
    i = data.find(pat)
    while i >= 0:
        hits.append((hex(off2va(i) or 0), data[i+4:i+8].hex(), data[i-4:i].hex()))
        i = data.find(pat, i + 1)
    print(hex(w), hits[:5])
