// Equalizer page of the music panel: ten columns of pixel blocks, drag them or pick a preset.
// Uses Serpantinum's own media/equalizer.sh, so both always show the same sound.
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: q
    property color tint: Cute.mauve
    property var eq: ({})
    property int held: 0                // column being dragged
    property var b: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    readonly property string script: Quickshell.env("HOME") + "/.local/bin/cute-eq"     // my own equalizer (PipeWire filter-chain)
    readonly property var names: ["31", "63", "125", "250", "500", "1k", "2k", "4k", "8k", "16k"]
    readonly property var hues: [Cute.accent, Cute.accent, Cute.pink, Cute.pink, Cute.mauve, Cute.mauve, Cute.mint, Cute.mint, Cute.butter, Cute.peach]
    function run(cmd) { Quickshell.execDetached(["bash", "-c", cmd, "eq", script]); }
    function set(i, v) { v = Math.max(-12, Math.min(12, Math.round(v))); if (b[i] === v) return; let l = b.slice(); l[i] = v; b = l; if (v % 3 === 0) Cute.sfx("tick"); }
    function save() { run(b.map((v, i) => 'bash "$1" set_band ' + (i + 1) + " " + v).join("; ") + '; bash "$1" apply'); }
    function preset(n) { run('bash "$1" preset ' + n); }

    FileView {
        id: state
        path: Quickshell.env("HOME") + "/.config/cute/eq.json"
        watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: try { let j = JSON.parse(text()); q.eq = j; if (!q.held && !j.pending) q.b = q.names.map((n, i) => Number(j["b" + (i + 1)]) || 0); } catch (e) {}
        onLoadFailed: q.run('bash "$1" get')
    }

    PixBox { anchors.fill: parent; radius: 20; color: Qt.tint(Cute.base, Qt.alpha(Cute.surface0, 0.45)) }
    Text { x: 22; y: 16; text: "equalizer"; color: Cute.text; font { family: Cute.font; pixelSize: 21 } }
    Text { anchors { right: parent.right; rightMargin: 22 } y: 20; text: q.eq.preset === "Custom" ? "my own" : q.eq.preset || ""; color: q.tint; font { family: Cute.font; pixelSize: 17 } }

    Row {
        id: cols
        x: 17; y: 56
        Repeater {
            model: 10
            Item {
                id: col
                required property int index
                readonly property int v: q.b[index]
                width: 37; height: 246
                Repeater {
                    model: 25           // +12 at the top, -12 at the bottom
                    Rectangle {
                        required property int index
                        readonly property int at: 12 - index
                        readonly property bool knob: at === col.v
                        readonly property bool lit: at > 0 ? at <= col.v : at >= col.v
                        x: knob ? 4 : 9; y: index * 8
                        width: knob ? 29 : 19; height: 6
                        color: knob ? Cute.text : at === 0 ? Cute.overlay0 : lit ? q.hues[col.index] : Qt.alpha(Cute.wash, cm.containsMouse ? 0.11 : 0.06)
                    }
                }
                Text { anchors.horizontalCenter: parent.horizontalCenter; y: 206; text: q.names[col.index]; color: Cute.subtext; font { family: Cute.font; pixelSize: 15 } }
                Text { anchors.horizontalCenter: parent.horizontalCenter; y: 226; text: (col.v > 0 ? "+" : "") + col.v; color: col.v ? q.hues[col.index] : Qt.alpha(Cute.subtext, 0.5); font { family: Cute.font; pixelSize: 15 } }
                MouseArea {
                    id: cm
                    width: parent.width; height: 204; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; preventStealing: true
                    function at(y) { return 12 - Math.floor(y / 8); }
                    onPressed: e => { q.held = col.index + 1; q.set(col.index, at(e.y)); }
                    onPositionChanged: e => { if (pressed) q.set(col.index, at(e.y)); }
                    onReleased: { q.save(); q.held = 0; }
                    onDoubleClicked: { q.set(col.index, 0); q.save(); }
                    onWheel: e => { q.set(col.index, col.v + (e.angleDelta.y > 0 ? 1 : -1)); later.restart(); }
                }
            }
        }
    }
    Timer { id: later; interval: 350; onTriggered: q.save() }

    Grid {
        x: 22; y: 318
        columns: 4; spacing: 8
        Repeater {
            model: ["Flat", "Bass", "Treble", "Vocal", "Pop", "Rock", "Jazz", "Classic"]
            Item {
                id: pre
                required property string modelData
                readonly property bool on: q.eq.preset === modelData
                width: 84; height: 36
                transform: Hop { press: pm.pressed; high: 4 }
                PixBox { anchors.fill: parent; radius: 12; color: pre.on ? q.tint : Qt.alpha(Cute.wash, pm.containsMouse ? 0.16 : 0.08) }
                Text { anchors.centerIn: parent; anchors.verticalCenterOffset: pm.pressed ? 1 : 0; text: pre.modelData.toLowerCase(); color: pre.on ? Cute.crust : Cute.text; font { family: Cute.font; pixelSize: 17 } }
                MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Cute.click(); q.preset(pre.modelData); } }
            }
        }
    }
}
