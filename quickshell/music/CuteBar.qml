// My own top bar (replaces Serpantinum's). Switch between the two with:  cute-bar on | off
// Left: Pac-Man eats his way to the workspace you're on (only the ones with windows), ghosts are Alt+Z / A / X, then the song.
// Middle: weather, the clock on hover. Right: tray, notifications, battery (the rest has hotkeys).
// Beside the tray lives Mochi the capybara: naps when I'm away, runs when the processor is busy, frets when the battery is low.
// Super+Alt+B hides it:  qs -c overview ipc call bar autohide
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower

Scope {
    id: bar
    property var player: null               // the one the music panel shows
    property bool on: false
    property bool autohide: false

    FileView {
        id: conf
        path: Quickshell.shellPath("bar.json")
        watchChanges: true
        onFileChanged: reload()
        onLoaded: try { let j = JSON.parse(text()); bar.on = j.on !== false; bar.autohide = j.autohide === true; } catch (e) { bar.on = true; }
        onLoadFailed: bar.on = true
    }
    IpcHandler {
        target: "bar"
        function autohide(): void { bar.autohide = !bar.autohide; conf.setText(JSON.stringify({ on: bar.on, autohide: bar.autohide }) + "\n"); }
        function look(name: string): void { bar.peek = name; }      // opens a label as if the mouse was there ("" = none), for testing
        function pet(mood: string): string { bar.petTest = mood; return bar.petMood + " (cpu " + Math.round(bar.cpu * 100) + "%)"; }      // show a mood: nap / run / worry / "" = live, for testing
        function quiet(): void { bar.quiet(); }
        function tray(n: int): void { bar.trayAsk(n); }             // menu of the nth tray icon, again = close
        function go(n: int): void { bar.go(n); }
        function secret(name: string): void { bar.peekaboo(name); }
        function status(): string { return JSON.stringify({ on: bar.on, autohide: bar.autohide, here: bar.here, rooms: bar.rooms, secret: bar.secret, secretOpen: bar.secretOpen }); }
    }
    property string peek: ""
    signal trayAsk(int n)
    // Super+O: do not disturb on/off; the bell says so for a moment
    property bool ring: false
    Timer { id: ringOff; interval: 2200; onTriggered: bar.ring = false }
    function quiet() { Cute.sfx(Cute.dnd ? "on" : "off"); Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/cute-set", "dnd", Cute.dnd ? "off" : "on"]); ring = true; ringOff.restart(); }

    // ---- workspaces ----
    property int here: 1
    property var rooms: ({})                // id -> number of windows
    property var secret: ({})               // special workspace -> number of windows
    property string secretOpen: ""
    property var shout: ({})                // windows that want attention
    // only workspaces with windows, plus the one you're on (as text, so the dots aren't rebuilt when nothing changed)
    readonly property string mineKey: Object.keys(rooms).map(Number).filter(k => rooms[k] > 0 && k !== here).concat([here]).sort((a, b) => a - b).join()
    readonly property var mine: mineKey.split(",").map(Number)
    Process {
        id: look
        property bool again: false
        command: ["sh", "-c", "printf '{\"w\":'; hyprctl -j workspaces; printf ',\"m\":'; hyprctl -j monitors; printf '}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                let d;
                try { d = JSON.parse(text); } catch (e) { return; }
                let r = {}, s = {};
                for (let w of d.w) { let n = String(w.name); if (n.startsWith("special:")) s[n.slice(8)] = w.windows; else if (Number(n) > 0 && Number(n) <= 10) r[Number(n)] = w.windows; }
                let m = d.m.find(x => x.focused) || d.m[0];
                bar.rooms = r; bar.secret = s;
                if (m) { bar.here = Number(m.activeWorkspace.name) || bar.here; bar.secretOpen = String(m.specialWorkspace?.name ?? "").replace("special:", ""); }
            }
        }
        onExited: if (again) { again = false; running = true; }
    }
    function refresh() { if (look.running) look.again = true; else look.running = true; }
    Timer { id: soon; interval: 60; onTriggered: bar.refresh() }

    // a film being recorded (Serpantinum's screenshot.sh writes these): REC and the time; click = stop
    readonly property string recDir: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/cute/recording/"
    property real recFrom: 0
    property int recNow: 0
    FileView { id: recFile; path: bar.recDir + "rec_start_epoch"; watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: bar.recFrom = parseInt(text()) || 0; onLoadFailed: bar.recFrom = 0 }
    Timer { interval: 1000; repeat: true; running: true; triggeredOnStart: true; onTriggered: { if (bar.recFrom > 0) bar.recNow = Math.floor(Date.now() / 1000); recFile.reload(); } }
    readonly property bool rec: recFrom > 0
    readonly property string recTime: { let t = Math.max(0, recNow - recFrom); return Math.floor(t / 60) + ":" + String(t % 60).padStart(2, "0"); }
    function stopRec() { Cute.click(); Quickshell.execDetached(["bash", Quickshell.env("HOME") + "/.local/share/cute-cam/shot.sh"]); }
    Component.onCompleted: refresh()
    Connections {
        target: Hyprland
        enabled: bar.on
        function onRawEvent(e) {
            if (e.name === "workspacev2") { let n = Number(e.data.split(",")[1]); if (n > 0) bar.here = n; }     // at once, the rest a moment later
            if (e.name === "activespecial") bar.secretOpen = e.data.split(",")[0].replace("special:", "");
            if (/^(workspacev2|openwindow|closewindow|movewindowv2|activespecial|focusedmon|createworkspacev2|destroyworkspacev2|configreloaded)$/.test(e.name)) soon.restart();
        }
    }
    function go(n) { Cute.click(); Hyprland.dispatch('hl.dsp.focus({workspace="' + n + '"})'); }
    function peekaboo(n) { Cute.click(); Hyprland.dispatch('hl.dsp.workspace.toggle_special("' + n + '")'); }

    // ---- weather ----
    property var wx: null
    FileView { path: Quickshell.env("HOME") + "/.cache/cute/weather.json"; watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: try { bar.wx = JSON.parse(text()); } catch (e) {} }
    readonly property int code: wx ? wx.current_code : 3
    readonly property string sky: code <= 1 ? (wx && wx.current_is_day === 0 ? "moon" : "sun") : code <= 48 ? "cloud" : code >= 95 ? "storm" : code >= 71 && code <= 77 ? "snow" : "rain"

    // ---- battery, notifications ----
    readonly property var bat: UPower.displayDevice
    readonly property real charge: bat && bat.ready ? bat.percentage : 1
    readonly property bool plugged: !UPower.onBattery
    readonly property int letters: Notes.list.length
    // ---- Mochi, the desk pet ----
    property real cpu: 0                    // 0..1, from /proc/stat every 4 s (read as a file: no process)
    property var cpuWas: null
    FileView {
        id: stat; path: "/proc/stat"; printErrors: false
        onLoaded: {
            let n = text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number), idle = n[3] + (n[4] || 0), all = n.reduce((a, b) => a + b, 0);
            if (bar.cpuWas) { let da = all - bar.cpuWas[0], di = idle - bar.cpuWas[1]; if (da > 0) bar.cpu = 1 - di / da; }
            bar.cpuWas = [all, idle];
        }
    }
    Timer { interval: 4000; repeat: true; running: true; triggeredOnStart: true; onTriggered: stat.reload() }
    property string petTest: ""             // ipc bar pet nap|run|worry|"" to see a mood
    readonly property string petMood: petTest || (bar.charge <= 0.2 && !bar.plugged ? "worry" : ScreenTime.away ? "nap" : bar.cpu > 0.6 ? "run" : "stroll")
    function span(s) { let m = Math.round(s / 60); return m >= 60 ? Math.floor(m / 60) + "h " + m % 60 + "m" : m + " min"; }

    readonly property bool playing: !!player && player.isPlaying
    property bool song: false               // stays for a minute after pausing
    onPlayingChanged: if (playing) { song = true; hush.stop(); } else hush.restart()
    Timer { id: hush; interval: 60000; onTriggered: bar.song = false }

    // a group of things on the bar
    component Pill: PixBox {
        default property alias kids: r.data
        property alias gap: r.spacing
        property real pad: 8
        width: r.width + pad * 2; height: 33; radius: 15; u: 3
        color: Cute.isLight ? Qt.alpha(Cute.mantle, 0.97) : Qt.alpha(Cute.base, 0.95)      // light: clearly pink, not white
        Row { id: r; x: parent.pad; height: parent.height; spacing: 6 }
    }
    component Words: Text { color: Cute.text; textFormat: Text.PlainText; font { family: Cute.font; pixelSize: 15 } }

    // a round button; its label slides out to the left while the mouse is on it
    component Bit: Item {
        id: b
        property string name
        property string icon
        property string label
        property bool lit: true
        property color tint: Cute.pink
        property bool show: false
        readonly property bool over: m.containsMouse || show || bar.peek === name
        signal tapped(); signal other(); signal rolled(int by)
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        width: 27 + slip.width; height: 33
        Item {
            id: slip
            width: b.over && b.label !== "" ? words.width + 12 : 0; height: parent.height; clip: true
            Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Words { id: words; x: 5; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 190); elide: Text.ElideRight; text: b.label }
        }
        PixBox {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            width: 27; height: 27; radius: 13; u: 3
            color: b.lit ? b.over ? Qt.lighter(b.tint, 1.08) : b.tint : b.over ? (Cute.isLight ? Cute.surface2 : Cute.surface1) : (Cute.isLight ? Cute.surface1 : Cute.surface0)
            transform: Hop { press: m.pressed; high: 3 }
            PixIcon { anchors.centerIn: parent; icon: b.icon; size: 16; color: b.lit ? Cute.crust : Cute.subtext }
        }
        MouseArea {
            id: m
            property int sum: 0
            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: e => { if (e.button === Qt.RightButton) b.other(); else b.tapped(); }
            onWheel: e => { sum += e.angleDelta.y; while (Math.abs(sum) >= 120) { b.rolled(sum > 0 ? 1 : -1); sum -= sum > 0 ? 120 : -120; } }
        }
    }

    Variants {
        model: bar.on ? Quickshell.screens : []
        PanelWindow {
            id: win
            required property var modelData
            readonly property bool up: !bar.autohide || near.hovered || bar.ring || menu.item !== null || linger.running
            screen: modelData
            WlrLayershell.namespace: "cute-bar"
            WlrLayershell.layer: WlrLayer.Top
            exclusiveZone: bar.autohide ? 0 : 37
            color: "transparent"
            anchors { top: true; left: true; right: true }
            implicitHeight: 37
            // only the pills catch the mouse (and the top edge while hidden), so the focus bunny stays clickable
            mask: Region {
                Region { x: 0; y: 0; width: bar.autohide ? win.width : 0; height: win.up ? 37 : 2 }
                Region { x: left.x; y: 0; width: left.width; height: win.up ? 37 : 0 }
                Region { x: mid.x; y: 0; width: mid.width; height: win.up ? 37 : 0 }
                Region { x: right.x; y: 0; width: right.width; height: win.up ? 37 : 0 }
                Region { x: pet.x; y: 0; width: pet.width; height: win.up ? 37 : 0 }
            }
            HoverHandler { id: near; onHoveredChanged: if (!hovered) linger.restart() }     // on the window itself: the bar moves away, the top edge doesn't
            Timer { id: linger; interval: 900 }
            LazyLoader { id: menu; property var entry: null; property real at: 0; active: entry !== null; CuteTrayMenu { entry: menu.entry; at: menu.at; barWindow: win; onGone: menu.entry = null } }

            Item {
                id: all
                width: parent.width; height: 37
                y: win.up ? 0 : -37
                Behavior on y { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                Row {
                    id: left
                    x: 32; y: 4; spacing: 8
                    Pill {
                        gap: 0
                        Item {                              // the maze
                            id: maze
                            readonly property int step: 20
                            width: bar.mine.length * step; height: 33
                            Repeater {
                                model: bar.mine
                                Item {
                                    id: dot
                                    required property int index
                                    required property int modelData
                                    readonly property int n: modelData
                                    readonly property bool full: (bar.rooms[n] ?? 0) > 0
                                    x: index * maze.step; width: maze.step; height: 33
                                    PixBox {
                                        anchors.centerIn: parent
                                        visible: Math.abs(pac.x + 9 - (dot.x + 10)) > 11      // eaten while Pac-Man is on it
                                        width: dot.full ? 10 : 4; height: width; u: 2; radius: dot.full ? 4 : 0
                                        color: dm.containsMouse ? Cute.text : dot.full ? Cute.butter : Cute.overlay0
                                    }
                                    MouseArea { id: dm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bar.go(dot.n) }
                                }
                            }
                            PixSprite {
                                id: pac
                                property int bite: 0
                                property int face: 1
                                readonly property real goal: bar.mine.indexOf(bar.here) * maze.step + 1
                                art: run.running && bite % 2 ? "pac1" : "pac0"; c: 2; accent: Cute.accent
                                anchors.verticalCenter: parent.verticalCenter
                                transform: Scale { origin.x: 9; xScale: pac.face }
                                Component.onCompleted: x = goal
                                onGoalChanged: { if (goal !== x) face = goal > x ? 1 : -1; run.stop(); run.from = x; run.to = goal; run.duration = Math.min(420, 130 + Math.abs(goal - x) * 4); run.start(); }
                                NumberAnimation { id: run; target: pac; property: "x"; onFinished: pac.face = 1 }
                                Timer { interval: 70; repeat: true; running: run.running; onTriggered: pac.bite++ }
                            }
                            MouseArea {                     // scrolling walks through the workspaces
                                property int sum: 0
                                anchors.fill: parent; acceptedButtons: Qt.NoButton
                                onWheel: e => { sum += e.angleDelta.y; if (Math.abs(sum) >= 120) { let n = bar.mine[bar.mine.indexOf(bar.here) + (sum > 0 ? -1 : 1)]; sum = 0; if (n) bar.go(n); } }
                            }
                        }
                        Repeater {                          // ghosts: hidden workspaces that have windows
                            model: [["z", Cute.mint], ["a", Cute.mauve], ["x", Cute.peach]]
                            Item {
                                id: g
                                required property var modelData
                                readonly property bool out: bar.secretOpen === modelData[0]
                                visible: out || (bar.secret[modelData[0]] ?? 0) > 0
                                width: 26; height: 33
                                PixSprite { art: "boo"; c: 2; body: g.modelData[1]; opacity: g.out || gm.containsMouse ? 1 : Cute.isLight ? 0.85 : 0.6; x: 6; y: g.out ? 5 : 8; transform: Hop { press: gm.pressed; high: 3 } }
                                Rectangle { visible: g.out; x: 12; y: 26; width: 6; height: 2; color: g.modelData[1] }
                                MouseArea { id: gm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bar.peekaboo(g.modelData[0]) }
                            }
                        }
                    }
                    Pill {
                        id: tune
                        visible: bar.song && !!bar.player && Cute.pref("barSong")
                        pad: 10
                        Item {
                            width: 14; height: 33
                            PixSprite { id: nt; property int k: 0; art: "note"; c: 2; accent: bar.playing ? Cute.accent : Cute.overlay0; y: 9 - (bar.playing ? k * 2 : 0) }
                            Timer { interval: 500; repeat: true; running: bar.playing && tune.visible; onTriggered: nt.k = 1 - nt.k }
                        }
                        Words {
                            id: title
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(implicitWidth, 240); elide: Text.ElideRight
                            text: bar.player ? ((bar.player.trackTitle || bar.player.identity || "") + " · " + Cute.sourceName(bar.player)) : ""
                            color: bar.playing ? Cute.text : Cute.overlay0
                            MouseArea {
                                anchors { fill: parent; margins: -9; leftMargin: -30 }
                                cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton
                                onClicked: e => { if (e.button === Qt.RightButton) bar.player.togglePlaying(); else Panels.toggle("music"); }
                            }
                        }
                        Item {                              // buttons slide out under the mouse
                            width: th.hovered || bar.peek === "music" ? keys.width : 0; height: 33; clip: true
                            Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                            Row {
                                id: keys
                                anchors.verticalCenter: parent.verticalCenter
                                CuteIcon { size: 27; icon: "󰒮"; usable: !!bar.player && bar.player.canGoPrevious; onTapped: bar.player.previous() }
                                CuteIcon { size: 27; icon: bar.playing ? "󰏤" : "󰐊"; onTapped: bar.player.togglePlaying() }
                                CuteIcon { size: 27; icon: "󰒭"; usable: !!bar.player && bar.player.canGoNext; onTapped: bar.player.next() }
                            }
                        }
                        HoverHandler { id: th }
                    }
                }

                Pill {                                      // the weather; under the mouse it turns into the clock
                    id: mid
                    readonly property bool over: mm.containsMouse || bar.peek === "clock" || Cute.pref("barClock") === "always"
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 4
                    Item {
                        width: mid.over ? time.width + 6 : pic.width; height: 33; clip: true
                        Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                        PixSprite { id: pic; visible: !mid.over; anchors.centerIn: parent; art: bar.sky; c: bar.sky === "moon" ? 3 : 2; body: Cute.mauve; accent: Cute.butter }
                        Words {                             // ticks only while you can see it; fixed width, so the pill doesn't wobble
                            id: time
                            visible: mid.over
                            anchors.centerIn: parent
                            SystemClock { id: ticks; precision: SystemClock.Seconds; enabled: mid.over }
                            TextMetrics { id: wide; font { family: Cute.font; pixelSize: 15 } text: Cute.pref("barSeconds") ? "00:00:00" : "00:00" }
                            width: Math.ceil(wide.advanceWidth) + 1
                            text: Qt.formatDateTime(ticks.date, Cute.pref("barSeconds") ? "HH:mm:ss" : "HH:mm")
                        }
                    }
                }
                MouseArea { id: mm; x: mid.x; width: mid.width; height: 37; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Panels.toggle("calendar") }

                Pill {                                      // Mochi's little room
                    id: pet
                    anchors { right: right.left; rightMargin: 8 }
                    y: 4
                    Item {
                        id: den
                        width: 74; height: 33; clip: true
                        readonly property string mood: bar.petMood
                        property real at: 17                // where she stands
                        property int dir: 1
                        property bool step: false
                        property bool hop: false
                        Timer {                             // her legs and her walk
                            running: win.up; repeat: true
                            interval: den.mood === "run" ? 200 : den.mood === "worry" ? 90 : den.mood === "stroll" ? 420 : 1200
                            onTriggered: {
                                if (den.mood === "nap") { den.step = false; return; }
                                if (den.mood === "worry") { den.at = 17 + (den.step ? 1 : -1); den.step = !den.step; return; }
                                if (den.mood === "stroll" && Math.random() < 0.55) return;          // she stops to look around
                                den.step = !den.step;
                                den.at += den.dir * (den.mood === "run" ? 4 : 2);
                                if (den.at > den.width - capy.width) { den.at = den.width - capy.width; den.dir = -1; }
                                if (den.at < 0) { den.at = 0; den.dir = 1; }
                                if (den.mood === "stroll" && Math.random() < 0.08) den.dir = -den.dir;
                            }
                        }
                        PixSprite {
                            id: capy
                            art: den.step ? "capyb" : "capy"; c: 2
                            body: "#f6c08f"; accent: Cute.pink
                            x: den.at; y: 33 - height - 3 - (den.hop ? 5 : 0) - (den.mood === "run" && den.step ? 1 : 0)
                            alive: win.up && den.mood !== "nap"
                            mood: den.mood === "nap" ? "sleepy" : den.hop ? "happy" : "awake"
                            transform: Scale { origin.x: capy.width / 2; xScale: den.dir }
                        }
                        Text {                              // z's while she naps, a sweat drop when the battery is low
                            visible: den.mood === "nap" || den.mood === "worry"
                            x: den.mood === "nap" ? capy.x + capy.width - 6 + (zz.up ? 2 : 0) : capy.x + (den.dir > 0 ? capy.width - 4 : -4)
                            y: den.mood === "nap" ? (zz.up ? 0 : 3) : 2
                            text: den.mood === "nap" ? "z" : "!"
                            color: den.mood === "nap" ? Cute.mauve : Cute.accent
                            font { family: Cute.font; pixelSize: 12 }
                            Timer { id: zz; property bool up: false; running: win.up && den.mood === "nap"; repeat: true; interval: 900; onTriggered: up = !up }
                        }
                        Rectangle { visible: den.mood === "worry"; x: capy.x + (den.dir > 0 ? capy.width - 10 : 8); y: 7 + (den.step ? 1 : 0); width: 2; height: 3; color: "#9fd4ff" }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: { den.hop = true; hopBack.restart(); Cute.sfx("tap"); }
                        }
                        Timer { id: hopBack; interval: 600; onTriggered: den.hop = false }
                    }
                }

                Pill {
                    id: right
                    anchors { right: parent.right; rightMargin: 32 }
                    y: 4
                    Repeater {
                        model: SystemTray.items
                        Item {
                            id: t
                            required property var modelData
                            required property int index
                            width: 24; height: 33
                            Connections { target: bar; function onTrayAsk(n) { if (n === t.index) { if (menu.entry) menu.entry = null; else t.ask(); } } }
                            function ask() { Cute.click(); menu.at = t.mapToItem(all, 12, 0).x; menu.entry = t.modelData.menu; }
                            Item {                          // the app's icon, redrawn in chunky pixels
                                anchors.centerIn: parent
                                width: 22; height: 22
                                opacity: tm.containsMouse ? 1 : 0.85
                                transform: Hop { press: tm.pressed; high: 3 }
                                layer { enabled: !Cute.isLight; effect: MultiEffect { saturation: -0.35; colorization: 0.45; colorizationColor: Cute.pink; brightness: 0.05 } }      // light: no tint, the apps keep their own colours (washed otherwise)
                                Image { layer { enabled: true; smooth: false; textureSize: Qt.size(22, 22) } anchors.fill: parent; source: t.modelData.icon; sourceSize: Qt.size(44, 44); fillMode: Image.PreserveAspectFit }
                            }
                            MouseArea {
                                id: tm
                                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                                onClicked: e => {
                                    if (e.button === Qt.MiddleButton) t.modelData.secondaryActivate();
                                    else if (e.button === Qt.RightButton || t.modelData.onlyMenu) { if (t.modelData.hasMenu) t.ask(); }
                                    else { Cute.click(); t.modelData.activate(); }
                                }
                            }
                        }
                    }
                    Bit { name: "rec"; visible: bar.rec; show: true; icon: "󰑋"; tint: "#e8476f"; label: "REC " + bar.recTime + "  click to stop"; onTapped: bar.stopRec() }
                    Bit { name: "letters"; visible: bar.letters > 0 || Cute.dnd || bar.ring; show: bar.ring; icon: Cute.dnd ? "󰂛" : "󰂚"; tint: Cute.butter; lit: !Cute.dnd; label: bar.ring || !bar.letters ? (Cute.dnd ? "notifications muted" : "notifications on") : bar.letters + (bar.letters === 1 ? " notification" : " notifications"); onTapped: Panels.toggle("system"); onOther: bar.quiet() }
                    Item {                                  // battery: five blocks and the number
                        id: cell
                        readonly property color tint: bar.charge <= 0.2 && !bar.plugged ? Cute.warn : bar.plugged ? Cute.mint : Cute.text
                        readonly property bool over: cm.containsMouse || bar.peek === "bat"
                        readonly property string more: !bar.bat || !bar.bat.ready ? "" : bar.bat.state === UPowerDeviceState.Charging && bar.bat.timeToFull ? "full in " + bar.span(bar.bat.timeToFull) : !bar.plugged && bar.bat.timeToEmpty ? bar.span(bar.bat.timeToEmpty) + " left" : bar.plugged ? "plugged in" : ""
                        visible: !!bar.bat && bar.bat.isLaptopBattery && Cute.pref("barBattery")
                        width: cr.width + 2; height: 33
                        Row {
                            id: cr
                            height: 33; spacing: 5
                            Item {
                                width: cell.over && cell.more !== "" ? cw.width + 6 : 0; height: 33; clip: true
                                Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                                Words { id: cw; x: 4; anchors.verticalCenter: parent.verticalCenter; color: Cute.subtext; text: cell.more }
                            }
                            PixSprite { visible: bar.plugged; anchors.verticalCenter: parent.verticalCenter; art: "bolt"; c: 2; accent: cell.tint }      // charging: the bolt sits beside the battery
                            Item {
                                width: 32; height: 16; anchors.verticalCenter: parent.verticalCenter
                                PixBox { width: 28; height: 16; radius: 4; u: 2; color: Cute.isLight ? Cute.paper : Cute.surface1; line: Cute.isLight ? Cute.subtext : "transparent" }
                                Rectangle { x: 28; y: 5; width: 2; height: 6; color: Cute.isLight ? Cute.subtext : Cute.surface1 }
                                Repeater { model: 5; Rectangle { required property int index; visible: bar.charge * 5 > index + 0.1; x: 4 + index * 4; y: 4; width: 4; height: 8; color: cell.tint } }
                            }
                            Words { anchors.verticalCenter: parent.verticalCenter; text: Math.round(bar.charge * 100); color: Cute.isLight ? Cute.text : cell.tint }      // light: a pastel number on a pale pill can't be read
                        }
                        MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Panels.toggle("system") }
                    }
                }
            }
        }
    }
}
