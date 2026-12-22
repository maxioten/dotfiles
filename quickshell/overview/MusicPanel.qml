// My music panel (Super+M, the bar's music pill): the cover in pixels with a cat DJ, big controls, lyrics with romaji.
// Everything is created when it opens and thrown away when it closes, so it costs nothing in between.
// Keys: Space play · ← → 5 seconds · ↑ ↓ previous / next · R romaji · E equalizer · Esc close.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

Scope {
    id: root
    property bool romaji: true
    property bool eqOpen: false         // equalizer instead of the lyrics
    property var picked: null           // player chosen by hand
    property string last: ""            // the one that played most recently
    readonly property string home: Quickshell.env("HOME")

    readonly property var players: Mpris.players.values.filter(p => p && p.canControl)
    // orden fijo de los chips: primero el navegador (Helium, Firefox...), despues MPD
    readonly property var orderedPlayers: {
        let l = players;
        let mpd = l.filter(p => Cute.isMpd(p));
        let others = l.filter(p => !Cute.isMpd(p)).slice().sort((a, b) => String(a.dbusName || "").localeCompare(String(b.dbusName || "")));
        return others.concat(mpd).slice(0, 3);
    }
    readonly property var player: {
        let l = players;
        // Lo que suena ahora; si nada suena, MPD (mpd-mpris); si no, el ultimo / cualquiera.
        return l.find(p => p === picked)
            || l.find(p => p.isPlaying && !Cute.isMpd(p))
            || l.find(p => p.isPlaying)
            || l.find(p => Cute.isMpd(p))
            || l.find(p => p.dbusName === last) || l.find(p => p.trackTitle)
            || l[0] || null;
    }
    readonly property bool playing: !!player && player.isPlaying
    onPlayingChanged: if (playing) last = player.dbusName

    FileView {
        id: prefs
        path: root.home + "/.local/state/cute-music.json"
        printErrors: false
        onLoaded: try { root.romaji = JSON.parse(text()).romaji !== false; } catch (e) {}
    }
    function setRomaji(on) { romaji = on; prefs.setText(JSON.stringify({ romaji: on }) + "\n"); }

    LazyLoader {
        id: loader
        active: Panels.alive("music")

        CutePanel {
            id: w
            panel: "music"
            bodyW: lines.length || root.eqOpen || !!root.player ? 800 : 380
            bodyH: 480
            onGone: Panels.gone(panel)

            readonly property var p: root.player
            readonly property string title: p ? p.trackTitle || "" : ""
            readonly property string artist: p ? p.trackArtist || "" : ""
            readonly property real length: p && p.lengthSupported ? Math.max(0, p.length) : 0
            property real pos: 0
            property var lines: []
            readonly property int now: {            // index of the line being sung
                let i = -1, t = pos + 0.15;
                while (i + 1 < lines.length && lines[i + 1].t <= t) i++;
                return i;
            }
            function mmss(s) { s = Math.max(0, Math.floor(s)); return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0"); }
            function seek(s) { if (!p || !p.canSeek) return; s = Math.max(0, length ? Math.min(length - 1, s) : s); p.position = s; pos = s; }
            function tick() { pos = p ? p.position : 0; }

            // ---- the DJ booth around it all (card coordinates)
            readonly property real cw: bodyW + 48
            property int beat: 0
            Timer { running: w.shown && root.playing; repeat: true; interval: 420; onTriggered: w.beat++ }
            scene: [
                Canvas {                                // studio wall: foam tiles, a stage floor
                    anchors.fill: parent; renderStrategy: Canvas.Immediate
                    readonly property string key: [width, height, Cute.base].join()
                    onKeyChanged: requestPaint()
                    onPaint: {
                        let g = getContext("2d"), W = width, H = height, wall = Cute.isLight ? Cute.candy("#b48ef0", 0.34) : Qt.tint("#9a6fb0", Qt.alpha(Cute.shade, 0.6)), D = 506;
                        g.clearRect(0, 0, W, H); g.fillStyle = String(wall); g.fillRect(0, 0, W, H);
                        let flat = String(wall), tile = String(Cute.isLight ? Cute.candy("#b48ef0", 0.24) : Qt.lighter(wall, 1.08));      // the two checker tones, worked out once
                        for (let y = 0, r = 0; y < D; y += 24, r++) for (let x = 0, k = 0; x < W; x += 24, k++) { g.fillStyle = (r + k) % 2 ? tile : flat; g.fillRect(x + 2, y + 2, 20, 20); }
                        g.fillStyle = String(Cute.isLight ? Cute.candy(Cute.pink, 0.55) : Cute.crust); g.fillRect(0, D, W, H - D);
                    }
                },
                Repeater {                              // light spots from the disco ball, wandering over the wall
                    model: root.playing ? 7 : 0
                    Rectangle { required property int index; readonly property real a: w.beat * 0.7 + index * 0.9; x: Math.round((w.cw * 0.5 + Math.cos(a) * w.cw * 0.42) / 6) * 6; y: Math.round((190 + Math.sin(a * 1.3) * 150) / 6) * 6; width: 12; height: 12; color: [Cute.accent, Cute.mint, Cute.butter, Cute.mauve][index % 4]; opacity: 0.35 }
                },
                Item {                                  // disco ball
                    x: 40; y: 0
                    Rectangle { x: 14; width: 4; height: 24; color: Cute.crust }
                    Canvas {
                        y: 22; width: 32; height: 32
                        readonly property int t: w.beat % 4
                        onTChanged: requestPaint()
                        onPaint: { let g = getContext("2d"); g.clearRect(0, 0, 32, 32); for (let y = 0; y < 8; y++) for (let x = 0; x < 8; x++) { if (Math.hypot(x - 3.5, y - 3.5) > 4) continue; g.fillStyle = (x + y + t) % 3 === 0 ? "#ffffff" : (x + y) % 2 ? "#cdb9f2" : "#8f7fb0"; g.fillRect(x * 4, y * 4, 4, 4); } }
                    }
                },
                Item {                                  // speaker, its cones push with the beat
                    x: 30; y: 120; width: 64; height: 132
                    PixBox { anchors.fill: parent; radius: 10; u: 4; color: Cute.shade; line: Qt.alpha(w.tint, 0.5) }
                    Repeater { model: [[32, 40, 20], [32, 96, 26]]
                        Rectangle { required property var modelData; readonly property int r: modelData[2] + (root.playing && w.beat % 2 ? 4 : 0); x: modelData[0] - r / 2; y: modelData[1] - r / 2; width: r; height: r; radius: 2; color: Cute.surface1; Rectangle { anchors.centerIn: parent; width: 8; height: 8; color: Cute.surface0 } } }
                },
                PixBox { x: 98; y: 62; width: 280; height: 210; radius: 14; u: 6; color: Cute.isLight ? "#ffb3cf" : "#ff9fbd"; line: Cute.isLight ? Cute.crust : "#3a1f2b" },        // turntable deck
                Item { x: 344; y: 80                                                                   // tone arm
                    Rectangle { width: 20; height: 20; color: Cute.surface1 }
                    Rectangle { x: 8; y: 18; width: 4; height: root.playing ? 90 : 60; color: "#e8d3de"; Behavior on height { NumberAnimation { duration: 300 } } }
                },
                Repeater { model: 3; Rectangle { required property int index; x: 112 + index * 18; y: 254; width: 10; height: 6; color: root.playing && (w.beat + index) % 3 === 0 ? Cute.mint : Cute.surface1 } },
                Item {                                  // the booth in front: lights run along it
                    y: 504; width: 428; height: 30
                    Repeater { model: 24; Rectangle { required property int index; x: 32 + index * 15; y: 8; width: 8; height: 6; color: root.playing ? [Cute.accent, Cute.butter, Cute.mint, Cute.mauve][(index + w.beat) % 4] : Cute.surface1 } }
                }
            ]
            Timer { interval: 200; repeat: true; running: w.open; triggeredOnStart: true; onTriggered: if (!bar.dragging) w.tick() }

            // lyrics: asked again when the song changes (a moment later, as title and artist arrive one by one)
            readonly property string song: artist + "\n" + title
            onReadyChanged: load()
            onSongChanged: { lines = []; wait.restart(); }
            Timer { id: wait; interval: 250; onTriggered: w.load() }
            function load() { fetch.running = false; if (title && artist) { fetch.song = song; fetch.running = true; } }
            Process {
                id: fetch
                property string song
                command: [root.home + "/.config/quickshell/.venv/bin/python", Quickshell.shellPath("lyrics.py"), w.artist, w.title, String(Math.round(w.length))]
                stdout: StdioCollector {
                    onStreamFinished: {
                        if (fetch.song !== w.song) return;
                        try { w.lines = JSON.parse(text); } catch (e) { w.lines = []; }
                    }
                }
            }

            keys.Keys.onPressed: e => {
                e.accepted = true;
                let k = Vim.key(e, false), p = w.p;
                if (k === Qt.Key_Space) { if (p) p.togglePlaying(); }
                else if (k === Qt.Key_Left) w.seek(w.pos - 5);
                else if (k === Qt.Key_Right) w.seek(w.pos + 5);
                else if (k === Qt.Key_Up) { if (p && p.canGoPrevious) p.previous(); }
                else if (k === Qt.Key_Down) { if (p && p.canGoNext) p.next(); }
                else if (k === Qt.Key_E) { Cute.click(); root.eqOpen = !root.eqOpen; }
                else if (k === Qt.Key_R) root.setRomaji(!root.romaji);
                else e.accepted = false;
            }

            // ---- left: record, song, controls
            Item {
                id: left
                width: 380; height: parent.height

                Item {
                    id: disc
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 30
                    width: 216; height: 216
                    Canvas {                        // record, slides out of its sleeve while it plays
                        id: vinyl
                        property bool turn: false
                        x: root.playing ? 74 : 34; y: 26; width: 176; height: 176
                        Behavior on x { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                        Timer { running: w.shown && root.playing; repeat: true; interval: 260; onTriggered: { vinyl.turn = !vinyl.turn; vinyl.requestPaint(); } }
                        onPaint: {
                            let g = getContext("2d"), c = 4, ink = String(Cute.crust), shine = String(Cute.surface1), groove = String(Cute.surface0), mid = String(w.tint);
                            g.clearRect(0, 0, width, height);
                            for (let y = 0; y < 44; y++)
                                for (let x = 0; x < 44; x++) {
                                    let dx = x - 21.5, dy = y - 21.5, d = Math.hypot(dx, dy);
                                    if (d > 21.8 || d < 1.6) continue;
                                    let a = Math.atan2(dy, dx) + (turn ? 0.35 : 0), s = Math.abs(Math.sin(a + 0.8)) < 0.3;
                                    g.fillStyle = d < 7 ? mid : s && Math.round(d) % 3 ? shine : Math.round(d) % 4 === 0 ? groove : ink;
                                    g.fillRect(x * c, y * c, c, c);
                                }
                        }
                    }
                    Item {                          // cover, in pixels
                        x: 12; y: 26; width: 176; height: 176
                        PixBox { anchors.fill: parent; radius: 12; color: Cute.shade }
                        Rectangle { x: 8; y: 8; width: 160; height: 160; color: Cute.surface0
                            PixSprite { anchors.centerIn: parent; visible: cover.status !== Image.Ready; art: "note"; c: 10; accent: w.tint } }
                        Image {
                            id: cover
                            x: 8; y: 8; width: 160; height: 160
                            source: w.p ? w.p.trackArtUrl || "" : ""
                            sourceSize { width: 64; height: 64 }
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true; smooth: false
                        }
                    }
                    PixSprite {                     // DJ
                        id: dj
                        property bool hop: false
                        art: "cat"; c: 4; x: 60; y: -26 + (hop ? 4 : 0); body: Cute.butter; accent: Cute.accent; look: w.look; alive: w.shown
                        mood: root.playing ? (hop ? "happy" : "awake") : "sleepy"
                        Timer { running: w.shown && root.playing; repeat: true; interval: 420; onTriggered: dj.hop = !dj.hop; onRunningChanged: dj.hop = false }
                    }

                    Repeater {                      // little notes float up while it plays
                        model: ["note", "heart", "note"]
                        PixSprite {
                            id: note
                            required property string modelData
                            required property int index
                            property real t: 0
                            visible: root.playing
                            art: modelData; c: 3; accent: [Cute.mauve, Cute.accent, Cute.peach][index]; body: Cute.accent
                            x: disc.width + 4 + index * 12 + (Math.round(t * 8) % 2) * 4
                            y: Math.round((70 - t * 90) / 4) * 4
                            opacity: t <= 0 || t >= 1 ? 0 : t > 0.75 ? 0.5 : 1
                            SequentialAnimation on t {
                                running: w.shown && root.playing; loops: Animation.Infinite
                                PauseAnimation { duration: note.index * 900 }
                                NumberAnimation { from: 0; to: 1; duration: 2700 }
                                PauseAnimation { duration: (2 - note.index) * 900 }
                            }
                        }
                    }
                }

                Column {
                    id: names
                    anchors { top: disc.bottom; topMargin: 14; horizontalCenter: parent.horizontalCenter }
                    width: 340
                    spacing: 2
                    Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: w.title || "nothing playing"; textFormat: Text.PlainText; color: Cute.text; font { family: Cute.font; pixelSize: 21 } }
                    Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: w.title ? w.artist : "put on a song you like"; textFormat: Text.PlainText; color: Cute.subtext; font { family: Cute.font; pixelSize: 15 } }
                }

                Item {
                    id: bar
                    readonly property bool dragging: barMouse.pressed
                    readonly property real part: w.length ? Math.min(1, w.pos / w.length) : 0
                    visible: !!w.p && w.length > 0
                    anchors { top: names.bottom; topMargin: 12; horizontalCenter: parent.horizontalCenter }
                    width: 320; height: 34
                    Repeater { model: 40; Rectangle { required property int index; x: index * 8; y: 6; width: 6; height: 8; color: (index + 0.5) / 40 <= bar.part ? w.tint : Cute.surface0 } }
                    PixSprite { art: "heart"; c: barMouse.containsMouse || bar.dragging ? 4 : 3; accent: Cute.accent; body: Cute.accent; x: Math.round(parent.width * bar.part - width / 2); y: 10 - height / 2 }
                    Text { y: 19; text: w.mmss(w.pos); color: Cute.subtext; font { family: Cute.font; pixelSize: 12 } }
                    Text { y: 19; anchors.right: parent.right; text: w.mmss(w.length); color: Cute.subtext; font { family: Cute.font; pixelSize: 12 } }
                    MouseArea {
                        id: barMouse
                        anchors { fill: parent; topMargin: -6; bottomMargin: 8 }
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        function at(x) { return Math.max(0, Math.min(1, x / width)) * w.length; }
                        onPressed: e => { Cute.click(); w.pos = at(e.x); }
                        onPositionChanged: e => { if (pressed) w.pos = at(e.x); }
                        onReleased: e => w.seek(at(e.x))
                    }
                }

                Row {
                    visible: !!w.p
                    anchors { top: names.bottom; topMargin: 54; horizontalCenter: parent.horizontalCenter }
                    spacing: 10
                    CuteIcon { anchors.verticalCenter: parent.verticalCenter; icon: "󰒝"; usable: !!w.p && w.p.shuffleSupported; on: usable && w.p.shuffle; onTapped: w.p.shuffle = !w.p.shuffle }
                    CuteIcon { anchors.verticalCenter: parent.verticalCenter; size: 48; icon: "󰒮"; usable: !!w.p && w.p.canGoPrevious; onTapped: w.p.previous() }
                    Item {
                        width: 64; height: 64
                        transform: Hop { press: pm.pressed }
                        PixBox { anchors.fill: parent; radius: 20; color: pm.containsMouse ? Qt.lighter(w.tint, 1.06) : w.tint }
                        PixIcon { anchors.centerIn: parent; anchors.verticalCenterOffset: pm.pressed ? 2 : 0; icon: root.playing ? "󰏤" : "󰐊"; size: 39; color: Cute.crust }
                        MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Cute.click(); w.p.togglePlaying(); } }
                    }
                    CuteIcon { anchors.verticalCenter: parent.verticalCenter; size: 48; icon: "󰒭"; usable: !!w.p && w.p.canGoNext; onTapped: w.p.next() }
                    CuteIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        usable: !!w.p && w.p.loopSupported
                        on: usable && w.p.loopState !== MprisLoopState.None
                        icon: usable && w.p.loopState === MprisLoopState.Track ? "󰑘" : "󰑖"
                        onTapped: w.p.loopState = w.p.loopState === MprisLoopState.None ? MprisLoopState.Playlist : w.p.loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None
                    }
                }
                Item {                              // nothing open: one button to fix that
                    visible: !w.p
                    anchors { top: names.bottom; topMargin: 30; horizontalCenter: parent.horizontalCenter }
                    width: spot.implicitWidth + 44; height: 48
                    transform: Hop { press: sm.pressed }
                    PixBox { anchors.fill: parent; radius: 16; color: sm.containsMouse ? Qt.lighter(w.tint, 1.06) : w.tint }
                    Text { id: spot; anchors.centerIn: parent; text: "play my music"; color: Cute.crust; font { family: Cute.font; pixelSize: 16 } }
                    MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Cute.click(); w.close(); Quickshell.execDetached(["mpc", "play"]); } }
                }

                Row {                               // bottom: which player, equalizer
                    anchors { bottom: parent.bottom; bottomMargin: 12; horizontalCenter: parent.horizontalCenter }
                    spacing: 6
                    Repeater {
                        model: root.orderedPlayers
                        CuteChip { required property var modelData; text: Cute.sourceName(modelData); on: modelData === w.p; tint: w.tint; onTapped: root.picked = modelData }
                    }
                    CuteChip { text: "equalizer"; on: root.eqOpen; tint: w.tint; onTapped: root.eqOpen = !root.eqOpen }
                }
            }

            EqPage { visible: root.eqOpen; x: 396; y: 4; width: 404; height: parent.height - 18; tint: w.tint }
            // ---- right: the DJ room. A marquee sign with the lyrics, a dance floor with a little crowd, two sweeping spotlights.
            Item {
                id: room
                visible: !root.eqOpen && !!w.p
                x: 396; y: 4
                width: 404; height: parent.height - 18
                readonly property bool go: root.playing && w.shown
                readonly property int signH: 300
                // the sign hangs on two chains
                Repeater { model: [70, 330]; Column { required property int modelData; x: modelData; y: -4; spacing: 2; Repeater { model: 2; Rectangle { width: 6; height: 4; color: Cute.subtext; opacity: 0.6 } } } }
                Item {
                    id: sign
                    width: parent.width; height: room.signH
                    PixBox { anchors.fill: parent; radius: 16; u: 6; color: Cute.mauve; line: Cute.isLight ? Cute.crust : "#3a1f2b" }
                    // bulbs all around, chasing each other with the beat
                    Repeater {
                        model: 40
                        Rectangle {
                            required property int index
                            readonly property real t: index / 40
                            readonly property real per: 2 * (sign.width + sign.height - 40)
                            readonly property real d: t * per
                            readonly property real w1: sign.width - 20
                            readonly property real h1: sign.height - 20
                            x: Math.round(d < w1 ? 10 + d : d < w1 + h1 ? 10 + w1 : d < 2 * w1 + h1 ? 10 + w1 - (d - w1 - h1) : 10) - 3
                            y: Math.round(d < w1 ? 10 : d < w1 + h1 ? 10 + (d - w1) : d < 2 * w1 + h1 ? 10 + h1 : 10 + h1 - (d - 2 * w1 - h1)) - 3
                            width: 6; height: 6
                            readonly property bool lit: room.go ? (index + w.beat) % 3 === 0 : index % 2 === 0
                            color: lit ? [Cute.butter, Cute.accent, Cute.mint, Cute.mauve][(index + w.beat) % 4] : Qt.alpha(Cute.wash, 0.15)
                        }
                    }
                    // the LED screen
                    Item {
                        id: screen
                        x: 22; y: 22; width: parent.width - 44; height: parent.height - 44
                        PixBox { anchors.fill: parent; radius: 8; u: 4; color: Cute.isLight ? Cute.surface0 : Cute.crust }
                        Canvas {                        // LED dots
                            anchors.fill: parent
                            renderStrategy: Canvas.Immediate
                            onWidthChanged: requestPaint()
                            onPaint: { let g = getContext("2d"); g.clearRect(0, 0, width, height); g.fillStyle = "rgba(255,255,255,0.045)"; for (let y = 4; y < height - 2; y += 4) for (let x = 4; x < width - 2; x += 4) g.fillRect(x, y, 2, 2); }
                        }
                        ListView {
                            id: list
                            visible: w.lines.length > 0
                            anchors { fill: parent; leftMargin: 16; rightMargin: 16; topMargin: 6; bottomMargin: 6 }
                            clip: true
                            model: w.lines
                            currentIndex: w.now
                            header: Item { height: list.height * 0.36; width: 1 }
                            footer: Item { height: list.height * 0.5; width: 1 }
                            preferredHighlightBegin: height * 0.36 - 10; preferredHighlightEnd: height * 0.36 + 46
                            highlightRangeMode: ListView.ApplyRange
                            highlightMoveDuration: 420
                            highlightFollowsCurrentItem: true
                            spacing: 6
                            cacheBuffer: 400
                            delegate: Item {
                                id: line
                                required property var modelData
                                required property int index
                                readonly property bool on: index === w.now
                                readonly property bool two: root.romaji && modelData.r !== ""
                                width: list.width; height: words.height + 10
                                opacity: on ? 1 : lm.containsMouse ? 0.85 : index < w.now ? 0.35 : 0.6
                                Behavior on opacity { NumberAnimation { duration: 250 } }
                                Column {
                                    id: words
                                    y: 5; width: parent.width
                                    spacing: 1
                                    Item {
                                        width: parent.width; height: main.height
                                        Text { visible: line.on; x: 2; y: 2; width: parent.width; wrapMode: Text.WordWrap; text: main.text; textFormat: Text.PlainText; color: Qt.darker(w.tint, 2.2); font: main.font }       // glow under the lit line
                                        Text { id: main; width: parent.width; wrapMode: Text.WordWrap; text: line.modelData.x || "♪"; textFormat: Text.PlainText; color: line.on ? w.tint : Cute.text; font { family: Cute.soft; pixelSize: line.on ? 20 : 18; weight: Font.DemiBold } }
                                    }
                                    Text { visible: line.two; width: parent.width; wrapMode: Text.WordWrap; text: line.modelData.r; textFormat: Text.PlainText; color: line.on ? Cute.pink : Cute.subtext; font { family: Cute.soft; pixelSize: 14 } }
                                }
                                MouseArea { id: lm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: w.seek(line.modelData.t) }
                            }
                        }
                        Repeater {                      // soft fade at the top and bottom of the screen
                            model: w.lines.length ? 2 : 0
                            Rectangle {
                                required property int index
                                readonly property color c: Cute.isLight ? Cute.surface0 : Cute.crust
                                x: 6; y: index ? parent.height - height - 4 : 4
                                width: parent.width - 12; height: 36
                                gradient: Gradient { GradientStop { position: index ? 1 : 0; color: c } GradientStop { position: index ? 0 : 1; color: Qt.alpha(c, 0) } }
                            }
                        }
                        // no words: a scrolling marquee
                        Item {
                            visible: !w.lines.length
                            anchors.fill: parent; clip: true
                            Text {
                                id: marquee
                                anchors.verticalCenter: parent.verticalCenter
                                text: fetch.running ? "finding the words..." : "no words for this one, just dance!"
                                color: w.tint; font { family: Cute.font; pixelSize: 31 }
                                property real off: 0
                                x: Math.round((parent.width - off) / 3) * 3
                                NumberAnimation on off { running: !w.lines.length && w.shown; from: 0; to: screen.width + marquee.implicitWidth; duration: 9000; loops: Animation.Infinite }
                            }
                        }
                        CuteChip { visible: w.lines.some(l => l.r !== ""); anchors { right: parent.right; bottom: parent.bottom; margins: 8 } text: "romaji"; on: root.romaji; tint: w.tint; onTapped: root.setRomaji(!root.romaji) }
                    }
                }
                // ---- the dance floor and the crowd
                Item {
                    id: floor
                    y: room.signH + 14; width: parent.width; height: parent.height - y
                    Repeater {                          // tiles, lighting up with the beat
                        model: 3 * 10
                        Rectangle {
                            required property int index
                            readonly property int r: Math.floor(index / 10)
                            readonly property int c: index % 10
                            readonly property real tw: 34 + r * 3
                            x: Math.round(floor.width / 2 + (c - 5) * tw + 2); y: floor.height - 76 + r * 24
                            width: tw - 4; height: 20
                            Rectangle { visible: false; width: parent.width; height: 3; color: [Cute.accent, Cute.peach, Cute.mauve, Cute.pink][(parent.c + parent.r) % 4]; opacity: 0.55 }
                            readonly property bool lit: room.go && (c * 7 + r * 3 + w.beat * 5) % 4 === 0
                            readonly property color calm: { let h = [Cute.accent, Cute.peach, Cute.mauve, Cute.pink][(c + r) % 4]; return Cute.isLight ? Cute.candy(h, 0.4) : h; }      // resting colour (not re-worked every beat)
                            color: lit ? [Cute.accent, Cute.mint, Cute.butter, Cute.mauve][(c + r + w.beat) % 4] : calm
                            opacity: lit || Cute.isLight ? 1 : 0.45
                        }
                    }
                    Repeater {                          // the little crowd: arms go up with the beat, glow sticks
                        model: 6
                        Item {
                            id: fan
                            required property int index
                            readonly property color hue: [Cute.pink, Cute.mauve, Cute.butter, Cute.accent, Cute.peach, Cute.mauve][index]
                            readonly property bool up: room.go && (w.beat + index) % 2 === 0
                            readonly property color skin: Cute.isLight ? Cute.candy(hue, 0.45) : Cute.surface1
                            x: 26 + index * 62 + (index % 2) * 8; y: floor.height - 112 + (index % 2 ? 10 : 0) - (up && index % 3 === 0 ? 4 : 0)
                            width: 28; height: 52
                            Rectangle { x: 6; y: 0; width: 16; height: 14; color: fan.skin }          // head
                            Rectangle { x: 4; y: 14; width: 20; height: 26; color: fan.hue }         // body
                            Rectangle { x: fan.up ? -2 : 0; y: fan.up ? -6 : 16; width: 4; height: fan.up ? 18 : 16; color: fan.skin }
                            Rectangle { x: fan.up ? 26 : 24; y: fan.up ? -6 : 16; width: 4; height: fan.up ? 18 : 16; color: fan.skin }
                            Rectangle { x: fan.up ? -2 : 0; y: fan.up ? -14 : 30; width: 4; height: 8; color: fan.hue; visible: fan.index % 2 === 0 }     // glow stick
                            Rectangle { x: fan.up ? 26 : 24; y: fan.up ? -14 : 30; width: 4; height: 8; color: fan.hue; visible: fan.index % 2 === 1 }
                            Rectangle { x: 6; y: 0; width: 16; height: 2; color: fan.hue; opacity: 0.9 }                   // light on the hair
                        }
                    }
                }
                // ---- two spotlights sweeping over the room (drawn small, blown up = pixels)
                Item {
                    anchors.fill: parent
                    visible: room.go
                    layer { enabled: true; smooth: false; textureSize: Qt.size(101, 116) }
                    property real sw: 0
                    SequentialAnimation on sw { running: room.go; loops: Animation.Infinite
                        NumberAnimation { to: 1; duration: 2600; easing.type: Easing.InOutSine } NumberAnimation { to: 0; duration: 2600; easing.type: Easing.InOutSine } }
                    Canvas {
                        anchors.fill: parent
                        property real sw: parent.sw
                        onSwChanged: requestPaint()
                        onPaint: {
                            let g = getContext("2d"); g.clearRect(0, 0, width, height);
                            for (let [ox, col, ph] of [[0, Cute.mauve, 0], [width, Cute.mint, 1]]) {
                                let s = ph ? 1 - sw : sw, tx = width * (0.15 + 0.7 * s), ty = height - 10;
                                g.fillStyle = String(Qt.alpha(col, 0.16));
                                g.beginPath(); g.moveTo(ox, room.signH + 6); g.lineTo(tx - 36, ty); g.lineTo(tx + 36, ty); g.closePath(); g.fill();
                            }
                        }
                    }
                }
            }
        }
    }
}
