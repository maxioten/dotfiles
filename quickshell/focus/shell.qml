// Focus mode: a small timer pill in the bar row. Started and stopped by ~/.local/bin/focus-mode (Super+Z),
// which also handles do-not-disturb, the desktop widgets and keeping the screen on.
// Starts counting up. Pill: click = menu (pick a mode, change times, pause, end) · right-click = pause / resume.
// Start mode and times: focus.json (the menu's - and + save there too).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "pixelui" // PIXEL

ShellRoot {
    id: root
    readonly property var modes: [
        { id: "up", name: "Count up", sub: "no limit, just go" },
        { id: "pomodoro", name: "Pomodoro", sub: "short rounds" },
        { id: "deep", name: "Deep focus", sub: "long rounds" },
        { id: "countdown", name: "Countdown", sub: "one block, then done" }
    ]
    property var cfg: ({ startMode: "up", pomodoro: { focus: 25, "break": 5, rounds: 4 }, deep: { focus: 50, "break": 10, rounds: 2 }, countdown: { focus: 45 } })
    readonly property int unit: Quickshell.env("FOCUS_TEST") ? 1 : 60       // test mode: minutes become seconds
    property string mode: "up"
    property string phase: "focus"          // focus | break
    property int round: 1
    property int done: 0                    // finished focus rounds in this mode
    property bool paused: false
    property bool started: false
    property bool menu: false
    onMenuChanged: if (menu) toast.on = false
    property double elapsed: 0              // ms in this part
    property double focused: 0              // ms of focus since Super+Z, whatever the mode
    property double last: 0
    readonly property var t: cfg[mode] || ({})
    readonly property bool up: mode === "up"
    readonly property bool hasRounds: !!t.rounds
    readonly property bool napping: phase === "break"
    readonly property int total: Math.max(1, (napping ? t["break"] : t.focus) * unit || 1)
    readonly property int left: Math.max(0, Math.ceil(total - elapsed / 1000))
    readonly property int shownSecs: up ? Math.floor(focused / 1000) : left
    readonly property bool beat: Math.floor(elapsed / 1000) % 2 === 0

    function begin(p) { phase = p; elapsed = 0; last = Date.now(); if (paused) togglePause(); }
    function setMode(m) {
        if (!modes.some(x => x.id === m)) return;
        mode = m; round = 1; done = 0;
        begin("focus"); announce(); chime("focus");
    }
    function announce() {
        if (up) say("focus time", "counting up · take all the time you need");
        else say("focus time", t.focus + " minutes" + (hasRounds ? " · round " + round + " of " + t.rounds : ""));
    }
    function next() {
        if (napping) { round++; begin("focus"); announce(); chime("focus"); return; }
        done++;
        if (!hasRounds || round >= t.rounds) { finish(); return; }
        begin("break"); say("break time", t["break"] + " minutes · stretch, drink some water"); chime("break");
    }
    function skip() {
        if (up) return;
        if (napping) next();
        else if (!hasRounds || round >= t.rounds) finish();
        else { begin("break"); say("break time", t["break"] + " minutes"); }
    }
    function finish() { chime("break"); started = false; menu = false; script(["off"]); }
    function togglePause() {
        tick(); paused = !paused; last = Date.now();
        script(["awake", paused ? "off" : "on"]);       // a forgotten pause must not keep the screen on all day
    }
    function tick() {
        let now = Date.now(), d = now - last;
        last = now;
        if (paused || !started || d < 0 || d > 15000) return;     // a big jump means the laptop slept: don't count it
        elapsed += d;
        if (!napping) focused += d;
    }
    function step(key, by) {
        let lim = key === "rounds" ? [1, 8] : (key === "break" ? [1, 60] : [5, 180]);
        let c = JSON.parse(JSON.stringify(cfg));
        c[mode][key] = Math.max(lim[0], Math.min(lim[1], c[mode][key] + by));
        if (key === "rounds") c[mode][key] = Math.max(round, c[mode][key]);
        cfg = c;
        conf.setText(JSON.stringify(c, null, 2) + "\n");
    }
    // rain while I focus (sounds/rain.wav): louder in deep focus, quiet on breaks and when paused. focus.json "rain": false turns it off
    readonly property bool rainOn: cfg.rain !== false
    readonly property real rainVol: !rainOn || paused || napping ? 0 : mode === "deep" ? 0.34 : 0.17
    function toggleRain() {
        let c = JSON.parse(JSON.stringify(cfg)); c.rain = !rainOn; cfg = c;
        conf.setText(JSON.stringify(c, null, 2) + "\n");
    }
    Loader {                    // the rain, loaded a moment after start so the pill appears at once
        id: rainL
        active: false
        sourceComponent: Rain { volume: root.rainVol }
    }
    Timer { running: root.rainOn && !rainL.active; interval: 150; onTriggered: rainL.active = true }      // rain off = the sound engine never loads
    function script(a) { Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/focus-mode"].concat(a)); }
    function chime(n) { Quickshell.execDetached(["pw-play", "--volume=0.5", Quickshell.shellPath("sounds/" + n + ".wav")]); }
    function say(a, b) { if (menu) return; toast.title = a; toast.sub = b; toast.on = true; toastTimer.restart(); }
    function clock(s) {
        let h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60, r = String(s % 60).padStart(2, "0");
        return h ? h + ":" + String(m).padStart(2, "0") + ":" + r : m + ":" + r;
    }

    FileView {
        id: conf
        path: Quickshell.shellPath("focus.json")
        blockLoading: true
        Component.onCompleted: {
            try { root.cfg = Object.assign({}, root.cfg, JSON.parse(text())); } catch (e) {}
            if (root.modes.some(x => x.id === root.cfg.startMode)) root.mode = root.cfg.startMode;
            root.last = Date.now(); root.started = true;
            root.announce(); root.chime("focus");
        }
    }
    Timer {
        interval: 1000; repeat: true; running: root.started && !root.paused
        onTriggered: { root.tick(); if (!root.up && root.elapsed >= root.total * 1000 - 50) root.next(); }
    }
    IpcHandler {
        target: "focus"
        function status(): string { return JSON.stringify({ mode: root.mode, phase: root.phase, round: root.round, done: root.done, shown: root.clock(root.shownSecs), focused: Math.floor(root.focused / 1000), paused: root.paused, menu: root.menu }); }
        function pause(): void { root.togglePause(); }
        function skip(): void { root.skip(); }
        function mode(name: string): void { root.setMode(name); }
        function menu(): void { root.menu = !root.menu; }
    }

    PanelWindow {
        id: pillWin
        WlrLayershell.namespace: "focus-pill"
        WlrLayershell.layer: WlrLayer.Top
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        anchors { top: true; right: true }
        margins { top: 4; right: 400 }                 // the empty stretch of the bar, left of the round pills
        implicitWidth: pill.width; implicitHeight: 33

        PxRect {
            id: pill
            width: row.width + 22; height: 33; radius: height / 2
            color: pillMa.containsMouse || root.menu ? Theme.surface0 : Qt.alpha(Theme.base, 0.95)
            Behavior on color { ColorAnimation { duration: 150 } }
            Row {
                id: row
                anchors.centerIn: parent
                spacing: 8
                Item {
                    width: 24; height: 26; anchors.verticalCenter: parent.verticalCenter
                    Bunny { anchors.centerIn: parent; px: 1.5; asleep: root.napping; up: !root.napping && !root.paused && root.beat }
                    Text {
                        visible: root.napping
                        text: "z"; color: Theme.text; font.family: Theme.font; font.pixelSize: root.beat ? 11 : 9
                        x: 21; y: root.beat ? -1 : 2
                    }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(46, implicitWidth); horizontalAlignment: Text.AlignHCenter
                    text: root.clock(root.shownSecs)
                    color: root.paused ? Theme.overlay0 : Theme.text
                    font { family: Theme.font; pixelSize: 16; styleName: "SemiBold" }
                }
                Column {
                    visible: !root.up
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4
                    Row {
                        visible: root.hasRounds
                        spacing: 3
                        Repeater {
                            model: root.hasRounds ? root.t.rounds : 0
                            PixHeart {
                                required property int index
                                c: 1
                                color: index < root.done ? Theme.accent : (index === root.round - 1 && !root.napping ? Theme.pink : Qt.alpha(Theme.overlay0, 0.55))
                            }
                        }
                    }
                    PxRect {
                        width: 34; height: 3; radius: 1.5; color: Qt.alpha(Theme.overlay0, 0.45)
                        PxRect {
                            height: 3; radius: 1.5; color: root.napping ? Theme.mint : Theme.accent
                            width: parent.width * Math.min(1, root.elapsed / 1000 / root.total)
                            Behavior on width { NumberAnimation { duration: 300 } }
                        }
                    }
                }
            }
            MouseArea {
                id: pillMa
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: m => m.button === Qt.RightButton ? root.togglePause() : root.menu = !root.menu
            }
        }
    }

    // the menu under the pill; a click anywhere else or Esc closes it
    PanelWindow {
        id: menuWin
        visible: root.menu || box.opacity > 0
        WlrLayershell.namespace: "focus-menu"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.menu ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        anchors { top: true; right: true }
        margins { top: 44; right: 300 }
        implicitWidth: 330; implicitHeight: box.height + 10
        mask: Region { item: root.menu ? box : null }
        HyprlandFocusGrab { active: root.menu; windows: [menuWin, pillWin]; onCleared: root.menu = false }

        PxRect {
            id: box
            width: 330; height: col.height + 32; radius: Theme.radius
            color: Theme.light ? Theme.ink : "#3a1f2b"
            border.width: 0
            PxRect {     // the study's wall: lilac-plum stripes, like the calculator's shop
                anchors { fill: parent; margins: 3 } radius: Theme.radius - 3
                color: Theme.wall
                Row { anchors.fill: parent; clip: true; Repeater { model: 12; Rectangle { required property int index; width: 28; height: box.height; color: index % 2 ? "transparent" : Qt.alpha("#ffffff", Theme.light ? 0.25 : 0.05) } } }
            }
            opacity: root.menu ? 1 : 0
            y: root.menu ? 0 : -8
            Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            focus: true
            Keys.onEscapePressed: root.menu = false

            Column {
                id: col
                x: 16; y: 16; width: parent.width - 32
                spacing: 12

                Item {       // the bunny's study: a window (blinds down while focusing, up on breaks), a desk, a lamp, the time on a paper card
                    width: parent.width; height: 112
                    // window
                    Item {
                        x: 4; y: 2; width: 92; height: 74
                        Rectangle { anchors.fill: parent; color: "#fff3e2" }
                        Rectangle {
                            id: pane
                            x: 5; y: 5; width: parent.width - 10; height: parent.height - 10; clip: true
                            readonly property int h: new Date().getHours()
                            readonly property bool night: h >= 18 || h < 6
                            color: night ? "#2b2f66" : "#9fc4ff"
                            Repeater { model: pane.night ? [[10, 8], [52, 14], [30, 30], [66, 40]] : []; Rectangle { required property var modelData; x: modelData[0]; y: modelData[1]; width: 4; height: 4; color: "#fff3e2" } }
                            Rectangle { visible: pane.night; x: 56; y: 6; width: 12; height: 12; radius: 6; color: "#f5dfa8" }
                            Rectangle { visible: !pane.night; x: 8; y: 34; width: 30; height: 8; color: "#ffffff" }
                            // blinds: slats come down while focusing
                            Column {
                                width: parent.width
                                height: root.napping || root.paused ? 10 : parent.height
                                Behavior on height { NumberAnimation { duration: 900; easing.type: Easing.OutBounce } }
                                clip: true
                                Repeater { model: 9; Rectangle { required property int index; width: pane.width; height: 7; color: index % 2 ? "#f5dfa8" : "#ffe9b8"
                                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#d9a95a" } } }
                            }
                        }
                        Rectangle { x: parent.width / 2 - 2; y: 0; width: 4; height: parent.height; color: "#fff3e2" }
                        Rectangle { x: -4; y: parent.height; width: parent.width + 8; height: 5; color: "#fff3e2" }      // sill
                    }
                    // the time, on a paper card pinned to the wall
                    Item {
                        x: 112; y: 2; width: parent.width - 116; height: 48
                        Rectangle { x: 3; y: 3; width: parent.width; height: parent.height; color: Qt.alpha("#000000", 0.25) }
                        Rectangle { anchors.fill: parent; color: "#fff3e2" }
                        Rectangle { x: parent.width / 2 - 5; y: -4; width: 10; height: 8; color: "#ff8fb1" }      // pin
                        Text { x: 12; y: 2; text: root.clock(root.shownSecs); color: root.paused ? "#9a6c7d" : "#3a1f2b"; font { family: Theme.font; pixelSize: 24; styleName: "SemiBold" } }
                        Text { anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }  text: root.paused ? "paused" : root.napping ? "break time ♡" : root.hasRounds ? "round " + root.round + " of " + root.t.rounds : "focusing"
                            color: "#9a5a7a"; font { family: Theme.font; pixelSize: 12 } }
                    }
                    // desk
                    Rectangle { x: -16; y: 92; width: parent.width + 32; height: 8; color: "#ffb38f" }
                    Rectangle { x: -16; y: 100; width: parent.width + 32; height: 4; color: "#e0846c" }
                    // lamp, warm glow while focusing
                    Item {
                        x: parent.width - 46; y: 50
                        Repeater { model: 3; Rectangle { required property int index; visible: !root.napping; x: 9 - index * 4; y: 22 + index * 6; width: 12 + index * 8; height: 6; color: "#fbe5b8"; opacity: 0.35 - index * 0.09 } }      // light falling from the shade
                        Rectangle { x: 0; y: 6; width: 30; height: 16; color: "#8fdccd" }
                        Rectangle { x: 4; y: 2; width: 22; height: 6; color: "#8fdccd" }
                        Rectangle { x: 13; y: 22; width: 4; height: 16; color: "#fff3e2" }
                        Rectangle { x: 5; y: 38; width: 20; height: 4; color: "#fff3e2" }
                    }
                    // the bunny at the desk, a mug beside her
                    Bunny { x: 150; y: 92 - height; px: 3; asleep: root.napping }
                    Rectangle { x: 116; y: 80; width: 12; height: 12; color: "#c9a0ff"; Rectangle { x: 12; y: 3; width: 4; height: 6; color: "#c9a0ff" } }
                }

                Grid {
                    columns: 2; spacing: 8
                    Repeater {
                        model: root.modes
                        PxRect {
                            id: card
                            required property var modelData
                            readonly property bool on: root.mode === modelData.id
                            readonly property color hue: ({ up: "#ff8fb1", pomodoro: "#ffa38f", deep: "#c9a0ff", countdown: "#f5dfa8" })[modelData.id] || "#ff8fb1"
                            width: (col.width - 8) / 2; height: 54; radius: 16
                            color: cma.containsMouse && !on ? Qt.lighter(hue, 1.06) : hue
                            scale: on ? 1 : 0.95
                            Behavior on scale { NumberAnimation { duration: 140 } }
                            border.width: on ? 3 : 0; border.color: "#3a1f2b"
                            Behavior on color { ColorAnimation { duration: 150 } }
                            Column {
                                anchors.centerIn: parent
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: card.modelData.name; color: "#3a1f2b"; font { family: Theme.font; pixelSize: 15; styleName: "Medium" } }
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: card.modelData.sub; color: "#6b3c55"; font { family: Theme.font; pixelSize: 11 } }
                            }
                            MouseArea { id: cma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (!card.on) root.setMode(card.modelData.id) }
                        }
                    }
                }

                Column {
                    visible: !root.up
                    width: parent.width
                    spacing: 6
                    Repeater {
                        model: [{ k: "focus", n: "Focus", by: 5, u: " min" }, { k: "break", n: "Break", by: 1, u: " min" }, { k: "rounds", n: "Rounds", by: 1, u: "" }]
                        Item {
                            id: line
                            required property var modelData
                            visible: root.t[modelData.k] !== undefined
                            width: col.width; height: 28
                            Text { anchors.verticalCenter: parent.verticalCenter; x: 4; text: line.modelData.n; color: Theme.text; font { family: Theme.font; pixelSize: 14 } }
                            Row {
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                spacing: 6
                                Btn { width: 28; height: 28; size: 17; label: "−"; onClicked: root.step(line.modelData.k, -line.modelData.by) }
                                Text { width: 62; height: 28; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: root.t[line.modelData.k] + line.modelData.u; color: Theme.text; font { family: Theme.font; pixelSize: 14; styleName: "Medium" } }
                                Btn { width: 28; height: 28; size: 17; label: "+"; onClicked: root.step(line.modelData.k, line.modelData.by) }
                            }
                        }
                    }
                }

                Btn {
                    width: col.width; height: 32; size: 14
                    label: root.rainOn ? (root.mode === "deep" ? "rain sound: on (louder in deep focus)" : "rain sound: on") : "rain sound: off"
                    tint: root.rainOn ? "#b8e2ff" : "#e9dbe2"; ink: "#3a1f2b"; onClicked: root.toggleRain()
                }
                Row {
                    id: acts
                    readonly property int n: root.up ? 2 : 3
                    readonly property real w: (col.width - 8 * (n - 1)) / n
                    spacing: 8
                    Btn { width: acts.w; height: 36; label: root.paused ? "Resume" : "Pause"; tint: "#8fdccd"; ink: "#3a1f2b"; onClicked: root.togglePause() }
                    Btn { visible: !root.up; width: acts.w; height: 36; label: root.napping ? "Skip break" : "Skip"; tint: "#f5dfa8"; ink: "#3a1f2b"; onClicked: root.skip() }
                    Btn { width: acts.w; height: 36; label: "End"; tint: "#ff8fb1"; ink: "#3a1f2b"; onClicked: root.finish() }
                }
            }
        }
    }

    // short announcement under the bar; clicks go through it
    PanelWindow {
        id: toast
        property string title: ""
        property string sub: ""
        property bool on: false
        visible: on || card.opacity > 0
        WlrLayershell.namespace: "focus-toast"
        WlrLayershell.layer: WlrLayer.Overlay
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        mask: Region {}
        anchors.top: true
        margins.top: 52
        implicitWidth: 420; implicitHeight: 92
        Timer { id: toastTimer; interval: 4500; onTriggered: toast.on = false }
        PxRect {
            id: card
            anchors.horizontalCenter: parent.horizontalCenter
            width: tr.width + 44; height: 80; radius: 24
            color: "#fff3e2"
            border.width: 3; border.color: "#3a1f2b"
            opacity: toast.on ? 1 : 0
            y: toast.on ? 6 : -6
            Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
            Row {
                id: tr
                anchors.centerIn: parent
                spacing: 16
                Bunny { px: 3; asleep: root.napping; anchors.verticalCenter: parent.verticalCenter }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    Text { text: toast.title; color: "#3a1f2b"; font { family: Theme.font; pixelSize: 21; styleName: "SemiBold" } }
                    Text { text: toast.sub; color: "#9a5a7a"; font { family: Theme.font; pixelSize: 13 } }
                }
            }
        }
    }
}
