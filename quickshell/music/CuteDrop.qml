// Super+Shift+C: the chameleon colour picker. The screen stands still, a lens follows the mouse and the chameleon turns
// the colour under it. Click = its tongue grabs the colour (copied); Shift keeps it open for more. Tab or the wheel:
// hex / rgb / hsl. Arrows nudge one pixel, Enter picks there. The last 8 colours stay as paint drops: click one, or 1-8.
// Started by ~/.local/bin/cute-cam color (which freezes the screen with grim); Serpantinum's picker is the fallback.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: w
    required property var theme
    property bool open: false
    property string img: ""
    property real cx: -1
    property real cy: -1
    property int r: 0
    property int g: 0
    property int b: 0
    property int fmt: 0
    property var recent: []
    property bool zap: false                // the tongue is out
    property string said: ""                // "copied" note
    readonly property real k: still.sourceSize.width > 0 ? still.sourceSize.width / Math.max(1, width) : 1
    readonly property int px: Math.max(0, Math.min(still.sourceSize.width - 1, Math.floor(cx * k)))
    readonly property int py: Math.max(0, Math.min(still.sourceSize.height - 1, Math.floor(cy * k)))
    onPxChanged: sampler.markDirty(Qt.rect(0, 0, 2, 2))
    onPyChanged: sampler.markDirty(Qt.rect(0, 0, 2, 2))
    readonly property color col: Qt.rgba(r / 255, g / 255, b / 255, 1)
    readonly property var names: ["hex", "rgb", "hsl"]

    function hex(r, g, b) { return "#" + [r, g, b].map(v => v.toString(16).padStart(2, "0")).join(""); }
    function hsl(r, g, b) {
        let R = r / 255, G = g / 255, B = b / 255, mx = Math.max(R, G, B), mn = Math.min(R, G, B), l = (mx + mn) / 2, h = 0, s = 0, d = mx - mn;
        if (d) { s = d / (1 - Math.abs(2 * l - 1)); h = mx === R ? ((G - B) / d) % 6 : mx === G ? (B - R) / d + 2 : (R - G) / d + 4; h = Math.round(h * 60); if (h < 0) h += 360; }
        return "hsl(" + h + ", " + Math.round(s * 100) + "%, " + Math.round(l * 100) + "%)";
    }
    function text(f, r, g, b) { return f === 1 ? "rgb(" + r + ", " + g + ", " + b + ")" : f === 2 ? hsl(r, g, b) : hex(r, g, b); }
    readonly property string value: text(fmt, r, g, b)

    visible: img !== "" && open
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "cute-drop"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function begin(file) {
        img = file; cx = cy = -1; zap = false; said = ""; open = true; sampler.loaded = false; sampler.lastX = -1; sampler.loadImage("file://" + file);
        keys.forceActiveFocus();
    }
    function cancel() { if (!img) return; open = false; let i = img; img = ""; sampler.unloadImage("file://" + i); Quickshell.execDetached(["rm", "-f", "--", i]); }
    function pick(keep, hexValue) {
        if (cx < 0 && !hexValue) return;
        let t = hexValue ? text(fmt, parseInt(hexValue.substr(1, 2), 16), parseInt(hexValue.substr(3, 2), 16), parseInt(hexValue.substr(5, 2), 16)) : value;
        let h = hexValue || hex(r, g, b);
        Quickshell.execDetached(["wl-copy", "--", t]);
        recent = [h].concat(recent.filter(x => x !== h)).slice(0, 8); save();
        said = "copied " + t; zap = true; zapT.restart(); Cute.sfx("ok");
        if (!keep) bye.restart();
    }
    Timer { id: zapT; interval: 420; onTriggered: w.zap = false }
    Timer { id: bye; interval: 700; onTriggered: w.cancel() }

    FileView {
        id: store
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/cute-colors.json"
        printErrors: false
        onLoaded: { try { let j = JSON.parse(text()); w.fmt = j.format | 0; w.recent = (j.recent || []).filter(x => /^#[0-9a-f]{6}$/.test(x)).slice(0, 8); } catch (e) {} }
    }
    function save() { store.setText(JSON.stringify({ format: fmt, recent: recent })); }

    Item {
        id: wrap_
        anchors.fill: parent
        Canvas {                                // reads the pixel under the mouse from the frozen picture
            id: sampler
            width: 2; height: 2; renderStrategy: Canvas.Cooperative
            property bool loaded: false
            property int lastX: -1
            property int lastY: -1
            property real lastK: 0
            Timer { running: w.open; repeat: true; interval: 50; onTriggered: if (sampler.loaded && w.cx >= 0 && still.status === Image.Ready && (w.px !== sampler.lastX || w.py !== sampler.lastY || w.k !== sampler.lastK)) sampler.markDirty(Qt.rect(0, 0, 2, 2)) }
            onImageLoaded: { loaded = true; markDirty(Qt.rect(0, 0, 2, 2)); }
            onPaint: {
                if (!loaded || w.cx < 0 || still.status !== Image.Ready) return;
                lastX = w.px; lastY = w.py; lastK = w.k;
                let c = getContext("2d"); c.clearRect(0, 0, 2, 2); c.drawImage("file://" + w.img, w.px, w.py, 1, 1, 0, 0, 1, 1);
                let d = c.getImageData(0, 0, 1, 1).data; w.r = d[0]; w.g = d[1]; w.b = d[2];
            }
        }
        Image { id: still; anchors.fill: parent; source: w.img ? "file://" + w.img : ""; smooth: false; cache: false }
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.12 }
        onWidthChanged: sampler.markDirty(Qt.rect(0, 0, 2, 2))

        MouseArea {
            id: area
            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.BlankCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onPositionChanged: m => { w.cx = m.x; w.cy = m.y; sampler.markDirty(Qt.rect(0, 0, 2, 2)); }
            onClicked: m => { if (m.button === Qt.RightButton) w.cancel(); else w.pick(m.modifiers & Qt.ShiftModifier); }
            onWheel: e => { w.fmt = (w.fmt + (e.angleDelta.y < 0 ? 1 : 2)) % 3; w.save(); }
        }

        // the lens: 11 x 11 real pixels, the middle one framed
        Item {
            id: lens
            visible: w.cx >= 0
            width: 132; height: 132; x: Math.round(w.cx - 66); y: Math.round(w.cy - 66)
            PixBox { x: -6; y: -6; width: 144; height: 144; radius: 24; u: 6; color: Cute.shade; line: w.col }
            Item {
                x: 0; y: 0; width: 132; height: 132; clip: true
                Image { source: still.source; smooth: false; cache: false; width: still.sourceSize.width * 12; height: still.sourceSize.height * 12; x: 66 - (w.px + 0.5) * 12; y: 66 - (w.py + 0.5) * 12 }
                Rectangle { x: 60; y: 60; width: 12; height: 12; color: "transparent"; border { width: 2; color: Cute.text } Rectangle { anchors.fill: parent; anchors.margins: -3; color: "transparent"; border { width: 1; color: Cute.crust } } }
            }
        }

        // the chameleon's card, beside the lens (flips at the edges)
        Item {
            id: card
            visible: w.cx >= 0
            width: 360; height: 156
            readonly property bool flip: w.cx + 96 + width > wrap_.width
            readonly property bool low: w.cy + 40 + height > wrap_.height
            x: flip ? w.cx - 96 - width : w.cx + 96; y: low ? w.cy - 40 - height + 60 : w.cy - 30
            PixBox { anchors.fill: parent; anchors.topMargin: 8; anchors.bottomMargin: -8; radius: 24; u: 6; color: Qt.alpha(Cute.drop, 0.7) }
            PixBox { anchors.fill: parent; radius: 24; u: 6; color: Cute.base; line: Qt.alpha(Cute.accent, 0.45) }
            Rectangle { x: card.flip ? 234 : 18; y: 112; width: 108; height: 6; color: Qt.tint("#8a5a3f", Qt.alpha(Cute.shade, 0.3)) }   // its branch
            Item {
                id: cham
                x: card.flip ? 254 : 18; y: 112 - 64 - (w.zap ? 4 : 0)
                width: 88; height: 64
                transform: Scale { origin.x: 44; xScale: card.flip ? -1 : 1 }      // always faces the lens
                PixSprite {
                    art: "chameleon"; c: 4; body: w.cx >= 0 ? w.col : Cute.frog; accent: Cute.accent; alive: w.open
                    mood: w.zap ? "happy" : "awake"
                    look: w.cy < card.y + 40 ? -1 : 0
                    Behavior on body { ColorAnimation { duration: 140 } }
                }
                Rectangle {                     // the tongue
                    x: 4 - width; y: 33; height: 4; width: w.zap ? 72 : 0; color: Cute.accent
                    Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }
                    Rectangle { x: -6; y: -4; width: 12; height: 12; radius: 2; color: w.col; border { width: 2; color: Cute.accent } visible: parent.width > 10 }
                }
            }
            Column {
                x: card.flip ? 18 : 128; y: 18; width: 214; spacing: 4
                Text { text: w.names[w.fmt] + "  ·  tab"; color: Cute.butter; font { family: w.theme.font; pixelSize: 12 } }
                Row {
                    spacing: 8
                    PixBox { width: 26; height: 26; radius: 6; u: 2; color: w.col; line: Cute.crust }
                    Text { text: w.value; color: Cute.text; font { family: w.theme.font; pixelSize: w.fmt ? 15 : 22 } anchors.verticalCenter: parent.verticalCenter }
                }
                Text { text: w.said || w.text((w.fmt + 1) % 3, w.r, w.g, w.b); color: w.said ? Cute.accent : Qt.alpha(Cute.subtext, 0.7); font { family: w.theme.font; pixelSize: 12 } }
                Row {                           // paint drops: the last colours
                    spacing: 5; topPadding: 6
                    Repeater {
                        model: w.recent
                        Item {
                            required property string modelData
                            required property int index
                            width: 22; height: 26
                            PixBox { y: dm.containsMouse ? -3 : 0; width: 22; height: 22; radius: 10; u: 2; color: modelData; line: Cute.crust }
                            Rectangle { x: 9; y: -4 + (dm.containsMouse ? -3 : 0); width: 4; height: 6; color: modelData }
                            Text { visible: dm.containsMouse; anchors.horizontalCenter: parent.horizontalCenter; y: 24; text: index + 1; color: Cute.subtext; font { family: w.theme.font; pixelSize: 10 } }
                            MouseArea { id: dm; anchors.fill: parent; anchors.margins: -2; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: w.pick(false, modelData) }
                        }
                    }
                }
            }
            Text {
                x: 18; y: 128; text: "click copy   shift keeps going   esc"; color: Qt.alpha(Cute.text, 0.5); font { family: w.theme.font; pixelSize: 11 }
            }
        }
        // before the mouse moves: a hint in the middle
        Text {
            visible: w.cx < 0; anchors.centerIn: parent; text: "move the mouse to pick a colour"
            color: Cute.text; style: Text.Outline; styleColor: Cute.crust; font { family: w.theme.font; pixelSize: 18 }
        }
    }

    Item {
        id: keys
        focus: true
        Keys.onPressed: e => {
            let step = e.modifiers & Qt.ShiftModifier ? 10 : 1 / w.k;
            if (Vim.key(e, false) === Qt.Key_Escape) w.cancel();
            else if (Vim.key(e, false) === Qt.Key_Tab || Vim.key(e, false) === Qt.Key_Backtab) { w.fmt = (w.fmt + (Vim.key(e, false) === Qt.Key_Backtab ? 2 : 1)) % 3; w.save(); }
            else if (Vim.key(e, false) === Qt.Key_Return || Vim.key(e, false) === Qt.Key_Enter || Vim.key(e, false) === Qt.Key_Space) w.pick(e.modifiers & Qt.ShiftModifier);
            else if (Vim.key(e, false) >= Qt.Key_1 && Vim.key(e, false) <= Qt.Key_8) { let h = w.recent[Vim.key(e, false) - Qt.Key_1]; if (h) w.pick(false, h); }
            else if (Vim.key(e, false) === Qt.Key_Left || Vim.key(e, false) === Qt.Key_Right || Vim.key(e, false) === Qt.Key_Up || Vim.key(e, false) === Qt.Key_Down) {
                if (w.cx < 0) { w.cx = w.width / 2; w.cy = w.height / 2; }
                w.cx = Math.max(0, Math.min(w.width - 0.01, w.cx + (Vim.key(e, false) === Qt.Key_Left ? -step : Vim.key(e, false) === Qt.Key_Right ? step : 0)));
                w.cy = Math.max(0, Math.min(w.height - 0.01, w.cy + (Vim.key(e, false) === Qt.Key_Up ? -step : Vim.key(e, false) === Qt.Key_Down ? step : 0)));
                sampler.markDirty(Qt.rect(0, 0, 2, 2));
            } else return;
            e.accepted = true;
        }
    }
}
