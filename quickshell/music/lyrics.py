#!/usr/bin/env python3
"""Synced lyrics for the music panel: lyrics.py ARTIST TITLE [SECONDS]  ->  [{"t": seconds, "x": text, "r": romaji}, ...]  ([] = none)
Uses the same cache as Serpantinum (~/.cache/cute/lyrics), so songs either one already knows open at once.
New songs: LRCLIB first, NetEase if it has nothing. Run with ~/.config/quickshell/.venv/bin/python (cutlet, for romaji)."""
import hashlib, json, os, re, sys, tempfile, urllib.parse, urllib.request

CACHE = os.environ.get("LYRICS_CACHE") or os.path.expanduser("~/.cache/cute/lyrics")
JP = re.compile(r"[぀-ヿ一-鿿]")
KANA = re.compile(r"[぀-ヿ]")


def read(p):
    try:
        with open(p, encoding="utf-8") as f: d = json.load(f)
        return d if isinstance(d, list) and d else None
    except (OSError, ValueError): return None


def write(p, d):
    try:        # a full disk must not cost you the lyrics, only the cache
        os.makedirs(CACHE, exist_ok=True)
        fd, tmp = tempfile.mkstemp(dir=CACHE, suffix=".tmp")
        with os.fdopen(fd, "w", encoding="utf-8") as f: json.dump(d, f, ensure_ascii=False)
        os.replace(tmp, p)
    except OSError as e: print("lyrics cache:", e, file=sys.stderr)


def get(url, **q):
    r = urllib.request.Request(url + "?" + urllib.parse.urlencode(q), headers={"User-Agent": "Mozilla/5.0", "Referer": "https://" + url.split("/")[2]})
    try:
        with urllib.request.urlopen(r, timeout=6) as f: return json.load(f)
    except (OSError, ValueError): return None


def lrc(text):
    out = []
    for line in (text or "").splitlines():
        ts = re.findall(r"\[(\d{1,3}):(\d{1,2}(?:\.\d+)?)\]", line)
        x = re.sub(r"\[[\d:.]+\]|<[\d:.]+>", "", line).strip()
        out += [{"time": round(int(m) * 60 + float(s), 2), "text": x, "words": []} for m, s in ts]
    return sorted(out, key=lambda l: l["time"])


def clean(s):       # "Song (feat. X) - 2011 Remaster" -> "Song"
    return re.sub(r"\s*[(\[](feat|ft|with|official|remaster|live|mv|lyric)[^)\]]*[)\]]|\s+-\s+.*(remaster|version|edit|live).*$", "", s, flags=re.I).strip() or s


def same(a, b):
    a, b = (re.sub(r"\W+", "", clean(v).lower()) for v in (a, b))
    return bool(a and b) and (a in b or b in a)


def fetch(artist, title, secs):
    near = lambda d: not secs or not d or abs(d - secs) <= 6
    t, a = clean(title), re.split(r",|;| & | feat", artist)[0].strip()
    r = get("https://lrclib.net/api/search", track_name=t, artist_name=a) or get("https://lrclib.net/api/search", q=f"{a} {t}") or []
    for s in sorted((s for s in r if isinstance(s, dict)), key=lambda s: abs((s.get("duration") or 0) - secs)):
        if s.get("syncedLyrics") and near(s.get("duration")) and same(s.get("trackName") or "", t):
            l = lrc(s["syncedLyrics"])
            if l: return l
    r = (get("https://music.163.com/api/cloudsearch/pc", s=f"{a} {t}", type=1, offset=0, limit=8) or {}).get("result")
    for s in (r.get("songs") or [] if isinstance(r, dict) else []):
        if same(s.get("name") or "", t) and near((s.get("dt") or 0) / 1000) and any(same(x.get("name") or "", a) for x in s.get("ar") or []):
            l = lrc(((get("https://music.163.com/api/song/lyric", id=s["id"], lv=1, kv=1, tv=-1) or {}).get("lrc") or {}).get("lyric"))
            if len(l) > 3: return l
    return []


def romaji(lines):
    if not any(KANA.search(l["text"]) for l in lines): return [""] * len(lines)     # kanji only = probably Chinese
    try:
        import cutlet
        k = cutlet.Cutlet(); k.use_foreign_spelling = False
        conv = lambda s: k.romaji(s, capitalize=False).strip()
    except Exception:
        try:
            import pykakasi
            p = pykakasi.kakasi(); conv = lambda s: " ".join(i["hepburn"] for i in p.convert(s)).strip()
        except Exception: return None
    out = []
    for l in lines:
        try: out.append(conv(l["text"]) if JP.search(l["text"]) else "")
        except Exception: out.append("")
    return out


def main():
    artist, title = sys.argv[1].strip(), sys.argv[2].strip()
    secs = float(sys.argv[3]) if len(sys.argv) > 3 else 0
    base = os.path.join(CACHE, hashlib.md5(f"{artist} - {title}".encode()).hexdigest())
    lines = read(base + ".json")
    if not lines:
        lines = fetch(artist, title, secs)
        if lines: write(base + ".json", lines)
    ro = read(base + ".romaji.json") if lines else []
    if lines and (not ro or len(ro) != len(lines)):
        ro = romaji(lines)
        if ro: write(base + ".romaji.json", ro)
    ro = ro or [""] * len(lines)
    print(json.dumps([{"t": l.get("time", 0), "x": str(l.get("text") or ""), "r": str(r or "")} for l, r in zip(lines, ro)], ensure_ascii=False))


main()
