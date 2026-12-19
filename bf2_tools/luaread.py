"""Readable listing of Lua 5.0 bytecode (SWBF2 scripts): registers are folded
into expressions; branches stay as 'if not (...) goto N'. For reading only."""
import sys, struct
OPS="MOVE LOADK LOADBOOL LOADNIL GETUPVAL GETGLOBAL GETTABLE SETGLOBAL SETUPVAL SETTABLE NEWTABLE SELF ADD SUB MUL DIV POW UNM NOT CONCAT JMP EQ LT LE TEST CALL TAILCALL RETURN FORLOOP TFORLOOP TFORPREP SETLIST SETLISTO CLOSE CLOSURE".split()
class R:
    def __init__(s,b): s.b=b; s.p=0
    def u8(s): s.p+=1; return s.b[s.p-1]
    def i(s): s.p+=4; return struct.unpack_from('<i',s.b,s.p-4)[0]
    def f(s): s.p+=4; return struct.unpack_from('<f',s.b,s.p-4)[0]
    def s(s):
        n=s.i(); v=s.b[s.p:s.p+n]; s.p+=n; return v[:-1].decode('latin1') if n else None
def load(r):
    o={}; o['src']=r.s(); r.i(); o['nups']=r.u8(); o['np']=r.u8(); o['va']=r.u8(); r.u8()
    o['lines']=[r.i() for _ in range(r.i())]
    o['locs']=[(r.s(),r.i(),r.i()) for _ in range(r.i())]
    o['ups']=[r.s() for _ in range(r.i())]
    k=[]
    for _ in range(r.i()):
        t=r.u8(); k.append(None if t==0 else r.f() if t==3 else r.s())
    o['k']=k; o['protos']=[load(r) for _ in range(r.i())]
    o['code']=[struct.unpack('<I',struct.pack('<i',r.i()))[0] for _ in range(r.i())]
    return o
def q(v):
    if v is None: return 'nil'
    if isinstance(v,float): return '%d'%v if v==int(v) else '%.6g'%v
    return '"'+v.replace('\\','\\\\').replace('"','\\"').replace('\n','\\n')+'"'
