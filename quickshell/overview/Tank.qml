// Super+Shift+M: the computer as an aquarium. The water stands as high as the memory in use, every fish is a program: big = lots of
// memory, fast = lots of processor. Numbers come from tank.py, which only runs while this is open.
import QtQuick
import Quickshell
import Quickshell.Io

Pop {
    id: n
    tool: "system"; sign: Cute.crust
    title: "system"
    cardWidth: 920; ears: "#9fd0f5"
    readonly property color ink: "#3a1f2b"
    property var d: ({ cpu: 0, cores: 16, temp: 0, mem: 0, memTotal: 1, swap: 0, gpu: -1, nv: "", down: 0, up: 0, disk: 0, diskTotal: 1, count: 0, apps: [] })
    property var hist: []
    property int ping: -1
    property string cur: ""
    property bool flat: false
    property real sway: 0
    property int beat: 0
    property var swim: ({})             // how far each fish has come
    property var clients: []
    property string said: ""
    Timer { running: n.open; repeat: true; interval: 400; onTriggered: n.beat++ }
    Timer {
        running: n.open; repeat: true; interval: 50
        onTriggered: { n.sway += 0.05; let s = n.swim; for (let a of n.d.apps) s[a.name] = (s[a.name] ?? n.hash(a.name) % 1000 / 10) + 0.28 + Math.min(4, Math.sqrt(a.cpu) * 0.5); n.swimChanged(); }
    }
    readonly property var app: d.apps.find(a => a.name === cur) ?? null
    readonly property var windows: app ? clients.filter(c => app.pids.includes(c.pid)) : []
    readonly property var nice: ({ qs: "my panels", quickshell: "quickshell", Hyprland: "window manager", "pipewire-pulse": "sound", pipewire: "sound (pipewire)", "zen-bin": "zen browser", zen: "zen browser", spotify: "spotify", claude: "claude", ski: "serpantinum helper", "Xwayland": "older apps (xwayland)" })
    function called(a) { return nice[a] || a; }
    function hash(s) { let h = 7; for (let c of s) h = (h * 31 + c.charCodeAt(0)) % 99991; return h; }
    function size(b) { return b >= 1e12 ? (b / 1e12).toFixed(1) + " TB" : b >= 1e9 ? (b / 1e9).toFixed(b < 1e10 ? 1 : 0) + " GB" : b >= 1e6 ? Math.round(b / 1e6) + " MB" : Math.round(b / 1e3) + " KB"; }
    function show() { cur = ""; hist = []; swim = ({}); said = ""; open = true; keys.forceActiveFocus(); }
    function choose(i) { if (d.apps.length) { cur = d.apps[(i + d.apps.length) % d.apps.length].name; said = ""; Cute.sfx("tick"); } }
    function letGo() {                  // ask the program's windows to close, like pressing their close button
        if (!windows.length) return;
        for (let w of windows) Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.window.close({ window = \"address:" + w.address + "\" })"]);
        said = "asked it to close"; Cute.sfx("ok"); soon.restart();
    }
    Timer { id: soon; interval: 900; onTriggered: look.running = true }
    Process {
        running: n.open
        command: ["python3", Quickshell.shellPath("tank.py")]
        stdout: SplitParser { onRead: line => { try { n.d = JSON.parse(line); n.hist = n.hist.concat([n.d.cpu]).slice(-40); if (!n.cur && n.d.apps.length) n.cur = n.d.apps[0].name; } catch (e) {} } }
    }
    Process { id: look; running: n.open; command: ["hyprctl", "clients", "-j"]; stdout: StdioCollector { onStreamFinished: { try { n.clients = JSON.parse(text).map(c => ({ pid: c.pid, address: c.address, title: c.title })); } catch (e) {} } } }
    Timer { running: n.open; repeat: true; interval: 3000; triggeredOnStart: true; onTriggered: { look.running = true; pinger.running = true; } }
    Process { id: pinger; command: [Quickshell.env("HOME") + "/.local/bin/ping-ms"]; stdout: StdioCollector { onStreamFinished: { let v = parseInt(text); n.ping = isNaN(v) ? -1 : v; } } }

    Item {
        id: scene
        width: parent.width; height: 456
        Item {
            id: keys
            focus: n.open
            Keys.onPressed: e => {
                if (n.toolKey(e)) return;
                let i = n.d.apps.findIndex(a => a.name === n.cur);
                if (Vim.key(e, false) === Qt.Key_Escape) n.close();
                else if (Vim.key(e, false) === Qt.Key_Left || Vim.key(e, false) === Qt.Key_Up) n.choose(i - 1);
                else if (Vim.key(e, false) === Qt.Key_Right || Vim.key(e, false) === Qt.Key_Down) n.choose(i + 1);
                else return;
                e.accepted = true;
            }
        }

        // the tank
        Item {
            id: tank
            x: 0; y: 6; width: 610; height: 426
            readonly property real fill: n.d.mem / n.d.memTotal
            property real level: 18 + (1 - fill) * 330          // y of the water
            Behavior on level { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
            Rectangle { x: -18; y: 416; width: 646; height: 14; color: Qt.darker("#c99066", 1.5) } Rectangle { x: -18; y: 416; width: 646; height: 4; color: "#a8764f" }
            Rectangle { width: parent.width; height: 416; color: Cute.isLight ? "#cfe6fd" : "#22304f"; opacity: Cute.isLight ? 1 : 0.75 }      // air above the water
            Item {
                x: 6; y: 6; width: 598; height: 404; clip: true
                Rectangle { y: tank.level; width: parent.width; height: 404; color: "#3f86c4" }
                Repeater { model: 4; Rectangle { required property int index; y: tank.level + 60 + index * 80; width: 598; height: 400; color: "#1f4f8f"; opacity: 0.22 } }
                Repeater { model: 5; Rectangle { required property int index; x: 40 + index * 124 + Math.round(Math.sin(n.sway * 0.4 + index) * 3) * 4; y: tank.level; width: 36; height: 360; color: "#ffffff"; opacity: 0.05 } }      // light
                Repeater { model: 25; Rectangle { required property int index; readonly property int up: Math.round(Math.sin(n.sway * 1.6 + index * 0.8)) * 4; x: index * 24; y: tank.level - 4 + up; width: 24; height: 8; color: "#a9dcf5" } }
                // sand, weeds, treasure
                Repeater { model: 25; Rectangle { required property int index; readonly property int h: 28 + Math.round(Math.sin(index * 0.7) * 2) * 4; x: index * 24; y: 404 - h; width: 24; height: h; color: "#e8c98f"; Rectangle { width: 24; height: 4; color: "#f6dfae" } Rectangle { visible: parent.index % 3 === 0; x: 8; y: 14; width: 4; height: 4; color: "#c9a46a" } } }
                Repeater { model: [[14, 8], [66, 6], [322, 6], [520, 9], [562, 6]]; PixSprite { required property var modelData; required property int index; art: "weed"; c: modelData[1]; body: index % 2 ? "#4fb58a" : "#6fc97a"; x: modelData[0] + Math.round(Math.sin(n.sway + index * 2)) * 4; y: 382 - height } }
                PixSprite { id: chest; art: "chest"; c: 5; body: "#a8703f"; x: 410; y: 388 - height }
                Repeater {              // bubbles: more work, more bubbles
                    model: Math.min(24, 2 + Math.round(n.d.cpu * 40))
                    Rectangle { required property int index; readonly property real t: (n.sway * (0.10 + index % 5 * 0.02) + index * 0.37) % 1; readonly property real from: chest.y - 4; visible: y > tank.level + 4; x: 430 + (index * 13 % 40) - 10 + Math.round(Math.sin(n.sway * 2 + index)) * 4; y: Math.round((from - t * (from - tank.level)) / 4) * 4; width: index % 3 ? 4 : 8; height: width; color: "#d8f2ff"; opacity: 0.75 }
                }
                PixSprite { art: "axo"; c: 6; body: "#ffc8e6"; accent: "#ff6f9c"; alive: n.open; mood: n.d.cpu > 0.75 || n.d.temp > 85 ? "sleepy" : n.said ? "happy" : "awake"; look: -1; x: 186; y: 392 - height + (n.beat % 6 === 0 ? -4 : 0); transform: Hop { press: axm.pressed; high: 14 } MouseArea { id: axm; anchors.fill: parent; onClicked: Cute.click() } }

                Repeater {
                    model: n.d.apps.length
                    Item {
                        id: fish
                        required property int index
                        readonly property var a: n.d.apps[index] || ({ name: "", mem: 0, cpu: 0 })
                        readonly property real mb: a.mem / 1e6
                        readonly property bool on: a.name === n.cur
                        readonly property string art: mb > 450 ? "whale" : mb > 160 ? "puff" : "fishy"
                        readonly property int c: mb > 2500 ? 10 : mb > 1200 ? 8 : mb > 700 ? 6 : mb > 450 ? 5 : mb > 280 ? 5 : mb > 160 ? 4 : mb > 60 ? 4 : 3
                        readonly property real room: 598 - body_.width - 20
                        readonly property real go: ((n.swim[a.name] ?? 0) * 2) % (2 * room)
                        readonly property bool back: go > room
                        readonly property real deep: 366 - tank.level - body_.height - 30
                        x: 10 + Math.round((back ? 2 * room - go : go) / 2) * 2
                        y: tank.level + 18 + Math.max(0, deep) * (((index * 5 + 2) % 11) / 10) + Math.round(Math.sin(n.sway * 1.4 + index * 1.7)) * 4
                        width: body_.width; height: body_.height; z: on ? 5 : 0
                        PixSprite { id: body_; art: fish.art; c: fish.c; body: fish.art === "whale" ? ["#8f9fe8", "#b48cf0", "#f09ac0"][n.hash(fish.a.name) % 3] : ["#ffb05f", "#ff8fb1", "#fbe3a6", "#a3e6da", "#dcbdff"][n.hash(fish.a.name) % 5]; accent: fish.art === "puff" ? "#ff8f6f" : "#ff6f9c"; transform: Scale { origin.x: body_.width / 2; xScale: fish.back ? -1 : 1 } }
                        Rectangle { visible: fish.on || fm.containsMouse || fish.mb > 500; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height + 3; width: tag.implicitWidth + 10; height: 17; color: fish.on ? "#fff6fa" : Qt.rgba(0.07, 0.1, 0.22, 0.65); Text { id: tag; anchors.centerIn: parent; text: n.called(fish.a.name); textFormat: Text.PlainText; color: fish.on ? n.ink : "#e8f4ff"; font { family: n.theme.font; pixelSize: 12 } } }
                        MouseArea { id: fm; anchors { fill: parent; margins: -6 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { n.cur = fish.a.name; n.said = ""; Cute.click(); } }
                    }
                }
                // thermometer on the glass
                Item {
                    x: 562; y: 22; width: 24; height: 176
                    readonly property real p: Math.max(0.05, Math.min(1, (n.d.temp - 25) / 75))
                    PixBox { x: 4; width: 16; height: 160; radius: 8; u: 4; color: "#fff6fa"; line: Cute.crust } PixBox { y: 148; width: 24; height: 24; radius: 12; u: 4; color: "#e8476f"; line: Cute.crust }
                    Rectangle { x: 8; width: 8; height: Math.round(140 * parent.p / 4) * 4; y: 152 - height; color: n.d.temp > 80 ? "#e8476f" : n.d.temp > 60 ? "#ff9f5f" : "#4fb58a" }
                    Rectangle { x: -38; y: 60; width: 38; height: 20; color: Qt.rgba(0.07, 0.1, 0.22, 0.65) } Text { x: -34; y: 62; text: Math.round(n.d.temp) + "°C"; color: "#fff6fa"; font { family: n.theme.font; pixelSize: 15 } }
                }
                Rectangle { x: 8; y: Math.max(4, tank.level - 30); width: water.implicitWidth + 14; height: 20; color: Qt.rgba(0.07, 0.1, 0.22, 0.65); Text { id: water; anchors.centerIn: parent; text: "memory " + n.size(n.d.mem) + " of " + n.size(n.d.memTotal) + (n.d.swap > 2e8 ? "  + " + n.size(n.d.swap) + " swap" : ""); color: "#e8f4ff"; font { family: n.theme.font; pixelSize: 12 } } }
            }
            Rectangle { width: parent.width; height: 6; color: "#c8e4f5" } Rectangle { width: 6; height: 416; color: "#c8e4f5" } Rectangle { x: 604; width: 6; height: 416; color: "#c8e4f5" } Rectangle { y: 410; width: parent.width; height: 6; color: "#c8e4f5" }
            Rectangle { x: 20; y: 20; width: 6; height: 90; color: "#ffffff"; opacity: 0.35 } Rectangle { x: 32; y: 20; width: 4; height: 50; color: "#ffffff"; opacity: 0.35 }
        }

        // the keeper's board
        Item {
            x: 632; y: 0; width: 252; height: 434
            Rectangle { x: 6; y: 6; width: 252; height: 434; color: Qt.rgba(0.1, 0, 0.05, 0.35) }
            PixBox { anchors.fill: parent; radius: 12; u: 4; color: "#a8764f"; line: Qt.darker("#a8764f", 1.7) }
            Rectangle { x: 12; y: 14; width: 228; height: 258; color: "#fff6fa" }
            PixBox { x: 98; y: -6; width: 56; height: 24; radius: 8; u: 4; color: Cute.mauve; line: Qt.darker(Cute.mauve, 1.9) }
            Column {
                x: 24; y: 30; spacing: 9
                Repeater {
                    model: [
                        { k: "processor", v: n.d.cpu, t: Math.round(n.d.cpu * 100) + "%", c: "#ff8fb1" },
                        { k: "graphics", v: Math.max(0, n.d.gpu), t: n.d.gpu < 0 ? "?" : Math.round(n.d.gpu * 100) + "%", c: "#b48cf0" },
                        { k: "disk", v: n.d.disk / n.d.diskTotal, t: n.size(n.d.diskTotal - n.d.disk) + " free", c: "#e0a030" }
                    ]
                    Item { required property var modelData; width: 204; height: 32
                        Text { text: modelData.k; color: Qt.alpha(n.ink, 0.65); font { family: n.theme.font; pixelSize: 12 } } Text { anchors.right: parent.right; y: -2; text: modelData.t; color: n.ink; font { family: n.theme.font; pixelSize: 15 } }
                        Rectangle { y: 19; width: 204; height: 12; color: "#f0dde6" } Rectangle { y: 19; width: Math.round(204 * Math.min(1, modelData.v) / 4) * 4; height: 12; color: modelData.v > 0.9 ? "#e8476f" : modelData.c } }
                }
                Item { width: 204; height: 50           // the last minute of work
                    Rectangle { anchors.fill: parent; color: "#f7e8ef" } Repeater { model: 40; Rectangle { required property int index; readonly property real v: n.hist[index - 40 + n.hist.length] ?? 0; x: index * 5 + 2; height: Math.max(2, Math.round(v * 46 / 2) * 2); y: 50 - height; width: 4; color: "#ff8fb1" } }
                    Text { x: 6; y: 3; text: "last minute"; color: Qt.alpha(n.ink, 0.45); font { family: n.theme.font; pixelSize: 12 } } }
                Text { text: "down " + n.size(n.d.down) + "/s    up " + n.size(n.d.up) + "/s"; color: n.ink; font { family: n.theme.font; pixelSize: 12 } }
                Text { text: (n.ping < 0 ? "no answer from the internet" : "ping " + n.ping + " ms") + (n.d.nv ? "    nvidia " + (n.d.nv === "suspended" ? "asleep" : "awake") : ""); color: n.ink; font { family: n.theme.font; pixelSize: 12 } }
            }
            Rectangle { x: 12; y: 284; width: 228; height: 136; color: Cute.butter }
            Item {
                visible: !!n.app; x: 24; y: 294; width: 204; height: 120
                Text { width: 204; elide: Text.ElideRight; text: n.app ? n.called(n.app.name) : ""; textFormat: Text.PlainText; color: n.ink; font { family: n.theme.font; pixelSize: 19 } }
                Text { y: 26; text: n.app ? n.size(n.app.mem) + " memory" : ""; color: n.ink; font { family: n.theme.font; pixelSize: 15 } }
                Text { y: 46; width: 204; elide: Text.ElideRight; text: n.said || (n.app ? (n.app.cpu / n.d.cores).toFixed(1) + "% work    " + n.app.pids.length + (n.app.pids.length === 1 ? " part" : " parts") : ""); color: Qt.alpha(n.ink, 0.65); font { family: n.theme.font; pixelSize: 12 } }
                Item {                  // hold it, so a slip of the mouse closes nothing
                    visible: n.windows.length > 0; y: 72; width: 204; height: 36
                    PixBox { anchors.fill: parent; radius: 8; u: 4; color: "#ffe9a8"; line: Qt.darker(Cute.butter, 1.5) } Rectangle { x: 4; y: 4; width: 196 * net.t; height: 28; color: Cute.accent }
                    Text { anchors.centerIn: parent; text: "hold to close it"; color: n.ink; font { family: n.theme.font; pixelSize: 15 } }
                    NumberAnimation { id: net; property real t: 0; target: net; property: "t"; from: 0; to: 1; duration: 750; onFinished: { n.letGo(); t = 0; } }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onPressed: net.restart(); onReleased: { if (net.running) { net.stop(); net.t = 0; } } onCanceled: { net.stop(); net.t = 0; } }
                }
                Text { visible: !n.windows.length; y: 76; width: 204; wrapMode: Text.Wrap; text: "works in the background"; color: Qt.alpha(n.ink, 0.5); font { family: n.theme.font; pixelSize: 12 } }
            }
        }
    }
    Text { width: parent.width; elide: Text.ElideRight; text: "every fish is a program: big = much memory, quick = hard at work    click or ←→ to meet one    Tab next tool"; color: Qt.alpha(n.theme.cText, 0.7); font { family: n.theme.font; pixelSize: 12 } }

    back: [
        Canvas {                        // a calm blue room with bubbles on the wallpaper
            readonly property bool lit: Cute.isLight; onLitChanged: requestPaint()      // repaint on light/dark switch
            anchors.fill: parent; renderStrategy: Canvas.Immediate
            onPaint: {
                let g = getContext("2d"), W = width, H = height, D = 53 + 426, wall = Cute.isLight ? Cute.candy("#5a92ec", 0.36) : Qt.tint("#5f7fc0", Qt.alpha(Cute.shade, 0.62)); g.clearRect(0, 0, W, H);      // light: clear sky blue (was slate)
                g.fillStyle = String(wall); g.fillRect(0, 0, W, H); g.fillStyle = String(Qt.lighter(wall, 1.14));
                for (let i = 0; i < 46; i++) { let x = i * 137 % W, y = i * 89 % D, s = 8 + i % 3 * 8; g.fillRect(x + 4, y, s, 4); g.fillRect(x + 4, y + s + 4, s, 4); g.fillRect(x, y + 4, 4, s); g.fillRect(x + s + 4, y + 4, 4, s); }
                g.fillStyle = String(Cute.isLight ? Cute.floorLight : Qt.tint("#a8764f", Qt.alpha(Cute.shade, 0.55))); g.fillRect(0, D, W, H - D);
                for (let j = 0; j < 6; j++) { let k = Math.round(6 - Math.sqrt(36 - (5.5 - j) * (5.5 - j))) * 4; for (let y of [j * 4, H - 4 - j * 4]) { g.clearRect(0, y, k, 4); g.clearRect(W - k, y, k, 4); } }
            }
        }
    ]
}
