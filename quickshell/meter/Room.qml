pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The light in the wallpaper room right now: same sun, keyframes and daynight.json as the wallpaper itself
// (~/.config/cute/daynight), so the skins get brighter and darker together with it.
Singleton {
    id: r
    readonly property string dir: Quickshell.env("HOME") + "/.config/cute/"
    property real lat: 0
    property real lon: 0
    property var keys: []
    property bool off: false
    property var forced: null
    property vector4d intMul: Qt.vector4d(1, 1, 1, 0)
    property vector4d winAdd: Qt.vector4d(0, 0, 0, 0)
    property real monitor: 0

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
        if (off || !keys.length) { intMul = Qt.vector4d(1, 1, 1, 0); winAdd = Qt.vector4d(0, 0, 0, 0); monitor = 0; return; }
        let e = Math.max(-90, Math.min(90, forced !== null ? forced : sunElev(new Date())));
        for (let i = 0; i < keys.length - 1; i++) {
            let a = keys[i], b = keys[i + 1];
            if (e < a.e || e > b.e) continue;
            let f = (e - a.e) / (b.e - a.e); f = f * f * (3 - 2 * f);
            let m = lerp(a.intMul, b.intMul, f), w = lerp(a.winAdd, b.winAdd, f);
            intMul = Qt.vector4d(m[0], m[1], m[2], lerp(a.intDesat, b.intDesat, f));
            winAdd = Qt.vector4d(w[0], w[1], w[2], lerp(a.winAmt, b.winAmt, f));
            monitor = lerp(a.monitor, b.monitor, f);
            break;
        }
    }
    Timer { interval: 60000; repeat: true; running: !Sys.covered; triggeredOnStart: true; onTriggered: r.update() }
    FileView { path: r.dir + "place.json"; printErrors: false; onLoaded: { try { let j = JSON.parse(text()); r.lat = +j.lat; r.lon = +j.lon; } catch (e) {} r.update(); } }
    FileView { path: r.dir + "daynight/dn-keys.json"; watchChanges: true; onFileChanged: reload(); onLoaded: { try { r.keys = JSON.parse(text()).keys; } catch (e) {} r.update(); } }
    FileView { path: r.dir + "daynight/daynight.json"; watchChanges: true; onFileChanged: reload(); onLoaded: { try { let j = JSON.parse(text()); r.off = !!j.off; r.forced = typeof j.elev === "number" ? j.elev : null; } catch (e) {} r.update(); } }
}
