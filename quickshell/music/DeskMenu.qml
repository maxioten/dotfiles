// Right click on the desktop (my wallpaper, ~/.config/quickshell/wall): the hedgehog's little menu.
// Wall.qml asks `qs -c overview ipc call deskmenu at MON X Y`; if that isn't "ok", Serpantinum's menu opens instead.
// Arrows + Enter, Esc or a click anywhere else closes it.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: w
    required property var theme
    property bool open: false
    property real px: 0
    property real py: 0
    property int hot: -1                    // keyboard choice: 0-3 the round buttons, 4.. the rows
    property bool night: false
    property bool skinsHidden: false
    property real f: open ? 1 : 0
    Behavior on f { NumberAnimation { duration: w.open ? 170 : 110; easing.type: Easing.OutCubic } }

    readonly property string home: Quickshell.env("HOME")
    readonly property var round: [
        { icon: "󰒝", say: "another wallpaper", run: () => go([home + "/.local/bin/cute-wall", "random"]) },
        { icon: "󰖔", say: night ? "night light: on" : "night light: off", run: () => { Quickshell.execDetached([w.home + "/.local/bin/cute-set", "night", "toggle"]); w.night = !w.night; }, lit: true },
        { icon: "󰑐", say: "restart my shell", run: () => go([w.home + "/.local/bin/cute-shell-restart"]) },
        { icon: "󰌾", say: "lock the screen", run: () => go([w.home + "/.local/bin/cute-lock"]) }
    ]
    readonly property var rows: [
        { icon: "󰸉", say: "wallpapers", key: "Super W", run: () => go(["qs", "-c", "overview", "ipc", "call", "walls", "toggle"]) },
        { icon: "󰕰", say: "wallpaper & desk settings", key: "", run: () => go(["qs", "-c", "overview", "ipc", "call", "workshop", "toggle", "wallpaper"]) },
        { icon: skinsHidden ? "󰈈" : "󰈉", say: skinsHidden ? "show the meter skins" : "hide the meter skins", key: "", run: () => { go(["qs", "ipc", "-c", "meter", "call", "meter", "toggleAll"]); } },
        { icon: "󰏘", say: "colours", key: "", run: () => go(["qs", "-c", "overview", "ipc", "call", "workshop", "toggle", "colours"]) },
        { icon: "󰒓", say: "my workshop", key: "Super ,", run: () => go(["qs", "-c", "overview", "ipc", "call", "workshop", "toggle", ""]) }
    ]
    function go(cmd) { close(); Quickshell.execDetached(cmd); }
    function at(x, y) { px = x; py = y; hot = -1; nightFile.reload(); open = true; Cute.sfx("tap"); keys.forceActiveFocus(); }
    function close() { open = false; }
    function fire(i) { Cute.click(); if (i < 4) round[i].run(); else rows[i - 4].run(); }

    FileView {                              // is night light on? (my settings)
        id: nightFile
        path: w.home + "/.config/cute/settings.json"; printErrors: false
        onLoaded: { try { w.night = JSON.parse(text()).night === true; } catch (e) {} }
    }
    FileView { path: w.home + "/.cache/meter-hidden"; watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: w.skinsHidden = text().trim() === "1"; onLoadFailed: w.skinsHidden = false }

    visible: open || f > 0
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "cute-deskmenu"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: open ? null : none
    Region { id: none }

    Item {
        id: wrap_
        anchors.fill: parent
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: w.close() }
        Item {
            id: card
            width: 248; height: col.height + 46
            readonly property bool flipX: w.px + width + 8 > wrap_.width
            readonly property bool flipY: w.py + height + 8 > wrap_.height
            x: Math.max(8, flipX ? w.px - width : w.px); y: Math.max(40, flipY ? w.py - height : w.py)
            opacity: w.f
            scale: 0.9 + 0.1 * w.f
            transformOrigin: flipX ? (flipY ? Item.BottomRight : Item.TopRight) : (flipY ? Item.BottomLeft : Item.TopLeft)
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton }
            PixBox { anchors.fill: parent; anchors.topMargin: 6; anchors.bottomMargin: -6; radius: 18; u: 4; color: Qt.alpha(Cute.drop, 0.6) }
            PixBox { anchors.fill: parent; radius: 18; u: 4; color: Cute.base; line: Qt.alpha(Cute.accent, 0.45) }
            Canvas {                            // grass and two mushrooms along the bottom
                x: 6; y: card.height - 22; width: card.width - 12; height: 16; renderStrategy: Canvas.Immediate
                onPaint: {
                    let g = getContext("2d"), W = width;
                    g.fillStyle = String(Qt.tint(Cute.base, Qt.alpha("#7fbf6a", 0.35))); g.fillRect(8, 10, W - 16, 6);
                    g.fillStyle = String(Qt.tint(Cute.base, Qt.alpha("#7fbf6a", 0.6)));
                    for (let x = 12; x < W - 14; x += 14) { g.fillRect(x, 6 - (x % 3) * 2, 2, 6 + (x % 3) * 2); g.fillRect(x + 4, 4 + (x % 2) * 2, 2, 8 - (x % 2) * 2); }
                    for (let [x, c] of [[40, String(Cute.accent)], [W - 60, String(Cute.peach)]]) { g.fillStyle = "#fff6fa"; g.fillRect(x + 2, 6, 4, 6); g.fillStyle = c; g.fillRect(x, 2, 8, 4); g.fillRect(x + 2, 0, 4, 2); g.fillStyle = "#fff6fa"; g.fillRect(x + 2, 3, 2, 2); }
                }
            }
            PixSprite {                         // the hedgehog on top, it sniffs at what you point at
                id: hog
                art: "hedgehog"; c: 3; body: "#c08a5f"; accent: Cute.accent; alive: w.open
                x: card.width - width - 22; y: -height + 6 - (sniff.on ? 3 : 0)
                mood: w.hot >= 0 ? "happy" : "awake"
                Timer { id: sniff; property bool on: false; running: w.open; repeat: true; interval: w.hot >= 0 ? 260 : 1400; onTriggered: on = !on }
            }
            Column {
                id: col
                x: 14; y: 16; width: card.width - 28; spacing: 4
                Row {                           // the four round buttons
                    spacing: 10; anchors.horizontalCenter: parent.horizontalCenter
                    Repeater {
                        model: w.round
                        Item {
                            required property var modelData
                            required property int index
                            readonly property bool on: w.hot === index
                            readonly property bool lit: modelData.lit === true && w.night
                            width: 42; height: 42
                            transform: Hop { press: rm.pressed; high: 3 }
                            PixBox { anchors.fill: parent; radius: 20; u: 3; color: parent.lit ? Cute.butter : parent.on ? Cute.surface1 : Cute.surface0; line: parent.on ? Cute.accent : "transparent" }
                            PixIcon { anchors.centerIn: parent; icon: modelData.icon; size: 18; color: parent.lit ? Cute.crust : Cute.text }
                            MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: w.hot = index; onExited: if (w.hot === index) w.hot = -1; onClicked: w.fire(index) }
                        }
                    }
                }
                Text {                          // what the round button under the mouse does
                    width: parent.width; height: 18; horizontalAlignment: Text.AlignHCenter
                    readonly property int i: w.hot >= 0 && w.hot < 4 ? w.hot : -1
                    text: i >= 0 ? w.round[i].say : ""
                    color: Cute.butter; font { family: w.theme.font; pixelSize: 12 }
                }
                Rectangle { width: parent.width; height: 2; color: Qt.alpha(Cute.wash, 0.08) }
                Repeater {
                    model: w.rows
                    Item {
                        required property var modelData
                        required property int index
                        readonly property bool on: w.hot === index + 4
                        width: col.width; height: 32
                        PixBox { anchors.fill: parent; radius: 10; u: 3; color: parent.on ? Cute.surface1 : "transparent" }
                        Rectangle { visible: parent.on; x: 4; y: 10; width: 4; height: 12; color: Cute.accent }
                        PixIcon { x: 14; anchors.verticalCenter: parent.verticalCenter; icon: modelData.icon; size: 16; color: parent.on ? Cute.accent : Cute.subtext }
                        Text { x: 42; anchors.verticalCenter: parent.verticalCenter; text: modelData.say; color: Cute.text; font { family: w.theme.font; pixelSize: 15 } }
                        Text { anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } text: modelData.key; color: Qt.alpha(Cute.subtext, 0.6); font { family: w.theme.font; pixelSize: 11 } }
                        MouseArea { id: lm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: w.hot = index + 4; onExited: if (w.hot === index + 4) w.hot = -1; onClicked: w.fire(index + 4) }
                    }
                }
            }
        }
    }

    Item {
        id: keys
        focus: true
        Keys.onPressed: e => {
            let n = 4 + w.rows.length;
            if (Vim.key(e, false) === Qt.Key_Escape) w.close();
            else if (Vim.key(e, false) === Qt.Key_Down) w.hot = w.hot < 0 ? 0 : w.hot < 4 ? 4 : Math.min(n - 1, w.hot + 1);
            else if (Vim.key(e, false) === Qt.Key_Up) w.hot = w.hot <= 4 ? (w.hot === 4 ? 0 : w.hot) : w.hot - 1;
            else if (Vim.key(e, false) === Qt.Key_Right) w.hot = w.hot < 0 ? 0 : w.hot < 3 ? w.hot + 1 : w.hot;
            else if (Vim.key(e, false) === Qt.Key_Left) w.hot = w.hot > 0 && w.hot < 4 ? w.hot - 1 : w.hot;
            else if ((Vim.key(e, false) === Qt.Key_Return || Vim.key(e, false) === Qt.Key_Enter || Vim.key(e, false) === Qt.Key_Space) && w.hot >= 0) w.fire(w.hot);
            else return;
            e.accepted = true;
        }
    }
}
