"""Extract compiled Lua scripts (scr_ chunks) from a .lvl: python3 lvl_scripts.py file.lvl outdir"""
import sys,struct,os
data=open(sys.argv[1],'rb').read(); out=sys.argv[2]; os.makedirs(out,exist_ok=True)
i=0;n=0
while True:
    i=data.find(b'scr_',i)
    if i<0: break
    size=struct.unpack_from('<I',data,i+4)[0]; body=data[i+8:i+8+size]; j=0; name=None; code=None
    while j+8<=len(body):
        tag=body[j:j+4]; sz=struct.unpack_from('<I',body,j+4)[0]; val=body[j+8:j+8+sz]
        if tag==b'NAME': name=val.rstrip(b'\0').decode('latin1')
        if tag==b'BODY': code=val
        j+=8+sz; j=(j+3)&~3
    if name and code and code[:4]==b'\x1bLua':
        open(os.path.join(out,name+'.luac'),'wb').write(code); n+=1
    i+=8
print(n,'chunks')
