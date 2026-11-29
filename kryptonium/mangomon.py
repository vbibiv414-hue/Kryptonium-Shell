import json, os, shutil, subprocess, sys

home = os.path.expanduser("~")
d = os.path.join(home, ".config", "mango")
rules = os.path.join(d, "kryptonium-monitors.conf")
cfg = os.path.join(d, "config.conf")
inc = "source=~/.config/mango/kryptonium-monitors.conf"


def load():
    out = {}
    if os.path.isfile(rules):
        for line in open(rules, encoding="utf-8"):
            line = line.strip()
            if not line.startswith("monitor_rule="):
                continue
            kv = dict(p.split(":", 1) for p in line[len("monitor_rule="):].split(",") if ":" in p)
            name = kv.pop("name", "").strip("^$")
            if name:
                out[name] = kv
    return out


def save(m):
    os.makedirs(d, exist_ok=True)
    with open(rules, "w", encoding="utf-8") as f:
        for name, kv in m.items():
            f.write("monitor_rule=" + ",".join(["name:^%s$" % name] + ["%s:%s" % (k, v) for k, v in kv.items()]) + "\n")
    txt = open(cfg, encoding="utf-8").read() if os.path.isfile(cfg) else ""
    if inc not in txt:
        if txt and not os.path.exists(cfg + ".kryptonium.bak"):
            shutil.copy2(cfg, cfg + ".kryptonium.bak")
        with open(cfg, "a", encoding="utf-8") as f:
            f.write(("" if not txt or txt.endswith("\n") else "\n") + inc + "\n")


def live(args):
    try:
        if shutil.which("wlr-randr"):
            subprocess.run(["wlr-randr"] + args, timeout=10, capture_output=True)
        elif shutil.which("mmsg"):
            subprocess.run(["mmsg", "dispatch", "reload_config"], timeout=5, capture_output=True)
    except Exception:
        pass


def current(name):
    try:
        r = subprocess.run(["mmsg", "get", "monitor", name], capture_output=True, text=True, timeout=5)
        j = json.loads(r.stdout)
        j = j.get("monitor", j)
        return {"x": int(j.get("x", 0)), "y": int(j.get("y", 0)), "scale": j.get("scale", 1)}
    except Exception:
        return {"x": 0, "y": 0, "scale": 1}


def num(v):
    f = float(v)
    return str(int(f)) if f == int(f) else str(f)


ALIAS = {"border_px": "borderpx", "gap_inner_horizontal": "gappih", "gap_inner_vertical": "gappiv", "gap_outer_horizontal": "gappoh", "gap_outer_vertical": "gappov"}
VISUAL = ("blur", "shadows", "border_radius")


def prune(path):
    import tempfile
    if not shutil.which("mango") or not os.path.isfile(path):
        return 0
    with tempfile.NamedTemporaryFile("w", suffix=".conf", delete=False) as t:
        tmp = t.name

    def bad(line):
        open(tmp, "w", encoding="utf-8").write(line + "\n")
        try:
            r = subprocess.run(["mango", "-c", tmp, "-p"], capture_output=True, text=True, timeout=10)
        except Exception:
            return False
        return "Unknown keyword" in r.stdout + r.stderr

    out, lost = [], False
    for line in open(path, encoding="utf-8").read().splitlines():
        key, _, val = line.partition("=")
        key, val = key.strip(), val.strip()
        if not key or key.startswith("#") or not bad(line):
            out.append(line)
            continue
        alt = ALIAS.get(key)
        if alt and not bad(alt + "=" + val):
            out.append(alt + "=" + val)
        elif key in VISUAL and val not in ("", "0"):
            lost = True
    os.unlink(tmp)
    open(path, "w", encoding="utf-8").write("\n".join(out) + "\n")
    return 6 if lost else 0


cmd = sys.argv[1]
if cmd == "prune":
    sys.exit(prune(sys.argv[2]))
m = load()
if cmd == "layout":
    for o in json.loads(sys.argv[2]):
        kv = m.setdefault(o["name"], {})
        kv.update({"width": num(o["pw"]), "height": num(o["ph"]), "x": num(o["x"]), "y": num(o["y"]), "scale": num(o["scale"])})
        live(["--output", o["name"], "--pos", "%d,%d" % (o["x"], o["y"])])
    save(m)
elif cmd == "mode":
    name, mode = sys.argv[2], sys.argv[3]
    res, _, rate = mode.partition("@")
    w, _, h = res.partition("x")
    kv = m.get(name)
    if kv is None:
        c = current(name)
        kv = {"x": num(c["x"]), "y": num(c["y"]), "scale": num(c["scale"])}
        m[name] = kv
    kv.update({"width": w, "height": h})
    if rate:
        kv["refresh"] = num(rate)
    else:
        kv.pop("refresh", None)
    live(["--output", name, "--mode", mode])
    save(m)
