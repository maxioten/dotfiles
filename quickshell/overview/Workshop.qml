// Super+, : my settings (opened through shell.qml: qs -c overview ipc call workshop toggle [page]), as a little workshop. A mouse mechanic keeps the drawers: me, my pieces, screen, sounds, naps.
// Only my own things. Light/dark = theme-toggle, brightness = brightnessctl, my pieces = the cute-* switches,
// night light / sounds / naps / my picture are saved in ~/.config/cute/settings.json through ~/.local/bin/cute-set. Opened with:  qs -c overview ipc call workshop toggle [page]
import QtQuick
import Quickshell
import Quickshell.Io

Pop {
    id: n
    title: "my workshop"
    cardWidth: 860; ears: "#d8d0e0"
    readonly property color ink: "#3a1f2b"
    readonly property color paper: Cute.isLight ? "#fff6fa" : "#fbefd8"      // light: pink-white paper (cream went beige)
    function well(a) { return Cute.isLight ? Qt.alpha("#d06aa8", a * 1.6) : Qt.alpha(n.ink, a); }      // little card fills: pink in light, not plum-on-cream beige
    readonly property color wood: "#a8703f"
    readonly property var pages: [
        { id: "me", name: "me", art: "heart", say: "" },
        { id: "colours", name: "colours", art: "flower", say: "pick a tint, then use it!" },
        { id: "bar", name: "bar & pop-ups", art: "letter", say: "where should things pop up?" },
        { id: "wallpaper", name: "wallpaper", art: "window", say: "a new view?" },
        { id: "pieces", name: "my pieces", art: "pac0", say: "hold one to switch it." },
        { id: "screen", name: "screen", art: "sun", say: "light, dark, and cosy." },
        { id: "sounds", name: "sounds", art: "note", say: "tap tap! too loud?" },
        { id: "naps", name: "naps", art: "moon", say: "when should we rest?" }
    ]
    property int page: 0
    readonly property string myName: Cute.pref("name") || n.me.name || n.me.user || "you"
    property var col: ({})              // cute-colors status
    property int hue: 0                 // the colours I'm trying (not used until "use these")
    property var picks: ({})
    property string editing: "red"
    property bool skinsHidden: false
    property bool barHides: false
    property string sky: "auto"
    property var pics: []               // profile pictures to choose from
    property bool choosingPic: false
    property int wallBump: 0
    property string said: ""            // the mouse's line; changes when something happens
    property var s: ({})                // my settings (cute-set)
    property var me: ({})
    property var flags: ({})
    property int light: -1              // brightness %
    readonly property bool dark: Qt.color(Cute.base).hslLightness < 0.5
    property int beat: 0
    property int tick: 0                // a faster beat for the dust
    Timer { running: n.open; repeat: true; interval: 120; onTriggered: n.tick++ }
    property real glow: 0
    SequentialAnimation on glow { running: n.open; loops: Animation.Infinite
        NumberAnimation { to: 1; duration: 1600; easing.type: Easing.InOutSine } NumberAnimation { to: 0; duration: 1600; easing.type: Easing.InOutSine } }
    Timer { running: n.open; repeat: true; interval: 450; onTriggered: n.beat++ }

    function show(p) {
        let i = pages.findIndex(x => x.id === p); if (i >= 0) page = i;
        open = true; keys.forceActiveFocus(); said = ""; refresh();
    }
    property int nextPage: 0
    property real swapY: 0              // the paper on the clipboard: 0 = in place
    property real swapA: 1
    function go(i) {
        i = (i + pages.length) % pages.length;
        if (i === page && !swap.running) return;
        nextPage = i; said = ""; hop.go(); Cute.sfx("tick"); swap.restart();
    }
    SequentialAnimation {
        id: swap
        ParallelAnimation { NumberAnimation { target: n; property: "swapY"; to: 26; duration: 110; easing.type: Easing.InQuad } NumberAnimation { target: n; property: "swapA"; to: 0; duration: 110 } }
        ScriptAction { script: { n.page = n.nextPage; n.swapY = -30; } }
        ParallelAnimation { NumberAnimation { target: n; property: "swapY"; to: 0; duration: 260; easing.type: Easing.OutBack; easing.overshoot: 2.2 } NumberAnimation { target: n; property: "swapA"; to: 1; duration: 140 } }
    }
    // --- the mouse keeps busy: hops, taps with the wrench, looks around, yawns
    property string act: ""
    property int pointX: -1             // where the pointer is, so the mouse can look at it
    Timer {
        running: n.open; repeat: true; interval: 4200 + Math.random() * 3000
        onTriggered: {
            n.act = ["tap", "hop", "look", "yawn", "tap"][Math.floor(Math.random() * 5)];
            if (n.act === "hop") hop.go();
            actEnd.restart();
        }
    }
    Timer { id: actEnd; interval: 1400; onTriggered: n.act = "" }
    // --- bursts where you click, confetti when new colours go on
    property int _b: 0
    function burst(x, y, big) { _b = (_b + 1) % 3; bursts.itemAt(_b).go(x, y, big); }
    property var confettiColours: []
    function confetti() { confettiColours = ["red", "pink", "mauve", "peach", "yellow", "teal"].map(k => n.tryColour(k)); rain.restart(); }
    property real rainT: 0
    NumberAnimation { id: rain; target: n; property: "rainT"; from: 0; to: 1; duration: 1800 }
    function talk(t) { said = t; }
    property bool typing: false
    // ---- colours: the same sums as cute-colors, so the preview is what you get
    function hex2(c) { let x = Qt.color(c); return "#" + [x.r, x.g, x.b].map(v => Math.round(v * 255).toString(16).padStart(2, "0")).join(""); }
    function turned(c, h) { if (!h) return c; let x = Qt.color(c); if (x.hslSaturation <= 0) return c; return n.hex2(Qt.hsla((x.hslHue + h / 360 + 1) % 1, x.hslSaturation, x.hslLightness, 1)); }
    function tryColour(k) {
        let o = n.col.orig || {};
        if (n.picks[k]) return n.picks[k];
        for (let p in n.picks) if (o[p] && o[k] && o[p].toLowerCase() === o[k].toLowerCase()) return n.picks[p];      // keys that shared a colour stay together
        return n.turned(o[k] || "#ff00ff", n.hue);
    }
    readonly property var colourKeys: [["red", "accent"], ["pink", "pink"], ["mauve", "lavender"], ["peach", "peach"], ["yellow", "butter"], ["teal", "mint"]]
    function swatches(k) {          // 12 of the same lightness, all around the wheel
        let o = Qt.color((n.col.orig || {})[k] || "#ff8fb1"), l = [];
        for (let i = 0; i < 12; i++) l.push(n.hex2(Qt.hsla((o.hslHue + i / 12) % 1, Math.max(0.55, o.hslSaturation), o.hslLightness, 1)));
        return l;
    }
    function changed() { return n.hue !== (n.col.hue || 0) || JSON.stringify(n.picks) !== JSON.stringify(n.col.keys || {}); }
    function useColours() {
        if (!n.changed()) { n.talk("that's what you have!"); return; }
        Cute.sfx("ok"); n.talk("painting..."); colour.command = ["cute-colors", "apply", JSON.stringify({ hue: n.hue, keys: n.picks })]; colour.running = true;
    }

    function refresh() { read.running = false; read.running = true; info.running = false; info.running = true; cs.running = false; cs.running = true; more.running = false; more.running = true; }
    function run(cmd) { Quickshell.execDetached(["setsid", "-f", "bash", "-c", cmd]); }
    function bridge(args, then_) {      // the old savers' words, said to cute-set
        let a = args.slice(), k = a[0], on = x => x === "true" ? "on" : "off";
        let c = k === "notify" ? ["ding", on(a[1])] : k === "night" ? ["night", on(a[1])] : k === "sfx" ? ["sfx", on(a[1]), a[2]] : k === "nap" ? ["nap", a[1], on(a[2]), a[3]] : a;
        sv.then_ = then_ || ""; sv.command = [Quickshell.env("HOME") + "/.local/bin/cute-set"].concat(c); sv.running = true;
    }
    function mins(sec) { return sec < 60 ? sec + " s" : Math.round(sec / 60) + " min"; }

    Process {                           // Serpantinum's settings + my switches + brightness, in one go
        id: read
        command: ["bash", "-c", "jq -c '{ding, night, warmth, sfx, sfxVol, nap: .naps}' ~/.config/cute/settings.json; echo; o=~/.config/quickshell; for f in bar osd notes clip gate; do printf '%s ' $f; jq -c .on $o/overview/$f.json 2>/dev/null || echo true; done; printf 'wall '; jq -c .on $o/wall/wall.json 2>/dev/null || echo false; printf 'light '; brightnessctl -m -d amdgpu_bl1 | cut -d, -f4 | tr -d %"]
        stdout: StdioCollector { onStreamFinished: {
            let f = {};
            for (let l of text.split("\n")) {
                if (l.startsWith("{")) { try { n.s = JSON.parse(l); } catch (e) {} continue; }
                let p = l.trim().split(" "); if (p.length !== 2) continue;
                if (p[0] === "light") n.light = Number(p[1]); else f[p[0]] = p[1] === "true";
            }
            n.flags = f;
        } }
    }
    Process {                           // about me and this computer
        id: info
        command: ["bash", "-c", "echo \"name $(getent passwd $USER | cut -d: -f5 | cut -d, -f1)\"; echo \"user $USER\"; echo \"host $(cat /etc/hostname)\"; echo \"up $(uptime -p | sed 's/^up //')\"; echo \"cpu $(grep -m1 'model name' /proc/cpuinfo | sed 's/.*: //; s/ w\\/.*//; s/ [0-9]*-Core Processor//')\"; echo \"mem $(free -m | awk '/Mem/{printf \"%.1f of %.0f GB\", $3/1024, $2/1024}')\"; echo \"disk $(df -h --output=avail / | tail -1 | tr -d ' ') free\"; echo \"bat $(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -1)\"; echo \"since $(head -1 /var/log/pacman.log | cut -c2-11)\"; echo \"apps $(pacman -Qq | wc -l)\""]
        stdout: StdioCollector { onStreamFinished: {
            let m = {};
            for (let l of text.split("\n")) { let i = l.indexOf(" "); if (i > 0) m[l.slice(0, i)] = l.slice(i + 1).trim(); }
            n.me = m;
        } }
    }
    Process {                           // my colours
        id: cs
        command: ["cute-colors", "status"]
        stdout: StdioCollector { onStreamFinished: { try { let j = JSON.parse(text); n.col = j; n.hue = j.hue || 0; n.picks = j.keys || {}; } catch (e) {} } }
    }
    Process {
        id: colour
        stdout: StdioCollector { onStreamFinished: { let ok = text.trim() === "ok"; n.talk(ok ? "all painted! apps like Spotify catch up when they restart." : "hmm, the paint didn't stick..."); if (ok) n.confetti(); cs.running = false; cs.running = true; } }
    }
    Process {                           // desk skins, bar hiding, sky, profile pictures
        id: more
        command: ["bash", "-c", "printf 'skins %s\\n' $(qs -c meter ipc call meter isHidden 2>/dev/null || echo false); printf 'hides %s\\n' $(qs -c overview ipc call bar status | jq -r .autohide); printf 'sky %s\\n' $(jq -r '.elev // \"auto\"' ~/.config/cute/daynight/daynight.json); find ~/Pictures/Profile -maxdepth 1 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' -o -iname '*.gif' \\) | sort | head -12 | sed 's/^/pic /'"]
        stdout: StdioCollector { onStreamFinished: {
            let p = [];
            for (let l of text.split("\n")) {
                let i = l.indexOf(" "), k = l.slice(0, i), v = l.slice(i + 1);
                if (k === "skins") n.skinsHidden = v === "true";
                else if (k === "hides") n.barHides = v === "true";
                else if (k === "sky") n.sky = v === "auto" ? "auto" : Number(v) >= 20 ? "day" : Number(v) >= -10 ? "sunset" : "night";
                else if (k === "pic") p.push(v);
            }
            n.pics = p;
        } }
    }
    Process { id: chooser; command: ["zenity", "--file-selection", "--title=a picture of me", "--file-filter=pictures | *.png *.jpg *.jpeg *.webp *.gif"]
        stdout: StdioCollector { onStreamFinished: { let f = text.trim(); if (f) n.setPic(f); } } }
    function setPic(f) { n.choosingPic = false; Cute.sfx("ok"); n.bridge(["avatar", f], "ooh, new look!"); }
    Process { id: sv; property string then_: ""; stdout: StdioCollector { onStreamFinished: { if (text.trim() !== "ok") n.talk("hmm, that didn't stick..."); else if (sv.then_) n.talk(sv.then_); read.running = false; read.running = true; } } }

    // ---------------------------------------------------------------- the room
    back: Item {
        anchors.fill: parent
        Canvas {                        // pegboard
            anchors.fill: parent
            renderStrategy: Canvas.Immediate
            readonly property string redraw: [width, height, Cute.crust].join()
            onRedrawChanged: requestPaint()
            onPaint: {
                let g = getContext("2d"); g.clearRect(0, 0, width, height); g.fillStyle = String(Qt.alpha(Cute.shade, 0.35));
                for (let y = 58, r = 0; y < height - 70; y += 24, r++) for (let x = 14 + (r % 2) * 12; x < width - 8; x += 24) g.fillRect(x, y, 4, 4);
            }
        }
        // the work bench
        Rectangle { x: 0; y: parent.height - 30; width: parent.width; height: 30; color: Cute.isLight ? Cute.floorLight : Qt.tint(Cute.base, Qt.alpha(n.wood, 0.55)) }
        Rectangle { x: 0; y: parent.height - 30; width: parent.width; height: 4; color: Cute.isLight ? Cute.candy("#ffa36b", 0.75) : Qt.tint(Cute.base, Qt.alpha(n.wood, 0.85)) }
        // a lamp hanging from the ceiling, glowing softly
        Item {
            x: 300; y: 0; width: 60; height: 60
            Rectangle { x: 28; width: 4; height: 14; color: Cute.crust }
            PixBox { x: 12; y: 14; width: 36; height: 16; radius: 6; u: 4; color: Cute.peach }
            Rectangle { x: 16; y: 30; width: 28; height: 4; color: Cute.butter; opacity: 0.6 + 0.4 * n.glow }
            Repeater { model: 3; Rectangle { required property int index; x: 22 - index * 12; y: 34 + index * 8; width: 16 + index * 24; height: 8; color: Cute.butter; opacity: (0.10 - index * 0.03) * (0.7 + 0.3 * n.glow) } }
        }
        // a cog on the wall that turns (two frames)
        Item {
            x: 190; y: 124; width: 40; height: 40
            Repeater {
                model: (n.beat % 2 ? ["....oo....", "..oooooo..", ".oooooooo.", ".ooo..ooo.", "ooo....ooo", "ooo....ooo", ".ooo..ooo.", ".oooooooo.", "..oooooo..", "....oo...."] : [".oo....oo.", ".oooooooo.", "..oooooo..", ".ooo..ooo.", ".oo....oo.", ".oo....oo.", ".ooo..ooo.", "..oooooo..", ".oooooooo.", ".oo....oo."]).join("").split("")
                Rectangle { required property string modelData; required property int index; visible: modelData === "o"; x: (index % 10) * 4; y: Math.floor(index / 10) * 4; width: 4; height: 4; color: Qt.alpha(Cute.mauve, 0.55) }
            }
        }
        // dust in the lamp light, drifting up
        Repeater {
            model: 7
            Rectangle {
                required property int index
                readonly property real t: ((n.tick * (0.6 + index * 0.13) + index * 37) % 100) / 100
                x: Math.round((24 + (index * 67) % 210 + Math.sin(t * 6.28 + index) * 12) / 4) * 4
                y: Math.round((520 - t * 470) / 4) * 4
                width: 4; height: 4; color: Cute.butter
                opacity: 0.35 * Math.sin(t * 3.14)
            }
        }
        // the mug on the bench, steaming
        Item {
            x: 226; y: parent.height - 52; width: 24; height: 22
            Rectangle { y: 6; width: 16; height: 16; color: Cute.pink }
            Rectangle { x: 16; y: 9; width: 6; height: 9; color: "transparent"; border { width: 3; color: Cute.pink } }
            Repeater { model: 2; Rectangle { required property int index; x: 3 + index * 7; y: -6 - (n.beat + index) % 3 * 4; width: 3; height: 4; color: Cute.text; opacity: 0.5 - (n.beat + index) % 3 * 0.15 } }
        }
        // tools hanging on the wall, top right
        Row {
            x: parent.width - width - 22; y: 14; spacing: 16
            PixSprite { art: "wrench"; c: 3; body: Cute.subtext; accent: Cute.subtext; rotation: 0 }
            Item { width: 10; height: 30; Rectangle { x: 3; width: 4; height: 16; color: Cute.butter } Rectangle { y: 16; width: 10; height: 14; color: Cute.accent } }
            Item { width: 22; height: 30; Rectangle { x: 9; width: 4; height: 12; color: Cute.subtext } Rectangle { y: 12; width: 22; height: 8; color: Cute.mauve } Rectangle { x: 4; y: 20; width: 14; height: 10; color: Cute.mauve } }
        }
    }

    Item {
        id: scene
        width: parent.width; height: 500
        Item {
            id: keys
            focus: n.open
            Keys.onPressed: e => {
                if (Vim.key(e, n.typing) === Qt.Key_Escape) n.close();
                else if (Vim.key(e, n.typing) === Qt.Key_Up || Vim.key(e, n.typing) === Qt.Key_Backtab || (Vim.key(e, n.typing) === Qt.Key_Tab && e.modifiers & Qt.ShiftModifier)) n.go(n.page - 1);
                else if (Vim.key(e, n.typing) === Qt.Key_Down || Vim.key(e, n.typing) === Qt.Key_Tab) n.go(n.page + 1);
                else if (/^[1-8]$/.test(e.text) && !n.typing) n.go(Number(e.text) - 1);
                else return;
                e.accepted = true;
            }
        }

        // ---- the mouse mechanic on the bench, with the drawer cabinet beside it
        Item {
            id: mech
            x: 0; y: 0; width: 230; height: scene.height
            Item {                      // what it says
                x: 4; y: 0; width: 222; height: say.implicitHeight + 20
                PixBox { anchors.fill: parent; radius: 8; u: 4; color: "#fff6fa" }
                Rectangle { x: 44; y: parent.height; width: 12; height: 4; color: "#fff6fa" } Rectangle { x: 48; y: parent.height + 4; width: 4; height: 4; color: "#fff6fa" }
                readonly property string full: n.said || n.pages[n.page].say || "hi " + n.myName + "! this is all you."
                property int shown: 0
                onFullChanged: shown = 0
                Timer { interval: 22; repeat: true; running: parent.shown < parent.full.length && n.open; onTriggered: parent.shown++ }
                Text { id: say; x: 10; y: 10; width: parent.width - 20; wrapMode: Text.Wrap; color: n.ink; opacity: 0; font { family: n.theme.font; pixelSize: 13 }
                    text: parent.full }          // sizes the bubble for the whole line
                Text { x: 10; y: 10; width: parent.width - 20; wrapMode: Text.Wrap; color: n.ink; font { family: n.theme.font; pixelSize: 13 }
                    text: parent.full.slice(0, parent.shown) }
            }
            Rectangle { x: 14; y: 150; width: 80; height: 6; color: Qt.rgba(0.1, 0, 0.05, 0.35) }
            PixSprite {
                id: mouseGuy
                art: "mousemech"; c: 4; body: "#d8d0e0"; accent: Cute.pink; alive: n.open
                mood: n.act === "yawn" ? "sleepy" : n.act === "tap" || swap.running ? "happy" : "awake"
                look: n.act === "look" ? (n.beat % 2 ? -1 : 1) : n.pointX < 0 ? 0 : n.pointX > 250 ? 1 : n.pointX < 20 ? -1 : 0
                x: 14; y: 154 - height
                transform: Hop { id: hop; press: mm.pressed; high: 10 }
                MouseArea { id: mm; anchors.fill: parent; onClicked: { Cute.click(); n.talk(["squeak!", "need a hand?", "all tightened up.", "I like it here.", "you're doing great."][n.beat % 5]); } }
            }
            PixSprite {
                id: wrenchHand
                art: "wrench"; c: 3; body: Cute.subtext; accent: Cute.subtext; x: mouseGuy.x + mouseGuy.width - 10
                y: mouseGuy.y + 40 - (n.act === "tap" ? (n.tick % 4 < 2 ? 10 : 0) : 0)
            }
            Timer { running: n.act === "tap"; repeat: true; interval: 480; onTriggered: n.burst(mech.x + wrenchHand.x + 8, mech.y + wrenchHand.y + wrenchHand.height, false) }
            Repeater {                  // zzz when yawning
                model: 3
                Text { required property int index; visible: n.act === "yawn"; x: mouseGuy.x + 60 + index * 10; y: mouseGuy.y - index * 12 - (n.tick % 6); text: "z"; color: Cute.subtext; opacity: 1 - index * 0.25; font { family: n.theme.font; pixelSize: 12 + index * 3 } }
            }
            // drawers
            Column {
                x: 6; y: 166; spacing: 4
                Repeater {
                    model: n.pages
                    Item {
                        id: dr
                        required property var modelData
                        required property int index
                        readonly property bool on: index === n.page
                        width: 200; height: 34
                        transform: Hop { press: dm.pressed; high: 4 }
                        PixBox { x: dr.on ? 16 : dm.containsMouse ? 6 : 0; Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                            width: 184; height: 34; radius: 6; u: 4
                            color: dr.on ? Cute.pink : Cute.isLight ? Cute.candy("#9d72ec", dm.containsMouse ? 0.42 : 0.26) : dm.containsMouse ? Qt.tint(Cute.base, Qt.alpha(n.wood, 0.7)) : Qt.tint(Cute.base, Qt.alpha(n.wood, 0.5))
                            line: dr.on ? "#fff6fa" : "transparent"
                            PixSprite { x: 10; anchors.verticalCenter: parent.verticalCenter; art: dr.modelData.art; c: 2; body: dr.on ? n.ink : Cute.butter; accent: dr.on ? n.ink : Cute.pink }
                            Text { x: 44; anchors.verticalCenter: parent.verticalCenter; text: dr.modelData.name; color: dr.on ? n.ink : Cute.text; font { family: n.theme.font; pixelSize: 15 } }
                            Rectangle { anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } width: 14; height: 6; color: dr.on ? n.ink : Cute.butter }
                        }
                        MouseArea { id: dm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: n.go(dr.index) }
                    }
                }
            }
        }

        // ---- glass on top: watches the pointer and clicks (never takes them), bursts and confetti
        Item {
            anchors.fill: parent; z: 50
            HoverHandler { onPointChanged: n.pointX = point.position.x; onHoveredChanged: if (!hovered) n.pointX = -1 }
            PointHandler { acceptedButtons: Qt.LeftButton; onActiveChanged: if (active) n.burst(point.pressPosition.x, point.pressPosition.y, false) }
            Repeater { id: bursts; model: 3; Burst { art: "sparkle"; tint: Cute.butter } }
            Repeater {
                model: 36
                Rectangle {
                    required property int index
                    readonly property real start: (index * 0.61) % 1 * 0.35
                    readonly property real t: Math.max(0, Math.min(1, (n.rainT - start) / 0.65))
                    visible: rain.running && t > 0 && t < 1
                    x: Math.round(((index * 97) % 820 + Math.sin(t * 9 + index) * 10) / 4) * 4
                    y: Math.round((-20 + t * 540) / 4) * 4
                    width: index % 3 ? 8 : 12; height: index % 2 ? 8 : 12
                    color: n.confettiColours[index % 6] || Cute.accent
                }
            }
        }

        // ---- the clipboard with the page on it
        Item {
            id: board
            x: 244; y: 8; width: scene.width - 244; height: 478
            PixBox { anchors.fill: parent; radius: 10; u: 4; color: n.paper; line: Cute.isLight ? "#e48bb8" : Qt.darker(n.paper, 1.6) }
            PixBox { anchors.horizontalCenter: parent.horizontalCenter; y: -8; width: 90; height: 20; radius: 6; u: 4; color: Cute.subtext }
            Text { x: 22; y: 22 + Math.round(n.swapY / 2) * 2; opacity: n.swapA; text: n.pages[n.page].name; color: n.ink; font { family: n.theme.font; pixelSize: 21 } }
            Rectangle { x: 22; y: 54; width: parent.width - 44; height: 4; color: n.well(0.15) }
            Loader {
                x: 22; y: 70 + Math.round(n.swapY / 2) * 2; opacity: n.swapA; width: parent.width - 44; height: parent.height - 88
                sourceComponent: [mePage, coloursPage, barPage, wallPage, piecesPage, screenPage, soundsPage, napsPage][n.page]
            }
        }
    }

    // ---------------------------------------------------------------- little parts
    component Toggle: Item {            // a pixel switch
        id: tg
        property bool on: false
        signal flipped()
        width: 58; height: 30
        transform: Hop { press: tgm.pressed; high: 4 }
        PixBox { anchors.fill: parent; radius: 8; u: 4; color: tg.on ? "#a3e6da" : n.well(0.18) }
        PixBox { x: tg.on ? 32 : 4; y: 4; width: 22; height: 22; radius: 6; u: 4; color: tg.on ? n.ink : "#fff6fa"; Behavior on x { NumberAnimation { duration: 120 } } }
        MouseArea { id: tgm; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Cute.sfx(tg.on ? "off" : "on"); tg.flipped(); } }
    }
    component Chip: Item {              // a small choice button
        id: ch
        property string text: ""
        property bool on: false
        property color tint: Cute.pink
        signal hit()
        width: Math.max(44, ct.implicitWidth + 22); height: 30
        transform: Hop { press: chm.pressed; high: 3 }
        PixBox { anchors.fill: parent; radius: 7; u: 4; color: ch.on ? ch.tint : chm.containsMouse ? n.well(0.16) : n.well(0.08); line: ch.on ? n.ink : "transparent" }
        Text { id: ct; anchors.centerIn: parent; text: ch.text; color: n.ink; font { family: n.theme.font; pixelSize: 13 } }
        MouseArea { id: chm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { if (!ch.on) Cute.sfx("tick"); ch.hit(); } }
    }
    component Line: Item {              // label on the left, anything on the right
        property alias label: lt.text
        property alias hint: lh.text
        default property alias side: rr.data
        width: parent ? parent.width : 0; height: 42
        Text { id: lt; y: lh.text ? 4 : 13; color: n.ink; font { family: n.theme.font; pixelSize: 15 } }
        Text { id: lh; y: 24; color: Qt.alpha(n.ink, 0.55); font { family: n.theme.font; pixelSize: 12 } }
        Item { id: rr; anchors.right: parent.right; width: childrenRect.width; height: parent.height }
    }
    component Blocks: Item {            // 20 pixel blocks you click or drag (0..100)
        id: bl
        property int value: 0
        property color tint: Cute.accent
        signal picked(int v)
        width: 260; height: 22
        readonly property int shown: bm.pressed ? bm.v : value
        Row { spacing: 3; Repeater { model: 20; Rectangle { required property int index; width: 10; height: 22; color: (index + 1) * 5 <= bl.shown ? bl.tint : n.well(0.15) } } }
        MouseArea {
            id: bm; anchors.fill: parent; cursorShape: Qt.PointingHandCursor
            property int v: 0
            function at(x) { return Math.max(5, Math.min(100, Math.ceil(x / 13) * 5)); }
            onPressed: e => { v = at(e.x); Cute.sfx("tick"); }
            onPositionChanged: e => { let k = at(e.x); if (k !== v) { v = k; Cute.sfx("tick"); } }
            onReleased: bl.picked(v)
        }
    }

    // ---------------------------------------------------------------- pages
    Component {
        id: mePage
        Item {
            Item {                      // my picture, in a pixel frame: click to change it
                id: frame
                width: 140; height: 140
                transform: Hop { press: fm.pressed; high: 5 }
                PixBox { anchors.fill: parent; radius: 14; u: 6; color: Cute.pink; line: fm.containsMouse ? Cute.accent : n.ink }
                Image { anchors { fill: parent; margins: 12 } source: Cute.avatar ? "file://" + Cute.avatar : ""; fillMode: Image.PreserveAspectCrop; smooth: false; sourceSize: Qt.size(128, 128); cache: false }
                PixBox { visible: fm.containsMouse; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 16 } width: 76; height: 24; radius: 6; u: 4; color: n.ink
                    Text { anchors.centerIn: parent; text: "change"; color: "#fff6fa"; font { family: n.theme.font; pixelSize: 12 } } }
                Repeater { model: [[-10, -10], [126, -10], [-10, 126], [126, 126]]
                    PixSprite { required property var modelData; x: modelData[0]; y: modelData[1]; art: "sparkle"; c: 2; body: Cute.butter; accent: Cute.butter; visible: (n.beat + modelData[0]) % 4 < 2 } }
                MouseArea { id: fm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Cute.click(); n.choosingPic = !n.choosingPic; n.talk(n.choosingPic ? "which one?" : ""); } }
            }
            Column {
                x: 166; y: 4; spacing: 6
                Item {                  // my name: click to write a new one
                    width: 380; height: 40
                    Text { visible: !nameIn.visible; text: n.myName; color: n.ink; font { family: n.theme.font; pixelSize: 31 } }
                    PixSprite { visible: !nameIn.visible && nm.containsMouse; x: nameW.advanceWidth + 10; y: 10; art: "pencil"; c: 2; body: Cute.accent; accent: Cute.accent }
                    TextMetrics { id: nameW; font { family: n.theme.font; pixelSize: 31 } text: n.myName }
                    MouseArea { id: nm; visible: !nameIn.visible; width: nameW.advanceWidth + 40; height: 40; hoverEnabled: true; cursorShape: Qt.IBeamCursor
                        onClicked: { nameIn.text = n.myName; nameIn.visible = true; n.typing = true; nameIn.forceActiveFocus(); nameIn.selectAll(); n.talk("what should I call you?"); } }
                    PixBox { visible: nameIn.visible; width: 300; height: 40; radius: 8; u: 4; color: "#fff6fa"; line: Cute.accent }
                    TextInput {
                        id: nameIn; visible: false; x: 10; y: 4; width: 280; height: 34; maximumLength: 24; clip: true
                        color: n.ink; selectionColor: Cute.pink; selectedTextColor: n.ink; font { family: n.theme.font; pixelSize: 26 }
                        function done(keep) {
                            if (!visible) return;
                            visible = false; n.typing = false; keys.forceActiveFocus();
                            let t = text.trim();
                            if (keep && t && t !== n.myName) { Cute.setPref("name", t); Cute.sfx("ok"); n.talk("nice to meet you, " + t + "!"); } else n.talk("");
                        }
                        Keys.onPressed: e => { if (Vim.key(e, n.typing) === Qt.Key_Return || Vim.key(e, n.typing) === Qt.Key_Enter) { done(true); e.accepted = true; } else if (Vim.key(e, n.typing) === Qt.Key_Escape) { done(false); e.accepted = true; } }
                        onActiveFocusChanged: if (!activeFocus) done(true)
                    }
                }
                Text { text: (n.me.user || "") + " @ " + (n.me.host || ""); color: Qt.alpha(n.ink, 0.6); font { family: n.theme.font; pixelSize: 15 } }
                Item { width: 1; height: 4 }
                Text { text: n.me.since ? "together since " + n.me.since : ""; color: Cute.accent; font { family: n.theme.font; pixelSize: 15 } }
                Text { text: n.me.up ? "awake for " + n.me.up : ""; color: Qt.alpha(n.ink, 0.75); font { family: n.theme.font; pixelSize: 15 } }
            }
            // choosing a picture: the ones in Pictures/Profile, or any other
            Item {
                visible: n.choosingPic
                y: 156; width: parent.width; height: 120
                PixBox { anchors.fill: parent; radius: 10; u: 4; color: n.well(0.07) }
                Row {
                    x: 12; anchors.verticalCenter: parent.verticalCenter; spacing: 10
                    Repeater {
                        model: n.pics.slice(0, 6)
                        Item {
                            id: pp
                            required property string modelData
                            width: 72; height: 72
                            transform: Hop { press: ppm.pressed; high: 4 }
                            PixBox { anchors.fill: parent; radius: 8; u: 4; color: pp.modelData === Cute.avatar ? Cute.accent : ppm.containsMouse ? Cute.pink : n.well(0.15) }
                            Image { anchors { fill: parent; margins: 6 } source: "file://" + pp.modelData; sourceSize: Qt.size(64, 64); fillMode: Image.PreserveAspectCrop; smooth: false; asynchronous: true }
                            MouseArea { id: ppm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: n.setPic(pp.modelData) }
                        }
                    }
                    Chip { anchors.verticalCenter: parent.verticalCenter; text: "another..."; onHit: { chooser.running = true; n.talk("look in your folders!"); } }
                }
            }
            Grid {
                y: n.choosingPic ? 290 : 166; columns: 2; columnSpacing: 12; rowSpacing: 8
                Repeater {
                    model: [["brain", n.me.cpu, "bolt"], ["memory", n.me.mem, "chest"], ["space left", n.me.disk, "bin"], ["battery", n.me.bat ? n.me.bat + "%" : "", "heart"]]
                    Item {
                        required property var modelData
                        width: 260; height: 46
                        PixBox { anchors.fill: parent; radius: 8; u: 4; color: n.well(0.07) }
                        PixSprite { x: 10; anchors.verticalCenter: parent.verticalCenter; art: parent.modelData[2]; c: 2; body: Cute.accent; accent: Cute.accent }
                        Text { x: 44; y: 5; text: parent.modelData[0]; color: Qt.alpha(n.ink, 0.55); font { family: n.theme.font; pixelSize: 12 } }
                        Text { x: 44; y: 22; width: 214; elide: Text.ElideRight; text: parent.modelData[1] || "..."; color: n.ink; font { family: n.theme.font; pixelSize: 15 } }
                    }
                }
            }
            Line {
                visible: !n.choosingPic
                y: 280; label: "letters font"; hint: "song words and notifications"
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 8
                    Chip { text: "soft & round"; on: Cute.pref("softFont") !== "pixel"; onHit: { Cute.setPref("softFont", "soft"); n.talk("soft and round, like a marshmallow."); } }
                    Chip { text: "pixel"; on: Cute.pref("softFont") === "pixel"; onHit: { Cute.setPref("softFont", "pixel"); n.talk("pixels everywhere!"); } } }
            }
            Text { visible: !n.choosingPic; y: 336; width: parent.width; wrapMode: Text.Wrap; color: Qt.alpha(n.ink, 0.5); font { family: n.theme.font; pixelSize: 12 }
                text: "everything else stays in the pixel font, made for its exact sizes, so it always stays crisp." }
        }
    }

    Component {
        id: coloursPage
        Item {
            // a tiny desktop painted with the colours you're trying
            Item {
                id: mini
                width: 196; height: 132
                PixBox { anchors.fill: parent; radius: 10; u: 4; color: n.tryColour("base") ; line: n.ink }
                Rectangle { x: 10; y: 8; width: parent.width - 20; height: 14; color: n.tryColour("mantle") }
                Rectangle { x: 14; y: 12; width: 6; height: 6; color: n.tryColour("red") }
                Rectangle { x: 24; y: 12; width: 6; height: 6; color: n.tryColour("yellow") }
                Rectangle { x: parent.width - 44; y: 12; width: 26; height: 6; color: n.tryColour("text") }
                PixBox { x: 18; y: 34; width: 120; height: 78; radius: 8; u: 4; color: n.tryColour("surface0")
                    Rectangle { x: 10; y: 10; width: 70; height: 6; color: n.tryColour("text") }
                    Rectangle { x: 10; y: 22; width: 90; height: 4; color: n.tryColour("subtext0") }
                    Rectangle { x: 10; y: 30; width: 60; height: 4; color: n.tryColour("subtext0") }
                    Row { x: 10; y: 46; spacing: 4; Repeater { model: ["red", "pink", "mauve", "peach", "yellow", "teal"]; Rectangle { required property string modelData; width: 12; height: 18; color: n.tryColour(modelData) } } } }
                PixSprite { x: 146; y: 52; art: "mousemech"; c: 2; body: "#d8d0e0"; accent: n.tryColour("pink") }
            }
            Column {
                x: 214; width: parent.width - 214; spacing: 6
                Text { text: "tint of everything"; color: n.ink; font { family: n.theme.font; pixelSize: 15 } }
                Row {
                    spacing: 4
                    Repeater {
                        model: 12
                        Item {
                            id: hs
                            required property int index
                            readonly property int deg: index * 30
                            width: 24; height: 30
                            transform: Hop { press: hsm.pressed; high: 3 }
                            PixBox { anchors.fill: parent; radius: 5; u: 2; color: n.turned((n.col.orig || {}).base || "#482a37", hs.deg); line: n.hue === hs.deg ? Cute.accent : "transparent" }
                            Rectangle { anchors.centerIn: parent; width: 8; height: 8; color: n.turned((n.col.orig || {}).red || "#ff8fb1", hs.deg) }
                            MouseArea { id: hsm; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { n.hue = hs.deg; Cute.sfx("tick"); n.talk(hs.deg === 0 ? "your pink!" : "ooh, try it on?"); } }
                        }
                    }
                }
                Text { topPadding: 6; text: "colours"; color: n.ink; font { family: n.theme.font; pixelSize: 15 } }
                Row {
                    spacing: 3
                    Repeater {
                        model: n.colourKeys
                        Item {
                            id: ck
                            required property var modelData
                            readonly property bool on: n.editing === modelData[0]
                            width: 52; height: 50
                            transform: Hop { press: ckm.pressed; high: 3 }
                            PixBox { anchors.fill: parent; radius: 7; u: 4; color: ck.on ? n.well(0.14) : "transparent" }
                            PixBox { anchors.horizontalCenter: parent.horizontalCenter; y: 4; width: 26; height: 22; radius: 5; u: 2; color: n.tryColour(ck.modelData[0]); line: n.ink }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; y: 31; text: ck.modelData[1]; color: n.ink; font { family: n.theme.font; pixelSize: 12 } }
                            MouseArea { id: ckm; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { n.editing = ck.modelData[0]; Cute.sfx("tick"); } }
                        }
                    }
                }
            }
            // swatches for the colour being picked
            Item {
                y: 148; width: parent.width; height: 46
                PixBox { anchors.fill: parent; radius: 8; u: 4; color: n.well(0.07) }
                Row {
                    x: 10; anchors.verticalCenter: parent.verticalCenter; spacing: 5
                    Repeater {
                        model: n.swatches(n.editing)
                        Item {
                            id: sw
                            required property string modelData
                            readonly property bool on: n.tryColour(n.editing).toLowerCase() === modelData.toLowerCase()
                            width: 32; height: 30
                            transform: Hop { press: swm.pressed; high: 3 }
                            PixBox { anchors.fill: parent; radius: 6; u: 2; color: sw.modelData; line: sw.on ? n.ink : "transparent" }
                            MouseArea { id: swm; anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: { let p = Object.assign({}, n.picks); p[n.editing] = sw.modelData; n.picks = p; Cute.sfx("tick"); n.talk("pretty!"); } }
                        }
                    }
                    Chip { text: "follow tint"; on: !n.picks[n.editing]; onHit: { let p = Object.assign({}, n.picks); delete p[n.editing]; n.picks = p; } }
                }
            }
            Row {
                y: 210; spacing: 8
                Chip { text: "use these"; tint: "#a3e6da"; on: n.changed(); onHit: n.useColours() }
                Chip { text: "back to my pink"; onHit: { n.hue = 0; n.picks = {}; Cute.sfx("off"); colour.command = ["cute-colors", "reset"]; colour.running = true; n.talk("back to the original!"); } }
                Chip { text: "forget changes"; visible: n.changed(); onHit: { n.hue = n.col.hue || 0; n.picks = n.col.keys || {}; n.talk("as you were."); } }
            }
            // my saved colour sets
            Text { y: 256; text: "my colour sets"; color: n.ink; font { family: n.theme.font; pixelSize: 15 } }
            Flow {
                y: 282; width: parent.width; spacing: 8
                Repeater {
                    model: Object.keys(n.col.sets || {})
                    Item {
                        id: cset
                        required property string modelData
                        readonly property var v: n.col.sets[modelData]
                        width: sn.implicitWidth + 50; height: 32
                        transform: Hop { press: csm.pressed; high: 3 }
                        PixBox { anchors.fill: parent; radius: 7; u: 4; color: csm.containsMouse ? n.well(0.16) : n.well(0.08) }
                        Rectangle { x: 8; y: 9; width: 14; height: 14; color: cset.v.keys && cset.v.keys.red ? cset.v.keys.red : n.turned((n.col.orig || {}).red || "#ff8fb1", cset.v.hue || 0) }
                        Rectangle { x: 22; y: 9; width: 14; height: 14; color: n.turned((n.col.orig || {}).base || "#482a37", cset.v.hue || 0) }
                        Text { id: sn; x: 42; anchors.verticalCenter: parent.verticalCenter; text: cset.modelData; color: n.ink; font { family: n.theme.font; pixelSize: 13 } }
                        MouseArea { id: csm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: e => {
                                if (e.button === Qt.RightButton) { Cute.sfx("off"); colour.command = ["cute-colors", "forget", cset.modelData]; colour.running = true; n.talk("forgot " + cset.modelData + "."); return; }
                                Cute.sfx("ok"); colour.command = ["cute-colors", "load", cset.modelData]; colour.running = true; n.talk("putting on " + cset.modelData + "...");
                            } }
                    }
                }
                Item {                  // save the colours you have now as a set
                    width: 190; height: 32
                    PixBox { anchors.fill: parent; radius: 7; u: 4; color: "#fff6fa"; line: setIn.activeFocus ? Cute.accent : Qt.alpha(n.ink, 0.25) }
                    Text { visible: !setIn.text && !setIn.activeFocus; x: 10; anchors.verticalCenter: parent.verticalCenter; text: "+ save as a set..."; color: Qt.alpha(n.ink, 0.5); font { family: n.theme.font; pixelSize: 13 } }
                    TextInput {
                        id: setIn; x: 10; width: 170; anchors.verticalCenter: parent.verticalCenter; maximumLength: 18; clip: true
                        color: n.ink; font { family: n.theme.font; pixelSize: 13 }
                        onActiveFocusChanged: n.typing = activeFocus
                        Keys.onPressed: e => {
                            if (Vim.key(e, n.typing) === Qt.Key_Return || Vim.key(e, n.typing) === Qt.Key_Enter) {
                                let t = text.trim().replace(/[^\w \-]/g, "");
                                if (t) { Cute.sfx("ok"); colour.command = ["cute-colors", "save", t]; colour.running = true; n.talk("saved " + t + "!"); }
                                text = ""; keys.forceActiveFocus(); e.accepted = true;
                            } else if (Vim.key(e, n.typing) === Qt.Key_Escape) { text = ""; keys.forceActiveFocus(); e.accepted = true; }
                        }
                    }
                }
            }
            Text { y: 350; width: parent.width; wrapMode: Text.Wrap; color: Qt.alpha(n.ink, 0.5); font { family: n.theme.font; pixelSize: 12 }
                text: (n.dark ? "these are your dark-mode colours" : "these are your light-mode colours") + ". right click a set to forget it. sets save what you've used, so press \"use these\" first." }
        }
    }

    Component {
        id: barPage
        Item {
            Column {
                width: parent.width; spacing: 0
                Line { label: "song on the bar"; hint: "the playing song, top left"
                    Toggle { anchors.verticalCenter: parent.verticalCenter; on: Cute.pref("barSong"); onFlipped: { Cute.setPref("barSong", !Cute.pref("barSong")); n.talk(Cute.pref("barSong") ? "la la la!" : "shh, no song."); } } }
                Line { label: "middle of the bar"; hint: Cute.pref("barClock") === "always" ? "always the clock" : "weather; the clock when you point at it"
                    Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                        Chip { text: "weather"; on: Cute.pref("barClock") !== "always"; onHit: Cute.setPref("barClock", "hover") }
                        Chip { text: "clock"; on: Cute.pref("barClock") === "always"; onHit: Cute.setPref("barClock", "always") } } }
                Line { label: "seconds on the clock"; hint: Cute.pref("barSeconds") ? "12:34:56" : "12:34"
                    Toggle { anchors.verticalCenter: parent.verticalCenter; on: Cute.pref("barSeconds"); onFlipped: Cute.setPref("barSeconds", !Cute.pref("barSeconds")) } }
                Line { label: "battery on the bar"
                    Toggle { anchors.verticalCenter: parent.verticalCenter; on: Cute.pref("barBattery"); onFlipped: Cute.setPref("barBattery", !Cute.pref("barBattery")) } }
                Line { label: "hide the bar"; hint: "it peeks out when the mouse touches the top (Super+Alt+B)"
                    Toggle { anchors.verticalCenter: parent.verticalCenter; on: n.barHides
                        onFlipped: { n.barHides = !n.barHides; n.run("qs -c overview ipc call bar autohide"); n.talk(n.barHides ? "peekaboo!" : "here to stay."); } } }
                Line { label: "notification sound"; hint: "a little bloop with each letter"
                    Toggle { anchors.verticalCenter: parent.verticalCenter; on: n.s.ding !== false; onFlipped: n.bridge(["notify", String(n.s.ding === false)], n.s.ding === false ? "bloop!" : "quiet letters.") } }
            }
            // where things pop up: two tiny screens
            Row {
                y: 268; spacing: 22
                Column {
                    spacing: 6
                    Text { text: "letters pop up"; color: n.ink; font { family: n.theme.font; pixelSize: 15 } }
                    Item {
                        width: 190; height: 110
                        PixBox { anchors.fill: parent; radius: 8; u: 4; color: n.well(0.12); line: n.ink }
                        Rectangle { x: 8; y: 8; width: parent.width - 16; height: 8; color: Qt.alpha(n.ink, 0.3) }
                        Repeater {
                            model: [["top left", 10, 22], ["top right", 130, 22], ["bottom left", 10, 72], ["bottom right", 130, 72]]
                            Item {
                                id: cn
                                required property var modelData
                                readonly property bool on: Cute.pref("notesCorner") === modelData[0]
                                x: modelData[1]; y: modelData[2]; width: 50; height: 28
                                transform: Hop { press: cnm.pressed; high: 3 }
                                PixBox { anchors.fill: parent; radius: 5; u: 2; color: cn.on ? Cute.butter : cnm.containsMouse ? Qt.alpha("#fff6fa", 0.8) : Qt.alpha("#fff6fa", 0.35) }
                                PixSprite { anchors.centerIn: parent; visible: cn.on; art: "letter"; c: 1; body: Cute.pink; accent: Cute.accent }
                                MouseArea { id: cnm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: { Cute.setPref("notesCorner", cn.modelData[0]); Cute.sfx("tick"); n.talk("letters go " + cn.modelData[0] + " now."); } }
                            }
                        }
                    }
                }
                Column {
                    spacing: 6
                    Text { text: "volume pop-up"; color: n.ink; font { family: n.theme.font; pixelSize: 15 } }
                    Item {
                        width: 190; height: 110
                        PixBox { anchors.fill: parent; radius: 8; u: 4; color: n.well(0.12); line: n.ink }
                        Rectangle { x: 8; y: 8; width: parent.width - 16; height: 8; color: Qt.alpha(n.ink, 0.3) }
                        Repeater {
                            model: [["top", 22], ["middle", 48], ["bottom", 76]]
                            Item {
                                id: os
                                required property var modelData
                                readonly property bool on: Cute.pref("osdSpot") === modelData[0]
                                x: 55; y: modelData[1]; width: 80; height: 20
                                transform: Hop { press: osm.pressed; high: 3 }
                                PixBox { anchors.fill: parent; radius: 5; u: 2; color: os.on ? Cute.mauve : osm.containsMouse ? Qt.alpha("#fff6fa", 0.8) : Qt.alpha("#fff6fa", 0.35) }
                                Row { visible: os.on; anchors.centerIn: parent; spacing: 2; Repeater { model: 6; Rectangle { width: 6; height: 8; color: n.ink } } }
                                MouseArea { id: osm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: { Cute.setPref("osdSpot", os.modelData[0]); Cute.sfx("tick"); n.run("qs -c overview ipc call osd sound volume"); n.talk("like this?"); } }
                            }
                        }
                    }
                }
            }
        }
    }

    Component {
        id: wallPage
        Item {
            Item {                      // the wallpaper now, in a little window frame
                width: 250; height: 156
                PixBox { anchors.fill: parent; radius: 10; u: 4; color: n.wood; line: n.ink }
                Image { id: wp; anchors { fill: parent; margins: 10 } source: "file://" + Quickshell.env("HOME") + "/.cache/cute/wallpaper/current_wallpaper.png?" + n.wallBump; cache: false; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(460, 280); asynchronous: true }
                Rectangle { x: parent.width / 2 - 2; y: 10; width: 4; height: parent.height - 20; color: n.wood }
                Rectangle { x: 10; y: parent.height / 2 - 2; width: parent.width - 20; height: 4; color: n.wood }
            }
            Column {
                x: 270; spacing: 8
                Chip { text: "open the wallpaper TV"; tint: Cute.pink; onHit: { n.close(); n.run("cute-wall pick"); } }
                Chip { text: "surprise me"; onHit: { n.run("cute-wall random"); n.talk("ta-da!"); bump.restart(); } }
                Chip { text: "next one"; onHit: { n.run("cute-wall next"); n.talk("and another!"); bump.restart(); } }
                Timer { id: bump; interval: 2500; onTriggered: n.wallBump++ }
            }
            Column {
                y: 176; width: parent.width; spacing: 0
                Line { label: "change by itself"; hint: Cute.pref("wallEvery") > 0 ? "a new wallpaper now and then" : "stays until you change it"
                    Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                        Repeater { model: [[0, "never"], [15, "15 min"], [60, "1 h"], [180, "3 h"]]
                            Chip { required property var modelData; text: modelData[1]; on: Cute.pref("wallEvery") === modelData[0]; onHit: { Cute.setPref("wallEvery", modelData[0]); n.talk(modelData[0] ? "every " + modelData[1] + ", then!" : "this one stays."); } } } } }
                Line { label: "light in the pixel room"; hint: n.sky === "auto" ? "follows the real sun" : "stays " + n.sky
                    Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                        Repeater { model: ["auto", "day", "sunset", "night"]
                            Chip { required property string modelData; text: modelData; on: n.sky === modelData; onHit: { n.sky = modelData; n.run("cute-wall sky " + modelData); n.talk(modelData === "auto" ? "just like outside." : modelData + " forever!"); } } } } }
                Line { label: "desk skins"; hint: "the clock and meters on the desktop"
                    Toggle { anchors.verticalCenter: parent.verticalCenter; on: !n.skinsHidden
                        onFlipped: { n.skinsHidden = !n.skinsHidden; n.run("qs -c meter ipc call meter toggleAll"); n.talk(n.skinsHidden ? "tidied away." : "back on the desk!"); } } }
            }
            Text { y: 320; width: parent.width; wrapMode: Text.Wrap; color: Qt.alpha(n.ink, 0.5); font { family: n.theme.font; pixelSize: 12 }
                text: "the following eyes show up on their own with the neon-pop wallpaper, and the room light with the pixel room." }
        }
    }

    Component {
        id: piecesPage
        Item {
            readonly property var list: [
                { f: "bar", cmd: "cute-bar", name: "my bar", art: "pac0", what: "Pac-Man along the top" },
                { f: "osd", cmd: "cute-osd", name: "volume pop-ups", art: "topbunny", what: "ears when you press keys" },
                { f: "notes", cmd: "cute-notes", name: "my letters", art: "letter", what: "notifications, bottom right" },
                { f: "clip", cmd: "cute-clip", name: "corkboard", art: "pushpin", what: "clipboard history" },
                { f: "gate", cmd: "cute-polkit", name: "the dragon", art: "dragon", what: "asks for passwords" },
                { f: "wall", cmd: "cute-wall", name: "my wallpaper", art: "moon", what: "the pixel room + sky" }
            ]
            Repeater {                  // two shelves
                model: 2
                Item {
                    required property int index
                    y: 150 + index * 186; width: parent.width; height: 14
                    Rectangle { width: parent.width; height: 10; color: Qt.darker(n.wood, 1.05) }
                    Rectangle { y: 10; width: parent.width; height: 4; color: Qt.darker(n.wood, 1.5) }
                    Rectangle { x: 30; y: 14; width: 8; height: 16; color: Qt.darker(n.wood, 1.5) }
                    Rectangle { x: parent.width - 38; y: 14; width: 8; height: 16; color: Qt.darker(n.wood, 1.5) }
                }
            }
            Repeater {
                model: parent.list
                Item {
                    id: pc
                    required property var modelData
                    required property int index
                    readonly property bool on: n.flags[modelData.f] !== false
                    property real held: 0
                    x: (index % 3) * Math.floor((parent.width - 4) / 3); y: Math.floor(index / 3) * 186
                    width: 180; height: 186
                    // the jar with the little piece inside, a bulb on top
                    Item {
                        id: jar
                        x: 22; y: 28; width: 96; height: 122
                        transform: [Hop { press: pm.pressed; high: 4 }, Translate { x: pc.held > 0 ? ((n.tick % 2) ? 2 : -2) * Math.ceil(pc.held * 2) : 0 }]
                        Repeater { model: pc.on ? 3 : 0; Rectangle { required property int index; x: 48 - 10 - index * 10; y: -10 - index * 4; width: 20 + index * 20; height: 4; color: Cute.butter; opacity: (0.35 - index * 0.1) * (0.7 + 0.3 * (n.beat % 2)) } }
                        PixBox { x: 36; y: 0; width: 24; height: 18; radius: 8; u: 4; color: pc.on ? Cute.butter : Qt.alpha(n.ink, 0.2) }
                        Rectangle { x: 40; y: 18; width: 16; height: 8; color: Qt.alpha(n.ink, 0.45) }
                        PixBox { x: 0; y: 26; width: 96; height: 96; radius: 14; u: 4; color: pc.on ? Qt.alpha(Cute.pink, 0.22) : n.well(0.06); line: pm.containsMouse ? n.ink : Qt.alpha(n.ink, 0.35)
                            Rectangle { x: 12; y: 12; width: 6; height: 22; color: "#ffffff"; opacity: 0.55 }      // shine on the glass
                            Item { anchors.fill: parent; anchors.margins: 12; clip: true
                                PixSprite { anchors.centerIn: parent; anchors.verticalCenterOffset: pc.on ? (n.beat % 2 ? -2 : 2) : 6
                                    art: pc.modelData.art; c: pc.modelData.art === "dragon" ? 2 : 3; body: pc.modelData.art === "dragon" ? Cute.pink : Cute.butter; accent: Cute.accent; alive: pc.on && n.open
                                    mood: pc.on ? "awake" : "sleepy"; opacity: pc.on ? 1 : 0.45 } }
                        }
                        Repeater { model: !pc.on ? 3 : 0; Text { required property int index; x: 70 + index * 7; y: 30 - index * 10 - (n.tick % 4); text: "z"; color: Qt.alpha(n.ink, 0.5 - index * 0.12); font { family: n.theme.font; pixelSize: 11 + index * 3 } } }
                    }
                    // the lever: up = off, down = on; moves while you hold
                    Item {
                        id: lever
                        x: 128; y: 74; width: 30; height: 70
                        PixBox { x: 4; y: 18; width: 22; height: 40; radius: 6; u: 2; color: n.well(0.18) }
                        Rectangle { x: 13; y: 26; width: 4; height: 24; color: Qt.alpha(n.ink, 0.5) }
                        readonly property real pos: pc.on ? 1 - pc.held : pc.held          // 0 up, 1 down
                        PixBox { x: 3; y: Math.round((14 + lever.pos * 30) / 2) * 2; width: 24; height: 14; radius: 6; u: 2; color: lever.pos > 0.5 ? "#5fbf8f" : Cute.accent; line: n.ink }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; y: -2; text: "off"; color: Qt.alpha(n.ink, 0.45); font { family: n.theme.font; pixelSize: 10 } }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 60; text: "on"; color: Qt.alpha(n.ink, 0.45); font { family: n.theme.font; pixelSize: 10 } }
                    }
                    // the tag hanging from the shelf
                    Item {
                        x: 18; y: 166; width: 150; height: 24
                        rotation: pm.containsMouse ? (n.beat % 2 ? 2 : -2) : 0
                        Rectangle { x: 20; y: -6; width: 2; height: 8; color: Qt.alpha(n.ink, 0.5) }
                        PixBox { y: 2; width: parent.width; height: 22; radius: 4; u: 2; color: "#fff6e6"; line: Qt.alpha(n.ink, 0.3)
                            Text { x: 8; anchors.verticalCenter: parent.verticalCenter; text: pc.modelData.name; color: n.ink; font { family: n.theme.font; pixelSize: 13 } }
                            Rectangle { anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } width: 8; height: 8; color: pc.on ? "#5fbf8f" : Qt.alpha(n.ink, 0.3) } }
                    }
                    NumberAnimation { id: grow; target: pc; property: "held"; from: 0; to: 1; duration: 750
                        onFinished: {
                            let want = pc.on ? "off" : "on";
                            Cute.sfx(want); n.flags = Object.assign({}, n.flags, { [pc.modelData.f]: !pc.on }); pc.held = 0;
                            n.talk(pc.modelData.f === "gate" || pc.modelData.f === "notes" || pc.modelData.f === "wall" ? "switching! I'll blink for a moment..." : want === "on" ? "yours again!" : "okay, the old one for now.");
                            n.run(pc.modelData.cmd + " " + want);
                        } }
                    MouseArea { id: pm; x: 14; y: 20; width: 156; height: 172; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onContainsMouseChanged: if (containsMouse) n.talk(pc.modelData.what + (pc.on ? ". hold to put it to sleep." : ". sleeping now: hold to wake it."))
                        onPressed: grow.restart()
                        onReleased: if (grow.running) { grow.stop(); pc.held = 0; n.talk("hold it a little longer!"); } }
                }
            }
        }
    }

    Component {
        id: screenPage
        Column {
            spacing: 10
            Row {                       // light / dark
                spacing: 14
                Repeater {
                    model: [["dark", "soft dark", "moon"], ["light", "soft day", "sun"]]
                    Item {
                        id: md
                        required property var modelData
                        readonly property bool on: (modelData[0] === "dark") === n.dark
                        width: 160; height: 110
                        transform: Hop { press: mdm.pressed; high: 6 }
                        PixBox { anchors.fill: parent; radius: 12; u: 4; color: md.modelData[0] === "dark" ? "#482a37" : "#fbe5ee"; line: md.on ? Cute.accent : Qt.alpha(n.ink, 0.25) }
                        PixSprite { anchors.horizontalCenter: parent.horizontalCenter; y: 14; art: md.modelData[2]; c: 4; body: Cute.butter; accent: Cute.butter }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 80; text: md.modelData[1]; color: md.modelData[0] === "dark" ? "#fff2f6" : "#482a37"; font { family: n.theme.font; pixelSize: 15 } }
                        MouseArea { id: mdm; anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: { if (md.on) return; Cute.sfx("on"); n.talk(md.modelData[0] === "dark" ? "lights down..." : "good morning!"); n.run("$HOME/.local/bin/theme-toggle " + md.modelData[0]); } }
                    }
                }
            }
            Line {
                label: "brightness"; hint: n.light >= 0 ? n.light + "%" : ""
                Blocks { anchors.verticalCenter: parent.verticalCenter; value: n.light; tint: Cute.butter
                    onPicked: v => { n.light = v; n.run("p=" + v + "; brightnessctl -q -d amdgpu_bl1 set ${p}%"); } }
            }
            Line {
                label: "night light"; hint: n.s.night ? "warm and cosy" : "off"
                Toggle { anchors.verticalCenter: parent.verticalCenter; on: !!n.s.night
                    onFlipped: n.bridge(["night", String(!n.s.night)], n.s.night ? "night light off." : "warm and cosy now.") }
            }
            Line {
                label: "warmth"; hint: "how orange night light is"
                Blocks { anchors.verticalCenter: parent.verticalCenter; value: n.s.warmth ?? 50; tint: Cute.peach
                    onPicked: v => n.bridge(["warmth", String(v)], v > 60 ? "toasty!" : "a little warmer.") }
            }
        }
    }

    Component {
        id: soundsPage
        Column {
            spacing: 10
            Line {
                label: "click sounds"; hint: "the taps and ticks everywhere"
                Toggle { anchors.verticalCenter: parent.verticalCenter; on: n.s.sfx !== false
                    onFlipped: n.bridge(["sfx", String(n.s.sfx === false), String(n.s.sfxVol ?? 100)], n.s.sfx === false ? "tap tap!" : "shhh... quiet now.") }
            }
            Line {
                label: "how loud"; hint: (n.s.sfxVol ?? 100) + "%"
                Blocks { anchors.verticalCenter: parent.verticalCenter; value: n.s.sfxVol ?? 100; tint: Cute.mauve
                    onPicked: v => { n.bridge(["sfx", String(n.s.sfx !== false), String(v)], "like this?"); Cute.sfx("tap", v / 100); } }
            }
            Item {                      // a little speaker that bounces to the taps
                width: parent.width; height: 170
                PixBox { x: (parent.width - 120) / 2; y: 18 - (n.beat % 2 && n.s.sfx !== false ? 4 : 0); width: 120; height: 140; radius: 12; u: 4; color: Cute.mauve; line: n.ink
                    PixBox { anchors.horizontalCenter: parent.horizontalCenter; y: 16; width: 40; height: 40; radius: 20; u: 4; color: n.ink }
                    PixBox { anchors.horizontalCenter: parent.horizontalCenter; y: 66; width: 64; height: 64; radius: 30; u: 4; color: n.ink
                        PixBox { anchors.centerIn: parent; width: 24; height: 24; radius: 10; u: 4; color: Cute.mauve } } }
                PixSprite { visible: n.s.sfx !== false; x: parent.width / 2 + 70; y: 30 - n.beat % 3 * 6; art: "note"; c: 3; body: Cute.accent; accent: Cute.accent }
                PixSprite { visible: n.s.sfx !== false; x: parent.width / 2 - 100; y: 60 - (n.beat + 1) % 3 * 6; art: "note"; c: 3; body: Cute.accent; accent: Cute.accent }
            }
        }
    }

    Component {
        id: napsPage
        Item {
            readonly property var kinds: [["dim", "dim", "a little sleepy"], ["lock", "lock", "the Kirby title"], ["dpms", "screen off", "lights out"], ["suspend", "sleep", "the whole computer naps"]]
            Row {                       // four clocks on the wall, one for each step
                spacing: 14
                Repeater {
                    model: parent.parent.kinds
                    Item {
                        id: clk
                        required property var modelData
                        required property int index
                        readonly property var a: n.s.nap ? n.s.nap[modelData[0]] : null
                        readonly property bool on: !!(a && a.on)
                        readonly property int secs: a ? a.secs : 0
                        width: 132; height: 196
                        Rectangle { x: 64; width: 4; height: 10; color: Qt.alpha(n.ink, 0.4) }         // nail
                        Canvas {                // the clock face; the hand shows the wait
                            id: face
                            x: 22; y: 8; width: 88; height: 88
                            transform: Hop { id: clkHop; press: facem.pressed; high: 4 }
                            property int sweep: 0
                            Timer { running: clk.on && n.open; repeat: true; interval: 1000; onTriggered: face.sweep = (face.sweep + 1) % 12 }
                            readonly property string key: [clk.on, clk.secs, sweep, facem.containsMouse].join()
                            onKeyChanged: requestPaint()
                            onPaint: {
                                let g = getContext("2d"), c = 4, m = 10.5; g.clearRect(0, 0, width, height);
                                let rim = String(clk.on ? [Cute.pink, Cute.mint, Cute.mauve, Cute.peach][clk.index] : Qt.alpha(n.ink, 0.3)), paper = facem.containsMouse ? "#ffffff" : "#fff6ea", ink = String(n.ink);
                                for (let y = 0; y < 22; y++) for (let x = 0; x < 22; x++) { let d = Math.hypot(x - m, y - m); if (d > 10.6) continue; g.fillStyle = d > 8.6 ? rim : paper; g.fillRect(x * c, y * c, c, c); }
                                g.fillStyle = String(Qt.alpha(n.ink, 0.45));
                                for (let k = 0; k < 12; k++) { let t = k / 12 * Math.PI * 2; g.fillRect(Math.round(m + Math.sin(t) * 7.2) * c, Math.round(m - Math.cos(t) * 7.2) * c, c, c); }
                                if (!clk.on) { g.fillStyle = String(Qt.alpha(n.ink, 0.5)); for (let i = -3; i <= 3; i++) { g.fillRect((m + i) * c, (m + i) * c, c, c); g.fillRect((m + i) * c, (m - i) * c, c, c); } return; }
                                let hand = (len, t, col) => { g.fillStyle = col; for (let r = 0; r <= len; r += 0.5) g.fillRect(Math.round(m + Math.sin(t) * r) * c, Math.round(m - Math.cos(t) * r) * c, c, c); };
                                hand(6.5, Math.min(1, clk.secs / 3600) * Math.PI * 2 * 0.999, ink);          // the wait: a full turn = an hour
                                hand(4.5, sweep / 12 * Math.PI * 2, String(Cute.accent));                   // ticking along
                                g.fillStyle = ink; g.fillRect(Math.round(m) * c, Math.round(m) * c, c, c);
                            }
                            MouseArea { id: facem; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onContainsMouseChanged: if (containsMouse) n.talk(clk.modelData[2] + ": click the clock to turn it " + (clk.on ? "off." : "on."))
                                onClicked: { clkHop.go(); n.bridge(["nap", clk.modelData[0], String(!clk.on), "0"], clk.on ? "no " + clk.modelData[1] + ", got it." : "okay, " + clk.modelData[1] + " again."); } }
                        }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 102; text: clk.modelData[1]; color: n.ink; font { family: n.theme.font; pixelSize: 15 } }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 124; text: clk.on ? "after " + n.mins(clk.secs) : "never"; color: Qt.alpha(n.ink, 0.6); font { family: n.theme.font; pixelSize: 12 } }
                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter; y: 146; spacing: 10
                            opacity: clk.on ? 1 : 0.35
                            Repeater { model: [-1, 1]
                                Item { id: pb; required property int modelData; width: 30; height: 30; transform: Hop { press: pbm.pressed; high: 3 }
                                    PixBox { anchors.fill: parent; radius: 6; u: 4; color: pbm.containsMouse ? Cute.pink : n.well(0.12) }
                                    Text { anchors.centerIn: parent; text: pb.modelData < 0 ? "-" : "+"; color: n.ink; font { family: n.theme.font; pixelSize: 19 } }
                                    MouseArea { id: pbm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; enabled: clk.on
                                        onClicked: { let t = clk.secs, st = t < 300 ? 30 : 60, v = Math.max(30, Math.min(7200, t + pb.modelData * st)); Cute.sfx("tick"); n.bridge(["nap", clk.modelData[0], "true", String(v)], "after " + n.mins(v) + ", then."); } } } }
                        }
                    }
                }
            }
            // the bed, with a sheep fast asleep under the blanket
            Canvas {
                id: bed
                x: 116; y: 206; width: 340; height: 140
                readonly property string key: [n.beat % 2, Cute.pink].join()
                onKeyChanged: requestPaint()
                onPaint: {
                    let g = getContext("2d"), c = 4; g.clearRect(0, 0, width, height);
                    let px = (x, y, w_, h, col) => { g.fillStyle = String(col); g.fillRect(x * c, y * c, w_ * c, h * c); };
                    let wood = n.wood, dark = Qt.darker(n.wood, 1.5), breathe = n.beat % 2;
                    px(2, 6, 6, 28, wood); px(2, 6, 6, 2, dark); px(77, 16, 5, 18, wood); px(77, 16, 5, 2, dark);       // head and foot boards
                    px(8, 22, 69, 6, "#f4ecf6"); px(8, 28, 69, 4, dark);                                              // mattress and frame
                    px(10, 15, 16, 8, "#ffffff"); px(10, 22, 16, 1, "#d8cfe0");                                       // pillow
                    // sheep: woolly head on the pillow
                    let wool = "#fdfaf6", face = "#6a5560";
                    px(14, 9, 10, 9, wool); px(13, 10, 1, 7, wool); px(24, 10, 1, 7, wool); px(15, 8, 8, 1, wool);
                    px(16, 12, 7, 6, face); px(14, 13, 2, 2, face); px(23, 13, 2, 2, face);
                    px(17, 14, 2, 1, "#f2d8e4"); px(20, 14, 2, 1, "#f2d8e4"); px(18, 16, 3, 1, "#f2a0bd");            // closed eyes, nose
                    // blanket, rising and falling as it breathes
                    let top = 18 - breathe;
                    for (let y = top; y < 28; y++) for (let x = 24; x < 76; x++) px(x, y, 1, 1, ((Math.floor(x / 4) + Math.floor((y - top) / 4)) % 2) ? Cute.pink : Qt.lighter(Cute.pink, 1.15));
                    px(24, top, 52, 1, Qt.darker(Cute.pink, 1.2));
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: n.talk(["shh, it's counting sheep.", "baa... zzz", "it dreams of fluffy clouds."][n.beat % 3]) }
            }
            Repeater {                  // zzz from the sheep
                model: 3
                Text { required property int index; x: 220 - index * 8; y: 236 - index * 14 - (n.tick % 6); text: "z"; color: Qt.alpha(n.ink, 0.55 - index * 0.13); font { family: n.theme.font; pixelSize: 13 + index * 4 } }
            }
            Text { y: 360; width: parent.width; wrapMode: Text.Wrap; color: Qt.alpha(n.ink, 0.55); font { family: n.theme.font; pixelSize: 12 }
                text: "music playing and focus mode keep everything awake. on battery it still sleeps after 15 min." }
        }
    }
}
