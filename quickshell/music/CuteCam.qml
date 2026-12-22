// Super+Shift+S: the puppy photographer. The screen stands still; drag over a part of it, or click a window, and it takes the picture.
// Started by ~/.local/bin/cute-cam, which also does the saving, text and QR work (with Serpantinum's own script).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: w
    required property var theme
    property bool open: false
    property string img: ""
    property string mode: "photo"
    property var windows: []
    property var last: null                 // the part you took last time
    property bool shot: false               // taken: only the animation is left
    property bool direct: false             // the whole screen, without choosing
    property string job: "photo"
    property int beat: 0
    property real cx: -1
    property real cy: -1
    property rect sel: Qt.rect(0, 0, 0, 0)
    // film: choose a part (or Space: everything), then the clapperboard card: sound, mic; Enter = 3, 2, 1, action
    property bool setup: false
    property int count: 0                    // 3, 2, 1 before the film starts (the window lets clicks through then)
    property rect reel: Qt.rect(0, 0, 0, 0)
    property string reelName: ""
    property bool deskOn: true
    property real deskVol: 1
    property bool micOn: false
    property real micVol: 1
    property string micDev: ""
    property var mics: []
    readonly property string prefsFile: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/cute/audio_prefs"
    readonly property bool reelWhole: reel.width >= width - 1 && reel.height >= height - 1
    readonly property bool drag: area.pressed && sel.width > 5 && sel.height > 5
    readonly property var modes: [["photo", "photo", "P"], ["edit", "draw on it", "E"], ["ocr", "copy text", "T"], ["qr", "QR code", "Q"], ["video", "film", "V"]]
    readonly property var hover: {          // the window under the mouse
        if (drag || cx < 0) return null;
        return windows.find(a => cx >= a.x && cx < a.x + a.w && cy >= a.y && cy < a.y + a.h) ?? null;
    }
    readonly property rect view: setup ? reel : drag ? sel : hover ? Qt.rect(hover.x, hover.y, hover.w, hover.h) : Qt.rect(0, 0, 0, 0)
    readonly property bool has: view.width > 0

    visible: (img !== "" && (open || shot)) || count > 0
    color: "transparent"
    mask: shot || count > 0 ? nothing : null
    Region { id: nothing }
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "cute-cam"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
    Timer { running: w.open; repeat: true; interval: 400; onTriggered: w.beat++ }

    function begin(file, m) {
        img = file; mode = modes.some(x => x[0] === m) ? m : "photo"; shot = false; direct = false; sel = Qt.rect(0, 0, 0, 0); cx = cy = -1; open = true;
        setup = false; count = 0; look.running = true; keys.forceActiveFocus(); prefs.reload(); sources.running = true;
    }
    function whole(file, m) { img = file; mode = m; direct = true; open = false; shot = true; take(0, 0, w.screen.width, w.screen.height); }
    function cancel() { if (setup) { setup = false; return; } if (!open) return; open = false; if (img) Quickshell.execDetached(["rm", "-f", "--", img]); img = ""; }
    function take(x, y, a, b) {
        x = Math.max(0, Math.round(x)); y = Math.max(0, Math.round(y)); let W = w.screen.width, H = w.screen.height;
        a = Math.min(W - x, Math.round(a)); b = Math.min(H - y, Math.round(b)); if (a < 3 || b < 3) return;
        if (mode === "video") { if (a < 32 || b < 32) { Cute.sfx("bad"); return; } reel = Qt.rect(x, y, a, b); reelName = hover && !drag && hover.x === x ? hover.name : ""; setup = true; Cute.sfx("tick"); return; }
        job = mode; shot = true; open = false; photo.from = Qt.rect(x, y, a, b);
        Quickshell.execDetached([Quickshell.env("CUTE_CAM_TEST") || Quickshell.env("HOME") + "/.local/bin/cute-cam", "shoot", mode, img, x, y, a, b, W, H, w.screen.x, w.screen.y, direct ? "whole" : "part"].map(String));
        Cute.sfx("snap", 2); fly.restart();
    }
    Process {
        id: look
        command: ["sh", "-c", "hyprctl -j monitors; echo ,; hyprctl -j clients; echo ,; printf '\"%s\"' \"$(cat ~/.cache/cute/last_part 2>/dev/null)\""]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    let [m, c, g] = JSON.parse("[" + text + "]"), s = m.find(x => x.name === w.screen.name) ?? m[0], on = [s.activeWorkspace.id, s.specialWorkspace.id], l = [];
                    for (let a of c) if (a.mapped && !a.hidden && (on.includes(a.workspace.id) || a.pinned)) {
                        let x = Math.max(0, a.at[0] - s.x), y = Math.max(0, a.at[1] - s.y);
                        l.push({ x: x, y: y, w: Math.min(w.width - x, a.size[0] + Math.min(0, a.at[0] - s.x)), h: Math.min(w.height - y, a.size[1] + Math.min(0, a.at[1] - s.y)), name: a.class, o: (a.workspace.id === s.specialWorkspace.id && s.specialWorkspace.id ? 0 : 100000) + (a.floating ? 0 : 10000) + a.focusHistoryID });
                    }
                    w.windows = l.sort((a, b) => a.o - b.o);
                    let p = g.split(",").map(Number); w.last = p.length === 4 && p[2] > 10 && p[0] + p[2] <= w.width + 1 && p[1] + p[3] <= w.height + 1 ? { x: p[0], y: p[1], w: p[2], h: p[3] } : null;
                } catch (e) { w.windows = []; }
            }
        }
    }

    Item {
        id: wrap_
        anchors.fill: parent
        Item {
            anchors.fill: parent; visible: !w.shot && w.open
            Image { id: still; anchors.fill: parent; source: w.img ? "file://" + w.img : ""; smooth: false }
            // everything outside the view gets darker
            Repeater {
                model: [0, 1, 2, 3]
                Rectangle {
                    required property int modelData
                    color: Qt.rgba(0.13, 0.06, 0.10, 0.55)
                    x: modelData === 3 ? w.view.x + w.view.width : 0
                    y: modelData === 0 ? 0 : modelData === 1 ? w.view.y + w.view.height : w.view.y
                    width: !w.has ? (modelData ? 0 : wrap_.width) : modelData < 2 ? wrap_.width : modelData === 2 ? w.view.x : wrap_.width - x
                    height: !w.has ? wrap_.height : modelData === 0 ? w.view.y : modelData === 1 ? wrap_.height - y : w.view.height
                }
            }
            Item {                          // viewfinder
                visible: w.has; x: w.view.x; y: w.view.y; width: w.view.width; height: w.view.height
                readonly property int arm: Math.max(8, Math.min(36, Math.floor(Math.min(width, height) / 12) * 4))
                id: finder
                Repeater { model: w.drag && finder.width > 150 && finder.height > 120 ? 2 : 0; Item { required property int index; anchors.fill: parent; Rectangle { x: Math.round(parent.width * (index + 1) / 3); width: 1; height: parent.height; color: "#ffffff"; opacity: 0.35 } Rectangle { y: Math.round(parent.height * (index + 1) / 3); height: 1; width: parent.width; color: "#ffffff"; opacity: 0.35 } } }
                Repeater {                  // corners
                    model: 4
                    Item { required property int index; readonly property bool r: index % 2; readonly property bool b: index > 1
                        x: r ? finder.width : 0; y: b ? finder.height : 0
                        Rectangle { x: parent.r ? 4 - finder.arm : -6; y: parent.b ? -2 : -6; width: finder.arm + 2; height: 8; color: Cute.crust } Rectangle { x: parent.r ? -2 : -6; y: parent.b ? 4 - finder.arm : -6; width: 8; height: finder.arm + 2; color: Cute.crust }
                        Rectangle { x: parent.r ? 6 - finder.arm : -4; y: parent.b ? 0 : -4; width: finder.arm - 2; height: 4; color: "#fff6fa" } Rectangle { x: parent.r ? 0 : -4; y: parent.b ? 6 - finder.arm : -4; width: 4; height: finder.arm - 2; color: "#fff6fa" } }
                }
                Rectangle { visible: w.drag && finder.width > 70 && finder.height > 60 && w.beat % 2; x: 12; y: 12; width: 8; height: 8; color: "#e8476f" }
                Rectangle {                 // size, or the name of the window
                    visible: !w.setup
                    readonly property bool under: finder.y + finder.height + 34 < wrap_.height
                    anchors.horizontalCenter: parent.horizontalCenter; y: under ? finder.height + 12 : finder.height - 34
                    width: lab.implicitWidth + 18; height: 24; color: Cute.crust
                    Text { id: lab; anchors.centerIn: parent; text: w.drag ? Math.round(w.sel.width * still.sourceSize.width / Math.max(1, wrap_.width)) + " × " + Math.round(w.sel.height * still.sourceSize.height / Math.max(1, wrap_.height)) : (w.hover ? w.hover.name : "") + "    click to take it"; textFormat: Text.PlainText; color: Cute.butter; font { family: w.theme.font; pixelSize: 15 } }
                }
            }
            Item {                          // where you were last time
                visible: !!w.last && !w.drag && !w.hover; x: w.last ? w.last.x : 0; y: w.last ? w.last.y : 0; width: w.last ? w.last.w : 0; height: w.last ? w.last.h : 0
                Repeater { model: parent.visible ? Math.floor(parent.width / 16) : 0; Item { required property int index; x: index * 16; Rectangle { width: 8; height: 2; color: "#fff6fa"; opacity: 0.6 } Rectangle { y: w.last ? w.last.h : 0; width: 8; height: 2; color: "#fff6fa"; opacity: 0.6 } } }
                Repeater { model: parent.visible ? Math.floor(parent.height / 16) : 0; Item { required property int index; y: index * 16; Rectangle { width: 2; height: 8; color: "#fff6fa"; opacity: 0.6 } Rectangle { x: w.last ? w.last.w : 0; width: 2; height: 8; color: "#fff6fa"; opacity: 0.6 } } }
                Text { x: 6; y: 6; text: "Enter: same spot again"; color: "#fff6fa"; font { family: w.theme.font; pixelSize: 12 } }
            }
            MouseArea {
                id: area
                property real ax: 0
                property real ay: 0
                property bool carry: false
                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.CrossCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton; enabled: !w.setup
                onPressed: m => { if (m.button === Qt.RightButton) { w.cancel(); m.accepted = false; return; } ax = m.x; ay = m.y; }
                onPositionChanged: m => {
                    if (pressed && carry) { let x = Math.max(0, Math.min(width - w.sel.width, w.sel.x + m.x - w.cx)), y = Math.max(0, Math.min(height - w.sel.height, w.sel.y + m.y - w.cy)); ax += x - w.sel.x; ay += y - w.sel.y; w.sel = Qt.rect(x, y, w.sel.width, w.sel.height); w.cx = m.x; w.cy = m.y; return; }
                    w.cx = Math.max(0, Math.min(width, m.x)); w.cy = Math.max(0, Math.min(height, m.y));
                    if (pressed) w.sel = Qt.rect(Math.min(ax, w.cx), Math.min(ay, w.cy), Math.abs(w.cx - ax), Math.abs(w.cy - ay));
                }
                // a real copy: `let s = w.sel` stays linked to w.sel in Qt 6, so clearing w.sel emptied it and every drag became a click
                onReleased: { let s = Qt.rect(w.sel.x, w.sel.y, w.sel.width, w.sel.height); w.sel = Qt.rect(0, 0, 0, 0); carry = false; if (s.width > 5 && s.height > 5) w.take(s.x, s.y, s.width, s.height); else w.click(); }
                onExited: if (!pressed) w.cx = -1
            }
            Item {                          // magnifying glass, for pixel precision
                id: lens
                visible: w.cx >= 0 && (w.drag || !w.hover)
                width: 124; height: 124
                x: w.cx + 28 + width > wrap_.width ? w.cx - width - 28 : w.cx + 28; y: w.cy + 28 + height > wrap_.height ? w.cy - height - 28 : w.cy + 28
                Rectangle { anchors.fill: parent; color: Cute.crust } Rectangle { anchors { fill: parent; margins: 4 } color: "#fff6fa" }
                Item { x: 8; y: 8; width: 108; height: 108; clip: true
                    Image { source: lens.visible ? still.source : ""; smooth: false; width: wrap_.width * 6; height: wrap_.height * 6; x: 54 - w.cx * 6; y: 54 - w.cy * 6 }
                    Rectangle { x: 52; width: 4; height: 108; color: Cute.accent; opacity: 0.5 } Rectangle { y: 52; height: 4; width: 108; color: Cute.accent; opacity: 0.5 } }
            }

            // the photographer
            Item {
                id: bar
                width: row.width + 36; height: 60
                x: (parent.width - width) / 2; y: w.drag || w.setup ? parent.height + 130 : parent.height - height - 26
                Behavior on y { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                PixSprite { art: "puppy"; c: 7; body: "#f0d0a0"; accent: "#ff6f9c"; alive: w.open; x: 24; y: 10 - height; look: w.cx < 0 ? 0 : w.cx < bar.x - 100 ? -1 : w.cx > bar.x + 300 ? 1 : 0 }
                PixSprite { art: "camera2"; c: 4; body: Cute.mauve; accent: "#e8476f"; x: 122; y: 10 - height + (w.beat % 4 === 0 ? -4 : 0) }
                Item { x: 200; y: -42; width: tip.implicitWidth + 24; height: 30
                    PixBox { anchors.fill: parent; radius: 8; u: 4; color: "#fff6fa" } Rectangle { x: -4; y: 14; width: 4; height: 8; color: "#fff6fa" }
                    Text { id: tip; anchors.centerIn: parent; text: ({ photo: "drag, or click a window... say cheese!", edit: "take it, then draw on it", ocr: "drag over some text, I'll copy it", qr: "point me at a QR code", video: "drag, click a window, or Space: the whole screen" })[w.mode]; color: "#3a1f2b"; font { family: w.theme.font; pixelSize: 15 } } }
                PixBox { anchors.fill: parent; radius: 16; u: 4; color: Cute.crust; line: Cute.accent }
                MouseArea { anchors.fill: parent }
                Row {
                    id: row
                    x: 18; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                    Repeater { model: w.modes; CuteChip { required property var modelData; text: modelData[1] + "  " + modelData[2]; on: w.mode === modelData[0]; tint: Cute.butter; onTapped: w.set(modelData[0]) } }
                    CuteChip { text: "whole screen  Space"; on: true; tint: Cute.mint; onTapped: w.take(0, 0, w.width, w.height) }
                }
            }
            // the clapperboard: what to film, and with which sound
            Item {
                id: clap
                visible: w.setup
                width: 480; height: 300
                readonly property bool fits: w.reel.width > width + 40 && w.reel.height > height + 40
                x: fits ? w.reel.x + (w.reel.width - width) / 2 : (parent.width - width) / 2
                y: fits ? w.reel.y + (w.reel.height - height) / 2 : Math.max(20, (parent.height - height) / 2)
                MouseArea { anchors.fill: parent }
                PixBox { anchors.fill: parent; anchors.topMargin: 44; anchors.bottomMargin: -8; radius: 18; u: 6; color: Qt.alpha(Cute.drop, 0.6) }
                PixBox { y: 36; width: parent.width; height: parent.height - 36; radius: 18; u: 6; color: "#2b1b24"; line: Cute.accent }
                Item {                              // the clapper stick, up while you choose
                    x: 6; y: 6; width: parent.width - 12; height: 30
                    transformOrigin: Item.BottomLeft; rotation: -9
                    Rectangle { anchors.fill: parent; color: "#fff6fa" }
                    Repeater { model: 9; Rectangle { required property int index; x: 8 + index * 52; y: 0; width: 26; height: 30; color: "#2b1b24"; transform: Matrix4x4 { matrix: Qt.matrix4x4(1, 0.6, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) } } }
                }
                Rectangle { x: 6; y: 36; width: parent.width - 12; height: 6; color: Cute.accent }
                PixSprite { art: "puppy"; c: 5; body: "#f0d0a0"; accent: "#ff6f9c"; alive: w.setup; x: parent.width - width - 30; y: 40 - height + 4; mood: "happy"; z: 2 }
                Column {
                    x: 24; y: 58; width: parent.width - 48; spacing: 4
                    Text { text: "scene"; color: Cute.butter; font { family: w.theme.font; pixelSize: 13 } }
                    Text {
                        width: parent.width - 90; elide: Text.ElideRight; textFormat: Text.PlainText; color: "#fff6fa"; font { family: w.theme.font; pixelSize: 20 }
                        text: w.reelWhole ? "the whole screen" : w.reelName ? w.reelName : "a part, " + Math.round(w.reel.width * still.sourceSize.width / Math.max(1, wrap_.width)) + " × " + Math.round(w.reel.height * still.sourceSize.height / Math.max(1, wrap_.height))
                    }
                    Item { width: 1; height: 6 }
                    CuteSlider { width: parent.width; icon: w.deskOn ? "󰕾" : "󰖁"; label: "desktop sound  (D)"; value: w.deskVol; off: !w.deskOn; tint: Cute.mint; onMoved: v => { w.deskVol = Math.max(0.05, v); w.deskOn = true; } onIconTapped: w.deskOn = !w.deskOn }
                    CuteSlider { width: parent.width; icon: w.micOn ? "󰍬" : "󰍭"; label: "mic: " + w.micName() + "  (M)"; value: w.micVol; off: !w.micOn; tint: Cute.peach; onMoved: v => { w.micVol = Math.max(0.05, v); w.micOn = true; } onIconTapped: w.micOn = !w.micOn }
                }
                Row {
                    x: 24; anchors { bottom: parent.bottom; bottomMargin: 18 } spacing: 8
                    CuteChip { text: "other mic"; tint: Cute.peach; visible: w.mics.length > 0; onTapped: w.nextMic() }
                    CuteChip { text: "back  Esc"; tint: Cute.subtext; onTapped: w.cancel() }
                }
                CuteChip { anchors { right: parent.right; rightMargin: 24; bottom: parent.bottom; bottomMargin: 18 } text: "action!  Enter"; on: true; tint: Cute.accent; onTapped: w.action() }
            }
        }

        // 3, 2, 1: only a frame and the number, clicks go through
        Item {
            visible: w.count > 0
            anchors.fill: parent
            Rectangle { x: w.reel.x - 3; y: w.reel.y - 3; width: w.reel.width + 6; height: w.reel.height + 6; color: "transparent"; border { width: 3; color: "#e8476f" } visible: !w.reelWhole }
            Item {
                width: 150; height: 150
                x: w.reel.x + (w.reel.width - width) / 2; y: w.reel.y + (w.reel.height - height) / 2
                scale: 1 + (tickAnim.running ? 0.15 * (1 - tickAnim.t) : 0)
                property real t: 0
                PixBox { anchors.fill: parent; radius: 36; u: 6; color: Qt.alpha("#2b1b24", 0.92); line: "#e8476f" }
                Text { anchors.centerIn: parent; anchors.verticalCenterOffset: -8; text: w.count; color: "#fff6fa"; font { family: w.theme.font; pixelSize: 72 } }
                Text { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 14 } text: "rolling..."; color: Cute.butter; font { family: w.theme.font; pixelSize: 13 } }
                NumberAnimation { id: tickAnim; property real t: 0; target: tickAnim; property: "t"; from: 0; to: 1; duration: 300 }
                Connections { target: w; function onCountChanged() { if (w.count > 0) tickAnim.restart(); } }
            }
        }

        // click! a flash, and the photo slides away to where the message appears
        Rectangle { id: flash; anchors.fill: parent; visible: w.shot; color: "#fff6fa"; opacity: 0 }
        Item {
            id: photo
            property rect from: Qt.rect(0, 0, 10, 10)
            property real t: 0
            visible: w.shot
            readonly property real fit: Math.min(1, 230 / from.width, 170 / from.height)
            readonly property real z1: 1 + (fit - 1) * Math.min(1, t * 1.7)
            readonly property real pw: from.width * z1
            readonly property real ph: from.height * z1
            readonly property real drop: Math.max(0, (t - 0.72) / 0.28)
            x: from.x + from.width / 2 + (wrap_.width - 190 - from.x - from.width / 2) * Math.min(1, t * 1.4) - pw / 2
            y: from.y + from.height / 2 + (wrap_.height - 210 - from.y - from.height / 2) * Math.min(1, t * 1.4) - ph / 2 + drop * drop * 420
            rotation: t > 0.2 ? Math.round((t - 0.2) * 9) : 0
            Rectangle { x: -8; y: -4; width: photo.pw + 24; height: photo.ph + 46; color: Qt.rgba(0.1, 0, 0.05, 0.4) }
            Rectangle { x: -12; y: -12; width: photo.pw + 24; height: photo.ph + 50; color: "#fff6fa" }
            Item { width: photo.pw; height: photo.ph; clip: true; Image { source: w.shot ? still.source : ""; smooth: true; width: wrap_.width * photo.z1; height: wrap_.height * photo.z1; x: -photo.from.x * photo.z1; y: -photo.from.y * photo.z1 } }
            Text { visible: photo.pw > 60; x: 0; y: photo.ph + 10; width: photo.pw; horizontalAlignment: Text.AlignHCenter; text: ({ ocr: "reading...", qr: "looking...", edit: "your turn!" })[w.job] ?? "cheese!"; color: "#3a1f2b"; font { family: w.theme.font; pixelSize: 15 } }
        }
        SequentialAnimation {
            id: fly
            PropertyAction { target: photo; property: "t"; value: 0 }
            PropertyAction { target: flash; property: "opacity"; value: w.direct ? 0.75 : 0.5 }
            NumberAnimation { target: flash; property: "opacity"; to: 0; duration: 170 }
            NumberAnimation { target: photo; property: "t"; to: 1; duration: 700; easing.type: Easing.InOutSine }
            ScriptAction { script: { w.shot = false; w.img = ""; } }
        }
        Item {
            id: keys
            focus: w.open
            Keys.onPressed: e => {
                if (e.isAutoRepeat) { e.accepted = true; return; }
                if (w.setup) {
                    if (e.key === Qt.Key_Escape) w.cancel();
                    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) w.action();
                    else if (e.text.toLowerCase() === "d") w.deskOn = !w.deskOn;
                    else if (e.text.toLowerCase() === "m") w.micOn = !w.micOn;
                    e.accepted = true; return;
                }
                if (e.key === Qt.Key_Escape) w.cancel();
                else if (e.key === Qt.Key_Space) { if (w.drag) area.carry = true; else w.take(0, 0, w.width, w.height); }
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { if (w.last) w.take(w.last.x, w.last.y, w.last.w, w.last.h); }
                else if (e.key === Qt.Key_Tab) w.set(w.modes[(w.modes.findIndex(m => m[0] === w.mode) + 1) % 4][0]);
                else { let m = w.modes.find(x => x[2].toLowerCase() === e.text.toLowerCase()); if (!m) return; w.set(m[0]); }
                e.accepted = true;
            }
            Keys.onReleased: e => { if (e.key === Qt.Key_Space && !e.isAutoRepeat) area.carry = false; }
        }
    }
    property alias wrap: wrap_
    FileView {
        id: prefs
        path: w.prefsFile; printErrors: false
        onLoaded: {
            let p = text().trim().split(",");
            if (p.length >= 4) { w.deskVol = parseFloat(p[0]) || 1; w.deskOn = p[1] !== "true"; w.micVol = parseFloat(p[2]) || 1; w.micOn = p[3] !== "true"; w.micDev = p[4] && p[4] !== "null" ? p[4] : ""; }
        }
    }
    Process {
        id: sources
        command: ["pactl", "-f", "json", "list", "sources"]
        stdout: StdioCollector { onStreamFinished: { try { w.mics = JSON.parse(text).filter(s => !/\.monitor$/.test(s.name) && !s.monitor_source).map(s => ({ name: s.name, desc: s.description })); } catch (e) { w.mics = []; } } }
    }
    function micName() { let m = mics.find(x => x.name === micDev); return m ? m.desc : "default mic"; }
    function nextMic() { let l = [""].concat(mics.map(x => x.name)), i = l.indexOf(micDev); micDev = l[(i + 1) % l.length]; Cute.sfx("tick"); }
    function action() {
        if (!setup) return;
        prefs.setText([deskVol.toFixed(2), !deskOn, micVol.toFixed(2), !micOn, micDev].join(",") + "\n");
        setup = false; open = false; let i = img; img = ""; Quickshell.execDetached(["rm", "-f", "--", i]);
        count = 3; Cute.sfx("tick"); countdown.restart();
    }
    Timer {
        id: countdown; interval: 800; repeat: true
        onTriggered: {
            if (w.count > 1) { w.count--; Cute.sfx("tick"); return; }
            stop(); w.count = 0; Cute.sfx("snap", 1.5);
            let r = w.reel, s = w.screen, g = (r.x + s.x) + "," + (r.y + s.y) + " " + r.width + "x" + r.height;
            let c = ["bash", Quickshell.env("HOME") + "/.local/share/cute-cam/shot.sh", "--geometry", g, "--monitor", s.name, "--record",
                     "--backend", w.reelWhole ? "gpu-screen-recorder" : "wf-recorder",
                     "--desk-vol", w.deskVol.toFixed(2), "--desk-mute", String(!w.deskOn), "--mic-vol", w.micVol.toFixed(2), "--mic-mute", String(!w.micOn)];
            if (w.micDev) c.push("--mic-dev", w.micDev);
            Quickshell.execDetached(c);
        }
    }
    function set(m) { if (setup) return; mode = m; Cute.sfx("tick"); }
    function click() { if (hover) take(hover.x, hover.y, hover.w, hover.h); else if (!windows.length) take(0, 0, width, height); else Cute.sfx("bad"); }
}
