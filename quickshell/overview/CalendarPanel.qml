// Calendar and weather (Super+B). The sky on the right is the real weather, from Serpantinum's cache
// (~/.cache/cute/weather.json, from ~/.local/bin/cute-weather). Click a day to see and add events (DayPage.qml, Events.qml).
// Keys: ← → month · T today · Enter add to today · Esc
import QtQuick
import Quickshell
import Quickshell.Io
import "pixelui" // PIXEL

CutePanel {
    id: w
    panel: "calendar"
    bodyW: 730
    bodyH: 388

    property int shift: 0               // months from now
    property var wx: null
    readonly property date now: clock.date
    readonly property date first: new Date(now.getFullYear(), now.getMonth() + shift, 1)
    readonly property var en: Qt.locale("en_US")
    SystemClock { id: clock; precision: SystemClock.Minutes }
    property int ripple: 0
    Timer { running: w.shown; repeat: true; interval: 500; onTriggered: w.ripple++ }
    scene: [
        Canvas {                                // water, reeds at the edge
            x: 0; y: 0; width: 394; height: parent.height; renderStrategy: Canvas.Immediate
            readonly property string key: [height, Cute.base, Cute.isLight].join()
            onKeyChanged: requestPaint()
            onPaint: {
                let g = getContext("2d"), W = width, H = height, water = Cute.isLight ? Qt.tint("#ffffff", Qt.alpha("#3fc4b4", 0.36)) : Qt.tint(Cute.base, Qt.alpha("#2f8f8a", 0.42));
                g.clearRect(0, 0, W, H); g.fillStyle = String(water); g.fillRect(0, 0, W, H);
                g.fillStyle = String(Qt.lighter(water, 1.12)); for (let i = 0; i < 26; i++) g.fillRect(Math.round(((i * 0.618) % 1) * W / 6) * 6, Math.round(((i * 0.377 + 0.2) % 1) * H / 6) * 6, 18 + i % 3 * 6, 4);
                g.fillStyle = String(Qt.tint(Cute.frog, Qt.alpha(Cute.shade, 0.45)));
                for (let [x, h] of [[6, 90], [18, 130], [30, 70], [W - 24, 110], [W - 12, 80]]) { g.fillRect(x, H - h, 4, h); } g.fillStyle = "#8a5a3f"; for (let [x, h] of [[6, 90], [18, 130], [W - 24, 110]]) g.fillRect(x - 2, H - h - 16, 8, 18);
            }
        },
        Repeater {                              // little waves drifting on the water
            model: 4
            Item {
                required property int index
                readonly property int t: (w.ripple + index * 5) % 20
                x: [60, 230, 150, 300][index] + t * 2; y: [372, 330, 404, 386][index]; opacity: 0.3
                Rectangle { width: 16; height: 2; color: "#ffffff" } Rectangle { x: 20; y: 4; width: 10; height: 2; color: "#ffffff" }
            }
        }
    ]
    FileView { path: Quickshell.env("HOME") + "/.cache/cute/weather.json"; watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: try { w.wx = JSON.parse(text()); } catch (e) {} }

    readonly property var today: wx && wx.forecast && wx.forecast[0] || null
    readonly property int code: wx ? wx.current_code : 3
    readonly property bool day: !wx || wx.current_is_day === 1
    readonly property string sky: code <= 1 ? "clear" : code <= 48 ? "cloudy" : code >= 71 && code <= 77 ? "snow" : "rain"
    readonly property bool wet: {
        if (sky === "rain") return true;
        let h = now.getHours(), l = [];
        if (wx && wx.forecast) wx.forecast.slice(0, 2).forEach((d, i) => (d.hourly || []).forEach(x => { if (i || parseInt(x.time) + 2 >= h) l.push(Number(x.pop) || 0); }));
        return Math.max(0, ...l.slice(0, 4)) >= 60;
    }
    readonly property string tip: !today ? "no weather yet" : Date.now() / 1000 - wx.fetched_at > 6 * 3600 ? "from a while ago" : wet ? "take an umbrella!" : Number(today.feels_like) >= 38 ? "so hot, drink water!" : "go outside!"
    property string picked: ""          // the day that is open on the right, "" = weather
    function pick(s) {
        Cute.click(); picked = s;
        if (!s) { w.focusSoon(); return; }
        let d = Events.date(s); shift = (d.getFullYear() - now.getFullYear()) * 12 + d.getMonth() - now.getMonth();
        Qt.callLater(page.focusLine);
    }
    readonly property var next: {       // next thing today
        let hm = Qt.formatTime(now, "HH:mm"), l = Events.on(Events.iso(now));
        return l.find(e => e.time && e.time >= hm) || l.find(e => !e.time) || null;
    }
    function go(d) { Cute.click(); shift = d === 0 ? 0 : shift + d; }
    keys.Keys.onPressed: e => {
        e.accepted = true;
        if (Vim.key(e, false) === Qt.Key_Left) w.go(-1); else if (Vim.key(e, false) === Qt.Key_Right) w.go(1); else if (Vim.key(e, false) === Qt.Key_T) w.go(0); else if (Vim.key(e, false) === Qt.Key_Return || Vim.key(e, false) === Qt.Key_Enter) w.pick(Events.iso(w.now)); else e.accepted = false;
    }

    Item {
        width: 350; height: parent.height
        Text { x: 14; y: 8; text: w.first.toLocaleDateString(w.en, "MMMM"); color: Cute.text; font { family: Cute.font; pixelSize: 31 }
            Text { anchors { left: parent.right; leftMargin: 8; baseline: parent.baseline } text: w.first.getFullYear(); color: w.tint; font { family: Cute.font; pixelSize: 16 } } }
        Row {
            anchors { right: parent.right; rightMargin: 4 }
            y: 8
            CuteChip { visible: w.shift !== 0; y: 4; text: "today"; on: true; tint: w.tint; onTapped: w.shift = 0 }
            CuteIcon { size: 36; icon: "󰅁"; onTapped: w.shift-- }
            CuteIcon { size: 36; icon: "󰅂"; onTapped: w.shift++ }
        }
        Grid {
            id: grid
            y: 60
            columns: 7
            readonly property int lead: (w.first.getDay() + 6) % 7      // Monday first
            readonly property int days: new Date(w.first.getFullYear(), w.first.getMonth() + 1, 0).getDate()
            Repeater {
                model: ["M", "T", "W", "T", "F", "S", "S"]
                Text { required property string modelData; required property int index; width: 50; height: 28; horizontalAlignment: Text.AlignHCenter; text: modelData; color: Qt.alpha(index > 4 ? Cute.accent : Cute.subtext, 0.8); font { family: Cute.font; pixelSize: 13 } }
            }
            Repeater {
                model: 42
                Item {
                    id: cell
                    required property int index
                    readonly property int d: index - grid.lead + 1
                    readonly property bool real: d >= 1 && d <= grid.days
                    readonly property bool isToday: real && w.shift === 0 && d === w.now.getDate()
                    readonly property string iso: real ? Events.iso(new Date(w.first.getFullYear(), w.first.getMonth(), d)) : ""
                    readonly property var evs: real ? Events.on(iso) : []
                    readonly property bool open: real && iso === w.picked
                    width: 50; height: 49
                    Item {                      // lily pad (the day it is: in bloom)
                        visible: cell.real; x: 3; y: 7 + ((cell.index * 7 + w.ripple) % 6 === 0 ? 2 : 0); width: 44; height: 36
                        PixBox { anchors.fill: parent; radius: 16; u: 4; color: Cute.isLight ? Qt.tint("#ffffff", Qt.alpha("#5cba7c", cell.index % 7 > 4 ? 0.5 : 0.62)) : Qt.tint("#5f9f62", Qt.alpha(Cute.shade, cell.index % 7 > 4 ? 0.28 : 0.36)) }
                        Rectangle { x: 26 - (cell.index % 3) * 8; y: 0; width: 8; height: 12; color: Qt.tint(Cute.base, Qt.alpha("#2f8f8a", 0.42)) }
                    }
                    PixBox { visible: cell.real && (cell.open || cm.containsMouse); x: 1; y: 5; width: 48; height: 40; radius: 12; color: Qt.alpha(w.tint, cell.open ? 0.28 : 0.12); line: cell.open ? w.tint : "transparent" }
                    Repeater { model: cell.isToday ? [5, 33] : []; Rectangle { required property int modelData; x: modelData; y: 1; width: 12; height: 8; color: w.tint } }
                    PixBox { visible: cell.isToday; x: 1; y: 5; width: 48; height: 40; radius: 12; color: w.tint }
                    Text { visible: cell.real; anchors.centerIn: parent; text: cell.d; color: cell.isToday ? Cute.crust : w.shift === 0 && cell.d < w.now.getDate() ? Qt.alpha(Cute.text, Cute.isLight ? 0.55 : 0.4) : cell.index % 7 > 4 ? (Cute.isLight ? "#c81956" : Cute.accent) : Cute.text; font { family: Cute.font; pixelSize: 20 } }
                    Row {                       // a dot for each event
                        anchors.horizontalCenter: parent.horizontalCenter; y: 37; spacing: 3
                        Repeater { model: Math.min(3, cell.evs.length); Rectangle { required property int index; width: 6; height: 6; color: cell.isToday ? Cute.crust : cell.evs[index].time ? Cute.pink : Cute.mauve; Rectangle { x: 2; y: 2; width: 2; height: 2; color: Cute.butter } } }
                    }
                    MouseArea { id: cm; enabled: cell.real; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: w.pick(cell.open ? "" : cell.iso) }
                }
            }
        }
        WheelHandler { onWheel: e => w.go(e.angleDelta.y > 0 ? -1 : 1) }
    }

    DayPage {
        id: page
        x: 370; width: 360; height: 388
        visible: w.picked !== ""
        day: w.picked; tint: w.tint; alive: w.shown
        onBack: w.pick("")
        onMove: by => { let d = Events.date(w.picked); d.setDate(d.getDate() + by); w.pick(Events.iso(d)); }
    }
    Item {
        id: scene
        visible: w.picked === ""
        x: 370; width: 360; height: 388
        readonly property var tones: !w.day ? (Cute.isLight ? ["#7f74bf", "#c39bd3"] : ["#3a2f5e", "#7a5a8f"]) : w.sky === "clear" ? ["#ffb38f", "#ff8fb1"] : w.sky === "cloudy" ? (Cute.isLight ? ["#b99ae6", "#f2a4c4"] : ["#b48fb8", "#e6a5b8"]) : (Cute.isLight ? ["#8d84e2", "#e98cc2"] : ["#6f5c94", "#b27ba3"])
        function mix(t) { let a = Qt.color(tones[0]), b = Qt.color(tones[1]); return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1); }

        Item {                              // the sky, drawn at 90 x 97 and blown up = pixel art
            id: sky
            anchors.fill: parent
            clip: true
            layer { enabled: true; smooth: false; textureSize: Qt.size(90, 97) }
            Repeater { model: 9; Rectangle { required property int index; y: index * 32; width: 360; height: 32; color: scene.mix(index / 8)
                Repeater { model: parent.index < 8 ? 45 : 0; Rectangle { required property int index; x: index * 8; y: 28; width: 4; height: 4; color: scene.mix((parent.index + 1) / 8) } } } }
            Repeater {                      // sun or moon
                model: w.sky === "clear" || !w.day ? [136, 104, 72] : []
                PxRect { required property int modelData; antialiasing: false; x: 276 - modelData / 2; y: 76 - modelData / 2; width: modelData; height: modelData; radius: modelData / 2; color: Qt.alpha(w.day ? "#fff0c2" : "#fff6e0", modelData === 72 ? 1 : 0.18) }
            }
            Repeater {
                model: w.day ? 0 : 22
                Rectangle { required property int index; x: Math.floor(90 * ((index * 0.618) % 1)) * 4; y: Math.floor(52 * ((index * 0.37) % 1)) * 4; width: 4; height: 4; color: "white"; opacity: 0.4 + (index % 3) * 0.2 }
            }
            Repeater {                      // clouds drift one pixel at a time
                model: w.sky === "clear" ? 1 : 3
                PixSprite {
                    id: cloud
                    required property int index
                    art: "cloud"; c: [12, 4, 8][index]; opacity: w.sky === "clear" ? 0.7 : [1, 0.6, 0.65][index]
                    body: "#f1cfe2"
                    property int step: index * 5
                    Timer { running: w.shown; repeat: true; interval: 900 + cloud.index * 400; onTriggered: cloud.step = (cloud.step + 1) % 20 }
                    x: [188, 140, 262][index] + (step < 10 ? step : 20 - step) * 4; y: [-24, 124, 76][index]
                }
            }
            Repeater {                      // rain or snow
                model: w.sky === "rain" || w.sky === "snow" ? 24 : 0
                Rectangle {
                    id: drop
                    required property int index
                    readonly property bool flake: w.sky === "snow"
                    property real fall: 0
                    x: Math.floor(90 * ((index * 0.618 + 0.1) % 1)) * 4; y: Math.round(fall / 4) * 4
                    width: 4; height: flake ? 4 : 12
                    color: Qt.alpha("#ffffff", 0.25 + (index % 3) * 0.17)
                    NumberAnimation on fall { running: w.shown; from: -20 - (drop.index * 37) % 260; to: 400; duration: (drop.flake ? 5200 : 1300) + (drop.index * 83) % 500; loops: Animation.Infinite }
                }
            }
            Rectangle { y: 276; width: 360; height: 112; color: Qt.tint(Cute.shade, Qt.alpha(scene.mix(0.5), 0.18)) }        // ground
            Repeater { model: 23; Rectangle { required property int index; x: index * 16 + (index % 3) * 4; y: 272 - (index % 2) * 4; width: 4; height: 4 + (index % 2) * 4; color: Qt.tint(Cute.shade, Qt.alpha(scene.mix(0.5), 0.18)) } }
        }
        Repeater {                          // corners in the card's colour
            model: 4
            Item {
                id: cor
                required property int index
                x: index % 2 ? 360 : 0; y: index > 1 ? 388 : 0
                transform: Scale { xScale: cor.index % 2 ? -1 : 1; yScale: cor.index > 1 ? -1 : 1 }
                Repeater { model: [16, 8, 4, 4]; Rectangle { required property int modelData; required property int index; y: index * 4; width: modelData; height: 4; color: Cute.base } }
            }
        }
        Text { x: 24; y: 12; text: Qt.formatTime(w.now, "HH:mm"); color: "white"; font { family: Cute.font; pixelSize: 62 } }
        Text { x: 26; y: 84; text: w.now.toLocaleDateString(w.en, "dddd, d MMM"); color: "white"; font { family: Cute.font; pixelSize: 20 } }
        Text { x: 24; y: 146; text: w.wx ? Math.round(w.wx.current_temp) + "°" : ""; color: "white"; font { family: Cute.font; pixelSize: 72 } }
        Item {
            x: 24; y: 230; width: Math.min(186, tip.implicitWidth + 28); height: 32
            PixBox { anchors.fill: parent; radius: 12; color: Qt.rgba(1, 1, 1, 0.28) }
            MouseArea { anchors.fill: parent; enabled: !!w.next; cursorShape: Qt.PointingHandCursor; onClicked: w.pick(Events.iso(w.now)) }
            Text { id: tip; anchors.centerIn: parent; width: Math.min(implicitWidth, 162); elide: Text.ElideRight; textFormat: Text.PlainText; text: w.next ? (w.next.time ? w.next.time + " " : "") + w.next.title : w.tip; color: "white"; font { family: Cute.font; pixelSize: 17 } }
        }
        PixSprite { visible: w.wet; art: "umbrella"; c: 6; x: 218; y: 148; accent: Cute.accent; body: Cute.pink }
        PixSprite { art: "frog"; c: 6; x: 218; y: 208; body: Cute.frog; mood: w.sky === "clear" && w.day ? "happy" : "awake"; look: w.look; alive: w.shown }
        Row {
            x: 10; y: 288
            Repeater {
                model: w.wx && w.wx.forecast ? w.wx.forecast.slice(0, 5) : []
                Item {
                    required property var modelData
                    required property int index
                    width: 68; height: 90
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: index ? modelData.day : "today"; color: index ? (Cute.isLight ? Cute.subtext : Qt.alpha("#fff6fa", 0.72)) : w.tint; font { family: Cute.font; pixelSize: 15 } }
                    PixSprite { readonly property int k: modelData.code; anchors.horizontalCenter: parent.horizontalCenter; y: 23; c: 3; art: k <= 1 ? "sun" : k <= 48 ? "cloud" : k >= 95 ? "storm" : k >= 71 && k <= 77 ? "snow" : "rain"; body: "#f1cfe2" }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; y: 66; text: Math.round(modelData.max) + "°"; color: Cute.isLight ? Cute.text : "#fff6fa"; font { family: Cute.font; pixelSize: 18 } }
                }
            }
        }
    }
}
