import json,os,re,subprocess,sys
H=os.path.expanduser("~")
def rd(p):
    return open(p).read() if os.path.exists(p) else ""
def wr(p,s):
    os.makedirs(os.path.dirname(p),exist_ok=True)
    if os.path.exists(p) and not os.path.exists(p+".kryptonium-bak"): open(p+".kryptonium-bak","w").write(rd(p))
    open(p,"w").write(s)
def setkey(s,sec,key,val):
    L=s.split("\n")
    hdr=[i for i,l in enumerate(L) if re.match(r"^\s*\[[^\]]+\]\s*$",l)]
    if sec=="main":
        a,b=-1,(hdr[0] if hdr else len(L))
    else:
        h=[i for i in hdr if L[i].strip()=="["+sec+"]"]
        if not h:
            return s.rstrip("\n")+"\n\n["+sec+"]\n"+key+"="+val+"\n"
        a=h[0]; nx=[i for i in hdr if i>a]; b=nx[0] if nx else len(L)
    for i in range(a+1,b):
        if re.match(r"^\s*"+re.escape(key)+r"\s*=",L[i]):
            L[i]=key+"="+val; return "\n".join(L)
    L.insert(b if sec=="main" else a+1,key+"="+val)
    return "\n".join(L)
if len(sys.argv)>2 and sys.argv[1]=="--starship":
    a=sys.argv[2]
    t="\n".join(['add_newline = false','format = """','$directory$git_branch$git_status$cmd_duration','$character"""','','[directory]','style = "bold fg:ACC"','truncation_length = 3','','[git_branch]','symbol = "\\ue0a0 "','format = " [$symbol$branch]($style)"','style = "fg:#9a9aa6"','','[git_status]','format = "[$all_status$ahead_behind]($style) "','style = "fg:#9a9aa6"','','[cmd_duration]','min_time = 2000','format = " [$duration](fg:#8a8a96)"','','[character]','success_symbol = "[\\u276f](bold fg:ACC)"','error_symbol = "[\\u276f](bold fg:#ff6b6b)"','']).replace("ACC",a)
    wr(H+"/.config/starship.toml",t); sys.exit(0)
o=json.loads(sys.argv[1]) if len(sys.argv)>1 else {}
kd=H+"/.config/kitty"
if os.path.isdir(kd):
    k=[]
    if "pad" in o: k.append("window_padding_width %d"%o["pad"])
    if "size" in o: k.append("font_size %s"%o["size"])
    if "cursor" in o: k.append("cursor_shape "+o["cursor"])
    if "trail" in o: k+=["cursor_trail 2","cursor_trail_decay 0.1 0.4"] if o["trail"] else ["cursor_trail 0"]
    if k:
        open(kd+"/kryptonium-term.conf","w").write("\n".join(k)+"\n")
        c=rd(kd+"/kitty.conf")
        if "include kryptonium-term.conf" not in c:
            wr(kd+"/kitty.conf",c.rstrip("\n")+"\ninclude kryptonium-term.conf\n")
        subprocess.run(["pkill","-USR1","kitty"])
fp=H+"/.config/foot/foot.ini"
if os.path.isdir(H+"/.config/foot"):
    s=rd(fp); n=s
    if "pad" in o: n=setkey(n,"main","pad","%dx%d"%(o["pad"],o["pad"]))
    if "cursor" in o: n=setkey(n,"cursor","style",o["cursor"])
    if "opacity" in o: n=setkey(n,"colors","alpha","%.2f"%(o["opacity"]/100))
    if "size" in o: n=re.sub(r"(?m)^(font\s*=.*?:size=)[0-9.]+",lambda m:m.group(1)+str(o["size"]),n)
    if n!=s: wr(fp,n)
