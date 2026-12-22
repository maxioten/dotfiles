// Volume (Super+V): turn the dial around the bunny; its ears and the little bars follow whatever is playing.
// Below: where sound comes out, the microphone, and apps that are playing.  Keys: ← → volume · M mute · Esc
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

CutePanel {
    id: w
    panel: "volume"
    bodyW: 400
    bodyH: 404 + (mic ? 62 : 0) + Math.min(3, apps.length) * 62

    readonly property var nodes: Pipewire.nodes.values
    readonly property var outs: nodes.filter(n => !n.isStream && n.isSink && n.audio)
    readonly property var mics: nodes.filter(n => !n.isStream && !n.isSink && n.audio && !String(n.name).endsWith(".monitor") && n.properties["device.class"] !== "monitor")
    readonly property var apps: nodes.filter(n => n.isStream && n.audio && (n.type & PwNodeType.AudioOutStream) === PwNodeType.AudioOutStream
        && !/^(org\.)?(cute-sfx)/.test((n.properties["application.id"] || "") + (n.properties["application.name"] || "")) && !/^cute_eq/.test(n.name))
    readonly property PwNode out: Pipewire.defaultAudioSink
    readonly property PwNode mic: Pipewire.defaultAudioSource
    readonly property real vol: out && out.audio ? Math.min(1, out.audio.volume) : 0
    readonly property bool off: !!out && !!out.audio && out.audio.muted
    PwObjectTracker { objects: w.nodes }
    scene: [
        Canvas {                                // wallpaper with little hearts, a shelf
            anchors.fill: parent; renderStrategy: Canvas.Immediate
            readonly property string key: [width, height, Cute.base].join()
            onKeyChanged: requestPaint()
            onPaint: {
                let g = getContext("2d"), W = width, H = height, wall = Qt.tint(Cute.base, Qt.alpha(Cute.pink, 0.08));
                g.clearRect(0, 0, W, H); g.fillStyle = String(wall); g.fillRect(0, 0, W, H);
                g.fillStyle = String(Qt.lighter(wall, 1.12));
                for (let y = 12, r = 0; y < H; y += 36, r++) for (let x = 12 + r % 2 * 24; x < W; x += 48) { g.fillRect(x, y, 4, 4); g.fillRect(x + 8, y, 4, 4); g.fillRect(x - 2, y + 4, 16, 4); g.fillRect(x + 2, y + 8, 8, 4); g.fillRect(x + 4, y + 12, 4, 2); }
                g.fillStyle = String(Qt.tint(Cute.peach, Qt.alpha(Cute.shade, 0.55))); g.fillRect(0, 298, W, 10);
                g.fillStyle = String(Qt.alpha(Cute.shade, 0.5)); g.fillRect(0, 308, W, 6);
            }
        },
        Item {                                  // the radio around the dial
            x: 36; y: 26; width: 376; height: 272
            PixBox { anchors.fill: parent; radius: 30; u: 6; color: Qt.tint(Cute.surface0, Qt.alpha(Cute.pink, 0.15)); line: Cute.crust }
            PixBox { x: 12; y: 12; width: parent.width - 24; height: parent.height - 24; radius: 22; u: 6; color: Cute.isLight ? Cute.candy("#b48ef0", 0.26) : Qt.darker(Cute.surface0, 1.1) }      // light: a lilac screen (darker() of near-white was grey)
            Repeater {                          // speaker holes, they shake with the sound
                model: 2
                Grid {
                    required property int index
                    x: index ? 318 : 24; y: 66; columns: 3; spacing: 6
                    Repeater { model: 18; Rectangle { required property int index; width: 6; height: 6; color: Cute.crust; transform: Translate { y: w.beat > 0.2 && index % 2 ? -2 : 0 } } }
                }
            }
            Repeater { model: 2; PixBox { required property int index; x: index ? 314 : 30; y: 222; width: 32; height: 32; radius: 16; u: 4; color: Cute.surface1; line: Cute.crust; Rectangle { anchors.centerIn: parent; width: 4; height: 12; color: Cute.text; rotation: index ? 45 : -30 } } }
            Repeater { model: 2; Rectangle { required property int index; x: index ? 300 : 40; y: parent.height; width: 36; height: 10; color: Cute.crust } }
        }
    ]
    PwNodePeakMonitor { id: peak; node: w.out; enabled: w.open && !!w.out }
    property real beat: w.off ? 0 : Math.min(1, peak.peak * 1.4)
    Behavior on beat { NumberAnimation { duration: 90 } }

    function nice(n) {
        let s = n ? n.properties["device.description"] || n.description || n.name || "" : "";
        if (n && (n.name === "cute_eq")) return "equalizer";
        if (/HD Audio|Analog Stereo/.test(s) && /pci/.test(n.name)) return n.isSink ? "laptop speakers" : "laptop microphone";
        return s.replace(/ (Analog Stereo|Digital Stereo.*|Mono)$/, "");
    }
    function face(n) { let t = (nice(n) + " " + (n ? n.name : "")).toLowerCase(); return /pod|head|ear|bud|bluez/.test(t) ? "󰋋" : /hdmi|displayport/.test(t) ? "󰍹" : /equalizer/.test(t) ? "󰺢" : "󰓃"; }
    function set(n, v) { if (!n || !n.audio) return; n.audio.volume = v; if (v > 0) n.audio.muted = false; }
    function mute(n) { if (n && n.audio) n.audio.muted = !n.audio.muted; }
    property int notch: -1
    function dialTo(v) { v = Math.max(0, Math.min(1, v)); let n = Math.round(v * 10); if (n !== notch) { if (notch >= 0) Cute.sfx("tick"); notch = n; } set(out, v); }

    keys.Keys.onPressed: e => {
        e.accepted = true;
        if (Vim.key(e, false) === Qt.Key_Right || Vim.key(e, false) === Qt.Key_Up) w.dialTo(w.vol + 0.05);
        else if (Vim.key(e, false) === Qt.Key_Left || Vim.key(e, false) === Qt.Key_Down) w.dialTo(w.vol - 0.05);
        else if (Vim.key(e, false) === Qt.Key_M) { Cute.click(); w.mute(w.out); }
        else e.accepted = false;
    }

    Item {
        id: dial
        readonly property color hue: w.off ? Cute.overlay0 : w.tint
        anchors.horizontalCenter: parent.horizontalCenter
        y: 4; width: 294; height: 276
        Canvas {                        // the ring, one block at a time
            width: 294; height: 276
            readonly property string key: [Math.round(w.vol * 60), dial.hue, Cute.surface0].join()
            onKeyChanged: requestPaint()
            onPaint: {
                let g = getContext("2d"), c = 6, lit = Math.round(w.vol * 60) / 60, on = String(dial.hue), edge = String(Qt.lighter(dial.hue, 1.15)), off = String(Cute.surface0);
                g.clearRect(0, 0, width, height);
                for (let y = 0; y < 46; y++)
                    for (let x = 0; x < 49; x++) {
                        let dx = x - 24, dy = y - 23, d = Math.hypot(dx, dy);
                        if (d < 18.6 || d > 22.4) continue;
                        let a = (Math.atan2(dy, dx) * 180 / Math.PI - 135 + 720) % 360;
                        if (a > 270) continue;
                        g.fillStyle = a / 270 <= lit ? (d > 21.2 ? edge : on) : off;
                        g.fillRect(x * c, y * c, c, c);
                    }
            }
        }
        PixSprite {
            readonly property real a: (135 + 270 * w.vol) * Math.PI / 180
            art: "heart"; c: dm.pressed ? 7 : 6; accent: Cute.isLight ? Cute.accent : Cute.text; body: Cute.accent
            x: Math.round((147 + Math.cos(a) * 123 - width / 2) / 2) * 2; y: Math.round((141 + Math.sin(a) * 123 - height / 2) / 2) * 2
        }
        MouseArea {
            id: dm
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            property bool turning: false
            function at(e) { let a = Math.atan2(e.y - 141, e.x - 147) * 180 / Math.PI - 135; a = (a + 720) % 360; return a > 315 ? 0 : Math.min(1, a / 270); }
            onPressed: e => { turning = Math.hypot(e.x - 147, e.y - 141) > 84; if (turning) w.dialTo(at(e)); else { Cute.click(); w.mute(w.out); } }
            onPositionChanged: e => { if (turning) { let v = at(e); if (Math.abs(v - w.vol) < 0.6) w.dialTo(v); } }
            onWheel: e => w.dialTo(w.vol + (e.angleDelta.y > 0 ? 0.05 : -0.05))
        }
        Item {                          // bunny: ears go up with the music and hang when muted
            x: 87; y: 104 - hop
            readonly property int hop: Math.round(w.beat * 2) * 6
            Repeater {
                model: [18, 72]
                PixSprite { required property int modelData; art: "ear"; c: 6; body: Cute.pink; x: modelData; y: w.off ? -18 : -48 - Math.round(w.beat * 2) * 6 }
            }
            PixSprite { art: "bunny"; c: 6; body: Cute.pink; alive: w.shown; look: w.look; mood: w.off ? "sleepy" : w.beat > 0.06 ? "happy" : "awake" }
        }
        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 206; text: w.off ? "muted" : Math.round(w.vol * 100) + "%"; color: Cute.text; font { family: Cute.font; pixelSize: 41 } }
        Row {                           // little bars that jump with the music
            anchors.horizontalCenter: parent.horizontalCenter; y: 254; height: 20; spacing: 4
            Repeater { model: 13; Rectangle { required property int index; width: 6; height: 4 + Math.round(w.beat * 4 * (0.3 + 0.7 * Math.abs(Math.sin(index * 2.4 + w.beat * 3)))) * 4; y: 20 - height; color: index % 3 ? w.tint : Cute.mauve } }
        }
    }
    Text { id: dev; property string over: ""; anchors.horizontalCenter: parent.horizontalCenter; y: 288; text: over || w.nice(w.out); color: Cute.subtext; font { family: Cute.font; pixelSize: 17 } textFormat: Text.PlainText }
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 320; spacing: 14
        Repeater {
            model: w.outs
            Item {
                id: o
                required property var modelData
                readonly property bool on: modelData === w.out
                width: 60; height: 60
                transform: Hop { press: om.pressed }
                PixBox { anchors.fill: parent; radius: 18; color: o.on ? w.tint : Qt.alpha(Cute.wash, om.containsMouse ? 0.16 : 0.08) }
                PixIcon { anchors.centerIn: parent; anchors.verticalCenterOffset: om.pressed ? 2 : 0; icon: w.face(o.modelData); size: 39; color: o.on ? Cute.crust : Cute.text }
                MouseArea { id: om; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onContainsMouseChanged: dev.over = containsMouse ? w.nice(o.modelData) : ""; onClicked: { Cute.sfx("on"); Pipewire.preferredDefaultAudioSink = o.modelData; } }
            }
        }
    }
    Column {
        y: 400; width: parent.width; spacing: 8
        CuteSlider {
            visible: !!w.mic
            width: parent.width - (w.mics.length > 1 ? 46 : 0)
            icon: off ? "󰍭" : "󰍬"; label: w.mic ? w.nice(w.mic).replace("laptop microphone", "laptop mic") + (/mic/.test(w.nice(w.mic)) ? "" : " mic") : ""
            value: w.mic && w.mic.audio ? w.mic.audio.volume : 0
            off: !!w.mic && !!w.mic.audio && w.mic.audio.muted
            tint: Cute.mauve
            onMoved: v => w.set(w.mic, v); onIconTapped: w.mute(w.mic)
            CuteIcon { visible: w.mics.length > 1; size: 40; x: parent.width + 6; anchors.bottom: parent.bottom; color: Qt.alpha(Cute.wash, 0.07); icon: "󰓡"; onTapped: Pipewire.preferredDefaultAudioSource = w.mics[(w.mics.indexOf(w.mic) + 1) % w.mics.length] }
        }
        Repeater {
            model: w.apps.slice(0, 3)
            CuteSlider {
                required property var modelData
                width: parent.width
                icon: off ? "󰝟" : "󰎇"; tint: Cute.peach
                label: modelData.properties["application.name"] || modelData.description || modelData.name
                value: modelData.audio ? modelData.audio.volume : 0
                off: !!modelData.audio && modelData.audio.muted
                onMoved: v => w.set(modelData, v); onIconTapped: w.mute(modelData)
            }
        }
    }
}
