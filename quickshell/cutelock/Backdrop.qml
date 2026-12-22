import QtQuick
import QtMultimedia
import Quickshell
import Quickshell.Io

// Behind the lock face: the lock picture or video (Serpantinum's lock setting, else the Kirby room), and for the
// Kirby room the same real-sun day/night light as my wallpaper (~/.config/cute/daynight/kirby).
Item {
    id: bd
    property string path: ""
    readonly property bool isVideo: /\.(mp4|mkv|mov|webm)$/i.test(path)
    readonly property bool ready: isVideo ? shown : still.status === Image.Ready
    readonly property bool settled: ready && (!dn.wanted || dn.visible)     // the final picture is up (lit, if it gets the day/night light)
    // The video + light take 0.5-2 s to start and freeze everything meanwhile, so they wait for `live` (after the
    // melt). Until then a still of the lit room, saved by the previous lock, stands in for them.
    property bool live: true
    property bool busy: false                    // someone is typing: put off anything that stalls the screen
    readonly property string roomCache: Quickshell.env("HOME") + "/.cache/cute/lock-room.ppm"     // uncompressed: writing a PNG this big froze the lock for ~2 s
    readonly property bool quick: isVideo ? roomImg.status !== Image.Loading : still.status === Image.Ready
    property bool shown: false
    readonly property string dnDir: Quickshell.env("HOME") + "/.config/cute/daynight/kirby/"
    anchors.fill: parent

    Rectangle { anchors.fill: parent; color: Cute.crust }
    Image { id: still; anchors.fill: parent; visible: !bd.isVideo; source: !bd.isVideo && bd.path ? "file://" + bd.path : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true }
    Item {
        id: vid
        anchors.fill: parent
        visible: bd.isVideo
        Loader {                                 // the video player itself waits for `live` too (it takes ~0.3 s to make)
            anchors.fill: parent
            active: bd.isVideo && bd.live
            sourceComponent: Item {
                VideoOutput { id: out; anchors.fill: parent; fillMode: VideoOutput.PreserveAspectCrop }
                MediaPlayer {
                    source: bd.isVideo && bd.live ? "file://" + bd.path : ""
                    videoOutput: out; loops: MediaPlayer.Infinite
                    onMediaStatusChanged: if (mediaStatus === MediaPlayer.LoadedMedia || mediaStatus === MediaPlayer.BufferedMedia) play()
                    onPlaybackStateChanged: if (playbackState === MediaPlayer.PlayingState) bd.shown = true
                }
            }
        }
    }

    Item {
        id: dn
        anchors.fill: parent
        readonly property bool wanted: bd.live && bd.path.indexOf("kirby-1-wallsflow-com") !== -1 && bd.isVideo && !cfgOff
        visible: wanted && bd.shown && maskImg.status === Image.Ready && lightImg.status === Image.Ready && beamImg.status === Image.Ready
        property real lat: 0
        property real lon: 0
        readonly property var keys: [{"e": -90, "up": "#1bb8c3", "lo": "#0084ac", "tl": "#1c5088", "td": "#2a3659", "origW": 1, "moon": 1, "intMul": [0.56, 0.56, 0.72], "intDesat": 0.14, "winAmt": 0, "winAdd": "#000000", "glow": 1.35, "beam": 0, "beamCol": "#000000"}, {"e": -10, "up": "#1bb8c3", "lo": "#0084ac", "tl": "#1c5088", "td": "#2a3659", "origW": 1, "moon": 1, "intMul": [0.6, 0.6, 0.75], "intDesat": 0.12, "winAmt": 0, "winAdd": "#000000", "glow": 1.3, "beam": 0, "beamCol": "#000000"}, {"e": -4, "up": "#24306e", "lo": "#a8689a", "tl": "#3a2f62", "td": "#261f45", "origW": 0.35, "moon": 0.6, "intMul": [0.74, 0.7, 0.86], "intDesat": 0.06, "winAmt": 0.05, "winAdd": "#04030a", "glow": 1.05, "beam": 0, "beamCol": "#000000"}, {"e": 1, "up": "#4f5bb0", "lo": "#f49a84", "tl": "#4a3460", "td": "#2e2448", "origW": 0, "moon": 0.15, "intMul": [0.94, 0.84, 0.86], "intDesat": 0.0, "winAmt": 0.1, "winAdd": "#0c0504", "glow": 0.75, "beam": 0.55, "beamCol": "#ff9a7a"}, {"e": 8, "up": "#5f9be0", "lo": "#f4c99c", "tl": "#55705c", "td": "#3d5148", "origW": 0, "moon": 0, "intMul": [1.08, 0.99, 0.9], "intDesat": 0.0, "winAmt": 0.12, "winAdd": "#0e0904", "glow": 0.45, "beam": 0.85, "beamCol": "#ffc27a"}, {"e": 20, "up": "#4a98e6", "lo": "#b4def6", "tl": "#4f8f5c", "td": "#3b6c4b", "origW": 0, "moon": 0, "intMul": [1.16, 1.13, 1.08], "intDesat": 0.0, "winAmt": 0.12, "winAdd": "#0a0a08", "glow": 0.25, "beam": 0.6, "beamCol": "#ffe7c4"}, {"e": 90, "up": "#3f8fe4", "lo": "#acdaf5", "tl": "#539a60", "td": "#3d7350", "origW": 0, "moon": 0, "intMul": [1.22, 1.2, 1.17], "intDesat": 0.0, "winAmt": 0.12, "winAdd": "#0c0c0a", "glow": 0.18, "beam": 0.4, "beamCol": "#fff4e2"}]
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

        Timer { interval: 60000; repeat: true; triggeredOnStart: true; running: dn.wanted; onTriggered: dn.update() }
        FileView {
            path: Quickshell.env("HOME") + "/.config/cute/place.json"; printErrors: false
            onLoaded: try { let j = JSON.parse(text()); dn.lat = j.lat; dn.lon = j.lon; dn.update(); } catch (e) {}
        }
        FileView {
            path: Quickshell.env("HOME") + "/.config/cute/daynight/daynight.json"; printErrors: false
            onLoaded: {
                try {
                    let j = JSON.parse(text());
                    dn.cfgOff = !!j.off;
                    dn.cfgElev = (typeof j.elev === "number") ? j.elev : null;
                } catch (e) { dn.cfgElev = null; }
                dn.update();
            }
        }
        Image { id: maskImg; source: dn.wanted ? "file://" + bd.dnDir + "mask.png" : ""; visible: false; smooth: false; mipmap: false; asynchronous: true }
        Image { id: beamImg; source: dn.wanted ? "file://" + bd.dnDir + "beam.png" : ""; visible: false; smooth: true; asynchronous: true }
        Image { id: lightImg; source: dn.wanted ? "file://" + bd.dnDir + "light.png" : ""; visible: false; smooth: true; asynchronous: true }
        ShaderEffectSource { id: lightSrc; sourceItem: vid; live: dn.visible; hideSource: dn.visible; visible: false }
            ShaderEffect {
                anchors.fill: parent
                property variant src: lightSrc
                property variant mask: maskImg
                property variant light: lightImg
                property variant beam: beamImg
                property vector2d vidScale: dn.vidScale
                property vector4d up: dn.v4(dn.hx(dn.p.up), 1)
                property vector4d lo: dn.v4(dn.hx(dn.p.lo), 1)
                property vector4d tl: dn.v4(dn.hx(dn.p.tl), 1)
                property vector4d td: dn.v4(dn.hx(dn.p.td), 1)
                property vector4d intMul: dn.v4(dn.p.intMul, dn.p.intDesat || 0)
                property vector4d winAdd: dn.v4(dn.hx(dn.p.winAdd), dn.p.winAmt || 0)
                property vector4d misc: Qt.vector4d(dn.p.origW !== undefined ? dn.p.origW : 1, dn.p.moon !== undefined ? dn.p.moon : 1, dn.p.glow || 0, dn.afternoon)
                property vector4d beamCol: dn.v4(dn.hx(dn.p.beamCol), dn.p.beam || 0)
                fragmentShader: "file://" + bd.dnDir + "dn-kirby.frag.qsb"
            }
    }

    Image {                                      // the stand-in still, fading out once the real room is up
        id: roomImg
        anchors.fill: parent
        visible: bd.isVideo && opacity > 0
        source: bd.isVideo ? "file://" + bd.roomCache : ""
        cache: false; asynchronous: true
        fillMode: Image.PreserveAspectCrop
        opacity: bd.settled ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 450 } }
    }
    property bool grabbed: false
    Timer {                                      // keep the still fresh (the light changes through the day): once per lock,
        running: bd.isVideo && bd.settled && !bd.busy && !bd.grabbed; interval: 4000      // only after 4 s of no typing (it stalls ~0.5 s)
        onTriggered: { bd.grabbed = true; bd.grabToImage(g => {                              // written beside it, then moved in, so a half-written file is never read
            if (g.saveToFile(bd.roomCache + ".new.ppm")) Quickshell.execDetached(["mv", "-f", bd.roomCache + ".new.ppm", bd.roomCache]);
        }); }                                                          // (already at the screen's real pixel size)
    }
}
