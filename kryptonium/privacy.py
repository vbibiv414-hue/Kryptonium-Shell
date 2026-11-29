import json,glob,subprocess
def run(c):
    try: return subprocess.run(c,capture_output=True,text=True,timeout=3).stdout
    except Exception: return ""
out=[]
try:
    names={s["index"]:s["name"] for s in json.loads(run(["pactl","--format=json","list","sources"]))}
    for o in json.loads(run(["pactl","--format=json","list","source-outputs"])):
        if not o.get("corked") and not names.get(o.get("source"),"").endswith(".monitor"):
            out.append("mic"); break
except Exception: pass
cam=False
for f in glob.glob("/dev/video*"):
    try:
        if subprocess.run(["fuser","-s",f],capture_output=True,timeout=3).returncode==0: cam=True; break
    except Exception: break
if cam: out.append("cam")
else:
    try:
        for n in json.loads(run(["pw-dump"])):
            p=(n.get("info") or {}).get("props") or {}
            if p.get("media.class")=="Stream/Input/Video" and (n["info"].get("state")=="running"):
                out.append("scr"); break
    except Exception: pass
print(" ".join(out))
