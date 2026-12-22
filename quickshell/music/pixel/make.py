#!/usr/bin/env python3
"""Pixel art for my panels. Draw here, run it, and ../Pix.js is rebuilt (preview: make.py /some/preview.png).
Most drawings are the left half, mirrored. Letters: o outline, b body, d shade, l light, h highlight, a accent, k blush,
m mouth, w white, g glass, s metal, y/z lights, p headphones; 1-6 = the eye cells (top 123, bottom 456)."""
import json, os, re, glob, subprocess, sys
HERE = os.path.dirname(os.path.abspath(__file__))
MIRROR = str.maketrans("1346", "3164")

def half(t):
    r = t.strip("\n").split("\n"); n = max(map(len, r)); r = [x.ljust(n, ".") for x in r]
    return [x + x[::-1].translate(MIRROR) for x in r]
def full(t):
    r = t.strip("\n").split("\n"); n = max(map(len, r)); return [x.ljust(n, ".") for x in r]

CAPY = """
............oo......
...........obo......
...oooooooobbboooo..
..obbbbbbbbbbbbbbbo.
.obbbbbbbbbbbbb2bbbo
.obllbbbbbbbbbb5bbbo
.obbbbbbbbbbbbbbkbdo
.obbbbbbbbbbbbbbbbbo
.odbbbbbbbbbbbbbbbo.
..oddddddddddddddo..
"""                          # Mochi the capybara (the bar pet); the frames only differ in the legs

