import json, os, re, sys, time

CACHE = os.path.expanduser("~/.cache/cute/lyrics")
JP = re.compile(r"[\u3040-\u30ff\u4e00-\u9fff]")

try:
    import cutlet
    _k = cutlet.Cutlet()
    _k.use_foreign_spelling = False
    def conv(s):
        return _k.romaji(s, capitalize=False).strip()
except Exception:
    import pykakasi
    _p = pykakasi.kakasi()
    def conv(s):
        return " ".join(i["hepburn"] for i in _p.convert(s)).strip()

def process(name):
    src = os.path.join(CACHE, name)
    dst = os.path.join(CACHE, name[:-5] + ".romaji.json")
    try:
        if os.path.exists(dst) and os.path.getmtime(dst) >= os.path.getmtime(src):
            return
        with open(src, encoding="utf-8") as f:
            data = json.load(f)
    except Exception:
        return
    if not isinstance(data, list):
        return
    out = []
    for d in data:
        t = str(d.get("text") or "") if isinstance(d, dict) else ""
        try:
            out.append(conv(t) if JP.search(t) else "")
        except Exception:
            out.append("")
    tmp = dst + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(out, f, ensure_ascii=False)
    os.replace(tmp, dst)

def scan():
    try:
        names = os.listdir(CACHE)
    except FileNotFoundError:
        return
    for n in names:
        if n.endswith(".json") and not n.endswith(".romaji.json"):
            process(n)

if "--once" in sys.argv:
    scan()
else:
    while True:
        scan()
        time.sleep(3)
