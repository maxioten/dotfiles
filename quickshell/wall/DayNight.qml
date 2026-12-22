// made by make.py, don't edit
import QtQuick
import Quickshell
import Quickshell.Io as DnIo
import Quickshell.Wayland as DnWl

// DAYNIGHT-BEGIN
Item {
    id: dnFx
    required property var barWindow       // Wall.qml's window
    required property Item layerA
    property Item layerB: layerA
    property var videoLoaderA: null
    property var videoLoaderB: videoLoaderA
    anchors.fill: parent
    z: 2.4

    readonly property string wp: barWindow.currentWallpaperPath
    readonly property bool wanted: wp.indexOf("wallpaper-wallsflow-com") !== -1 && barWindow.isVideo(wp) && !cfgOff
    visible: wanted && !barWindow.isPreloading && barWindow.transitionProgress >= 1.0
             && dnMask.status === Image.Ready && dnLight.status === Image.Ready

    readonly property real lat: -34.9011
    readonly property real lon: -56.1645
    readonly property var keys: [{"e": -90, "zen": "#05081a", "hor": "#17153a", "cShade": "#111530", "cLit": "#262848", "origW": 0, "skyMul": [1, 1, 1], "stars": 1.0, "cityMul": [0.2, 0.21, 0.33], "cityDesat": 0.35, "lights": 1.0, "intMul": [0.3, 0.3, 0.42], "winAmt": 0.15, "winAdd": "#04060e", "monitor": 1.0, "intDesat": 0.3}, {"e": -14, "zen": "#070a1e", "hor": "#1d1a44", "cShade": "#151935", "cLit": "#2c2c52", "origW": 0, "skyMul": [1, 1, 1], "stars": 1.0, "cityMul": [0.22, 0.23, 0.36], "cityDesat": 0.35, "lights": 1.0, "intMul": [0.31, 0.31, 0.43], "winAmt": 0.15, "winAdd": "#04060e", "monitor": 1.0, "intDesat": 0.3}, {"e": -8, "zen": "#1a1f4a", "hor": "#4b4a80", "cShade": "#363464", "cLit": "#6a5890", "origW": 0, "skyMul": [1, 1, 1], "stars": 0.35, "cityMul": [0.4, 0.4, 0.58], "cityDesat": 0.25, "lights": 0.95, "intMul": [0.46, 0.45, 0.6], "winAmt": 0.25, "winAdd": "#080a18", "monitor": 0.8, "intDesat": 0.2}, {"e": -3, "zen": "#4a4a80", "hor": "#8a6a9a", "cShade": "#6e5a8e", "cLit": "#b06a9a", "origW": 0.75, "skyMul": [0.74, 0.72, 0.86], "stars": 0.0, "cityMul": [0.72, 0.7, 0.84], "cityDesat": 0.1, "lights": 0.75, "intMul": [0.74, 0.72, 0.84], "winAmt": 0.35, "winAdd": "#0c0a16", "monitor": 0.5, "intDesat": 0.08}, {"e": 2, "zen": "#706a96", "hor": "#9268a0", "cShade": "#a968a5", "cLit": "#dd74a3", "origW": 1.0, "skyMul": [1, 1, 1], "stars": 0.0, "cityMul": [1, 1, 1], "cityDesat": 0.0, "lights": 0.4, "intMul": [1, 1, 1], "winAmt": 0.0, "winAdd": "#000000", "monitor": 0.3, "intDesat": 0}, {"e": 8, "zen": "#6f97d0", "hor": "#f0c4a6", "cShade": "#d9a3a8", "cLit": "#ffeedd", "origW": 0.15, "skyMul": [1.05, 0.98, 0.9], "stars": 0.0, "cityMul": [1.12, 1.02, 0.96], "cityDesat": 0.3, "lights": 0.08, "intMul": [1.12, 1.04, 0.98], "winAmt": 0.35, "winAdd": "#140c06", "monitor": 0.15, "intDesat": 0.12}, {"e": 20, "zen": "#4f8fdc", "hor": "#a9cff0", "cShade": "#c3d3e8", "cLit": "#fbfcff", "origW": 0, "skyMul": [1, 1, 1], "stars": 0.0, "cityMul": [1.2, 1.24, 1.34], "cityDesat": 0.65, "lights": 0.0, "intMul": [1.28, 1.28, 1.3], "winAmt": 0.45, "winAdd": "#141414", "monitor": 0.08, "intDesat": 0.38}, {"e": 90, "zen": "#3f84de", "hor": "#a2cdf2", "cShade": "#c6d6ea", "cLit": "#ffffff", "origW": 0, "skyMul": [1, 1, 1], "stars": 0.0, "cityMul": [1.25, 1.29, 1.38], "cityDesat": 0.7, "lights": 0.0, "intMul": [1.36, 1.36, 1.38], "winAmt": 0.5, "winAdd": "#181818", "monitor": 0.06, "intDesat": 0.42}]
    readonly property real sa: width / Math.max(1, height)
    readonly property vector2d vidScale: sa < 16 / 9 ? Qt.vector2d(sa / (16 / 9), 1) : Qt.vector2d(1, (16 / 9) / sa)

    // daynight.json: {"off": false, "elev": null (force a sun elevation in degrees), "hour": null (force local hour)}
    property bool cfgOff: false
    property var cfgElev: null
    property var cfgHour: null
    property bool cfgBlinds: false
    // the real weather outside the window (cute-weather writes ~/.cache/cute/weather.json); daynight.json "weather": "rain|storm|cloudy|fog|clear" to preview
    property var cfgWeather: null
    property int wcode: 0
    readonly property int code: ({ rain: 63, storm: 95, cloudy: 3, fog: 45, clear: 0 })[cfgWeather] ?? wcode
    readonly property real wRain: code >= 95 ? 1 : (code >= 80 && code <= 82) ? 0.85 : (code >= 61 && code <= 67) ? 0.7 : (code >= 51 && code <= 57) ? 0.35 : 0
    readonly property real wCloud: code >= 51 ? 0.85 : code === 3 ? 0.6 : code === 2 ? 0.3 : (code >= 45 && code <= 48) ? 0.5 : 0
    readonly property real wFog: code >= 45 && code <= 48 ? 0.8 : wRain > 0.6 ? 0.25 : 0
    property real flash: 0
    property real rainT: 0
    NumberAnimation on rainT { from: 0; to: 100000; duration: 100000000; loops: Animation.Infinite; running: dnFx.wRain > 0 && dnFx.visible }
    // focus mode: she puts her phone down and works. Her hand (frames in dn-focus.png: 0 rest, 1/2 finger taps,
    // 3 lifted, 4 reaching, 5 stretch) plays little scenes: typing bursts, a reach for something, hovering to think, a stretch.
    property int hand: 0
    property var steps: []
    property bool wantPose: focusOn || cfgBlinds
    property bool posed: false                             // the patch is showing (else the video's own girl, phone in hand)
    onWantPoseChanged: {                                   // put the phone down (frames 6..9) or pick it back up (backwards)
        steps = wantPose ? [[6, 230], [7, 230], [8, 230], [8, 420], [9, 230], [0, 600]]
                         : [[0, 150], [9, 230], [8, 380], [7, 230], [6, 260], [-1, 0]];
        posed = true; handT.interval = 30; handT.restart();
    }
    function scene() {
        let r = Math.random(), s = [];
        if (r < 0.55) {                                    // type a burst
            let n = 4 + Math.floor(Math.random() * 10);
            for (let i = 0; i < n; i++) { s.push([Math.random() < 0.55 ? 1 : 2, 70 + Math.random() * 60]); s.push([0, 50 + Math.random() * 110]); }
            s.push([0, 500 + Math.random() * 1400]);
        } else if (r < 0.72) {                             // reach over, tap a few things there, come back
            s.push([4, 350 + Math.random() * 300]); s.push([0, 90]); s.push([4, 200]); s.push([1, 90]); s.push([4, 260 + Math.random() * 400]);
            s.push([0, 700 + Math.random() * 900]);
        } else if (r < 0.88) {                             // hover, thinking, then a few slow taps
            s.push([3, 900 + Math.random() * 1600]); s.push([0, 250]);
            for (let i = 0; i < 3; i++) { s.push([1, 110]); s.push([0, 320 + Math.random() * 300]); }
        } else {                                           // stretch the fingers
            s.push([5, 450]); s.push([0, 160]); s.push([5, 380]); s.push([0, 1200 + Math.random() * 1500]);
        }
        return s;
    }
    Timer {
        id: handT
        running: dnFx.posed && dnFx.visible; repeat: true; interval: 300
        onTriggered: {
            if (!dnFx.steps.length) {
                if (!dnFx.wantPose) { dnFx.posed = false; return; }
                dnFx.steps = dnFx.scene();
            }
            let st = dnFx.steps.shift();
            if (st[0] < 0) { dnFx.posed = false; dnFx.hand = 0; return; }
            dnFx.hand = st[0]; interval = Math.max(40, st[1]);
        }
    }
    SequentialAnimation {        // lightning now and then in a storm: two quick flashes
        running: dnFx.code >= 95; loops: Animation.Infinite
        PauseAnimation { duration: 6000 + Math.random() * 9000 }
        NumberAnimation { target: dnFx; property: "flash"; to: 1; duration: 60 }
        NumberAnimation { target: dnFx; property: "flash"; to: 0.1; duration: 120 }
        NumberAnimation { target: dnFx; property: "flash"; to: 0.8; duration: 50 }
        NumberAnimation { target: dnFx; property: "flash"; to: 0; duration: 500 }
    }
    DnIo.FileView {
        id: wxFile; printErrors: false
        path: Quickshell.env("HOME") + "/.cache/cute/weather.json"
        watchChanges: true; onFileChanged: reload()
        onLoaded: { try { let j = JSON.parse(text()); dnFx.wcode = +j.current_code || 0; } catch (e) {} }
    }
    // window blinds come down while focus mode is on (its state file exists only then); daynight.json "blinds": true to preview
    property bool focusOn: false
    property real blindsDown: wantPose ? 1 : 0
    Behavior on blindsDown { NumberAnimation { duration: 2200; easing.type: Easing.InOutQuad } }
    DnIo.FileView { id: focusFlag; printErrors: false; path: Quickshell.env("HOME") + "/.local/state/focus-mode"; onLoaded: dnFx.focusOn = true; onLoadFailed: dnFx.focusOn = false }
    Timer { interval: 1500; repeat: true; running: dnFx.wanted; onTriggered: focusFlag.reload() }
    property real elev: 2
    property real hour: 12
    // bedtime: from 23:00 the room's lamps go low (over half an hour), back up from 05:00. Only the monitor stays bright.
    readonly property real sleepy: hour >= 23 ? Math.min(1, (hour - 23) * 2) : hour < 5 ? 1 : hour < 5.5 ? 1 - (hour - 5) * 2 : 0
    // a stretch break: after 50 minutes at the laptop without a 5-minute pause, she puts the phone down and stretches
    property int busyMin: 0
    DnWl.IdleMonitor { id: dnAway; timeout: 300; respectInhibitors: true }
    Timer {
        interval: 60000; repeat: true; running: true
        onTriggered: {
            if (dnAway.isIdle) { dnFx.busyMin = 0; return; }
            dnFx.busyMin++;
            if (dnFx.busyMin >= 50) { dnFx.busyMin = 0; dnFx.stretchBreak(); }
        }
    }
    DnIo.IpcHandler {                     // qs -c wall ipc call room stretch | status
        target: "room"
        function stretch(): void { dnFx.stretchBreak(); }
        function status(): string { return "busy " + dnFx.busyMin + " min, sleepy " + dnFx.sleepy.toFixed(2) + ", posed " + dnFx.posed; }
    }
    function stretchBreak() {
        let st = [[5, 520], [0, 200], [5, 620], [0, 260], [5, 480], [0, 900]];
        if (posed && wantPose) { steps = st.concat(steps); return; }          // in focus mode the phone is already down
        if (posed) return;
        steps = [[6, 230], [7, 230], [8, 230], [9, 230], [0, 400]].concat(st, [[0, 150], [9, 230], [8, 300], [7, 230], [6, 260], [-1, 0]]);
        posed = true; handT.interval = 30; handT.restart();
        Quickshell.execDetached(["notify-send", "-a", "Room", "Stretch time ♡", "50 minutes at the laptop. She's stretching, maybe you too?"]);
    }
    property var p: ({})
    property vector4d clock: Qt.vector4d(-1, 0, 0, 0)          // desk clock digits, HHMM

    function sunElev(dt) {
        var rad = Math.PI / 180;
        var d = dt.getTime() / 86400000 - 10957.5;               // days since J2000 (UTC)
        var g = (357.529 + 0.98560028 * d) * rad;
        var q = 280.459 + 0.98564736 * d;
        var Ls = (q + 1.915 * Math.sin(g) + 0.020 * Math.sin(2 * g)) * rad;
        var ob = (23.439 - 0.00000036 * d) * rad;
        var ra = Math.atan2(Math.cos(ob) * Math.sin(Ls), Math.cos(Ls));
        var dec = Math.asin(Math.sin(ob) * Math.sin(Ls));
        var gmst = (18.697374558 + 24.06570982441908 * d) % 24;
        var ha = (gmst * 15 + lon) * rad - ra;
        var la = lat * rad;
        return Math.asin(Math.sin(la) * Math.sin(dec) + Math.cos(la) * Math.cos(dec) * Math.cos(ha)) / rad;
    }
    function hx(s) { return [parseInt(s.substr(1, 2), 16) / 255, parseInt(s.substr(3, 2), 16) / 255, parseInt(s.substr(5, 2), 16) / 255]; }
    function lerp(a, b, f) {
        if (typeof a === "string") { a = hx(a); b = hx(b); }
        if (Array.isArray(a)) return a.map(function (v, i) { return v + (b[i] - v) * f; });
        return a + (b - a) * f;
    }
    function update() {
        var now = new Date();
        elev = cfgElev !== null ? cfgElev : sunElev(now);
        hour = cfgHour !== null ? cfgHour : now.getHours() + now.getMinutes() / 60;
        var k = keys, e = Math.max(-90, Math.min(90, elev)), out = {};
        for (var i = 0; i < k.length - 1; i++) {
            if (e >= k[i].e && e <= k[i + 1].e) {
                var f = (e - k[i].e) / (k[i + 1].e - k[i].e);
                f = f * f * (3 - 2 * f);
                for (var n in k[i]) if (n !== "e") out[n] = lerp(k[i][n], k[i + 1][n], f);
                break;
            }
        }
        p = out;
    }
    // share of windows with the lights on: busy in the evening, few after midnight
    readonly property real activity: {
        var h = hour;
        if (h >= 17 && h < 22) return 0.85;
        if (h >= 22) return 0.85 - (h - 22) * 0.15;
        if (h < 4) return 0.55 - h * 0.07;
        if (h < 7) return 0.27 + (h - 4) * 0.08;
        return 0.6;
    }
    function v4(a, w) { return a ? Qt.vector4d(a[0], a[1], a[2], w) : Qt.vector4d(0, 0, 0, w); }

    Timer {
        interval: 60000; repeat: true; triggeredOnStart: true
        running: dnFx.wanted
        onTriggered: dnFx.update()
    }

    // the pixel clock on the desk shows the real time (checked often so it's right after suspend too)
    function tick() {
        var now = new Date();
        var h = cfgHour !== null ? Math.floor(cfgHour) % 24 : now.getHours();
        var m = cfgHour !== null ? Math.floor((cfgHour % 1) * 60 + 0.001) : now.getMinutes();
        clock = Qt.vector4d(Math.floor(h / 10), h % 10, Math.floor(m / 10), m % 10);
    }
    onCfgHourChanged: tick()
    Timer {
        interval: 2000; repeat: true; triggeredOnStart: true
        running: dnFx.wanted
        onTriggered: dnFx.tick()
    }

    DnIo.FileView {
        path: Quickshell.env("HOME") + "/.config/cute/daynight/daynight.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                var j = JSON.parse(text());
                dnFx.cfgOff = !!j.off;
                dnFx.cfgElev = (typeof j.elev === "number") ? j.elev : null;
                dnFx.cfgHour = (typeof j.hour === "number") ? j.hour : null;
                dnFx.cfgBlinds = !!j.blinds;
                dnFx.cfgWeather = typeof j.weather === "string" ? j.weather : null;
            } catch (e) { dnFx.cfgElev = null; dnFx.cfgHour = null; }
            dnFx.update();
        }
    }

    Image {
        id: dnMask
        source: dnFx.wanted ? "file://" + Quickshell.env("HOME") + "/.config/cute/daynight/assets/dn-mask.png" : ""
        visible: false; smooth: false; mipmap: false; asynchronous: true
    }
    Image {
        id: dnPose
        source: dnFx.wanted ? "file://" + Quickshell.env("HOME") + "/.config/cute/daynight/assets/dn-focus.png" : ""
        visible: false; smooth: false; mipmap: false; asynchronous: true
    }
    Image {
        id: dnLight
        source: dnFx.wanted ? "file://" + Quickshell.env("HOME") + "/.config/cute/daynight/assets/dn-light.png" : ""
        visible: false; smooth: true; asynchronous: true
    }
    ShaderEffectSource {
        id: dnSrc
        sourceItem: barWindow.activeLayer === 0 ? layerA : layerB
        live: dnFx.visible
        hideSource: dnFx.visible
        visible: false
    }
    ShaderEffect {
        anchors.fill: parent
        property variant src: dnSrc
        property variant mask: dnMask
        property variant light: dnLight
        property variant pose: dnPose
        property vector2d vidScale: dnFx.vidScale
        property vector4d zen: dnFx.v4(dnFx.p.zen ? dnFx.hx2(dnFx.p.zen) : null, 1)
        property vector4d hor: dnFx.v4(dnFx.p.hor ? dnFx.hx2(dnFx.p.hor) : null, 1)
        property vector4d cShade: dnFx.v4(dnFx.p.cShade ? dnFx.hx2(dnFx.p.cShade) : null, 1)
        property vector4d cLit: dnFx.v4(dnFx.p.cLit ? dnFx.hx2(dnFx.p.cLit) : null, 1)
        property vector4d skyMul: dnFx.v4(dnFx.p.skyMul, dnFx.p.origW !== undefined ? dnFx.p.origW : 1)
        property vector4d cityMul: dnFx.v4(dnFx.p.cityMul, dnFx.p.cityDesat || 0)
        property vector4d intMul: { let v = dnFx.v4(dnFx.p.intMul, dnFx.p.intDesat || 0), k = 1 - 0.3 * dnFx.sleepy; return Qt.vector4d(v.x * k, v.y * k, v.z * (k + 0.05 * dnFx.sleepy), Math.min(1, v.w + 0.15 * dnFx.sleepy)); }
        property vector4d winAdd: dnFx.v4(dnFx.p.winAdd ? dnFx.hx2(dnFx.p.winAdd) : null, dnFx.p.winAmt || 0)
        property vector4d misc: Qt.vector4d(dnFx.p.lights || 0, dnFx.p.monitor || 0, dnFx.p.stars || 0, dnFx.activity)
        property vector4d clock: dnFx.clock
        property vector4d blinds: Qt.vector4d(dnFx.blindsDown, dnFx.rainT, dnFx.posed ? 1 : 0, dnFx.hand)
        property vector4d weather: Qt.vector4d(dnFx.wRain, dnFx.wCloud, dnFx.wFog, dnFx.flash)
        fragmentShader: "file://" + Quickshell.env("HOME") + "/.config/cute/daynight/dn.frag.qsb"
    }
    // colours may arrive as hex strings (exact keyframe) or arrays (interpolated)
    function hx2(v) { return typeof v === "string" ? hx(v) : v; }
}
// DAYNIGHT-END