def ident(s): return isinstance(s,str) and s.replace('_','a').isalnum() and not s[0].isdigit()
def show(o,ind=0,name='main',out=None):
    out=out if out is not None else []
    pad='  '*ind; code=o['code']; k=o['k']; reg={}
    for i in range(o['np']): reg[i]='p%d'%i
    tg=set()
    for pc,c in enumerate(code):
        if OPS[c&63] in('JMP','FORLOOP','TFORPREP'): tg.add(pc+1+((c>>6)&0x3ffff)-131071)
    def E(i): return reg.get(i,'r%d'%i)
    def flush():
        for i in list(reg):
            v=reg[i]
            if v!='p%d'%i and v!='r%d'%i: out.append('%s  r%d = %s'%(pad,i,v)); reg[i]='r%d'%i
    tables={}
    for pc,c in enumerate(code):
        op=OPS[c&63]; C=(c>>6)&511; B=(c>>15)&511; A=c>>24; Bx=(c>>6)&0x3ffff; s=Bx-131071
        rk=lambda x: q(k[x-128]) if x>=128 else E(x)
        if pc in tg: flush(); out.append('%s %d:'%(pad,pc))
        def idx(t,x): 
            if x>=128 and ident(k[x-128]): return '%s.%s'%(t,k[x-128])
            return '%s[%s]'%(t,rk(x))
        if op=='MOVE': reg[A]=E(B)
        elif op=='LOADK': reg[A]=q(k[Bx])
        elif op=='LOADBOOL': reg[A]='true' if B else 'false'
        elif op=='LOADNIL':
            for i in range(A,B+1): reg[i]='nil'
        elif op=='GETUPVAL': reg[A]='up_%s'%(o['ups'][B] if B<len(o['ups']) else B)
        elif op=='GETGLOBAL': reg[A]=k[Bx]
        elif op=='GETTABLE': reg[A]=idx(E(B),C)
        elif op=='SETGLOBAL': 
            out.append('%s%s = %s'%(pad,k[Bx],E(A)))
            if E(A).startswith('{') or E(A).startswith('function'): reg[A]=k[Bx]
        elif op=='SETUPVAL': out.append('%sup_%s = %s'%(pad,B,E(A)))
        elif op=='SETTABLE':
            if E(A).startswith('{') and E(A).endswith('}'):
                key=k[B-128] if B>=128 else None
                kk=key if ident(key) else '[%s]'%rk(B)
                t=E(A)[1:-1]; reg[A]='{'+t+(', ' if t else '')+'%s=%s'%(kk,rk(C))+'}'
            else: out.append('%s%s = %s'%(pad,idx(E(A),B),rk(C)))
        elif op=='NEWTABLE': reg[A]='{}'
        elif op=='SELF': t=E(B); reg[A]=t+':'+str(k[C-128] if C>=128 else E(C)); reg[A+1]='\0self'
        elif op in('ADD','SUB','MUL','DIV','POW'): reg[A]='(%s %s %s)'%(rk(B),dict(ADD='+',SUB='-',MUL='*',DIV='/',POW='^')[op],rk(C))
        elif op=='UNM': reg[A]='-'+E(B)
        elif op=='NOT': reg[A]='not '+E(B)
        elif op=='CONCAT': reg[A]=' .. '.join(E(i) for i in range(B,C+1))
        elif op=='JMP': flush(); out.append('%sgoto %d'%(pad,pc+1+s))
        elif op in('EQ','LT','LE'):
            out.append('%sif %s(%s %s %s) skip'%(pad,'' if not A else 'not ',rk(B),dict(EQ='==',LT='<',LE='<=')[op],rk(C)))
        elif op=='TEST': out.append('%sif %s%s skip'%(pad,'' if C==0 else 'not ',E(B)))
        elif op in('CALL','TAILCALL'):
            args=[E(i) for i in range(A+1,A+B)] if B else [E(i) for i in sorted(x for x in reg if x>A)]
            args=[a for a in args if a!='\0self']; e='%s(%s)'%(E(A),', '.join(args))
            for i in [x for x in reg if x>=A]: del reg[i]
            if C==1: out.append(pad+e)
            elif C==2 or C==0: 
                reg[A]=e
            else:
                out.append('%s%s = %s'%(pad,', '.join('r%d'%i for i in range(A,A+C-1)),e))
                for i in range(A,A+C-1): reg[i]='r%d'%i
        elif op=='RETURN':
            if B!=1 or pc!=len(code)-1: out.append('%sreturn %s'%(pad,', '.join(E(i) for i in range(A,A+B-1))))
        elif op=='FORLOOP': flush(); out.append('%sforloop r%d -> %d'%(pad,A,pc+1+s))
        elif op=='TFORLOOP': flush(); out.append('%stforloop r%d n=%d'%(pad,A,C+1))
        elif op=='TFORPREP': flush(); out.append('%stforprep r%d -> %d'%(pad,A,pc+1+s))
        elif op in('SETLIST','SETLISTO'):
            n=(Bx&31)+1 if op=='SETLIST' else 0
            it=[E(A+i) for i in range(1,n+1)]; t=E(A)[1:-1] if E(A).startswith('{') else ''
            reg[A]='{'+t+(', ' if t and it else '')+', '.join(it)+'}'
            for i in range(A+1,A+n+1): reg.pop(i,None)
        elif op=='CLOSURE':
            out.append('%s-- function #%d:'%(pad,Bx)); show(o['protos'][Bx],ind+1,'',out); reg[A]='function#%d'%Bx
        # a value about to be used across statements: keep long ones named
        if op not in('CLOSURE',) and A in reg and isinstance(reg[A],str) and op in('CALL',) and C==2:
            out.append('%sr%d = %s'%(pad,A,reg[A])); reg[A]='r%d'%A
    return out
for f in sys.argv[1:]:
    b=open(f,'rb').read(); assert b[:5]==b'\x1bLua\x50'; r=R(b); r.p=18
    print('-- '+f.split('/')[-1]); print('\n'.join(show(load(r))))
