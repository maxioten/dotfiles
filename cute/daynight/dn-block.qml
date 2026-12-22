// DAYNIGHT-BEGIN
Item {
    id: dnFx
    anchors.fill: parent
    z: 2.4

    readonly property string wp: barWindow.currentWallpaperPath
    readonly property bool wanted: wp.indexOf("@MATCH@") !== -1 && barWindow.isVideo(wp) && !cfgOff
    visible: wanted && !barWindow.isPreloading && barWindow.transitionProgress >= 1.0
             && dnMask.status === Image.Ready && dnLight.status === Image.Ready

    readonly property real lat: @LAT@
    readonly property real lon: @LON@
    readonly property var keys: @KEYS@
    readonly property real sa: width / Math.max(1, height)
    readonly property vector2d vidScale: sa < 16 / 9 ? Qt.vector2d(sa / (16 / 9), 1) : Qt.vector2d(1, (16 / 9) / sa)

    // daynight.json: {"off": false, "elev": null (force a sun elevation in degrees), "hour": null (force local hour)}
    property bool cfgOff: false
    property var cfgElev: null
    property var cfgHour: null
    property real elev: 2
    property real hour: 12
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
        property vector2d vidScale: dnFx.vidScale
        property vector4d zen: dnFx.v4(dnFx.p.zen ? dnFx.hx2(dnFx.p.zen) : null, 1)
        property vector4d hor: dnFx.v4(dnFx.p.hor ? dnFx.hx2(dnFx.p.hor) : null, 1)
        property vector4d cShade: dnFx.v4(dnFx.p.cShade ? dnFx.hx2(dnFx.p.cShade) : null, 1)
        property vector4d cLit: dnFx.v4(dnFx.p.cLit ? dnFx.hx2(dnFx.p.cLit) : null, 1)
        property vector4d skyMul: dnFx.v4(dnFx.p.skyMul, dnFx.p.origW !== undefined ? dnFx.p.origW : 1)
        property vector4d cityMul: dnFx.v4(dnFx.p.cityMul, dnFx.p.cityDesat || 0)
        property vector4d intMul: dnFx.v4(dnFx.p.intMul, dnFx.p.intDesat || 0)
        property vector4d winAdd: dnFx.v4(dnFx.p.winAdd ? dnFx.hx2(dnFx.p.winAdd) : null, dnFx.p.winAmt || 0)
        property vector4d misc: Qt.vector4d(dnFx.p.lights || 0, dnFx.p.monitor || 0, dnFx.p.stars || 0, dnFx.activity)
        property vector4d clock: dnFx.clock
        fragmentShader: "file://" + Quickshell.env("HOME") + "/.config/cute/daynight/dn.frag.qsb"
    }
    // colours may arrive as hex strings (exact keyframe) or arrays (interpolated)
    function hx2(v) { return typeof v === "string" ? hx(v) : v; }
}
// DAYNIGHT-END
