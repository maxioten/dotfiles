// System (Super+B): the ghost is the battery. Bell = notifications, power button = lock, sleep, off.
// Notifications: Notes.qml (mine or Serpantinum's, through cute/CuteBridge.qml).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import Quickshell.Services.Pipewire

CutePanel {
    id: w
    panel: "system"
    bodyW: 400
    bodyH: 506

    readonly property var bat: UPower.displayDevice
    readonly property real charge: bat && bat.ready ? bat.percentage : 0
    readonly property bool plugged: !UPower.onBattery
    readonly property PwNode out: Pipewire.defaultAudioSink
    readonly property var bt: Bluetooth.defaultAdapter
    property string page: "home"         // home, notes, power, time
    onPageChanged: act = ""
    property int beat: 0
    Timer { running: w.shown; repeat: true; interval: 120; onTriggered: w.beat++ }
    function turn(p) { page = page === p ? "home" : p; Cute.click(); }
    keys.Keys.onEscapePressed: if (page !== "home") turn("home"); else close()
    property real light: 0.5
    property string act: ""             // what the ghost on the power page acts out: the button you point at
    readonly property var notes: Notes.list
    PwObjectTracker { objects: [w.out] }
    scene: [
        Canvas {                                // planks, sloping roof, cobwebs, a round window
            anchors.fill: parent; renderStrategy: Canvas.Immediate
            readonly property string key: [width, height, Cute.base, Cute.shade].join()
            onKeyChanged: requestPaint()
            onPaint: {
                let g = getContext("2d"), W = width, H = height, wood = Cute.isLight ? Qt.tint("#fffafc", Qt.alpha(Cute.pink, 0.28)) : Qt.tint(Cute.base, Qt.alpha("#8a5a6a", 0.25)), beam = String(Cute.isLight ? Qt.tint("#fffafc", Qt.alpha(Cute.accent, 0.42)) : Qt.tint(Cute.shade, Qt.alpha("#6a3f4a", 0.4)));
                g.clearRect(0, 0, W, H); g.fillStyle = String(wood); g.fillRect(0, 0, W, H);
                g.fillStyle = String(Qt.darker(wood, 1.12)); for (let x = 0, i = 0; x < W; x += 48, i++) { g.fillRect(x, 0, 3, H); for (let y = (i * 70) % 130 + 40; y < H; y += 150) g.fillRect(x + 20, y, 4, 4); }
                g.fillStyle = beam; for (let i = 0; i < 16; i++) { g.fillRect(0, i * 12, 96 - i * 6, 12); g.fillRect(W - 96 + i * 6, i * 12, 96 - i * 6, 12); }
                g.fillStyle = "rgba(255,255,255,0.18)"; for (let i = 0; i < 9; i++) { g.fillRect(100 + i * 6, 8 + i * 6, 4, 2); g.fillRect(100, 8 + i * 8, 2, 4); g.fillRect(W - 104 - i * 6, 8 + i * 6, 4, 2); }
                let cx = W / 2, cy = 112;
                for (let y = -14; y < 14; y++) for (let x = -14; x < 14; x++) { let d = Math.hypot(x + 0.5, y + 0.5); if (d > 13.5) continue; g.fillStyle = d > 11.5 ? beam : String(Qt.tint("#1f2a5a", Qt.alpha(Cute.shade, 0.3))); g.fillRect(cx + x * 6, cy + y * 6, 6, 6); }
                g.fillStyle = beam; g.fillRect(cx - 3, cy - 72, 6, 144); g.fillRect(cx - 72, cy - 3, 144, 6);
                g.fillStyle = "#fff0c2"; g.fillRect(cx + 24, cy - 48, 12, 12); g.fillStyle = "#ffffff"; g.fillRect(cx - 48, cy - 30, 4, 4); g.fillRect(cx - 30, cy + 36, 4, 4); g.fillRect(cx + 40, cy + 20, 4, 4);
            }
        },
        Repeater {                              // dust in the moonlight
            model: 6
            Rectangle {
                required property int index
                property real t: index / 6
                NumberAnimation on t { running: w.shown; loops: Animation.Infinite; from: index / 6; to: index / 6 + 1; duration: 9000 }
                x: Math.round((40 + ((index * 0.618) % 1) * (w.bodyW - 40) + Math.sin(t * 12 + index) * 12) / 4) * 4; y: Math.round((w.bodyH + 20 - (t % 1) * (w.bodyH)) / 4) * 4
                width: 4; height: 4; color: Cute.butter; opacity: 0.35
            }
        }
    ]

    function run(...a) { Quickshell.execDetached(a); }
    function span(s) { let h = Math.floor(s / 3600), m = Math.round(s % 3600 / 60); return (h ? h + " h " : "") + m + " min"; }
    function ago(t) { let m = Math.floor((Date.now() - t) / 60000); return m < 1 ? "now" : m < 60 ? m + " min" : m < 1440 ? Math.floor(m / 60) + " h" : Math.floor(m / 1440) + " d"; }

    // the screen is on the AMD backlight (the nvidia one does nothing); Serpantinum's own number is kept in step
    Process { running: true; command: ["sh", "-c", "brightnessctl -m -d \"$(ls /sys/class/backlight | grep -m1 ^amdgpu)\" | cut -d, -f4"]; stdout: StdioCollector { onStreamFinished: { let v = parseInt(text); if (v >= 0) w.light = v / 100; } } }
    Timer { id: lit; interval: 60; onTriggered: w.run("sh", "-c", 'brightnessctl -q -d "$(ls /sys/class/backlight | grep -m1 ^amdgpu)" set "$1%"; true', "sh", String(Math.round(w.light * 100))) }

    component Round: Item {                 // switch; its name shows under the row while you point at it
        id: t
        property string icon
        property string label
        property bool on
        property color tint: w.tint
        signal tapped()
        width: 50; height: 50
        transform: Hop { press: tm.pressed }
        PixBox { anchors.fill: parent; radius: 16; color: t.on ? t.tint : Qt.alpha(Cute.wash, tm.containsMouse ? 0.16 : 0.08) }
        PixIcon { anchors.centerIn: parent; anchors.verticalCenterOffset: tm.pressed ? 2 : 0; icon: t.icon; size: 28; color: t.on ? Cute.crust : Cute.text }
        MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onContainsMouseChanged: hint.over = containsMouse ? t.label + (t.on ? " · on" : " · off") : ""; onClicked: { Cute.sfx(t.on ? "off" : "on"); t.tapped(); hint.over = t.label; } }
    }
    component Power: Item {                 // `hold` ones fill up while you keep pressing, so nothing closes by accident
        id: p
        property string icon
        property string label
        property string cmd
        property string act
        property bool hold: false
        property real fill: 0
        width: 400; height: 60
        function go() { fill = 0; Cute.sfx("on"); w.close(); w.run("sh", "-c", cmd); }
        PixBox { anchors.fill: parent; radius: 16; color: Qt.alpha(Cute.wash, pm.containsMouse ? 0.14 : 0.08) }
        Row { x: 8; y: 8; spacing: 4; Repeater { model: 24; Rectangle { required property int index; width: 12; height: 44; visible: index < Math.round(p.fill * 24); color: Cute.accent } } }
        NumberAnimation on fill { id: up; running: false; to: 1; duration: 900; onFinished: p.go() }
        PixIcon { x: 26; anchors.verticalCenter: parent.verticalCenter; icon: p.icon; size: 26; color: p.fill > 0.12 ? Cute.crust : w.tint }
        Text { x: 70; anchors.verticalCenter: parent.verticalCenter; text: p.label; color: p.fill > 0.3 ? Cute.crust : Cute.text; font { family: Cute.font; pixelSize: 21 } }
        Text { visible: p.hold; anchors { right: parent.right; rightMargin: 26; verticalCenter: parent.verticalCenter } text: pm.pressed ? "keep holding…" : "hold"; color: p.fill > 0.9 ? Cute.crust : Cute.subtext; font { family: Cute.font; pixelSize: 14 } }
        MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onContainsMouseChanged: w.act = containsMouse ? p.act : (w.act === p.act ? "" : w.act)
            onPressed: if (p.hold) { Cute.click(); up.restart(); }
            onReleased: { up.stop(); p.fill = 0; }
            onCanceled: { up.stop(); p.fill = 0; }
            onClicked: if (!p.hold) p.go() }
    }
    component Page: Item {
        property string name
        property int side: 0
        readonly property bool on: w.page === name
        width: w.bodyW; height: w.bodyH
        x: on ? 0 : side * 60; opacity: on ? 1 : 0; visible: opacity > 0; enabled: on
        Behavior on x { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 180 } }
    }

    Page {
        name: "home"
        PixSprite {
            id: cat
            readonly property color hue: w.charge <= 0.2 && !w.plugged ? Cute.accent : w.plugged ? Cute.mint : Cute.pink
            art: "ghost"; c: 10; x: 100 + (shiver ? (w.beat % 2 ? 2 : -2) : 0); y: 8 + (bob ? 5 : 0)
            property bool bob: false
            readonly property bool shiver: w.charge <= 0.15 && !w.plugged
            transformOrigin: Item.Center
            RotationAnimation on rotation { id: spin; running: false; from: 0; to: 360; duration: 650; easing.type: Easing.OutBack }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { spin.restart(); boo.show(); Cute.sfx("tap"); } }
            Timer { running: w.shown; repeat: true; interval: 800; onTriggered: cat.bob = !cat.bob }
            level: w.charge; look: w.look; alive: w.shown; body: hue
            mood: w.plugged ? "happy" : w.charge <= 0.2 ? "sleepy" : "awake"
        }
        Item {                              // "boo!" bubble after a click
            id: boo
            x: 262; y: 6; width: 70; height: 34
            opacity: 0; visible: opacity > 0
            property string said: "boo!"
            function show() { said = ["boo!", "hehe", "eep!", "wooo"][Math.floor(Math.random() * 4)]; fade.restart(); }
            SequentialAnimation { id: fade; NumberAnimation { target: boo; property: "opacity"; to: 1; duration: 120 } PauseAnimation { duration: 900 } NumberAnimation { target: boo; property: "opacity"; to: 0; duration: 300 } }
            PixBox { anchors.fill: parent; radius: 8; u: 4; color: "#fff6fa" }
            Rectangle { x: 6; y: parent.height; width: 8; height: 4; color: "#fff6fa" }
            Text { anchors.centerIn: parent; text: boo.said; color: "#3a2a35"; font { family: Cute.font; pixelSize: 16 } }
        }
        Repeater {                          // sparks rising around the ghost while it charges
            model: w.plugged && w.charge < 0.995 ? 6 : 0
            Rectangle {
                required property int index
                property real t: index / 6
                NumberAnimation on t { running: w.shown; loops: Animation.Infinite; from: index / 6; to: index / 6 + 1; duration: 2400 }
                readonly property real f: t % 1
                x: Math.round(((index % 2 ? 330 : 86) + Math.sin(f * 9 + index) * 8) / 4) * 4
                y: Math.round((180 - f * 160) / 4) * 4
                width: index % 3 ? 4 : 8; height: width; color: Cute.butter
                opacity: Math.sin(f * Math.PI)
            }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; y: 190; spacing: 8
            PixIcon { visible: w.plugged; anchors.verticalCenter: parent.verticalCenter; icon: "󱐋"; color: cat.hue; size: 26 }
            Text { text: Math.round(w.charge * 100) + "%"; color: Cute.text; font { family: Cute.font; pixelSize: 41 } }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter; y: 236
            color: Cute.subtext; font { family: Cute.font; pixelSize: 15 }
            text: !w.bat || !w.bat.ready ? "" : w.charge > 0.99 && w.plugged ? "all full!" : w.bat.state === UPowerDeviceState.Charging ? (w.bat.timeToFull ? "full in " + w.span(w.bat.timeToFull) : "charging") : w.plugged ? "plugged in" : w.bat.timeToEmpty ? w.span(w.bat.timeToEmpty) + " left" : "on battery"
        }
        Item {
            width: 52; height: 52
            PixBox { anchors.fill: parent; radius: 16; color: Cute.surface0 }
            Image { x: 6; y: 6; width: 40; height: 40; source: Cute.avatar ? "file://" + Cute.avatar : ""; sourceSize { width: 80; height: 80 } fillMode: Image.PreserveAspectCrop; asynchronous: true }
        }
        Column {
            x: 348; spacing: 10
            CuteIcon { size: 52; icon: Cute.dnd ? "󰂛" : "󰂚"; color: Qt.alpha(Cute.wash, 0.07); onTapped: w.turn("notes")
                Rectangle { visible: w.notes.length > 0; anchors { right: parent.right; top: parent.top } width: 22; height: 20; color: Cute.accent; Text { anchors.centerIn: parent; text: w.notes.length > 9 ? "9+" : w.notes.length; color: Cute.crust; font { family: Cute.font; pixelSize: 12 } } } }
            CuteIcon { size: 52; icon: "󰐥"; color: Qt.alpha(Cute.wash, 0.07); onTapped: w.turn("power") }
            CuteIcon { size: 52; icon: "󰔛"; color: Qt.alpha(Cute.wash, 0.07); onTapped: w.turn("time") }
        }
        Row {
            y: 274; width: parent.width; spacing: (width - 7 * 50) / 6
            Round { icon: on ? "󰤨" : "󰤮"; label: "Wi-Fi"; tint: Cute.mint; on: Networking.wifiEnabled; onTapped: Networking.wifiEnabled = !on }
            Round { icon: on ? "󰂯" : "󰂲"; label: "Bluetooth"; tint: Cute.mauve; on: !!w.bt && w.bt.enabled; onTapped: if (w.bt) w.bt.enabled = !on }
            Round {
                icon: "󰀝"; label: "airplane mode"; tint: Cute.peach; on: !Networking.wifiEnabled && !(w.bt && w.bt.enabled)
                onTapped: {
                    let was = on ? (Panels.radios[0] || Panels.radios[1] ? Panels.radios : [true, true]) : [false, false];
                    if (!on) Panels.radios = [Networking.wifiEnabled, !!w.bt && w.bt.enabled];
                    Networking.wifiEnabled = was[0]; if (w.bt) w.bt.enabled = was[1];
                }
            }
            Round { icon: "󰖔"; label: "night light"; tint: Cute.peach; on: Cute.night; onTapped: w.run(Quickshell.env("HOME") + "/.local/bin/cute-set", "night", "toggle") }
            Round { icon: "󰅶"; label: "stay awake"; tint: Cute.butter; on: Cute.awake; onTapped: w.run(Quickshell.env("HOME") + "/.local/bin/cute-set", "awake", on ? "off" : "on") }
            Round { icon: "󰂛"; label: "quiet, no pop-ups"; tint: Cute.accent; on: Cute.dnd; onTapped: w.run(Quickshell.env("HOME") + "/.local/bin/cute-set", "dnd", on ? "off" : "on") }
            Round { icon: "󰎁"; label: "showcase mode (Super+R)"; tint: Cute.mint; on: Showcase.on; onTapped: w.run(Quickshell.env("HOME") + "/.local/bin/cute-showcase", "toggle") }
        }
        Item {                              // a paper plane flies through the attic when airplane mode goes on
            id: plane
            property real t: -1
            readonly property bool air: !Networking.wifiEnabled && !(w.bt && w.bt.enabled)
            onAirChanged: if (air && w.shown) fly.restart()
            NumberAnimation on t { id: fly; running: false; from: 0; to: 1; duration: 1800; easing.type: Easing.InOutSine; onFinished: plane.t = -1 }
            visible: t >= 0
            x: Math.round((-50 + t * (w.bodyW + 100)) / 4) * 4; y: Math.round((150 - Math.sin(t * Math.PI) * 90 + Math.sin(t * 18) * 6) / 4) * 4
            Canvas {
                width: 36; height: 30
                Component.onCompleted: requestPaint()
                onPaint: { let g = getContext("2d"), R = ["....ww", "..wwww", "wwwwwm", "..mmmm", "....mm"]; for (let y = 0; y < 5; y++) for (let x = 0; x < 6; x++) { let k = R[y][x]; if (k === ".") continue; g.fillStyle = k === "w" ? "#fff6fa" : String(Cute.peach); g.fillRect(x * 6, y * 6, 6, 6); } }
            }
            Repeater { model: 4; Rectangle { required property int index; x: -12 - index * 12; y: 12 + Math.round(Math.sin(plane.t * 18 - index) * 2) * 2; width: 6; height: 2; color: "#fff6fa"; opacity: 0.6 - index * 0.14 } }
        }
        Text { id: hint; property string over: ""; anchors.horizontalCenter: parent.horizontalCenter; y: 333; text: over; color: Cute.subtext; font { family: Cute.font; pixelSize: 13 } }
        CuteSlider { y: 358; width: parent.width; icon: "󰃠"; tint: Cute.butter; least: 0.02; value: w.light; onMoved: v => { w.light = v; if (!lit.running) lit.start(); } }
        CuteSlider {
            y: 412; width: parent.width; icon: off ? "󰝟" : "󰕾"; tint: Cute.accent
            value: w.out && w.out.audio ? w.out.audio.volume : 0; off: !!w.out && !!w.out.audio && w.out.audio.muted
            onMoved: v => { if (w.out && w.out.audio) { w.out.audio.volume = v; if (v > 0) w.out.audio.muted = false; } }
            onIconTapped: if (w.out && w.out.audio) w.out.audio.muted = !w.out.audio.muted
        }
        Row {                               // power mode
            y: 474; anchors.horizontalCenter: parent.horizontalCenter; spacing: 6
            Repeater {
                model: [{ p: PowerProfile.PowerSaver, t: "saver" }, { p: PowerProfile.Balanced, t: "balanced" }, { p: PowerProfile.Performance, t: "fast" }].filter(x => x.p !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile)
                CuteChip { required property var modelData; text: modelData.t; tint: w.tint; on: PowerProfiles.profile === modelData.p; onTapped: PowerProfiles.profile = modelData.p }
            }
        }
    }

    Page {
        name: "power"; side: 1
        CuteIcon { size: 44; icon: "󰅁"; onTapped: w.turn("home") }
        PixSprite {                         // acts out the button you point at
            id: pg
            art: "ghost"; c: 7; body: w.act === "poweroff" ? Cute.overlay0 : Cute.mauve; alive: w.shown
            mood: w.act === "suspend" || w.act === "" ? "sleepy" : w.act === "exit" || w.act === "reboot" ? "happy" : "awake"
            property real wob: 0
            NumberAnimation on wob { running: w.shown && w.page === "power"; from: 0; to: Math.PI * 2; duration: w.act === "exit" ? 700 : 2400; loops: Animation.Infinite }
            x: 130 + (w.act === "exit" ? 40 + Math.round(Math.sin(pg.wob) * 6) : 0); y: 12 + Math.round(Math.sin(pg.wob) * 3)
            Behavior on x { enabled: w.act !== "exit"; NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
            opacity: w.act === "poweroff" ? 0.35 + 0.25 * Math.sin(pg.wob * 2) : 1
            transformOrigin: Item.Center
            rotation: w.act === "reboot" ? Math.floor(pg.wob / Math.PI * 4) % 4 * 90 : 0
        }
        Text { x: 276; y: 8 - (w.act === "suspend" ? Math.round(Math.sin(pg.wob) * 4) : 0); visible: w.act === "" || w.act === "suspend"; text: w.act === "suspend" ? "z Z z" : "z Z"; color: Cute.mauve; font { family: Cute.font; pixelSize: w.act === "suspend" ? 26 : 22 } }
        PixIcon { visible: w.act === "lock"; x: 282; y: 40 + Math.round(Math.sin(pg.wob * 2) * 3); icon: "󰌾"; size: 32; color: Cute.butter }     // holds up a padlock
        PixIcon { visible: w.act === "lock"; x: 72; y: 48; icon: "󰌆"; size: 26; color: Cute.butter; rotation: Math.sin(pg.wob * 2) * 15 }                 // and a key
        Text { visible: w.act === "exit"; x: 46; y: 40; text: "bye bye!"; color: Cute.pink; font { family: Cute.font; pixelSize: 17 } }
        Text { visible: w.act === "reboot"; x: 40; y: 40; text: "wheee!"; color: Cute.mint; font { family: Cute.font; pixelSize: 17 } }
        Text { visible: w.act === "poweroff"; x: 34; y: 40; text: "goodnight…"; color: Cute.subtext; font { family: Cute.font; pixelSize: 17 } }
        Column {
            y: 150; spacing: 9
            Power { icon: "󰌾"; label: "lock"; cmd: "$HOME/.local/bin/cute-lock"; act: "lock" }
            Power { icon: "󰒲"; label: "sleep"; cmd: "systemctl suspend"; act: "suspend" }
            Power { icon: "󰍃"; label: "log out"; cmd: "hyprctl dispatch exit"; act: "exit"; hold: true }
            Power { icon: "󰜉"; label: "restart"; cmd: "systemctl reboot"; act: "reboot"; hold: true }
            Power { icon: "󰐥"; label: "turn off"; cmd: "systemctl poweroff"; act: "poweroff"; hold: true }
        }
    }

    Page {                                  // screen time (ScreenTime.qml): today's apps as pixel bars, and the week
        name: "time"; side: 1
        readonly property var day: w.page === "time" ? ScreenTime.today() : ({})
        readonly property var apps: ScreenTime.top(day, 6)
        readonly property var wk: w.page === "time" ? ScreenTime.week() : []
        readonly property real most: Math.max(1, ...wk.map(x => x.secs))
        readonly property var hues: [Cute.pink, Cute.mint, Cute.butter, Cute.mauve, Cute.peach, Cute.accent]
        id: tp
        CuteIcon { size: 44; icon: "󰅁"; onTapped: w.turn("home") }
        Text { x: 54; y: 8; text: "screen time"; color: Cute.text; font { family: Cute.font; pixelSize: 21 } }
        Text { anchors.right: parent.right; y: 12; text: "today " + w.span(ScreenTime.total(tp.day)); color: Cute.subtext; font { family: Cute.font; pixelSize: 15 } }
        Text { visible: !tp.apps.length; anchors.horizontalCenter: parent.horizontalCenter; y: 140; text: "nothing counted yet today ♡"; color: Cute.subtext; font { family: Cute.font; pixelSize: 15 } }
        Column {
            y: 62; width: parent.width; spacing: 8
            Repeater {
                model: tp.apps
                Item {
                    id: ar
                    required property var modelData
                    required property int index
                    width: parent.width; height: 34
                    Image { y: 3; width: 28; height: 28; source: ScreenTime.icon(ar.modelData.id); sourceSize { width: 56; height: 56 } smooth: false; asynchronous: true }
                    Text { x: 38; y: 0; width: 200; elide: Text.ElideRight; text: ScreenTime.name(ar.modelData.id).toLowerCase(); color: Cute.text; font { family: Cute.font; pixelSize: 14 } }
                    Text { anchors.right: parent.right; y: 0; text: w.span(ar.modelData.secs); color: Cute.subtext; font { family: Cute.font; pixelSize: 13 } }
                    Row {                   // the bar, in 8 px blocks
                        x: 38; y: 20; spacing: 2
                        Repeater {
                            model: Math.min(33, Math.max(1, Math.round(ar.modelData.secs / tp.apps[0].secs * 33)))
                            Rectangle { width: 8; height: 10; color: tp.hues[ar.index % 6] }
                        }
                    }
                }
            }
        }
        Text { x: 0; y: 326; text: "this week"; color: Cute.text; font { family: Cute.font; pixelSize: 17 } }
        Row {
            x: 6; y: 352; spacing: 20
            Repeater {
                model: tp.wk
                Item {
                    id: wd
                    required property var modelData
                    required property int index
                    width: 36; height: 146
                    readonly property int blocks: modelData.secs ? Math.min(10, Math.max(1, Math.round(modelData.secs / tp.most * 10))) : 0   // capped: for a moment `most` is still old (1), which asked for ~85,000 blocks and froze the panel for 6 s
                    Column {
                        anchors.bottom: lbl.top; anchors.bottomMargin: 4; anchors.horizontalCenter: parent.horizontalCenter; spacing: 2
                        Repeater { model: wd.blocks; Rectangle { width: 24; height: 8; color: wd.index === 6 ? Cute.pink : Cute.mauve } }
                    }
                    Text { id: lbl; anchors.bottom: hrs.top; anchors.horizontalCenter: parent.horizontalCenter; text: wd.modelData.label; color: wd.index === 6 ? Cute.pink : Cute.subtext; font { family: Cute.font; pixelSize: 12 } }
                    Text { id: hrs; anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; text: wd.modelData.secs >= 3600 ? (wd.modelData.secs / 3600).toFixed(1) + "h" : Math.round(wd.modelData.secs / 60) + "m"; color: Cute.subtext; font { family: Cute.font; pixelSize: 11 } }
                }
            }
        }
    }

    Page {
        name: "notes"; side: 1
        CuteIcon { size: 44; icon: "󰅁"; onTapped: w.turn("home") }
        Text { x: 54; y: 8; text: "notifications"; color: Cute.text; font { family: Cute.font; pixelSize: 21 } }
        CuteChip { visible: w.notes.length > 0; anchors.right: parent.right; y: 8; text: "clear all"; onTapped: Notes.clear() }
        PixSprite { visible: w.notes.length === 0; art: "ghost"; c: 7; x: 130; y: 160; body: Cute.pink; mood: "happy" }
        Text { visible: w.notes.length === 0; anchors.horizontalCenter: parent.horizontalCenter; y: 312; text: "all caught up!"; color: Cute.subtext; font { family: Cute.font; pixelSize: 17 } }
        ListView {
            id: nl
            y: 58; width: parent.width; height: parent.height - 58
            clip: true; spacing: 8; boundsBehavior: Flickable.StopAtBounds
            model: ScriptModel { values: w.notes; objectProp: "uid" }
            removeDisplaced: Transition { NumberAnimation { property: "y"; duration: 160 } }
            delegate: Item {
                id: n
                required property var modelData
                width: nl.width; height: Math.max(58, tx.height + 20)
                PixBox { anchors.fill: parent; radius: 12; color: Qt.alpha(n.modelData.urgent ? Cute.accent : Cute.text, n.modelData.urgent ? 0.22 : nm.containsMouse ? 0.11 : 0.06) }
                MouseArea { id: nm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { w.close(); Notes.activate(n.modelData.uid); } }
                Rectangle {
                    x: 10; y: 10; width: 38; height: 38; color: Cute.surface1
                    Text { anchors.centerIn: parent; visible: pic.status !== Image.Ready; text: (n.modelData.app || "?").charAt(0).toLowerCase(); color: w.tint; font { family: Cute.font; pixelSize: 18 } }
                    Image { id: pic; anchors.fill: parent; asynchronous: true; sourceSize { width: 76; height: 76 } fillMode: Image.PreserveAspectCrop
                        source: { let i = String(n.modelData.icon || ""); return !i ? "" : i.startsWith("image:") ? i : i.startsWith("/") ? "file://" + i : i.startsWith("file:") ? i : Quickshell.iconPath(i, true); } }
                }
                Column {
                    id: tx
                    x: 58; y: 10; width: parent.width - 94
                    Text { width: parent.width; elide: Text.ElideRight; text: n.modelData.title || n.modelData.app; textFormat: Text.PlainText; color: Cute.text; font { family: Cute.soft; pixelSize: 15; weight: Font.DemiBold } }
                    Text { visible: text !== ""; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; text: n.modelData.body; textFormat: Text.PlainText; color: Cute.subtext; font { family: Cute.soft; pixelSize: 13 } }
                    Text { width: parent.width; elide: Text.ElideRight; text: n.modelData.app + " · " + w.ago(n.modelData.time); textFormat: Text.PlainText; color: Qt.alpha(Cute.subtext, 0.65); font { family: Cute.soft; pixelSize: 12 } }
                }
                CuteIcon { anchors { right: parent.right; rightMargin: 4 } y: 4; size: 30; icon: "󰅖"; opacity: nm.containsMouse || hv.hovered ? 1 : 0.35; onTapped: { Notes.dismiss(n.modelData.uid); } HoverHandler { id: hv } }
            }
        }
    }
}
