// Super+Shift+Z: the bear's bakery. Timer = a cake in the oven, stopwatch = the kitchen clock, pomodoro = tomatoes on the shelf.
// The counting itself is in Kitchen.qml and goes on when this is closed.
import QtQuick
import Quickshell

Pop {
    id: n
    tool: "timer"
    title: "timer"
    cardWidth: 780; ears: "#c99066"
    readonly property color ink: "#3a1f2b"
    readonly property color steel: "#8fd6cf"
    property string typed: ""           // digits for a new time: 130 = 1:30
    property int beat: 0
    Timer { running: n.open; repeat: true; interval: 400; onTriggered: n.beat++ }
    Binding { target: Kitchen; property: "watching"; value: n.open }
    readonly property bool timer: Kitchen.mode === "timer"
    readonly property bool watch: Kitchen.mode === "watch"
    readonly property bool pomo: Kitchen.mode === "pomo"
    readonly property bool hot: Kitchen.active && !(pomo && Kitchen.phase > 0)
    readonly property bool ready: timer && Kitchen.ding
    readonly property real part: timer ? (ready ? 1 : 1 - Kitchen.timeLeft / Math.max(1, Kitchen.full)) : pomo ? 1 - Kitchen.pomoLeft / Math.max(1, Kitchen.phaseLen) : (Kitchen.watch % 60000) / 60000
    readonly property real typedMs: { let t = typed.padStart(6, "0"); return (Number(t.slice(0, 2)) * 3600 + Number(t.slice(2, 4)) * 60 + Number(t.slice(4))) * 1000; }
    readonly property string face_: typed ? typed.padStart(4, "0").replace(/(\d\d)(?=(\d\d)+$)/g, "$1:") : watch ? Kitchen.exact(Kitchen.watch) : Kitchen.clock(timer ? Kitchen.timeLeft : Kitchen.pomoLeft)

    function show() { typed = ""; open = true; keys.forceActiveFocus(); }
    onOpenChanged: if (!open && ready) Kitchen.reset()
    function go() { if (typed) { Kitchen.set(typedMs); typed = ""; } Kitchen.toggle(); Cute.sfx(Kitchen.active ? "on" : "off"); }
    function mode(m) { typed = ""; Kitchen.mode = m; Cute.sfx("tick"); }
    function reset() { typed = ""; Kitchen.reset(); Cute.sfx("off"); }

    Item {
        id: scene
        width: parent.width; height: 438
        readonly property int floor: 426
        Item {
            id: keys
            focus: n.open
            Keys.onPressed: e => {
                if (n.toolKey(e)) return;
                let order = ["timer", "watch", "pomo"], i = order.indexOf(Kitchen.mode);
                if (Vim.key(e, true) === Qt.Key_Escape) { if (n.typed) n.typed = ""; else n.close(); }
                else if (Vim.key(e, true) === Qt.Key_Space || Vim.key(e, true) === Qt.Key_Return || Vim.key(e, true) === Qt.Key_Enter) n.go();
                else if (Vim.key(e, true) === Qt.Key_Left) n.mode(order[(i + 2) % 3]);
                else if (Vim.key(e, true) === Qt.Key_Right) n.mode(order[(i + 1) % 3]);
                else if (Vim.key(e, true) === Qt.Key_Up && n.timer) { Kitchen.add(60000); Cute.sfx("tick"); }
                else if (Vim.key(e, true) === Qt.Key_Down && n.timer) { Kitchen.add(-60000); Cute.sfx("tick"); }
                else if (Vim.key(e, true) === Qt.Key_Backspace) n.typed = n.typed.slice(0, -1);
                else if (e.text === "r") n.reset();
                else if (e.text === "l" && n.watch) { Kitchen.lap(); Cute.sfx("tick"); }
                else if (e.text === "n" && n.pomo) { Kitchen.skip(); Cute.sfx("tick"); }
                else if (/^[0-9]$/.test(e.text) && n.timer && !Kitchen.active) { if (n.typed.length < 6 && (n.typed || e.text !== "0")) n.typed += e.text; Cute.sfx("tap"); }
                else return;
                e.accepted = true;
            }
        }

        // pans on the wall
        Rectangle { x: 14; y: 60; width: 132; height: 6; color: Qt.darker("#c99066", 1.6) }
        Repeater { model: [[28, "#ff8fb1", 34], [72, "#a3e6da", 28], [112, "#fbe5b8", 22]]; Item { required property var modelData; x: modelData[0]; y: 64; Rectangle { width: 4; height: 26; color: Cute.crust } PixBox { x: 2 - parent.modelData[2] / 2; y: 24; width: parent.modelData[2]; height: width; radius: 12; u: 4; color: parent.modelData[1]; line: Qt.darker(color, 1.9) } } }

        // the bear
        Rectangle { x: 22; y: scene.floor - 4; width: 140; height: 8; color: Qt.rgba(0.1, 0, 0.05, 0.4) }
        PixSprite {
            art: "baker"; c: 8; body: "#c99066"; accent: "#ff6f9c"; alive: n.open
            mood: n.ready ? "happy" : n.pomo && Kitchen.phase > 0 && Kitchen.active ? "sleepy" : "awake"; look: n.hot ? 1 : 0
            x: 18; y: scene.floor - height + 2 + (n.ready && n.beat % 2 ? -8 : 0); transform: Hop { press: bm.pressed; high: 10 }
            MouseArea { id: bm; anchors.fill: parent; onClicked: Cute.click() }
        }
        Item {                          // speech
            x: 8; y: 188; width: say.implicitWidth + 24; height: 32
            PixBox { anchors.fill: parent; radius: 8; u: 4; color: "#fff6fa" } Rectangle { x: 64; y: 32; width: 12; height: 4; color: "#fff6fa" } Rectangle { x: 68; y: 36; width: 4; height: 4; color: "#fff6fa" }
            Text { id: say; anchors.centerIn: parent; color: n.ink; font { family: n.theme.font; pixelSize: 12 }
                text: n.ready ? "ding! it's ready" : n.typed ? "how long?" : n.timer ? (Kitchen.active ? "smells good..." : "what shall we bake?") : n.watch ? (Kitchen.active ? "counting!" : "ready, set...") : Kitchen.phase ? (Kitchen.active ? "shh, rest time" : "time to rest") : Kitchen.active ? "stay with it!" : "tomato time?" }
        }

        // the oven
        Item {
            x: 190; y: 4; width: 316; height: 424
            Rectangle { x: 10; y: 418; width: 306; height: 10; color: Qt.rgba(0.1, 0, 0.05, 0.4) }
            Rectangle { x: 24; y: 408; width: 28; height: 14; color: Cute.crust } Rectangle { x: 264; y: 408; width: 28; height: 14; color: Cute.crust }
            PixBox { width: 316; height: 412; radius: 20; u: 4; color: n.steel; line: Qt.darker(n.steel, 2.1) }
            Rectangle { x: 16; y: 6; width: 284; height: 4; color: Qt.lighter(n.steel, 1.12) }
            PixBox { x: 18; y: 18; width: 280; height: 92; radius: 12; u: 4; color: "#24382f"; line: Qt.darker(n.steel, 2.1) }            // clock
            Text { anchors.horizontalCenter: parent.horizontalCenter; y: n.face_.length > 7 ? 38 : 30; text: n.face_; color: n.ready && n.beat % 2 ? "#4f8a68" : n.typed ? Cute.butter : "#aef2c4"; font { family: n.theme.font; pixelSize: n.face_.length > 7 ? 41 : 62 } }
            Repeater {                  // knobs: minus, start, plus
                model: [-1, 0, 1]
                Item {
                    id: knob
                    required property int modelData
                    visible: n.timer || !modelData
                    x: 158 + modelData * 100 - width / 2; y: 120; width: modelData ? 64 : 108; height: 42
                    transform: Hop { press: km.pressed; high: 4 }
                    PixBox { y: 4; width: parent.width; height: 38; radius: 10; u: 4; color: Qt.darker(n.steel, 2.1) }
                    PixBox { width: parent.width; height: 38; radius: 10; u: 4; color: knob.modelData ? "#fff6fa" : Kitchen.active ? Cute.peach : Cute.butter
                        Text { anchors.centerIn: parent; text: knob.modelData ? (knob.modelData > 0 ? "+1" : "−1") : Kitchen.active ? "pause" : "start"; color: n.ink; font { family: n.theme.font; pixelSize: 19 } } }
                    MouseArea { id: km; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (knob.modelData) { Kitchen.add(knob.modelData * 60000); Cute.sfx("tick"); } else n.go() }
                }
            }
            // door with a window
            PixBox { x: 18; y: 176; width: 280; height: 216; radius: 16; u: 4; color: Qt.darker(n.steel, 1.12); line: Qt.darker(n.steel, 2.1) }
            PixBox { x: 70; y: 186; width: 176; height: 12; radius: 6; u: 4; color: "#fff6fa"; line: Qt.darker(n.steel, 2.1) }
            Rectangle { x: 38; y: 210; width: 240; height: 166; color: Cute.crust }
            Item {
                x: 42; y: 214; width: 232; height: 158; clip: true
                Rectangle { anchors.fill: parent; color: n.hot ? (n.beat % 4 ? "#a8452f" : "#b34f33") : n.ready ? "#d98a4a" : "#4a2a30"; Behavior on color { ColorAnimation { duration: 400 } } }
                Rectangle { width: parent.width; height: 40; color: n.hot ? "#7a2d2a" : "#36202a"; opacity: 0.5 }
                Repeater { model: 4; Rectangle { required property int index; x: 20 + index * 52; y: 8; width: 36; height: 4; color: n.hot ? (n.beat % 2 === index % 2 ? "#ffcf6f" : "#ff8f4f") : "#6d4254" } }     // heating
                Repeater { model: 4; Rectangle { required property int index; x: 20 + index * 52; y: 148; width: 36; height: 4; color: n.hot ? (n.beat % 2 === index % 2 ? "#ff8f4f" : "#ffcf6f") : "#6d4254" } }
                Rectangle { y: 134; width: parent.width; height: 4; color: "#c8b8c4" } Repeater { model: 12; Rectangle { required property int index; x: 8 + index * 20; y: 130; width: 4; height: 12; color: "#9a8a96" } }

                Item {                  // timer: a cake that rises and turns golden
                    id: cake
                    visible: n.timer
                    readonly property real p: n.part
                    readonly property int tall: 4 * Math.round((18 + 34 * p) / 4)
                    readonly property color dough: Qt.tint("#fbe3a6", Qt.rgba(0.72, 0.4, 0.2, 0.15 + 0.5 * p))
                    anchors.horizontalCenter: parent.horizontalCenter; y: 130; width: 120
                    PixBox { x: 0; y: -22 - cake.tall; width: 120; height: cake.tall + 14; radius: 4 + 14 * cake.p; u: 4; color: cake.dough; line: Qt.darker(cake.dough, 1.7) }
                    Repeater { model: 4; Rectangle { required property int index; visible: cake.p > 0.2 + index * 0.18; x: 20 + index * 24; y: -14 - cake.tall + index % 2 * 8; width: 8; height: 4; color: Qt.darker(cake.dough, 1.25) } }
                    PixBox { x: -4; y: -24; width: 128; height: 24; radius: 6; u: 4; color: Cute.mauve; line: Qt.darker(Cute.mauve, 1.9) }
                    Item { visible: n.ready; y: -26 - cake.tall
                        PixBox { x: 8; y: 0; width: 104; height: 16; radius: 8; u: 4; color: "#ffc8e6" } Repeater { model: 5; Rectangle { required property int index; x: 16 + index * 20; y: 12; width: 8; height: 4 + index % 2 * 8; color: "#ffc8e6" } }
                        PixSprite { art: "heart"; c: 3; body: "#e8476f"; x: 48; y: -18 } }
                }
                Grid {                  // pomodoro: one tomato for each round
                    visible: n.pomo; columns: Math.min(4, Kitchen.plan[3]); spacing: 10
                    anchors.horizontalCenter: parent.horizontalCenter; y: 130 - height + 2
                    Repeater { model: Kitchen.plan[3]; PixSprite { required property int index; readonly property bool now_: index === Kitchen.count && Kitchen.phase === 0; art: "tomato"; c: Kitchen.plan[3] > 4 ? 4 : 5; body: index < Kitchen.count || now_ && n.part > 0.66 ? "#f2665f" : now_ && n.part > 0.33 ? "#ffb05f" : "#8fc47a"; opacity: index <= Kitchen.count || Kitchen.phase === 2 ? 1 : 0.45; transform: Translate { y: parent && now_ && Kitchen.active && n.beat % 2 ? -3 : 0 } } }
                }
                Item {                  // stopwatch: a cookie race, one round a minute
                    visible: n.watch; anchors.centerIn: parent; width: 1; height: 1
                    PixBox { x: -72; y: -78; width: 144; height: 144; radius: 60; u: 4; color: "#fff6fa"; line: Cute.crust }
                    Repeater { model: 12; Rectangle { required property int index; readonly property real a: index / 12 * 2 * Math.PI; x: Math.round(Math.sin(a) * 56 / 4) * 4 - 2; y: Math.round(-Math.cos(a) * 56 / 4) * 4 - 8; width: index % 3 ? 4 : 8; height: width; color: n.part * 12 >= index && Kitchen.watch ? Cute.accent : "#d9c3ce" } }
                    Repeater { model: 9; Rectangle { required property int index; readonly property real a: n.part * 2 * Math.PI; readonly property int r: index * 5; x: Math.round(Math.sin(a) * r / 4) * 4 - 2; y: Math.round(-Math.cos(a) * r / 4) * 4 - 8; width: 4; height: 4; color: Cute.crust } }
                    Rectangle { x: -4; y: -10; width: 8; height: 8; color: Cute.accent }
                }
            }
            Rectangle { x: 54; y: 222; width: 8; height: 48; color: "#ffffff"; opacity: 0.16 } Rectangle { x: 66; y: 222; width: 4; height: 32; color: "#ffffff"; opacity: 0.16 }
            Repeater { model: n.hot || n.ready ? 5 : 0; Rectangle { required property int index; readonly property int t: (n.beat + index * 3) % 8; x: 90 + index * 34 + (t % 2 ? 4 : 0); y: -6 - t * 6; width: 8; height: 8; color: "#fff6fa"; opacity: 0.45 - t * 0.05 } }       // steam
        }

        // recipe card
        Item {
            x: 530; y: 18; width: 214; height: 340
            Rectangle { x: 6; y: 6; width: parent.width; height: parent.height; color: Qt.rgba(0.1, 0, 0.05, 0.4) }
            Rectangle { anchors.fill: parent; color: "#fff6fa" } Rectangle { width: parent.width; height: 40; color: n.timer ? Cute.peach : n.watch ? Cute.mint : Cute.accent }
            PixBox { x: 84; y: -10; width: 48; height: 18; radius: 6; u: 3; color: Cute.mauve }
            Text { x: 14; y: 12; text: n.timer ? "bake for" : n.watch ? "rounds" : "tomato plan"; color: n.ink; font { family: n.theme.font; pixelSize: 19 } }
            Grid {
                visible: n.timer; x: 14; y: 54; columns: 2; spacing: 10
                Repeater {
                    model: [1, 3, 5, 10, 15, 25, 45, 60]
                    Item { id: pre; required property int modelData; readonly property bool on: Kitchen.full === modelData * 60000; width: 88; height: 48
                        transform: Hop { press: rm.pressed; high: 4 }
                        PixBox { anchors.fill: parent; radius: 8; u: 4; color: pre.on ? Cute.butter : rm.containsMouse ? "#ffe3ee" : "#f3e2ea" }
                        Text { anchors.centerIn: parent; text: pre.modelData + " min"; color: n.ink; font { family: n.theme.font; pixelSize: 15 } }
                        MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { n.typed = ""; Kitchen.set(pre.modelData * 60000); n.go(); } } }
                }
            }
            Text { visible: n.timer; x: 14; y: 292; width: 190; wrapMode: Text.Wrap; text: "or type it: 130 is 1 minute 30"; color: Qt.alpha(n.ink, 0.6); font { family: n.theme.font; pixelSize: 12 } }
            ListView {
                visible: n.watch; x: 10; y: 48; width: 196; height: 282; clip: true; model: Kitchen.laps.length; boundsBehavior: Flickable.StopAtBounds
                delegate: Item { required property int index; width: 196; height: 30
                    readonly property real at: Kitchen.laps[index] || 0
                    Text { x: 4; y: 8; text: Kitchen.laps.length - parent.index; color: Qt.alpha(n.ink, 0.5); font { family: n.theme.font; pixelSize: 12 } }
                    Text { x: 34; y: 5; text: "+" + Kitchen.exact(parent.at - (Kitchen.laps[parent.index + 1] || 0)); color: "#c23c66"; font { family: n.theme.font; pixelSize: 15 } }
                    Text { anchors.right: parent.right; anchors.rightMargin: 6; y: 8; text: Kitchen.exact(parent.at); color: Qt.alpha(n.ink, 0.6); font { family: n.theme.font; pixelSize: 12 } } }
            }
            Text { visible: n.watch && !Kitchen.laps.length; x: 14; y: 54; width: 190; wrapMode: Text.Wrap; text: "press L to write down a round"; color: Qt.alpha(n.ink, 0.6); font { family: n.theme.font; pixelSize: 15 } }
            Column {
                visible: n.pomo; x: 14; y: 54; spacing: 12
                Repeater {
                    model: ["work", "short rest", "long rest", "tomatoes"]
                    Item { id: row; required property string modelData; required property int index; width: 186; height: 54
                        Text { y: 2; text: row.modelData + (index < 3 ? " (min)" : ""); color: Qt.alpha(n.ink, 0.6); font { family: n.theme.font; pixelSize: 12 } }
                        Rectangle { visible: row.index === Kitchen.phase; x: -8; y: 22; width: 4; height: 24; color: Cute.accent }
                        Text { y: 20; text: Kitchen.plan[row.index]; color: n.ink; font { family: n.theme.font; pixelSize: 25 } }
                        Repeater { model: [-1, 1]; PixBox { required property int modelData; x: modelData < 0 ? 106 : 148; y: 18; width: 36; height: 30; radius: 8; u: 4; color: pm2.containsMouse ? Cute.butter : "#f3e2ea"; Text { anchors.centerIn: parent; text: parent.modelData < 0 ? "−" : "+"; color: n.ink; font { family: n.theme.font; pixelSize: 19 } }
                            MouseArea { id: pm2; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Kitchen.setPlan(row.index, parent.modelData * (row.index === 0 ? 5 : 1)); Cute.sfx("tick"); } } } } }
                }
            }
        }
        Row {
            x: 530; y: 384; spacing: 8
            CuteChip { text: "reset"; onTapped: n.reset() }
            CuteChip { visible: n.watch; text: "lap"; on: true; tint: Cute.mint; onTapped: Kitchen.lap() }
            CuteChip { visible: n.pomo; text: "next part"; on: true; tint: Cute.mint; onTapped: Kitchen.skip() }
        }
    }
    Item {
        width: parent.width; height: 28
        Row { spacing: 8; Repeater { model: [["timer", "timer"], ["watch", "stopwatch"], ["pomo", "pomodoro"]]; CuteChip { required property var modelData; text: modelData[1]; on: Kitchen.mode === modelData[0]; tint: Cute.butter; onTapped: n.mode(modelData[0]) } } }
        Text { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: "Space start    " + (n.timer ? "type a time    ↑↓ a minute    " : n.watch ? "L lap    " : "N next part    ") + "R reset    ←→ switch"; color: Qt.alpha(n.theme.cText, 0.7); font { family: n.theme.font; pixelSize: 12 } }
    }

    back: [
        Canvas {                        // bakery wall, warm wooden floor
            readonly property bool lit: Cute.isLight; onLitChanged: requestPaint()      // repaint on light/dark switch
            anchors.fill: parent; renderStrategy: Canvas.Immediate
            onPaint: {
                let g = getContext("2d"), W = width, H = height, D = 53 + 372, wall = Cute.isLight ? Cute.candy("#ff7fa0", 0.36) : Qt.tint("#c98a5a", Qt.alpha(Cute.shade, 0.6)), wood = Cute.isLight ? Cute.floorLight : Qt.tint(Cute.peach, Qt.alpha(Cute.shade, 0.62)); g.clearRect(0, 0, W, H);      // light: strawberry brick, apricot floor (was beige)
                g.fillStyle = String(wall); g.fillRect(0, 0, W, D);
                g.fillStyle = String(Qt.lighter(wall, 1.12)); for (let y = 0, r = 0; y < D; y += 24, r++) { g.fillRect(0, y, W, 3); for (let x = r % 2 * 32; x < W; x += 64) g.fillRect(x, y, 3, 24); }
                g.fillStyle = String(wood); g.fillRect(0, D, W, H - D); g.fillStyle = String(Qt.lighter(wood, 1.2)); g.fillRect(0, D, W, 4);
                g.fillStyle = String(Qt.darker(wood, 1.16)); for (let y = D + 28, r = 0; y < H; y += 28, r++) { g.fillRect(0, y, W, 3); for (let x = 60 + r % 2 * 90; x < W; x += 180) g.fillRect(x, y - 28, 3, 28); }
                for (let j = 0; j < 6; j++) { let k = Math.round(6 - Math.sqrt(36 - (5.5 - j) * (5.5 - j))) * 4; for (let y of [j * 4, H - 4 - j * 4]) { g.clearRect(0, y, k, 4); g.clearRect(W - k, y, k, 4); } }
            }
        }
    ]
}
