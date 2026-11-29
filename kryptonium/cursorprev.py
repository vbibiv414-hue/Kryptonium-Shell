import os,struct,zlib,sys
H=os.path.expanduser("~")
roots=[H+"/.icons",H+"/.local/share/icons","/usr/share/icons"]
out=H+"/.cache/kryptonium/cursors"
os.makedirs(out,exist_ok=True)
shapes={"left_ptr":["left_ptr","default","arrow"],"pointer":["pointer","hand2","hand1","hand"],"text":["text","xterm","ibeam"]}
def png(w,h,rgba,path):
    raw=b"".join(b"\0"+rgba[y*w*4:(y+1)*w*4] for y in range(h))
    def ck(t,d): return struct.pack(">I",len(d))+t+d+struct.pack(">I",zlib.crc32(t+d)&0xffffffff)
    open(path,"wb").write(b"\x89PNG\r\n\x1a\n"+ck(b"IHDR",struct.pack(">IIBBBBB",w,h,8,6,0,0,0))+ck(b"IDAT",zlib.compress(raw))+ck(b"IEND",b""))
def load(p):
    d=open(p,"rb").read()
    if d[:4]!=b"Xcur": return None
    n=struct.unpack_from("<I",d,12)[0]
    best=None
    for i in range(n):
        t,s,pos=struct.unpack_from("<III",d,16+12*i)
        if t==0xfffd0002 and (best is None or abs(s-32)<abs(best[0]-32)): best=(s,pos)
    if not best: return None
    w,h=struct.unpack_from("<II",d,best[1]+16)
    px=d[best[1]+36:best[1]+36+w*h*4]
    o=bytearray()
    for i in range(0,len(px),4):
        b,g,r,a=px[i:i+4]
        if a: r,g,b=min(255,r*255//a),min(255,g*255//a),min(255,b*255//a)
        o+=bytes((r,g,b,a))
    return w,h,bytes(o)
names=set()
for r in roots:
    if not os.path.isdir(r): continue
    for t in os.listdir(r):
        if t.startswith("kryptonium-cursor"): continue
        c=os.path.join(r,t,"cursors")
        if not os.path.isdir(c): continue
        names.add(t)
        for k,al in shapes.items():
            dst="%s/%s-%s.png"%(out,t,k)
            if os.path.exists(dst): continue
            for a in al:
                f=os.path.join(c,a)
                if os.path.exists(f):
                    try:
                        x=load(f)
                        if x: png(x[0],x[1],x[2],dst); break
                    except Exception: pass
print("\n".join(sorted(names)))