ART = {
# the evening check-in's mascots (MoodCheck.qml): kitty mochis, one per feeling (body = the feeling's colour)
"moodhappy": full("""
..ooo......ooo..
.obkbo....obkbo.
.obkboooooobkbo.
.obbbbbbbbbbbbo.
.obllbbbbbbbbbo.
oblbbbbbbbbbbbbo
obbbbbbbbbbbbbbo
obbbmbbbbbbmbbbo
obbmbmbbbbmbmbbo
obbbbbbbbbbbbbbo
obkkbbmbbmbbkkbo
obbbbbbmmbbbbbbo
obbbbbbbbbbbbbbo
.obbbbbbbbbbbbo.
.odbbbbbbbbbbdo.
..ooddddddddoo..
....oooooooo...."""),
"moodsad": full("""
..ooo......ooo..
.obkbo....obkbo.
.obkboooooobkbo.
.obbbbbbbbbbbbo.
.obllbbbbbbbbbo.
oblbbbbbbbbbbbbo
obbmbbbbbbbbmbbo
obbbhmbbbbhmbbbo
obbbmmbbbbmmbbbo
obbbhbbbbbbbbbbo
obkbhbbbbbbbbkbo
obbbbbbmmbbbbbbo
obbbbbmbbmbbbbbo
.obbbbbbbbbbbbo.
.odbbbbbbbbbbdo.
..ooddddddddoo..
....oooooooo...."""),
"moodangry": full("""
..ooo......ooo..
.obkbo....obkbo.
.obkboooooobkbo.
.obbbbbbbbbbbbo.
.obllbbbbbbabao.
oblbbbbbbbbbabbo
obbmbbbbbbbamabo
obbbmmbbbbmmbbbo
obbbmmbbbbmmbbbo
obbbbbbbbbbbbbbo
obkkbbbbbbbbkkbo
obbbbbmmmmbbbbbo
obbbbbbbbbbbbbbo
.obbbbbbbbbbbbo.
.odbbbbbbbbbbdo.
..ooddddddddoo..
....oooooooo...."""),
"moodscared": full("""
..ooo......ooo..
.obkbo....obkbo.
.obkboooooobkbo.
.obbbbbbbbbbbbo.
.obllbbbbbbbbbo.
oblbbbbbbbbbbhbo
obbbbbbbbbbbbhbo
obbhhhbbbbhhhbbo
obbhmhbbbbhmhbbo
obbhhhbbbbhhhbbo
obbbbbbbbbbbbbbo
obbbbmbmbmbbbbbo
obbbbbmbmbmbbbbo
.obbbbbbbbbbbbo.
.odbbbbbbbbbbdo.
..ooddddddddoo..
....oooooooo...."""),
"moodsurprised": full("""
..ooo......ooo..
.obkbo....obkbo.
.obkboooooobkbo.
.obbbbbbbbbbbbo.
.obllbbbbbbbbbo.
oblbmmbbbbmmbbbo
obbbbbbbbbbbbbbo
obbbhmbbbbhmbbbo
obbbmmbbbbmmbbbo
obbbbbbbbbbbbbbo
obkkbbbmmbbbkkbo
obbbbbmaambbbbbo
obbbbbbmmbbbbbbo
.obbbbbbbbbbbbo.
.odbbbbbbbbbbdo.
..ooddddddddoo..
....oooooooo...."""),
"mooddisgusted": full("""
..ooo......ooo..
.obkbo....obkbo.
.obkboooooobkbo.
.obbbbbbbbbbbbo.
.obllbbbbbbbbbo.
oblbbbbbbbbbbbbo
obbmmbbbbbbmmbbo
obbbbbbbbbbbbbbo
obbmmmbbbbmmmbbo
obbbbbbbbbbbbbbo
obbbbbmbmbmbbbbo
obbbbmbmbmbbbbbo
obbbbbbbaabbbbbo
.obbbbbbbabbbbo.
.odbbbbbbbbbbdo.
..ooddddddddoo..
....oooooooo...."""),
"moodunsure": full("""
..ooo......ooo..
.obkbo....obkbo.
.obkboooooobkbo.
.obbbbbbbbbbbbo.
.obllbbbbbbbbbo.
oblbbbbbbbmmbbbo
obbmmmbbbbbbmbbo
obbbbbbbbbbbbbbo
obbbmmbbbbmmbbbo
obbbbbbbbbbbbbbo
obkkbbbbmmbbkkbo
obbbbbmmbbbbbbbo
obbbbbbbbbbbbbbo
.obbbbbbbbbbbbo.
.odbbbbbbbbbbdo.
..ooddddddddoo..
....oooooooo...."""),
"cat": half("""
..oo......
.obbo.....
.obabopppp
.obabbpppp
.obbbbbbbb
obbbbbbbbb
obbb123bbb
ppbb456bbb
ppkkbbbmbm
ppkkbbbbmb
ppbbbbbbbb
.obbbbbbbb
..oobbbbbb
....oooooo"""),
"bunny": half("""
....oooooo
..oobbbbbb
.obbbbbbbb
.obbbbbbbb
obbbbbbbbb
obbb123bbb
obbb456bbb
obkkbbbbba
obkkbbbmbm
obbbbbbbmb
.obbbbbbbb
..oobbbbbb
....oooooo"""),
"ear": full("""
.ooo.
obbbo
obabo
obabo
obabo
obabo
obabo
obbbo
obbbo
obbbo"""),
"ufo": half("""
.....a.......
.....o.......
......o.ooooo
.......oggggg
......ogggggg
.....oggbbbbb
.....ogbbbbbb
....ogbb123bb
....ogbb456bb
....ogkkbbbmb
....ogbbbbbbm
..ooossssssss
.osssssssssss
ossyyssszzsss
oddddddddddss
.oodddddddddd
...oooooooooo"""),
"frog": half("""
..oooo....
.obbbbo...
obb123booo
obb456bbbb
obbbbbbbbb
obbbbbbbbb
obkkmbbbbb
obkkbmmmmm
obbbbbbbbb
.obbllllll
.obbllllll
..oooooooo"""),
"ghost": half("""
......oooo
....oobbbb
...obbbbbb
..obbbbbbb
..obbbbbbb
.obbb123bb
.obbb456bb
.obkkbbbbb
.obkkbbbmb
.obbbbbbbm
obbbbbbbbb
obbbbbbbbb
obbbbbbbbb
obbbbbbbbb
obbbobbbbo
.obo.obbo.
..o...oo.."""),
"umbrella": half("""
.........o
......oooa
....ooaaaa
...oaaaaaw
..oaaaaaww
.oaaawaaww
.oaaawaaww
.oo.ooo.os
.........s
.........s
.........s
.........s"""),
# toppers: what sits on the card, so the card looks like its character
"topcat": full("""
....o....
...obo...
..obabo..
..obabo..
.obaaabo.
.obaaabo.
obaaaaabo"""),
"topbunny": full("""
..ooo..
.obbbo.
.obabo.
obaaabo
obaaabo
obaaabo
obaaabo
obaaabo
obaaabo
obaaabo"""),
"topufo": full("""
.aa..
aaaa.
aaaa.
.aa..
.oo..
.oo..
..oo.
..oo."""),
"topfrog": full("""
...ooooo...
..obbbbbo..
.obwwwwwbo.
obbwwmmwbbo
obbwwmmwbbo
obbwwwwwbbo
obbbbbbbbbo"""),
"topghost": full("""
.ooo.....ooo.
obbboo.oobbbo
obabboaobbabo
obaabaaabaabo
obabboaobbabo
obbboo.oobbbo
.ooo.....ooo."""),
# weather
"sun": full("""
......y......
..y...y...y..
...y.....y...
.....yyy.....
....yyyyy....
...yyyyyyy...
yy.yyyyyyy.yy
...yyyyyyy...
....yyyyy....
.....yyy.....
...y.....y...
..y...y...y..
......y......"""),
"cloud": full("""
.............
.............
.............
.....www.....
....wwwww....
..wwwwwwwww..
.wwwwwwwwwww.
wwwwwwwwwwwww
wwwwwwwwwwwww
.lllllllllll.
............."""),
"rain": full("""
.....www.....
....wwwww....
..wwwwwwwww..
.wwwwwwwwwww.
wwwwwwwwwwwww
.lllllllllll.
.............
..s...s...s..
..s...s...s..
.............
....s...s....
....s...s...."""),
"storm": full("""
.....www.....
....wwwww....
..wwwwwwwww..
.wwwwwwwwwww.
wwwwwwwwwwwww
.lllllllllll.
......yy.....
.....yy......
....yyyy.....
......yy.....
.....yy......
.....y......."""),
"snow": full("""
.....www.....
....wwwww....
..wwwwwwwww..
.wwwwwwwwwww.
wwwwwwwwwwwww
.lllllllllll.
.............
..s.....s....
.............
.....s.....s.
.............
...s....s...."""),
"heart": full("""
.oo.oo.
oaaoaao
oawaaao
oaaaaao
.oaaao.
..oao..
...o..."""),
"note": full("""
..aaaaa
..aaaaa
..a...a
..a...a
..a...a
aaa.aaa
aaa.aaa"""),
"chick": half("""
......oo
...ooobb
..obbbbb
.obbbbbb
.ob123bb
.ob456bb
obkkbbaa
obkkbbaa
obbbbbbb
obbbbbbb
..aa...."""),
"egg": half("""
....oo
...obb
..obhb
..obbb
.obbbb
.obaab
obbaab
obbbbb
obbbbb
obabbb
obbbbb
.obbba
.oobbb
...ooo"""),
"flower": full("""
..aaa..
..aaa..
aaazaaa
aazzzaa
aaazaaa
..aaa..
..aaa.."""),
"bow": full("""
aaa.....aaa
awaaa.aaawa
aaaaawaaaaa
aaaaawaaaaa
aaaaa.aaaaa
aaa.....aaa"""),
"sparkle": full("""
...a...
...a...
..aaa..
aaawaaa
..aaa..
...a...
...a..."""),
"love": full("""
.aa.aa.
awaaaaa
aaaaaaa
aaaaaaa
.aaaaa.
..aaa..
...a..."""),
"dot": full("""
aa
aa"""),
"cross": full("""
a...a
.a.a.
..a..
.a.a.
a...a"""),
"larr": full("""
..a....
.aa....
aaaaaaa
.aa....
..a...."""),
"rarr": full("""
....a..
....aa.
aaaaaaa
....aa.
....a.."""),
"enter": full("""
......a
..a...a
.aa...a
aaaaaaa
.aa....
..a...."""),
"shift": full("""
...a...
..aaa..
.aaaaa.
aaaaaaa
..aaa..
..aaa.."""),
"uarr": full("""
..a..
.aaa.
aaaaa
..a..
..a..
..a.."""),
"darr": full("""
..a..
..a..
..a..
aaaaa
.aaa.
..a.."""),
"pencil": full("""
......aa.
.....aaaa
....waaaa
...aawaa.
..aaaaw..
.aaaaa...
aaaaa....
waaa.....
ww......."""),
"window": full("""
aaaaaaaaa
aaaaaawaw
aaaaaaaaa
a.......a
a.......a
a.......a
aaaaaaaaa"""),
"camera": full("""
...aaa...
aaaaaaaaa
aaawwwaaa
aawaaawaa
aawaaawaa
aaawwwaaa
aaaaaaaaa"""),
"bigstar": full("""
....a....
....a....
...aaa...
aaaaaaaaa
.aaaaaaa.
..aaaaa..
..aaaaa..
.aaa.aaa.
.a.....a."""),
"pac0": full("""
..aaaaa..
.aaaaaaa.
aaaaaaa..
aaaaa....
aaa......
aaaaa....
aaaaaaa..
.aaaaaaa.
..aaaaa.."""),
"pac1": full("""
..aaaaa..
.aaaaaaa.
aaaaaaaaa
aaaaaaaaa
aaa......
aaaaaaaaa
aaaaaaaaa
.aaaaaaa.
..aaaaa.."""),
"clipper": full("""
....oaaao....
.ooobaaabooo.
.obbbbbbbbbo.
.ob123b123bo.
.ob456b456bo.
.obkbbmbbkbo.
.obbbbbbbbbo.
.obdddddddbo.
.obbbbbbbbbo.
.obddddbbbbo.
.ooooooooooo."""),
"antenna": full("""
aa.............aa
aa.............aa
..b...........b..
...b.........b...
....b.......b....
.....b.....b.....
......b...b......
.......bbb......."""),
"letter": full("""
ooooooooooooo
owbbbbbbbbbwo
obwbbbbbbbwbo
obbwbbbbbwbbo
obbbwaaawbbbo
obbbaaaaabbbo
obbbbaaabbbbo
obbbbbabbbbbo
obbbbbbbbbbbo
ooooooooooooo"""),
"rocket": full("""
....b....
...bbb...
...bbb...
..bbbbb..
..bwwwb..
..bwmwb..
..bwwwb..
..bbbbb..
.abbbbba.
aabbbbbaa
a..bbb..a
....y....
...yzy..."""),
"boo": full("""
..bbbbb..
.bbbbbbb.
bhhbbhhbb
bhmbbhmbb
bbbbbbbbb
bbbbbbbbb
bbbbbbbbb
bbbbbbbbb
bb.bbb.bb"""),
"bolt": full("""
...aa
..aa.
.aa..
aaaaa
..aa.
.aa..
aa..."""),
"moon": full("""
..aaa..
.aaa...
aaa....
aaa....
aaa...a
.aaaaaa
..aaaa."""),
"panel": full("""
aaaaaaaaa
awwaaaaaa
aaaaaaaaa
aaaaaaaaa
awwwwwaaa
aaaaaaaaa
aaaaaaaaa"""),
"ham": half("""
..ooo...
.obaaooo
.obabbbb
..obbbbl
.obbbbbl
.ob123bl
.ob456bw
obkkwwwa
obkkwwmw
obwwwwwm
.obbwwww
.obbblll
.obbblll
..oaaooo"""),
"popcorn": full("""
...oo.oo...
..owwowwoo.
.owzwwwzwwo
owwwwzwwwwo
oaawwawwaao
oaawwawwaao
.oawwawwao.
.oawwawwao.
.oawwawwao.
..ooooooo.."""),
"lava": full("""
...sssss...
..sssssss..
..ogggggo..
..ogggggo..
.ogggggggo.
.ogggggggo.
.ogggggggo.
ogggggggggo
ogggggggggo
ogggggggggo
ogggggggggo
.ogggggggo.
.sssssssss.
..sssssss..
...sssss...
..sssssss..
.sssssssss."""),
"astro": half("""
..ooooo
.owwwww
owwoooo
owob123
owob456
owokbbm
owwoooo
.owwwww
..ooooo
.owwwaa
owwwwaa
owowwww
.o.owww
...owwo
...ooo."""),
"pushpin": full("""
..ooo..
.oawao.
oawaaao
oaaaaao
.oaaao.
..ooo..
...s...
...s..."""),
"bin": full("""
....ooo....
.ooooooooo.
obbbbbbbbbo
ooooooooooo
.obdbdbdbo.
.obdbdbdbo.
.obdbdbdbo.
.obdbdbdbo.
.obdbdbdbo.
.obdbdbdbo.
.obbbbbbbo.
..ooooooo.."""),
"claw0": full("""
.....ooo.....
....osaso....
...ossssso...
..osoosooso..
.oso..o..oso.
oso.......oso
oso.......oso
.oso.....oso.
..oo.....oo.."""),
"claw1": full("""
.....ooo.....
....osaso....
...ossssso...
..osoosooso..
.oso..o..oso.
.oso.....oso.
.oso.....oso.
..oso...oso..
...oo...oo..."""),
"octo": half("""
...oooo
..obbbl
.obbbbb
.ob123b
.ob456b
obkkbbm
obbbbbb
.obbbbb
.obbobb
obbobbo
ooo.oo."""),
"plane": full("""
oo...........
owoo.........
.owwoo.......
.owwwwoo.....
..owwwwwoo...
..oaaawwwwoo.
...osaaaawwwo
...oassooooo.
...oaaso.....
...oaoo......
...oo........"""),
"mug": full("""
ooooooo..
obbbbbooo
obabaobbo
oaaaaao.o
obaaabobo
obbabboo.
obbbbbo..
.ooooo..."""),
"shade": full("""
....oooo....
...obbbbo...
..oblbbbbo..
.oblbbbbbbo.
oblbbbbbbbbo
oooooooooooo
...yyyyyy..."""),
"owl": half("""
.oo.....
obbo....
obbboooo
obbbbbbb
obwwwwbb
ob123wba
ob456wba
obwwwwbb
obblwlwl
odblblbl
oddbbbbb
.oddbbbb
..oooooo
....aa.."""),
"mouse": full("""
..oooooo..
.obbobboo.
obbbobbbbo
obbbabbbbo
obbbabbbbo
obbbobbbbo
oooooooooo
obbbbbbbbo
obbbbbbbbo
obbbbbbbbo
obbbbbbbbo
.obbbbbbo.
..oooooo.."""),
"star": full("""
..a..
..a..
aaaaa
..a..
..a.."""),
"penguin": half("""
...ooooo
..obbbbb
.obbbbbb
.obbwwbb
obbwwwwb
obbww2ww
obbww5ww
obbkkwwa
obbwwwwa
obbwwwww
obbwwwww
obbwwwww
.obwwwww
.obbwwww
..oaaooo
..aaa..."""),
"piggy": half("""
.ooo.....
obbbo....
okbbbbooo
.obbbbbbb
.obbbbbbb
obb123bbb
obb456bbb
obkkbbddd
obkkbdomd
obbbbbddd
.obbbbbbb
.obaaaaaa
obbbbbbba
obbbbbbbb
.obbobbbb
..oo.oooo"""),
"baker": half("""
...oooooo
..owwwwww
.owwwwwww
.owwwwwww
..ogggggg
.ooowwwww
obbobbbbb
obkbbbbbb
.obbbbbbb
.obb123bb
.obb456bb
.obkkbwww
.obbbbwmm
..obbbwww
..oaabbbb
.obbaaaaa
.obwwwwww
.obwwwkww
..owwwwww
..ooooooo"""),
"axo": half("""
p...ooooo
.p.obbbbb
p.obbbbbb
.pobbbbbb
pppb123bb
..ob456bb
pppkkbbbm
..obbbbbb
pp.obbbbb
...oobbbb
..obbbbbl
..obobbbl
...o.obbb
.....obbo
.....ooo."""),
"foxy": half("""
.......pp
....ppppp
..ppppppp
.oppppppp
obopppppp
obkoooooo
obkbbbbbb
obbbbbbbb
obbb123bb
obbb456bb
owwwkbbbb
.owwwwwbb
..owwwwwm
...owwwww
..obooooo
.obbaaaaa
.obbbbbww
.obbbbbww
..ooooooo"""),
"puppy": half("""
..ooooooo
.obbbbbbb
oddobbbbb
oddbbbbbb
oddb123bb
oddb456bb
oddbkkwww
.oo.bwwmm
...obwwwm
...obbwwk
....ooooo
...oaaaaa
..obbbbbb
..obbbwww
..obobwww
..ooooooo"""),
"fishy": full("""
.....oooo....
oo..obbbbo...
obbobbbbbbo..
oabbbbbbbwmo.
oabbdbbbbbbo.
obbobbbbbbo..
oo..obbbbo...
.....oooo...."""),
"whale": full("""
...........s..s.
...........ss.s.
oo..........s...
obo....ooooooo..
obbo.oobbbbbbbo.
.obboobbbbbbbbbo
..obbbbbbbbbwmbo
...obbbbdbbbbbbo
....oblldblllll.
.....oolllllloo.
.......ooooo...."""),
"puff": full("""
...o..o..o..
..oooooooo..
.obbbbbbbbo.
oobbbbbbwmoo
obabbbbbbbbo
obaabbddbbbm
obabbbbbbbbo
oollllllllo.
.ollllllloo.
..ooooooo...
...o..o.o..."""),
"chest": full("""
.oooooooooo.
obbbbbbbbbbo
obdbbbbbbdbo
oooooyyooooo
obbbbyybbbbo
obdbbbbbbdbo
obbbbbbbbbbo
oooooooooooo"""),
"weed": full("""
..bb....
.bb...b.
..bb.bb.
...bbb..
.b..bb..
.bb.bb..
..bbbb..
...bb...
..bbb...
...bb..."""),
"coin": full("""
..oooo..
.obbbbo.
oblbbddo
oblbabdo
oblbabdo
obbbbddo
.obbddo.
..oooo.."""),
"tomato": full("""
....z...
.zzzzz..
oobzboo.
obbbbbbo
oblbbbbo
obbbbbdo
obbbbddo
.oooooo."""),
"cup": full("""
...oo...
..oyyo..
.obbbbo.
obbblbbo
obabbbbo
obbbbabo
oooooooo
.odwdwo.
.odwdwo.
..oooo.."""),
"camera2": full("""
....oooooo......
...obbbbbbo.oo..
.oooooooooooooo.
obbbbbbbbbbbbbbo
obyybbooooobbbbo
obbbbosssssobaao
obbbosgggggsobbo
obbbosgwgggsobbo
obbbosgggggsobbo
obbbosgggggsobbo
obbbbosssssobbbo
obbbbbooooobbbbo
.oooooooooooooo."""),
"mousemech": full("""
.ooo.........ooo..
oakko.......okkao.
oakkko.....okkkao.
oakkao.ooo.oakkao.
.oaaoobbbbbooaao..
..ooobbbbbbbooo...
...obb123b123bo...
...obb456b456bo...
..obkkbbbbbbkkbo..
..obbbbbmbbbbbo...
...obbbbmmbbbo....
....oobbbbboo.....
...obbwwwwwbbo....
..obbwwwwwwwbbo...
..obbwwwwwwwbbo.o.
...obbbbbbbbbo.ob.
....obbo.obbo.obo.
....ooo..ooooobo..
.............oo..."""),
"wrench": full("""
.o...o.
.oo.oo.
..ooo..
...o...
...o...
...o...
...o...
..ooo.."""),
"racc": full("""
.......aaaaa..........
..oo..aaaaaaa..oo.....
.odbo.aaaaaaaaobdo....
.obbbooooooooobbbo....
..obbbbbbbbbbbbbo.....
.obwwbbbbbbbbbwwbo....
.ommm123bb123mmmo.....
.ommm456bb456mmmo.....
.obwwmmbbbbmmwwbo.....
..obwwwwwaawwwwbo.....
...obwwwwwwwwwbo......
....oobbbbbbboo.......
...obbbbbbbbbbbo...zp.
..obbwwwwwwwbbbbo.zp..
..obbwwwwwwwbbbbozz...
..obbwwwwwwwbbbozo.ooo
...obbbbbbbbbbo.o.odbo
...obbo...obbo...obdbo
...oooo...oooo..obdbo.
................oooo.."""),
"capy": full(CAPY + "...oo.oo.....oo.oo..\n"),
"capyb": full(CAPY + "..oo...oo...oo...oo.\n"),          # legs apart: her running frame
"pigeon": full("""
......oooooo......
....oobbbbbboo....
...obbbbbbbbbbo...
..obbbbbbbbbbbbo..
..obb123bb123bbo..
..obb456bb456bbo..
..obkkbbyybbkkbo..
...obbbbyybbbbo...
...ollllllllllo...
..odllllllllllldo.
.odbbbbbbbbbbbbbdo
odbbaaaaaaaabbbbdo
odbbawwwwwwabbbbdo
odbbawwmmwwabbbdo.
.odbaaaaaaaabbdo..
..oobbbbbbbbboo...
....oyyo..oyyo...."""),
"mole": full("""
.......oooooo.......
.....oobbbbbboo.....
....obbbbbbbbbbo....
...obbbbbbbbbbbbo...
..obmmmmmbbmmmmmbo..
.obbm123mmmm123mbbo.
.obbm456mbbm456mbbo.
.obbmmmmmbbmmmmmbbo.
.obbbbbbbkkbbbbbbbo.
.obbbbbbkkkkbbbbbbo.
..obbbbbbmmbbbbbbo..
.olllobbbbbbbbolllo.
..oooo..oooo..oooo.."""),
"hedgehog": full("""
.....o.o.o.o......
....odododododo...
...odbdbdbdbdbdo..
..odbdbdbdbdbdbdo.
.ollldbdbdbdbdbdo.
oll123lbdbdbdbdbo.
oll456llbdbdbdbdo.
mlllllllldbdbdbdo.
ollkklllllbdbdbo..
.olllllllllllloo..
..ooolloooolloo...
....oo.....oo....."""),
"chameleon": full("""
......ooooooo.........
....oobbbbbbboo.......
...obbbbbbbbbbbo......
..obooooobbbbbbbo.....
.obol123lobdbbdbbo....
.obol456lobbbbbbbbo...
.obbooooobbbbbbbbbbo..
obbbbbbbbbbbdbbdbbbbo.
ommmmbbbbbbbbbbbbbbbo.
.obbbbbbbbbbbbbbbbbo..
..oobbbbbbbbbbbbbbbo..
....obbo..obbo..obbbo.
....obbo..obbo.obooobo
...oooo..oooo..obo.obo
...............obbbbo.
................oooo.."""),
"dragon": full("""
..aa.........aa...
..aaa.......aaa...
...obo.....obo....
...obbooooobbo....
..obbbbbbbbbbbo...
.obb123bbb123bbo..
.obb456bbb456bbo..
.obkkbbbbbbbkkbo..
.obbbbbmbmbbbbbo..
..obbbbbmbbbbbo...
...oobbbbbbboo....
.aaobbwwwwwbboaa..
aaaobwwwwwwwboaaa.
.aaobwwwwwwwbo.aa.
...obbwwwwwbbo....
...obbbbbbbbbo..ob
....obboooobbo.obo
....ooo....oooobo.
.............ooo.."""),
"dragonb": full("""
..aa.........aa...
..aaa.......aaa...
...obo.....obo....
...obbooooobbo....
..obbbbbbbbbbbo...
.obb123bbb123bbo..
.obb456bbb456bbo..
.obkkbbbbbbbkkbo..
aobbbbbmbmbbbbboa.
aaobbbbbmbbbbboaa.
aaaoobbbbbbbooaaa.
.aaobbwwwwwbboaa..
...obwwwwwwwbo....
...obwwwwwwwbo....
...obbwwwwwbbo....
...obbbbbbbbbo.ob.
....obboooobbo.obo
....ooo....ooooob.
.............ooo.."""),
"door": full("""
....oooooooo....
..oossssssssoo..
.ossbbbbbbbbsso.
.osbbbbbbbbbbso.
osbbbbbbbbbbbbso
osbdbbbdbbbdbbso
osbbbbbbbbbbbbso
osbbbbbyybbbbbso
osbbbbyyyybbbbso
osbbbbbyybbbbbso
osbdbbbyybbdbbso
osbbbbbbbbbbbbso
osbbbbbbbbbbbbso
osbdbbbdbbbdbbso
osbbbbbbbbbbbbso
oooooooooooooooo"""),
}

