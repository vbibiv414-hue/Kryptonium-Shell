import os,re,shutil,subprocess,sys
c,t,z=sys.argv[1:4]
h=os.path.expanduser("~/.config/")
def put(p,f,create=False):
    if not os.path.exists(p):
        if not create: return
        os.makedirs(os.path.dirname(p),exist_ok=True)
        open(p,"w").close()
    s=open(p).read()
    n=f(s)
    if n!=s: open(p,"w").write(n)
AL={"default":["left_ptr","arrow"],"context-menu":["left_ptr","arrow"],"pointer":["hand2","hand1","pointing_hand"],"text":["xterm","ibeam"],"wait":["watch"],"progress":["left_ptr_watch","watch"],"help":["question_arrow"],"crosshair":["cross"],"grab":["openhand","hand1"],"grabbing":["closedhand","fleur"],"move":["fleur"],"all-scroll":["fleur"],"not-allowed":["crossed_circle"],"no-drop":["dnd_none","crossed_circle"],"copy":["dnd_copy"],"alias":["dnd_link"],"e-resize":["right_side"],"w-resize":["left_side"],"n-resize":["top_side"],"s-resize":["bottom_side"],"ne-resize":["top_right_corner"],"nw-resize":["top_left_corner"],"se-resize":["bottom_right_corner"],"sw-resize":["bottom_left_corner"],"ew-resize":["sb_h_double_arrow"],"ns-resize":["sb_v_double_arrow"],"col-resize":["sb_h_double_arrow"],"row-resize":["sb_v_double_arrow"]}
def wrap():
    if t.startswith("kryptonium-cursor"): return t
    for r in (os.path.expanduser("~/.icons"),os.path.expanduser("~/.local/share/icons"),"/usr/share/icons"):
        src=os.path.join(r,t,"cursors")
        if os.path.isdir(src): break
    else: src=None
    for nm in ("kryptonium-cursor","kryptonium-cursor-b"):
        w=os.path.expanduser("~/.local/share/icons/"+nm)
        shutil.rmtree(w,ignore_errors=True)
        os.makedirs(w+"/cursors")
        open(w+"/index.theme","w").write("[Icon Theme]\nName=%s\nInherits=%s\n"%(nm,t))
        for n,al in AL.items():
            if not src or os.path.lexists(os.path.join(src,n)): continue
            for a in al:
                if os.path.lexists(os.path.join(src,a)):
                    os.symlink(os.path.join(src,a),w+"/cursors/"+n)
                    break
    return "kryptonium-cursor"
def niri(s,th):
    s=re.sub(r'^[ \t]*xcursor-(theme|size)\b.*\n','',s,flags=re.M)
    s=re.sub(r'^([ \t]*XCURSOR_SIZE[ \t]+)"?\d+"?',lambda m:m.group(1)+'"%s"'%z,s,flags=re.M)
    l='    xcursor-theme "%s"\n    xcursor-size %s\n'%(th,z)
    if re.search(r'^cursor\s*\{[ \t]*\n',s,re.M): return re.sub(r'^(cursor\s*\{[ \t]*\n)',lambda m:m.group(1)+l,s,count=1,flags=re.M)
    return s.rstrip("\n")+"\n\ncursor {\n"+l+"}\n"
def gtk(s):
    if "[Settings]" not in s: s="[Settings]\n"+s
    for k,v in (("gtk-cursor-theme-name",nt),("gtk-cursor-theme-size",z)):
        if re.search(r'^'+k+r'\s*=',s,re.M): s=re.sub(r'^'+k+r'\s*=.*$',lambda m:k+"="+v,s,flags=re.M)
        else: s=s.replace("[Settings]\n","[Settings]\n%s=%s\n"%(k,v),1)
    return s
def mango():
    d=h+"mango/"
    cfg=d+"config.conf"
    if not os.path.exists(cfg): return
    put(cfg,lambda s:re.sub(r'^[ \t]*(env[ \t]*=[ \t]*XCURSOR_(THEME|SIZE)\b|cursor_size\b).*\n?','',s,flags=re.M))
    own=d+"kryptonium-cursor.conf"
    open(own,"w").write("env=XCURSOR_THEME,%s\nenv=XCURSOR_SIZE,%s\ncursor_size=%s\n"%(nt,z,z))
    inc="source=~/.config/mango/kryptonium-cursor.conf"
    s=open(cfg).read()
    if inc not in s:
        open(cfg,"w").write(s.rstrip("\n")+"\n"+inc+"\n")
    pr=os.path.join(os.path.dirname(os.path.abspath(__file__)),"mangomon.py")
    if os.path.exists(pr): subprocess.run(["python3",pr,"prune",own],capture_output=True)
nt=wrap()
def flip(s):
    return niri(s,"kryptonium-cursor-b" if re.search(r'xcursor-theme\s+"kryptonium-cursor"',s) else nt)
if c=="niri": put(h+"niri/config.kdl",flip)
elif c=="mango": mango()
put(h+"gtk-3.0/settings.ini",gtk,True)
put(h+"gtk-4.0/settings.ini",gtk,True)
d=os.path.expanduser("~/.icons/default/")
os.makedirs(d,exist_ok=True)
open(d+"index.theme","w").write("[Icon Theme]\nInherits=%s\n"%nt)
