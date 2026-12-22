// Super+J: a little typewriter. Type, Enter saves it as a note in Serpantinum's Notes panel (through ~/.local/bin/quick-note)
// and the sheet flies off as a paper plane. Shift+Enter starts a new line, Esc closes (what you typed stays for next time).
import QtQuick
import Quickshell
import Quickshell.Io
import "pixelui" // PIXEL

Pop {
    id: n
    title: "quick note"
    cardWidth: 620; ears: Cute.butter
    visible: open || fade > 0 || flight.running     // until the plane has left the screen
    property bool gone: false                       // the sheet has been sent
    property string hit: ""                         // the key that is down right now
    property int count: 0                           // letters so far, so we can see when one is added
    property int beat: 0
    property int idle: 0
    Timer { running: n.open; repeat: true; interval: 450; onTriggered: { n.beat++; n.idle++; } }
    Timer { id: let_go; interval: 110; onTriggered: n.hit = "" }
    function struck() {                             // text changed: press the same key on the typewriter
        let l = input.length, more = l > count; count = l; idle = 0; if (!open || !l) return;
        hit = more ? (input.text[input.cursorPosition - 1] || " ").toLowerCase() : "back"; let_go.restart(); hop.go();
    }
    readonly property int hour: new Date().getHours()
    readonly property var sky: hour < 5 || hour >= 19 ? ["#1f1a3d", "#2d2552"] : hour < 7 || hour >= 17 ? ["#c96f9a", "#ffb08a"] : ["#7fb7ee", "#bfe0fa"]
    readonly property color desk: Cute.isLight ? Cute.floorLight : Qt.tint(Cute.peach, Qt.alpha(Cute.shade, 0.58))
    readonly property color body: Cute.mint
    property int mood: 0
    property string state_: ""          // "" | saved | failed
    property string err: ""
    readonly property bool keep: input.text !== "" || saver.running      // half-typed: stay loaded
    property alias line: input
    function show() { state_ = ""; gone = false; mood++; count = input.length; idle = 0; open = true; input.forceActiveFocus(); }
    function save() {
        if (!input.text.trim() || saver.running || gone) return;
        saver.command = [Quickshell.env("HOME") + "/.local/bin/quick-note", input.text];
        saver.running = true;
    }
    Process {
        id: saver
        stderr: StdioCollector { onStreamFinished: n.err = text.trim() }
        onExited: code => {
            if (code !== 0) { n.state_ = "failed"; return; }            // keeps the text, so nothing is lost
            n.state_ = "saved"; n.gone = true;
            let q = sheet.mapToItem(fly.parent, sheet.width / 2, sheet.height / 2); fly.x0 = q.x; fly.y0 = q.y; flight.restart();
            input.text = ""; bye.restart(); Cute.sfx("ok");
        }
    }
    Timer { id: bye; interval: 420; onTriggered: n.close() }

    Item {
        id: scene
        width: parent.width; height: 386
        readonly property int floor: 338            // where things stand on the desk

        // a lamp over the chick, a warm mug
        Rectangle { x: 532; y: -53; width: 4; height: 75; color: Cute.crust }
        Repeater { model: 9; Rectangle { required property int index; x: 534 - width / 2; y: 46 + index * 32; width: 44 + index * 11; height: 32; color: Cute.butter; opacity: 0.085 } }
        PixSprite { art: "shade"; c: 4; body: Cute.accent; x: 510; y: 20 }
        PixSprite { id: mug; art: "mug"; c: 4; body: Cute.pink; accent: Cute.accent; x: 20; y: scene.floor - height + 14 }
        Repeater { model: 3; Rectangle { required property int index; readonly property int t: (n.beat + index * 2) % 6; x: 28 + index * 8 + (t % 2 ? 2 : -2); y: mug.y - 8 - t * 5; width: 4; height: 4; color: "#fff6fa"; opacity: 0.5 - t * 0.08 } }

        // left: a window that knows what time it is
        Item {
            x: -2; y: 6; width: 92; height: 112
            Rectangle { anchors.fill: parent; color: n.desk }
            Rectangle { x: 6; y: 6; width: 80; height: 100; color: n.sky[0] }
            Rectangle { x: 6; y: 62; width: 80; height: 44; color: n.sky[1] }
            Repeater { model: [[16, 18], [66, 30], [28, 46], [54, 14], [74, 54], [20, 70]]; Rectangle { required property var modelData; required property int index; visible: n.hour < 5 || n.hour >= 19; x: modelData[0]; y: modelData[1]; width: 3; height: 3; color: (n.beat + index) % 5 ? Cute.butter : "#ffffff"; opacity: (n.beat + index) % 5 ? 0.6 : 1 } }
            PixSprite { visible: n.hour >= 5 && n.hour < 19; art: "cloud"; c: 2; x: 16 + n.beat % 60; y: 16; width: Math.min(implicitWidth || 26, 86 - x); clip: true }
            Repeater { model: [[6, 22], [20, 34], [36, 18], [52, 40], [70, 26]]; Rectangle { required property var modelData; x: modelData[0]; y: 106 - modelData[1]; width: 16; height: modelData[1]; color: Qt.darker(n.sky[0], 1.5) } }
            Rectangle { x: 44; y: 6; width: 4; height: 100; color: n.desk }
            Rectangle { x: 6; y: 54; width: 80; height: 4; color: n.desk }
            Rectangle { x: -6; y: 108; width: 104; height: 8; color: Qt.lighter(n.desk, 1.2) }
        }
        PixSprite {
            id: chick
            art: "chick"; c: 4; body: "#fbe3a6"; accent: "#ff9f6b"; alive: n.open; look: -1
            mood: n.state_ === "saved" ? "happy" : n.idle > 20 ? "sleepy" : "awake"
            x: 506; y: scene.floor - height + 14
            transform: Hop { id: hop; high: 8 }
        }

        // the sheet comes up out of the roller, one line at a time
        Item {
            x: 0; y: -10; width: parent.width; height: 208; clip: true
            Rectangle {
                id: sheet
                property int shake: n.hit ? 2 : 0
                width: 372; height: Math.min(206, Math.max(96, words.height + 54))
                x: (parent.width - width) / 2 + Math.round((0.5 - input.cursorRectangle.x / input.width) * 56 / 4) * 4       // the carriage moves as you type
                y: n.gone ? -height - 10 : parent.height - height + shake
                Behavior on x { NumberAnimation { duration: 70 } }
                Behavior on height { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                Behavior on y { enabled: n.gone; NumberAnimation { duration: 130; easing.type: Easing.InQuad } }
                color: "#fff6fa"
                Rectangle { width: parent.width; height: 4; color: "#ffffff" }
                Rectangle { x: parent.width - 4; width: 4; height: parent.height; color: "#e8d3de" }
                Rectangle { x: 30; width: 2; height: parent.height; color: Qt.alpha(Cute.accent, 0.45) }
                Repeater { model: 3; Rectangle { required property int index; x: 12; y: 20 + index * 64; width: 8; height: 8; color: n.desk; opacity: 0.55 } }
                Item {
                    id: words
                    x: 42; y: 22; width: parent.width - 58; height: Math.min(152, Math.max(22, input.contentHeight)); clip: true
                    TextEdit {
                        id: input
                        width: parent.width
                        y: Math.min(0, Math.max(words.height - contentHeight, words.height - cursorRectangle.y - cursorRectangle.height))        // long notes: the line you are on stays in sight
                        wrapMode: TextEdit.Wrap; textFormat: TextEdit.PlainText; selectByMouse: true
                        color: Cute.crust; selectionColor: Cute.accent
                        font { family: n.theme.font; pixelSize: 17 }
                        focus: n.open; readOnly: n.gone
                        onTextChanged: { n.struck(); if (n.state_ === "failed") n.state_ = ""; }
                        Keys.onPressed: e => {
                            if (e.key === Qt.Key_Escape) n.close();
                            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { if (e.modifiers & Qt.ShiftModifier) insert(cursorPosition, "\n"); else n.save(); }
                            else return;
                            e.accepted = true;
                        }
                        cursorDelegate: Rectangle { width: 8; color: Cute.accent; opacity: n.beat % 2 || n.hit ? 0.85 : 0.2; visible: n.open }
                        Text { visible: !parent.text && !n.gone; x: 12; text: "what's on your mind?"; color: Qt.alpha(Cute.shade, 0.42); font: parent.font }
                    }
                }
            }
        }

        // the typewriter
        Item {
            x: (parent.width - width) / 2; y: 186; width: 420; height: 176
            Rectangle { x: 8; y: 168; width: parent.width - 16; height: 8; color: Qt.rgba(0.1, 0, 0.05, 0.4) }
            PixBox { x: -14; y: 0; width: 24; height: 28; radius: 6; u: 4; color: Cute.mauve }       // knobs
            PixBox { x: parent.width - 10; y: 0; width: 24; height: 28; radius: 6; u: 4; color: Cute.mauve }
            Rectangle { x: 6; y: 2; width: parent.width - 12; height: 24; color: Cute.crust }             // roller
            Rectangle { x: 6; y: 6; width: parent.width - 12; height: 4; color: Cute.surface1 }
            Rectangle { x: parent.width / 2 - 24; y: 2 + (n.hit ? -6 : 8); width: 48; height: 16; color: Cute.surface1; Rectangle { x: 20; y: 2; width: 8; height: 4; color: n.hit ? Cute.butter : Cute.mauve } }     // the hammer
            PixBox { x: 18; y: 22; width: parent.width - 36; height: 50; radius: 16; u: 4; color: n.body; line: Qt.darker(n.body, 1.9) }
            PixBox { y: 50; width: parent.width; height: 122; radius: 20; u: 4; color: n.body; line: Qt.darker(n.body, 1.9) }
            Rectangle { x: 24; y: 46; width: parent.width - 48; height: 14; color: n.body }
            Rectangle { x: 30; y: 28; width: parent.width - 60; height: 4; color: Qt.lighter(n.body, 1.12) }
            Rectangle { x: 18; y: 160; width: parent.width - 36; height: 6; color: Qt.darker(n.body, 1.2) }
            Rectangle { x: parent.width / 2 - 44; y: 38; width: 88; height: 18; color: Qt.darker(n.body, 1.9); Text { anchors.centerIn: parent; text: "note-o-matic"; color: Cute.butter; font { family: n.theme.font; pixelSize: 12 } } }
            Repeater { model: 2; Rectangle { required property int index; x: index ? parent.width - 52 : 36; y: 40; width: 16; height: 8; color: index && n.state_ === "failed" ? Cute.warn : index && n.state_ === "saved" ? Cute.butter : Qt.darker(n.body, 1.35) } }
            Repeater {
                model: ["qwertyuiop", "asdfghjkl", "zxcvbnm,."]
                Row {
                    id: line
                    required property string modelData
                    required property int index
                    x: 46 + index * 18; y: 64 + index * 25; spacing: 9
                    Repeater {
                        model: line.modelData.split("")
                        Item {
                            id: key
                            required property string modelData
                            required property int index
                            readonly property bool down: n.hit === modelData
                            width: 24; height: 24
                            PixBox { y: 3; width: 24; height: 20; radius: 8; u: 4; color: Qt.darker(n.body, 1.9) }
                            PixBox { y: key.down ? 3 : 0; width: 24; height: 20; radius: 8; u: 4; color: key.down ? Cute.accent : "#fff6fa"
                                Text { anchors.centerIn: parent; text: key.modelData; color: Cute.crust; font { family: n.theme.font; pixelSize: 12 } } }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (!n.gone) input.insert(input.cursorPosition, key.modelData) }
                        }
                    }
                }
            }
            Item {
                id: bar
                readonly property bool down: n.hit !== "" && !/^[a-z,.]$/.test(n.hit)
                x: 110; y: 140; width: 200; height: 18
                Rectangle { y: 3; width: parent.width; height: 14; color: Qt.darker(n.body, 1.9) }
                Rectangle { y: bar.down ? 3 : 0; width: parent.width; height: 14; color: bar.down ? Cute.accent : "#fff6fa" }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (!n.gone) input.insert(input.cursorPosition, " ") }
            }
        }
    }
    Text {
        width: parent.width; elide: Text.ElideRight
        text: n.state_ === "saved" ? "sent to your Notes!" : n.state_ === "failed" ? "couldn't save: " + n.err : "Enter save    Shift+Enter new line    Esc close"
        color: n.state_ ? Cute.butter : Qt.alpha(n.theme.cText, 0.7)
        font { family: n.theme.font; pixelSize: 12 }
    }

    back: [
        Canvas {                            // wall and desk
            readonly property bool lit: Cute.isLight; onLitChanged: requestPaint()      // repaint on light/dark switch
            anchors.fill: parent; renderStrategy: Canvas.Immediate
            onPaint: {
                let g = getContext("2d"), W = width, H = height, D = 53 + 312, wall = Cute.isLight ? Cute.candy("#9d72ec", 0.3) : Qt.tint("#a8566a", Qt.alpha(Cute.shade, 0.6)); g.clearRect(0, 0, W, H);      // light: lilac study wall (was dusty rose)
                g.fillStyle = String(wall); g.fillRect(0, 0, W, D);
                g.fillStyle = String(Qt.lighter(wall, 1.12));
                for (let y = 0, r = 0; y < D; y += 28, r++) for (let x = r % 2 * 28; x < W; x += 56) { g.fillRect(x + 8, y + 8, 4, 12); g.fillRect(x + 4, y + 12, 12, 4); }      // little plus signs
                g.fillStyle = String(n.desk); g.fillRect(0, D, W, H - D);
                g.fillStyle = String(Qt.lighter(n.desk, 1.22)); g.fillRect(0, D, W, 4);
                g.fillStyle = String(Qt.darker(n.desk, 1.14)); for (let i = 0; i < 14; i++) g.fillRect(i * 173 % (W - 60), D + 14 + i * 37 % (H - D - 24), 30 + i % 4 * 16, 2);
                for (let j = 0; j < 6; j++) { let k = Math.round(6 - Math.sqrt(36 - (5.5 - j) * (5.5 - j))) * 4; for (let y of [j * 4, H - 4 - j * 4]) { g.clearRect(0, y, k, 4); g.clearRect(W - k, y, k, 4); } }
            }
        }
    ]

    Item {                                  // sent: the sheet folds itself into a plane and leaves the screen
        id: fly
        parent: n.contentItem
        property real x0: 0
        property real y0: 0
        property real t: 0
        visible: flight.running && t > 0; z: 10
        x: x0 + (n.width + 80 - x0) * t * t; y: y0 - 90 * Math.sin(t * Math.PI * 0.8) - (y0 - 60) * t * t * 0.9
        Rectangle { visible: fly.t < 0.06; width: 120; height: 90; x: -60; y: -45; color: "#fff6fa" }
        PixSprite { visible: fly.t >= 0.06; art: "plane"; c: 5; body: Cute.mauve; accent: Cute.pink; x: -width / 2; y: -height / 2; rotation: -24 + Math.round(Math.sin(fly.t * 9) * 2) * 5 }
        Repeater { model: 6; Rectangle { required property int index; visible: fly.t > 0.15; x: -44 - index * 20 * (0.5 + fly.t); y: 18 + index * 8 - index % 2 * 4; width: index < 2 ? 8 : 5; height: width; color: index % 2 ? Cute.butter : Cute.pink; opacity: 0.9 - index * 0.13 } }
        SequentialAnimation { id: flight; PropertyAction { target: fly; property: "t"; value: 0 } PauseAnimation { duration: 110 } NumberAnimation { target: fly; property: "t"; from: 0.01; to: 1; duration: 850; easing.type: Easing.InOutSine } }
    }
}