def icons():
    """every Nerd Font glyph my panels use, turned into 13x13 pixels"""
    from PIL import Image, ImageDraw, ImageFont
    font = subprocess.check_output(["fc-match", "-f", "%{file}", "JetBrainsMono Nerd Font"]).decode()
    used = sorted({c for p in glob.glob(HERE + "/../*.qml") if re.search("Panel|Cute|Launcher|Studio", p) for c in open(p).read() if ord(c) >= 0xf0000})
    n, big, out = 13, 16, {}
    F = ImageFont.truetype(font, n * big)
    for c in used:
        im = Image.new("L", (n * big * 3,) * 2); ImageDraw.Draw(im).text((n * big, n * big), c, font=F, fill=255)
        im = im.crop(im.getbbox()); s = n * big / max(im.size); im = im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))))
        o = Image.new("L", (n * big,) * 2); o.paste(im, ((n * big - im.width) // 2, (n * big - im.height) // 2)); o = o.resize((n, n), Image.BOX)
        out[c] = ["".join("#" if o.getpixel((x, y)) > 118 else "." for x in range(n)) for y in range(n)]
    return out

I = icons()
open(HERE + "/../Pix.js", "w").write(".pragma library\n// made by pixel/make.py, don't edit\nvar art = " + json.dumps(ART) + ";\nvar icons = " + json.dumps(I, ensure_ascii=False) + ";\n")
for k, r in ART.items():
    assert len({len(x) for x in r}) == 1, k
print(len(ART), "drawings,", len(I), "icons")
if len(sys.argv) > 1:
    from PIL import Image, ImageDraw
    P = dict(o="#7a3b55", b="#ffb3cf", d="#c98aa8", l="#ffe3ee", h="#fff", a="#ff6f9c", k="#ff8fb1", m="#3a1f2b", w="#fff", g="#59466b", s="#cdb9f2", y="#fbe3a6", z="#a3e8da", p="#b9a0f0")
    for e in "123456": P[e] = "#3a1f2b" if e in "25" else P["b"]
    im = Image.new("RGB", (1500, 560), "#482a36"); d = ImageDraw.Draw(im); x = y = 10; hh = 0
    for k, r in ART.items():
        c = 7
        if x + len(r[0]) * c > 1490: x = 10; y += hh + 12; hh = 0
        for j, row in enumerate(r):
            for i, ch in enumerate(row):
                if ch != ".": d.rectangle((x + i * c, y + j * c, x + i * c + c - 1, y + j * c + c - 1), P[ch])
        x += len(r[0]) * c + 16; hh = max(hh, len(r) * c)
    im.save(sys.argv[1])
