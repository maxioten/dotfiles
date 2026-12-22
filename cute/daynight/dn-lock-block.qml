// DAYNIGHT-LOCK-BEGIN
Item {
    id: dnLock
    anchors.fill: parent
    readonly property string wp: String(screenRoot.backgroundPath)
    readonly property bool wanted: wp.indexOf("@MATCH@") !== -1 && screenRoot.backgroundIsVideo && !cfgOff
    visible: wanted && videoLockLoader.item !== null && videoLockLoader.item.isReady
             && dnLockMask.status === Image.Ready && dnLockLight.status === Image.Ready && dnLockBeam.status === Image.Ready

    readonly property real lat: @LAT@
    readonly property real lon: @LON@
    readonly property var keys: @KEYS@
    readonly property real sa: width / Math.max(1, height)
    readonly property vector2d vidScale: sa < 16 / 9 ? Qt.vector2d(sa / (16 / 9), 1) : Qt.vector2d(1, (16 / 9) / sa)
    property bool cfgOff: false
    property var cfgElev: null
    property var p: ({})
    property real afternoon: 0

    function sunElev(dt) {
        var rad = Math.PI / 180;
        var d = dt.getTime() / 86400000 - 10957.5;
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
    function hx(s) { return typeof s !== "string" ? s : [parseInt(s.substr(1, 2), 16) / 255, parseInt(s.substr(3, 2), 16) / 255, parseInt(s.substr(5, 2), 16) / 255]; }
    function lerp(a, b, f) {
        a = hx(a); b = hx(b);
        if (Array.isArray(a)) return a.map(function (v, i) { return v + (b[i] - v) * f; });
        return a + (b - a) * f;
    }
    function update() {
        var e = cfgElev !== null ? cfgElev : sunElev(new Date());
        e = Math.max(-90, Math.min(90, e));
        var k = keys, out = {};
        for (var i = 0; i < k.length - 1; i++) {
            if (e >= k[i].e && e <= k[i + 1].e) {
                var f = (e - k[i].e) / (k[i + 1].e - k[i].e);
                f = f * f * (3 - 2 * f);
                for (var n in k[i]) if (n !== "e") out[n] = lerp(k[i][n], k[i + 1][n], f);
                break;
            }
        }
        p = out;
        var now = new Date(), h = now.getHours() + now.getMinutes() / 60;
        afternoon = Math.max(0, Math.min(1, (h - 11.5) / 1.0));
    }
    function v4(a, w) { return a ? Qt.vector4d(a[0], a[1], a[2], w) : Qt.vector4d(0, 0, 0, w); }

    Timer { interval: 60000; repeat: true; triggeredOnStart: true; running: dnLock.wanted; onTriggered: dnLock.update() }
    DnLockIo.FileView {
        path: Quickshell.env("HOME") + "/.config/cute/daynight/daynight.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                var j = JSON.parse(text());
                dnLock.cfgOff = !!j.off;
                dnLock.cfgElev = (typeof j.elev === "number") ? j.elev : null;
            } catch (e) { dnLock.cfgElev = null; }
            dnLock.update();
        }
    }
    Image {
        id: dnLockMask
        source: dnLock.wanted ? "file://" + Quickshell.env("HOME") + "/.config/cute/daynight/kirby/mask.png" : ""
        visible: false; smooth: false; mipmap: false; asynchronous: true
    }
    Image {
        id: dnLockBeam
        source: dnLock.wanted ? "file://" + Quickshell.env("HOME") + "/.config/cute/daynight/kirby/beam.png" : ""
        visible: false; smooth: true; asynchronous: true
    }
    Image {
        id: dnLockLight
        source: dnLock.wanted ? "file://" + Quickshell.env("HOME") + "/.config/cute/daynight/kirby/light.png" : ""
        visible: false; smooth: true; asynchronous: true
    }
    ShaderEffectSource {
        id: dnLockSrc
        sourceItem: videoLockLoader      // the Loader, not the VideoOutput: capturing the video item directly renders it tiny in a corner
        live: dnLock.visible
        hideSource: dnLock.visible
        visible: false
    }
    ShaderEffect {
        anchors.fill: parent
        property variant src: dnLockSrc
        property variant mask: dnLockMask
        property variant light: dnLockLight
        property variant beam: dnLockBeam
        property vector2d vidScale: dnLock.vidScale
        property vector4d up: dnLock.v4(dnLock.hx(dnLock.p.up), 1)
        property vector4d lo: dnLock.v4(dnLock.hx(dnLock.p.lo), 1)
        property vector4d tl: dnLock.v4(dnLock.hx(dnLock.p.tl), 1)
        property vector4d td: dnLock.v4(dnLock.hx(dnLock.p.td), 1)
        property vector4d intMul: dnLock.v4(dnLock.p.intMul, dnLock.p.intDesat || 0)
        property vector4d winAdd: dnLock.v4(dnLock.hx(dnLock.p.winAdd), dnLock.p.winAmt || 0)
        property vector4d misc: Qt.vector4d(dnLock.p.origW !== undefined ? dnLock.p.origW : 1, dnLock.p.moon !== undefined ? dnLock.p.moon : 1, dnLock.p.glow || 0, dnLock.afternoon)
        property vector4d beamCol: dnLock.v4(dnLock.hx(dnLock.p.beamCol), dnLock.p.beam || 0)
        fragmentShader: "file://" + Quickshell.env("HOME") + "/.config/cute/daynight/kirby/dn-kirby.frag.qsb"
    }
}
// DAYNIGHT-LOCK-END
