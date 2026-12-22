// Super+W: pick a wallpaper on a little TV. Arrows or wheel change the channel, Enter or a click on the TV chooses, R = surprise me.
// ~/.local/bin/cute-wall does the work, ~/.config/quickshell/wall draws the wallpaper. Moving previews are sheets of 24 small
// pictures (cute-wall reel), not real video: no video player here, so the NVIDIA card stays asleep.
import QtQuick
import Quickshell
import Quickshell.Io
import "pixelui" // PIXEL

Pop {
    id: p
    title: spin.running ? "let's see..." : "what's on tonight?"
    art: "moon"; artBody: Cute.butter; artSize: 4
    cardWidth: 760; ears: Cute.mauve
    visible: open || fade > 0 || flying            // stays until the picture has finished flying
    property bool flying: false
    property var all: []                    // { path, thumb, now }
    property bool loaded: false
    property int at: 0
    property string sky: "auto"
    readonly property var cur: all[at] ?? null
    readonly property string home: Quickshell.env("HOME")
    readonly property string tool: home + "/.local/bin/cute-wall"
    readonly property string folder: home + "/Pictures/Wallpapers"
    function isRoom(a) { return !!a && a.path.indexOf("wallpaper-wallsflow-com") >= 0; }
    readonly property bool lit: isRoom(cur) && !!lamp.item && lamp.item.visible       // the room is on TV, in its real light
    readonly property bool room: all.some(a => a.now && a.path.indexOf("wallpaper-wallsflow-com") >= 0)
    function run(...a) { Quickshell.execDetached([tool].concat(a)); }
    function show() { lister.running = true; light.reload(); open = true; keys.forceActiveFocus(); }
    function go(i, quiet) {                 // change the channel
        if (!all.length) return;
        i = (i + all.length) % all.length; if (i === at) return;
        old.source = "file://" + cur.thumb; cover.lit = lit; cover.progress = 0; swap.restart(); knob.turn += i > at ? 45 : -45;
        at = i; tv.reel = ""; if (!quiet) Cute.sfx("tick", 0.7);
        type.n = 0; stars.burst(); if (!quiet && !spin.running) boing.go();
    }
    function pick() {
        if (!cur || !open || flying) return;
        spin.stop();
        if (cur.now) { Cute.sfx("ok"); close(); return; }
        run("set", cur.path); Cute.sfx("ok");
        let a = tv.mapToItem(fly.parent, 0, 0); fly.ax = a.x; fly.ay = a.y; flying = true; flight.restart();
    }
    function surprise() { if (!open || flying || spin.running || all.length < 2) return; let d = 1 + Math.floor(Math.random() * (all.length - 1)), k = all.findIndex(a => a.now); spin.left = all.length + ((k < 0 ? at : k) + d - at + all.length) % all.length; spin.running = true; turn.interval = 80; turn.restart(); }
    onOpenChanged: if (!open) spin.stop()
    Timer {                                 // roulette: quick at first, then slower and slower
        id: turn
        onTriggered: { if (!spin.running) return; if (spin.left <= 0) { p.pick(); return; } p.go(p.at + 1); spin.left--; interval = spin.left <= 0 ? 800 : spin.left < 6 ? 80 + (6 - spin.left) * 55 : 80; Qt.callLater(restart); }
    }
    QtObject { id: spin; property bool running: false; property int left: 0; function stop() { running = false; turn.stop(); } }
    function name(f) {
        let n = f.split("/").pop().replace(/\.[^.]+$/, "");
        return ({ "wallpaper-wallsflow-com": "pixel room", "hatsune-miku-neon-pop-rig": "miku neon pop" })[n]
            ?? n.replace(/[._-]?\d{3,4}x\d{3,4}$/, "").replace(/-?(\d+-)?wallsflow-com/, "").replace(/hatsune-/, "").replace(/[-_]+/g, " ").toLowerCase();
    }
    function extra(f) { return f.indexOf("wallpaper-wallsflow-com") >= 0 ? "follows the real sun" : f.indexOf("neon-pop") >= 0 ? (/mp4$/.test(f) ? "video, her eyes follow you" : "she follows your mouse") : /\.(mp4|mkv|mov|webm|gif)$/i.test(f) ? "video" : "picture"; }

    // ---- the room: wallpaper with little hearts, string lights, a wooden shelf
    readonly property color wood: Qt.tint(Cute.peach, Qt.alpha(Cute.shade, 0.5))
    readonly property int plank: 15 + 38 + 350            // top of the shelf, from the top of the card
    property int beat: 0                                  // everything in the room blinks and bobs on this
    Timer { running: p.open; repeat: true; interval: spin.running ? 130 : 520; onTriggered: p.beat++ }
    back: [
        Canvas {                                          // hearts and dots, and the wire of the lights
            width: p.cardWidth; height: p.plank
            property color ink: Cute.pink
            onInkChanged: requestPaint()
            function corner(j) { return Math.round(6 - Math.sqrt(36 - (5.5 - j) * (5.5 - j))) * 4; }       // same steps as the card
            onPaint: {
                let g = getContext("2d"); g.clearRect(0, 0, width, height);
                g.fillStyle = String(Cute.surface0); g.fillRect(0, 0, width, height);
                for (let j = 0; j < 6; j++) { g.clearRect(0, j * 4, corner(j), 4); g.clearRect(width - corner(j), j * 4, corner(j), 4); }
                g.fillStyle = String(Qt.alpha(ink, 0.13));
                for (let y = 0; y < 11; y++) for (let x = 0; x < 19; x++) {
                    let X = 20 + x * 40 + (y % 2) * 20, Y = 24 + y * 36; if (X > width - 30) continue;
                    if ((x + y) % 2) g.fillRect(X + 6, Y + 3, 3, 3);
                    else { g.fillRect(X + 3, Y, 3, 3); g.fillRect(X + 9, Y, 3, 3); g.fillRect(X, Y + 3, 15, 3); g.fillRect(X + 3, Y + 6, 9, 3); g.fillRect(X + 6, Y + 9, 3, 3); }
                }
                g.fillStyle = String(Cute.crust);
                for (let x = 0; x < width; x += 4) g.fillRect(x, garland.sag(x), 4, 4);
            }
        },
        Item {
            id: garland
            function sag(x) { let u = (x % 190) / 190; return 46 + Math.round(22 * 4 * u * (1 - u) / 4) * 4; }
            Repeater {
                model: 20
                Item {
                    required property int index
                    readonly property color tint: [Cute.accent, Cute.butter, Cute.mint, Cute.mauve, Cute.peach][index % 5]
                    readonly property bool lit: (index + p.beat) % 3 !== 0
                    x: 16 + index * 38; y: garland.sag(x) + 4
                    Rectangle { x: -4; y: 0; width: 16; height: 20; color: parent.tint; opacity: parent.lit ? 0.16 : 0 }
                    Rectangle { x: 2; width: 4; height: 4; color: Cute.crust }
                    Rectangle { y: 4; width: 8; height: 8; color: parent.lit ? parent.tint : Qt.tint(parent.tint, Qt.alpha(Cute.shade, 0.55)) }
                    Rectangle { x: 2; y: 12; width: 4; height: 2; color: parent.lit ? parent.tint : Qt.tint(parent.tint, Qt.alpha(Cute.shade, 0.55)) }
                    Rectangle { x: 2; y: 5; width: 2; height: 3; color: "#ffffff"; visible: parent.lit }
                }
            }
        },
        Item {                                            // the shelf
            y: p.plank; width: p.cardWidth
            Rectangle { width: parent.width; height: 16; color: p.wood }
            Rectangle { width: parent.width; height: 4; color: Qt.lighter(p.wood, 1.25) }
            Repeater { model: 9; Rectangle { required property int index; x: 30 + index * 83; y: 8; width: 18 + index % 3 * 12; height: 2; color: Qt.darker(p.wood, 1.25) } }
            Rectangle { y: 16; width: parent.width; height: 116; color: Cute.crust }
            Rectangle { y: 16; width: parent.width; height: 6; color: Qt.darker(Cute.crust, 1.35) }
            Rectangle { y: 132; width: parent.width; height: 12; color: p.wood }
            Rectangle { y: 132; width: parent.width; height: 4; color: Qt.lighter(p.wood, 1.25) }
        }
    ]

    Process {
        id: lister
        command: [p.tool, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                let l = text.split("\n").filter(l => l).map(l => { let x = l.split("\t"); return { path: x[0], thumb: x[1], now: x[2] === "1" }; });
                p.at = Math.max(0, l.findIndex(a => a.now)); p.all = l; p.loaded = true; type.n = 0; tv.on();
            }
        }
    }
    FileView { id: light; path: p.home + "/.config/cute/daynight/daynight.json"; watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: try { let e = JSON.parse(text()).elev; p.sky = typeof e !== "number" ? "auto" : e > 15 ? "day" : e > -8 ? "sunset" : "night"; } catch (e) {} }

    Item {
        id: keys
        width: parent.width; height: 354
        focus: p.open
        Keys.onPressed: e => {
            e.accepted = true;
            if (Vim.key(e, false) === Qt.Key_Escape) { if (spin.running) spin.stop(); else p.close(); }
            else if (Vim.key(e, false) === Qt.Key_Return || Vim.key(e, false) === Qt.Key_Enter || Vim.key(e, false) === Qt.Key_Space) p.pick();
            else if (spin.running) return;
            else if (Vim.key(e, false) === Qt.Key_Left || Vim.key(e, false) === Qt.Key_Up) p.go(p.at - 1);
            else if (Vim.key(e, false) === Qt.Key_Right || Vim.key(e, false) === Qt.Key_Down || Vim.key(e, false) === Qt.Key_Tab) p.go(p.at + 1);
            else if (Vim.key(e, false) === Qt.Key_R) p.surprise();
            else e.accepted = false;
        }
        WheelHandler { property real sum: 0; onWheel: e => { sum += e.angleDelta.y || -e.angleDelta.x; if (Math.abs(sum) >= 120 && !spin.running) { p.go(p.at + (sum < 0 ? 1 : -1)); sum = 0; } } }

        PixSprite { art: "antenna"; c: 3; body: Cute.mauve; accent: Cute.accent; x: set.x + set.width / 2 - width / 2; y: 6 }
        ShaderEffectSource { id: tiny; sourceItem: pic; textureSize: Qt.size(36, 20); smooth: true; visible: false }
        ShaderEffect {                              // the picture lights up the wall, in big pixels
            x: set.x - 80; y: set.y - 80; width: set.width + 160; height: set.height + 94
            property variant src: tiny
            property vector2d size: Qt.vector2d(width, height)
            property vector2d hole: Qt.vector2d(set.width, set.height - 66)
            opacity: tv.beam
            fragmentShader: Qt.resolvedUrl("glow.frag.qsb")
        }
        Repeater { model: [0.16, 0.78]; Rectangle { required property real modelData; x: set.x + set.width * modelData; y: set.y + set.height - 4; width: 40; height: 14; color: Qt.darker(Cute.accent, 1.9) } }      // feet
        Item {                                      // lava lamp
            x: -4; y: parent.height - 4 - height; width: lava.width; height: lava.height
            Rectangle { x: -8; y: 4; width: parent.width + 16; height: 48; color: Cute.accent; opacity: 0.12 }
            PixSprite { id: lava; art: "lava"; c: 4; body: Cute.accent }
            Repeater {
                model: [[16, 8, 0], [20, 8, 3], [12, 4, 5], [24, 4, 8], [16, 12, 10]]
                Rectangle {
                    required property var modelData
                    readonly property int t: (p.beat + modelData[2]) % 14
                    x: modelData[0]; y: 40 - (t < 7 ? t : 14 - t) * 4; width: modelData[1]; height: modelData[1] > 8 ? 4 : modelData[1]; color: t % 7 > 3 ? Cute.peach : Cute.accent
                }
            }
        }
        Item {                                      // the hamster watches too
            x: parent.width - width + 10; y: parent.height - 4 - height; width: ham.width; height: ham.height
            transform: Hop { id: boing; high: 12 }
            PixSprite { id: ham; art: "ham"; c: 4; body: Cute.peach; accent: Cute.accent; alive: p.open; look: -1; mood: p.flying || spin.running ? "happy" : "awake" }
            PixSprite { art: "popcorn"; c: 3; body: Cute.accent; accent: Cute.accent; x: -16; y: ham.height - height + (p.beat % 8 === 0 ? -4 : 0) }
        }
        PixBox {
            id: set
            x: (parent.width - width) / 2; y: 30; width: 588; height: 310; radius: 22; u: 4
            color: Cute.accent; line: Qt.darker(Cute.accent, 1.9)
            transform: Translate { id: shake }
            SequentialAnimation { running: spin.running; loops: Animation.Infinite; PropertyAction { target: shake; property: "x"; value: 2 } PauseAnimation { duration: 60 } PropertyAction { target: shake; property: "x"; value: -2 } PauseAnimation { duration: 60 } onStopped: shake.x = 0 }

            Rectangle { x: 24; y: 4; width: parent.width - 48; height: 4; color: Cute.pink }                       // shine on top, shadow below
            Rectangle { x: 24; y: parent.height - 10; width: parent.width - 48; height: 6; color: Qt.darker(Cute.accent, 1.22) }
            Rectangle { x: 12; y: 12; width: 504; height: 286; color: Qt.darker(Cute.accent, 1.9) }
            Rectangle { x: 14; y: 14; width: 500; height: 282; color: Cute.crust }
            Item {
                id: tv
                x: 16; y: 16; width: 496; height: 278; clip: true
                property string reel: ""
                property real beam: 0               // turning on: a thin line that opens
                function on() { start.restart(); }
                SequentialAnimation {
                    id: start
                    PropertyAction { target: tv; property: "beam"; value: 0 }
                    PauseAnimation { duration: 130 }
                    NumberAnimation { target: tv; property: "beam"; from: 0; to: 0.03; duration: 130 }
                    NumberAnimation { target: tv; property: "beam"; to: 1; duration: 240; easing.type: Easing.OutCubic }
                }
                Item {
                    id: pic
                    anchors.fill: parent; clip: true
                    transform: Scale { origin.y: tv.height / 2; yScale: tv.beam }
                    Item {
                    id: screen_
                    anchors.fill: parent; clip: true
                    Image { anchors.fill: parent; source: p.cur ? "file://" + p.cur.thumb : "" }
                    Image {                         // the moving sheet, one little picture at a time, forwards and back again
                        id: sheet
                        property int step: 0
                        readonly property int f: step < 24 ? step : 46 - step
                        visible: status === Image.Ready && tv.reel !== ""
                        width: pic.width * 4; height: pic.height * 6; x: -(f % 4) * pic.width; y: -Math.floor(f / 4) * pic.height
                        source: tv.reel ? "file://" + tv.reel : ""; asynchronous: true; cache: false
                        onSourceChanged: step = 0
                        Timer { running: sheet.visible && p.open && !p.flying; repeat: true; interval: 125; onTriggered: sheet.step = (sheet.step + 1) % 46 }
                    }
                    }
                    Item {                          // the pixel room gets the same light as on the desktop (the wallpaper's own DayNight)
                        id: lampBox
                        anchors.fill: parent
                        QtObject {                  // what DayNight wants to know about its window
                            id: stage
                            readonly property string currentWallpaperPath: p.isRoom(p.cur) ? p.cur.path : ""
                            readonly property bool isPreloading: false
                            readonly property real transitionProgress: 1
                            readonly property int activeLayer: 0
                            function isVideo(f) { return /\.(mp4|mkv|mov|webm)$/i.test(f); }
                        }
                        Loader { id: lamp; anchors.fill: parent; Component.onCompleted: setSource("file://" + p.home + "/.config/quickshell/wall/DayNight.qml", { barWindow: stage, layerA: screen_ }) }
                    }
                    ShaderEffectSource { id: held; sourceItem: lampBox; live: p.lit; visible: false }      // keeps its last look after the channel changes
                    Image { id: old; visible: false }
                    ShaderEffect {                  // the last channel falls apart into pixels
                        id: cover
                        property real progress: 1
                        property bool lit: false
                        property variant src: lit ? held : old
                        property vector2d size: Qt.vector2d(width, height)
                        property color tint: Cute.pink
                        visible: progress < 1; anchors.fill: parent
                        fragmentShader: "file://" + p.home + "/.config/quickshell/wall/dissolve.frag.qsb"
                        NumberAnimation { id: swap; target: cover; property: "progress"; from: 0; to: 1; duration: spin.running ? 130 : 420; easing.type: Easing.OutQuad }
                    }
                }
                Rectangle { anchors.fill: pic; transform: Scale { origin.y: tv.height / 2; yScale: Math.max(0.01, tv.beam) } color: "#fff2f6"; opacity: tv.beam > 0 && tv.beam < 1 ? 1 - tv.beam : 0 }
                Column { Repeater { model: 70; Item { width: tv.width; height: 4; Rectangle { width: parent.width; height: 1; color: Qt.rgba(0.1, 0, 0.06, 0.16) } } } }      // TV lines
                PixSprite { visible: !!p.cur && p.cur.now && tv.beam === 1; art: "heart"; c: 3; body: Cute.accent; accent: Cute.accent; x: 12; y: 12; SequentialAnimation on scale { running: p.open; loops: Animation.Infinite; PropertyAction { value: 1.2 } PauseAnimation { duration: 110 } PropertyAction { value: 1 } PauseAnimation { duration: 690 } } }
                Item {                              // what's on, typed out on the screen like an old TV
                    visible: tv.beam === 1 && !!p.cur; x: 0; y: parent.height - 40; width: parent.width; height: 40
                    Rectangle { anchors.fill: parent; color: Qt.alpha(Cute.shade, 0.78) }
                    Rectangle { width: parent.width; height: 2; color: Cute.accent }
                    Text { x: 14; anchors.verticalCenter: parent.verticalCenter; text: p.cur ? p.name(p.cur.path).slice(0, type.n) + (type.running ? "_" : "") : ""; textFormat: Text.PlainText; width: 270; elide: Text.ElideRight; color: Cute.text; font { family: p.theme.font; pixelSize: 20 } }
                    Text { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: p.cur ? (p.cur.now ? "on your desktop now" : p.extra(p.cur.path)) : ""; color: p.cur && p.cur.now ? Cute.pink : Cute.subtext; font { family: p.theme.font; pixelSize: 12 } }
                    Timer { id: type; property int n: 0; running: !!p.cur && n < p.name(p.cur.path).length; repeat: true; interval: 28; onTriggered: n++ }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (!spin.running) p.pick() }
                Text { anchors.centerIn: parent; visible: p.loaded && !p.all.length; text: "no wallpapers in Pictures/Wallpapers"; color: Cute.subtext; font { family: p.theme.font; pixelSize: 15 } }
            }
            Timer { interval: 350; running: p.open && !!p.cur && !spin.running && tv.reel === ""; onTriggered: reeler.ask() }
            Process {
                id: reeler
                property string path: ""
                function ask() { if (running || !p.cur || !/\.(mp4|mkv|mov|webm|gif)$/i.test(p.cur.path)) return; path = p.cur.path; command = [p.tool, "reel", path]; running = true; }
                stdout: StdioCollector { onStreamFinished: if (p.cur && p.cur.path === reeler.path) tv.reel = text.trim() }
                onExited: if (p.cur && p.cur.path !== path) ask()       // moved on while it was being made
            }

            Column {                                // knobs and speaker
                x: 524; y: 22; width: 52; spacing: 12
                Rectangle {                         // channel number in little green lights
                    width: 52; height: 24; color: Cute.crust
                    Text { anchors.centerIn: parent; text: "ch " + (p.at + 1); color: Cute.mint; font { family: p.theme.font; pixelSize: 13 } }
                }
                Item {
                    id: knob
                    property int turn: 0
                    width: 40; height: 40; x: 6
                    PixBox { anchors.fill: parent; radius: 20; u: 4; color: km.containsMouse ? "#fff6fa" : Cute.butter }
                    Item { anchors.fill: parent; rotation: knob.turn; Behavior on rotation { NumberAnimation { duration: 160; easing.type: Easing.OutBack } } Rectangle { x: 18; y: 4; width: 4; height: 14; color: Cute.crust } }
                    MouseArea { id: km; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: p.go(p.at + 1) }
                }
                Item {
                    width: 40; height: 40; x: 6
                    transform: Hop { press: dm.pressed }
                    PixBox { anchors.fill: parent; radius: 12; u: 4; color: dm.containsMouse ? "#fff6fa" : Cute.mauve }
                    Text { anchors.centerIn: parent; text: "?"; color: Cute.crust; font { family: p.theme.font; pixelSize: 22 } }
                    MouseArea { id: dm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: p.surprise() }
                }
                Column { x: 8; spacing: 6; topPadding: 22; Repeater { model: 6; Rectangle { width: 36; height: 4; color: Qt.darker(Cute.accent, 1.9); opacity: 0.6 } } }
            }
        }
        Item {                                      // a few sparkles fly off when the channel changes
            id: stars
            anchors.fill: set
            property int wave: 0
            function burst() { if (!spin.running) boom.restart(); }
            property real t: 1
            NumberAnimation { id: boom; target: stars; property: "t"; from: 0; to: 1; duration: 520; easing.type: Easing.OutCubic }
            Repeater {
                model: [[0, 0.15], [0, 0.75], [1, 0.1], [1, 0.8], [0, 0.45], [1, 0.45]]
                PixSprite {
                    required property var modelData
                    required property int index
                    readonly property int way: modelData[0] ? 1 : -1
                    visible: stars.t < 1; art: index % 2 ? "sparkle" : "heart"; c: 2; body: index % 3 ? Cute.pink : Cute.butter; accent: body
                    x: Math.round(((modelData[0] ? stars.width : 0) + way * (6 + stars.t * 24) - width / 2) / 2) * 2
                    y: Math.round((stars.height * modelData[1] - stars.t * 22) / 2) * 2
                    opacity: stars.t < 0.7 ? 1 : 0.45
                }
            }
        }
    }

    ListView {                                      // the other channels
        id: strip
        width: parent.width; height: 108; clip: true
        orientation: ListView.Horizontal; spacing: 4; model: p.all; interactive: false
        readonly property int one: p.all.length <= 5 ? 128 : 116         // six fit without cutting any
        readonly property real full: p.all.length * (one + 4) - 4
        leftMargin: Math.max(0, (width - full) / 2)
        Behavior on contentX { NumberAnimation { duration: spin.running ? 90 : 220; easing.type: Easing.OutCubic } }
        contentX: full <= width ? -leftMargin : Math.max(0, Math.min(full - width, p.at * (one + 4) + one / 2 - width / 2))
        delegate: Item {
            id: c
            required property var modelData
            required property int index
            readonly property bool on: index === p.at
            property real come: 0
            width: strip.one; height: 108
            readonly property color tint: [Cute.mauve, Cute.mint, Cute.butter, Cute.pink, Cute.peach, Cute.accent][index % 6]
            SequentialAnimation { running: true; PauseAnimation { duration: 180 + Math.min(c.index, 8) * 55 } NumberAnimation { target: c; property: "come"; to: 1; duration: 300; easing.type: Easing.OutBack } }
            onOnChanged: if (on) hop.go()
            Item {
                width: strip.one - 4; height: Math.round((width - 8) * 9 / 16) + 24; x: 2; y: 108 - height + 2 + Math.round((1 - c.come) * 100) - (c.on ? 4 : 0)
                transform: Hop { id: hop; high: 10 }
                Item {
                    anchors.fill: parent
                    y: 0
                    PixBox { anchors.fill: parent; radius: 8; u: 3; color: c.on || cm.containsMouse ? c.tint : Qt.tint(c.tint, Qt.alpha(Cute.shade, 0.45)); line: c.on ? "#fff6fa" : "transparent" }
                    Image { anchors { fill: parent; margins: 4; bottomMargin: 20 } source: "file://" + c.modelData.thumb; asynchronous: true; sourceSize: Qt.size(320, 180); fillMode: Image.PreserveAspectCrop }
                    Rectangle { anchors { fill: parent; margins: 4; bottomMargin: 20 } color: Cute.crust; opacity: c.on || cm.containsMouse ? 0 : 0.3 }
                    Rectangle {                     // it's a video tape: a window with two reels, turning while it's on
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 5 } width: 56; height: 12; color: Cute.crust
                        Repeater { model: [6, 42]; Item { required property int modelData; x: modelData; y: 2; width: 8; height: 8
                            Rectangle { anchors.fill: parent; color: "#fff6fa" }
                            Rectangle { property int t: c.on ? p.beat % 4 : 0; x: t === 1 || t === 2 ? 4 : 0; y: t > 1 ? 4 : 0; width: 4; height: 4; color: c.tint } } }
                        Rectangle { x: 18; y: 4; width: 20; height: 4; color: Qt.tint(c.tint, Qt.alpha(Cute.shade, 0.4)) }
                    }
                    PixSprite { visible: c.modelData.now; art: "heart"; c: 2; body: Cute.accent; accent: Cute.accent; x: 8; y: 8 }
                }
                MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (!spin.running) { if (c.on) p.pick(); else p.go(c.index); } }
            }
        }
    }

    Item { width: 1; height: 8 }
    Row {
        visible: p.room; spacing: 8
        Text { height: 28; verticalAlignment: Text.AlignVCenter; text: "light in the room"; color: p.theme.cSub; font { family: p.theme.font; pixelSize: 13 } rightPadding: 4 }
        Repeater {
            model: [["auto", "real sun"], ["day", "day"], ["sunset", "sunset"], ["night", "night"]]
            CuteChip { required property var modelData; text: modelData[1]; on: p.sky === modelData[0]; onTapped: { p.sky = modelData[0]; p.run("sky", modelData[0]); } }
        }
    }
    Item {
        width: parent.width; height: 28
        Text { anchors.verticalCenter: parent.verticalCenter; text: "← → look    Enter choose    R surprise me"; color: Qt.alpha(p.theme.cSub, 0.8); font { family: p.theme.font; pixelSize: 12 } }
        CuteChip { anchors.right: parent.right; text: "open folder"; onTapped: { Quickshell.execDetached(["env", "-u", "MALLOC_CONF", "-u", "__EGL_VENDOR_LIBRARY_FILENAMES", "xdg-open", p.folder]); p.close(); } }
    }

    // ---- chosen: the picture jumps out of the TV, fills the screen, and falls apart over the new wallpaper
    Item {
        id: fly
        parent: p.contentItem
        property real ax: 0
        property real ay: 0
        property real t: 0
        visible: p.flying; z: 10
        x: ax * (1 - t); y: ay * (1 - t); width: tv.width + (p.width - tv.width) * t; height: tv.height + (p.height - tv.height) * t
        Item {
            id: big
            anchors.fill: parent; visible: gone.progress === 0
            Image { source: p.flying && p.cur ? "file://" + p.cur.thumb : ""; anchors.fill: parent; fillMode: Image.PreserveAspectCrop }
            ShaderEffectSource { anchors.fill: parent; visible: p.flying && p.lit; sourceItem: lampBox }
        }
        ShaderEffectSource { id: shot; sourceItem: big; hideSource: false; visible: false }
        ShaderEffect { id: gone; property real progress: 0; property variant src: shot; property vector2d size: Qt.vector2d(width, height); property color tint: Cute.pink; visible: progress > 0; anchors.fill: parent; fragmentShader: cover.fragmentShader }
        SequentialAnimation {
            id: flight
            PropertyAction { target: gone; property: "progress"; value: 0 }
            NumberAnimation { target: fly; property: "t"; from: 0; to: 1; duration: 420; easing.type: Easing.InOutCubic }
            ScriptAction { script: p.close() }
            PauseAnimation { duration: 500 }
            NumberAnimation { target: gone; property: "progress"; from: 0.001; to: 1; duration: 800; easing.type: Easing.InOutQuad }
            ScriptAction { script: p.flying = false }
        }
    }
}
