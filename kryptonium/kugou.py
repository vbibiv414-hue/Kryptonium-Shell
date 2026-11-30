import base64, json, re, sys, urllib.parse, urllib.request, zlib

KEY = [0x40, 0x47, 0x61, 0x77, 0x5e, 0x32, 0x74, 0x47, 0x51, 0x36, 0x31, 0x2d, 0xce, 0xd2, 0x6e, 0x69]


def get(url, **p):
    req = urllib.request.Request(url + "?" + urllib.parse.urlencode(p), headers={"User-Agent": "Mozilla/5.0"})
    try:
        return json.loads(urllib.request.urlopen(req, timeout=8).read().decode("utf-8", "replace"))
    except Exception:
        return {}


def norm(x):
    return re.sub(r"[\W_]+", "", re.sub(r"[\(\[][^\)\]]*[\)\]]", "", str(x or "")).lower())


def decode(b64):
    d = base64.b64decode(b64)[4:]
    return zlib.decompress(bytes(b ^ KEY[i % 16] for i, b in enumerate(d))).decode("utf-8", "replace").lstrip("﻿")


def parse(txt):
    out = []
    for row in txt.splitlines():
        m = re.match(r"^\[(\d+),(\d+)\](.*)$", row)
        if not m:
            continue
        start = int(m.group(1))
        body = m.group(3)
        words = []
        for x in re.finditer(r"<(\d+),(\d+),-?\d+>([^<]*)", body):
            t = (start + int(x.group(1))) / 1000
            words.append({"t": t, "e": t + int(x.group(2)) / 1000, "s": x.group(3)})
        line = "".join(w["s"] for w in words) if words else re.sub(r"<[^>]*>", "", body)
        out.append({"t": start / 1000, "s": line, "w": words or None})
    out.sort(key=lambda a: a["t"])
    return out


def real(lines):
    for ln in lines:
        w = ln["w"]
        if w and len(w) > 1 and len({round(x["e"] - x["t"], 2) for x in w}) > 1:
            return True
    return False


def candidates(artist, title, dur):
    nt = norm(title)
    found = {}
    for kw, pages in ((artist, 2), (artist + " " + title, 1), (title, 1)):
        for pg in range(1, pages + 1):
            r = get("https://mobileservice.kugou.com/api/v3/search/song", format="json", keyword=kw, page=pg, pagesize=30, showtype=1)
            for it in (r.get("data") or {}).get("info") or []:
                ns = norm(it.get("songname"))
                if not ns or not (nt in ns or ns in nt):
                    continue
                d = abs(int(it.get("duration") or 0) - dur) if dur > 0 else 0
                if dur > 0 and d > 6:
                    continue
                found[it["hash"]] = (d, it)
        if found:
            break
    return [v[1] for v in sorted(found.values(), key=lambda v: v[0])]


def fetch(it):
    c = get("https://lyrics.kugou.com/search", ver=1, man="yes", client="pc", keyword=it.get("singername", "") + " - " + it.get("songname", ""), duration=int(it.get("duration") or 0) * 1000, hash=it["hash"])
    for cd in (c.get("candidates") or [])[:2]:
        d = get("https://lyrics.kugou.com/download", ver=1, client="pc", id=cd["id"], accesskey=cd["accesskey"], fmt="krc", charset="utf8")
        try:
            lines = parse(decode(d["content"]))
        except Exception:
            continue
        if len(lines) > 2:
            return lines
    return None


def main():
    artist, title = sys.argv[1], sys.argv[2]
    dur = int(float(sys.argv[3])) if len(sys.argv) > 3 and sys.argv[3] else 0
    best = None
    for it in candidates(artist, title, dur)[:4]:
        lines = fetch(it)
        if not lines:
            continue
        if real(lines):
            best = lines
            break
        if best is None:
            best = lines
    print(json.dumps(best or []))


if __name__ == "__main__":
    main()
