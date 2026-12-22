// Showcase mode: the keys and mouse buttons I press, as pixel keycaps at the bottom of the screen, so people
// watching my videos see what I do. Shortcuts show as combos (Super + E), typing as letters, clicks on a little mouse.
// The presses come from cute-keys.service (~/.config/rice-system/cute-keys), which only runs in showcase mode.
// Never while a password can be typed: the lock screen, the sudo dragon (askpass) or the admin gate is open.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: k
    property var gate: null                 // CuteGate (the admin password card)
    property bool secret: false             // the lock screen or the sudo dragon is up (checked below)
    readonly property bool hush: secret || !!gate && gate.on
    readonly property bool want: Showcase.on && !hush
    onHushChanged: if (hush) wipe()

    property var groups: []                 // { kind: "combo" | "type" | "key" | "mouse", keys: [...], text, n, button }
    property var held: ({})                 // SUPER CTRL ALT SHIFT
    property bool alone: false              // a modifier went down and nothing else since
    property int serial: 0
    function wipe() { groups = []; held = {}; alone = false; }

    // which password windows are up (they're separate programs)
    Process {
        id: look
        command: ["pgrep", "-f", "quickshell/cutelock|askpass\\.qml|quickshell/askpass"]
        onExited: code => k.secret = code === 0
    }
    Timer { running: Showcase.on; repeat: true; interval: 400; triggeredOnStart: true; onTriggered: look.running = true }
    onWantChanged: if (!want) wipe()

    Socket {
        id: sock
        path: "/run/cute-keys/keys.sock"
        connected: k.want
        parser: SplitParser { onRead: line => k.got(line) }
    }
    Timer { running: k.want && !sock.connected; repeat: true; interval: 1000; onTriggered: { sock.connected = false; sock.connected = true; } }       // the helper is still starting

    readonly property var mods: ({ LEFTMETA: "SUPER", RIGHTMETA: "SUPER", LEFTCTRL: "CTRL", RIGHTCTRL: "CTRL", LEFTALT: "ALT", RIGHTALT: "ALT", LEFTSHIFT: "SHIFT", RIGHTSHIFT: "SHIFT" })
    readonly property var modName: ({ SUPER: "Super", CTRL: "Ctrl", ALT: "Alt", SHIFT: "Shift" })
    readonly property var plain: ({ MINUS: ["-", "_"], EQUAL: ["=", "+"], LEFTBRACE: ["[", "{"], RIGHTBRACE: ["]", "}"], SEMICOLON: [";", ":"], APOSTROPHE: ["'", "\""],
        GRAVE: ["`", "~"], BACKSLASH: ["\\", "|"], COMMA: [",", "<"], DOT: [".", ">"], SLASH: ["/", "?"], SPACE: [" ", " "],
        "1": ["1", "!"], "2": ["2", "@"], "3": ["3", "#"], "4": ["4", "$"], "5": ["5", "%"], "6": ["6", "^"], "7": ["7", "&"], "8": ["8", "*"], "9": ["9", "("], "0": ["0", ")"] })
    readonly property var names: ({ ENTER: "Enter", KPENTER: "Enter", ESC: "Esc", TAB: "Tab", BACKSPACE: "⌫", DELETE: "Del", SPACE: "Space", CAPSLOCK: "Caps",
        UP: "↑", DOWN: "↓", LEFT: "←", RIGHT: "→", HOME: "Home", END: "End", PAGEUP: "PgUp", PAGEDOWN: "PgDn", INSERT: "Ins", SYSRQ: "PrtSc",
        VOLUMEUP: "vol +", VOLUMEDOWN: "vol -", MUTE: "mute", PLAYPAUSE: "play", NEXTSONG: "next", PREVIOUSSONG: "prev", BRIGHTNESSUP: "light +", BRIGHTNESSDOWN: "light -" })
    function label(n) { return names[n] ?? (/^[A-Z]$/.test(n) ? n : plain[n] ? plain[n][0] : /^F\d+$/.test(n) ? n : n.toLowerCase()); }
    function typed(n) {                     // the letter it makes, or "" if it isn't a typing key
        let up = !!held.SHIFT;
        if (/^[A-Z]$/.test(n)) return up ? n : n.toLowerCase();
        return plain[n] ? plain[n][up ? 1 : 0] : "";
    }
    function push(g) { g.id = ++serial; groups = groups.concat([g]).slice(-4); bye.restart(); }
    function last() { return groups.length ? groups[groups.length - 1] : null; }
    function bump(g) { let l = groups.slice(); l[l.length - 1] = g; groups = l; bye.restart(); }

    function got(line) {
        if (!want) return;
        let p = line.split(" "), what = p[0], n = p[1] || "";
        if (what === "b") { push({ kind: "mouse", button: n }); return; }
        if (what === "s") { let g = last(); if (g && g.kind === "mouse" && g.button === "WHEEL" + n) bump(Object.assign({}, g, { n: g.n + 1 })); else push({ kind: "mouse", button: "WHEEL" + n, n: 1 }); return; }
        let m = mods[n];
        if (m) {
            let h = Object.assign({}, held);
            if (what === "d") { h[m] = true; held = h; alone = true; }
            else { delete h[m]; held = h; if (alone && m === "SUPER") push({ kind: "combo", keys: ["Super"] }); alone = false; }
            return;
        }
        if (what !== "d") return;
        alone = false;
        let ch = typed(n), chord = held.SUPER || held.CTRL || held.ALT;
        if (!chord && ch) {                 // typing: letters gather on one long cap
            let g = last();
            if (g && g.kind === "type") bump(Object.assign({}, g, { text: (g.text + ch).slice(-24) }));
            else push({ kind: "type", text: ch });
            return;
        }
        if (!chord && n === "BACKSPACE") { let g = last(); if (g && g.kind === "type" && g.text.length) { bump(Object.assign({}, g, { text: g.text.slice(0, -1) })); return; } }
        let keys = chord ? ["SUPER", "CTRL", "ALT", "SHIFT"].filter(x => held[x]).map(x => modName[x]).concat([label(n)]) : [label(n)];
        let g = last();
        if (g && g.kind !== "type" && g.kind !== "mouse" && JSON.stringify(g.keys) === JSON.stringify(keys)) bump(Object.assign({}, g, { n: (g.n || 1) + 1 }));     // ↓ ↓ ↓ = ↓ ×3
        else push({ kind: chord ? "combo" : "key", keys: keys, n: 1 });
    }
    Timer { id: bye; interval: 1800; onTriggered: k.groups = [] }

    LazyLoader {
        active: Showcase.on
        PanelWindow {
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
            WlrLayershell.namespace: "cute-keycast"
            WlrLayershell.layer: WlrLayer.Overlay
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            mask: Region {}                 // clicks go through
            anchors.bottom: true
            margins.bottom: 36
            implicitWidth: 1100; implicitHeight: 84

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                spacing: 14
                Repeater {
                    model: ScriptModel { values: k.groups; objectProp: "id" }
                    Item {
                        id: grp
                        required property var modelData
                        readonly property var g: modelData
                        width: body.width; height: 64
                        opacity: 0; y: 10
                        Component.onCompleted: { opacity = 1; y = 0; }
                        Behavior on opacity { NumberAnimation { duration: 140 } }
                        Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
                        Row {
                            id: body
                            anchors.bottom: parent.bottom
                            spacing: 6
                            Repeater {          // keycaps (combo / single key), joined by little pluses
                                model: grp.g.kind === "combo" || grp.g.kind === "key" ? grp.g.keys : []
                                Row {
                                    required property string modelData
                                    required property int index
                                    spacing: 6
                                    Text { visible: index > 0; anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: -4; text: "+"; color: Cute.text; font { family: Cute.font; pixelSize: 20 } }
                                    Cap { word: modelData; tint: ["Super", "Ctrl", "Alt", "Shift"].indexOf(modelData) >= 0 ? Cute.mauve : Cute.accent }
                                }
                            }
                            Cap { visible: grp.g.kind === "type"; word: grp.g.text ?? ""; tint: Cute.mint; typing: true }
                            Text {
                                visible: (grp.g.n || 1) > 1 && grp.g.kind !== "type"; anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: -4
                                text: "×" + grp.g.n; color: Cute.text; font { family: Cute.font; pixelSize: 18 }
                            }
                            Mouse { visible: grp.g.kind === "mouse"; button: grp.g.button ?? "" }
                        }
                    }
                }
            }
        }
    }

    component Cap: Item {                   // one chunky pixel keycap
        id: c
        property string word
        property color tint: Cute.accent
        property bool typing: false
        width: Math.max(48, t.implicitWidth + 30); height: 54
        PixBox { y: 8; width: parent.width; height: 46; radius: 10; u: 4; color: Qt.darker(c.tint, 1.5) }       // its side
        PixBox { width: parent.width; height: 46; radius: 10; u: 4; color: c.tint }
        PixBox { x: 6; y: 4; width: parent.width - 12; height: 32; radius: 6; u: 4; color: Qt.lighter(c.tint, 1.12) }
        Text {
            id: t
            anchors.horizontalCenter: parent.horizontalCenter; y: 7
            text: c.word === " " ? "␣" : c.word; textFormat: Text.PlainText
            color: Cute.crust; font { family: Cute.font; pixelSize: c.typing ? 22 : 20 }
        }
    }
    component Mouse: Item {                 // a little pixel mouse: the button you pressed lights up
        id: m
        property string button
        readonly property color shell: Cute.surface2
        width: 40; height: 56
        PixBox { anchors.fill: parent; radius: 16; u: 4; color: Cute.base }
        PixBox { x: 3; y: 3; width: 16; height: 22; radius: 8; u: 3; color: m.button === "LEFT" ? Cute.accent : m.shell }
        PixBox { x: 21; y: 3; width: 16; height: 22; radius: 8; u: 3; color: m.button === "RIGHT" ? Cute.accent : m.shell }
        PixBox { x: 17; y: 7; width: 6; height: 12; radius: 2; u: 2; color: m.button === "MIDDLE" || m.button.indexOf("WHEEL") === 0 ? Cute.butter : Cute.overlay0 }
        Text {
            visible: m.button.indexOf("WHEEL") === 0; anchors.horizontalCenter: parent.horizontalCenter; y: 28
            text: m.button === "WHEELUP" ? "↑" : "↓"; color: Cute.text; font { family: Cute.font; pixelSize: 18 }
        }
    }
}
