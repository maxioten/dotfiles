#!/usr/bin/env python3
"""Builds emoji.json for the Super+. picker from Unicode's own data (English + Indonesian names).
Usage: emoji-build.py FOLDER   (en.json den.json id.json did.json from unicode-org/cldr-json, test.txt = emoji-test.txt)
Only emoji the installed Twemoji font can draw are kept; skin-tone variants are left out."""
import json, os, re, subprocess, sys
d = sys.argv[1]
font = subprocess.run(["fc-match", "-f", "%{file}", "Twemoji"], capture_output=True, text=True).stdout
have = set()
for r in subprocess.run(["fc-query", "-f", "%{charset}", font], capture_output=True, text=True).stdout.split():
    a, _, b = r.partition("-"); have.update(range(int(a, 16), int(b or a, 16) + 1))
names = {}
for f in ("en", "den", "id", "did"):
    j = json.load(open(f"{d}/{f}.json")); j = j.get("annotations") or j["annotationsDerived"]
    for k, v in j["annotations"].items():
        names.setdefault(k.replace("️", ""), []).extend(v.get("tts", []) + v.get("default", []))
out, group = [], ""
for line in open(f"{d}/test.txt", encoding="utf8"):
    if line.startswith("# group:"): group = line.split(":", 1)[1].strip(); continue
    m = re.match(r"([0-9A-F ]+?)\s*; fully-qualified\s*# (\S+) E[\d.]+ (.+)", line)
    if not m or group == "Component": continue
    cps = [int(c, 16) for c in m[1].split()]
    if any(0x1F3FB <= c <= 0x1F3FF for c in cps): continue
    if any(c not in have for c in cps if c not in (0xFE0F, 0x200D, 0x20E3) and not 0xE0000 <= c <= 0xE007F): continue
    words = list(dict.fromkeys(w.lower() for w in [m[3]] + names.get(m[2].replace("️", ""), [])))
    out.append([m[2], m[3], " ".join(words)])
json.dump(out, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "emoji.json"), "w"), ensure_ascii=False, separators=(",", ":"))
print(len(out), "emoji")
