// Network (Super+N): a little galaxy. The alien in the middle is your connection, everything nearby orbits around it
// (closer and bigger = stronger signal, ♥ = saved). Hold a planet to connect (or disconnect); new ones ask
// for the password below after a normal click.
// Keys: left Wi-Fi, right Bluetooth · Esc.
// Office networks (802.1x) ask for a name and password here (nmcli, PEAP + MSCHAPv2, the usual kind, e.g. eduroam).
// Pairing a new Bluetooth device runs bluetoothctl as the pairing helper, so codes show up here.
// A Wi-Fi that wants you to sign in first (cafés, hotels) gets a sign above the UFO.
import QtQuick
import Quickshell
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Io
import "pixelui" // PIXEL

CutePanel {
    id: w
    panel: "network"
    bodyW: 680
    bodyH: 470

    property bool blue: false           // showing Bluetooth
    readonly property color hue: blue ? Cute.mauve : Cute.mint
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) || null
    readonly property var bt: Bluetooth.defaultAdapter
    readonly property bool power: blue ? !!bt && bt.enabled : Networking.wifiEnabled
    property var asking: null           // network whose password is asked
    property string note: ""

    // ---- office Wi-Fi: name + password, saved with nmcli
    property string officeUser: ""
    Process {
        id: officeJoin
        property string ssid: ""
        // ($1 network, $2 name, $3 password) a saved one with the same name is replaced; a failed new one is removed again
        command: ["sh", "-c", 'n="$1"; nmcli -t -f NAME connection show | grep -qxF -- "$n" && nmcli connection delete id "$n" >/dev/null 2>&1; nmcli connection add type wifi con-name "$n" ifname "*" ssid "$n" wifi-sec.key-mgmt wpa-eap 802-1x.eap peap 802-1x.phase2-auth mschapv2 802-1x.identity "$2" 802-1x.password "$3" >/dev/null || exit 2; nmcli -w 40 connection up id "$n" >/dev/null 2>&1 || { nmcli connection delete id "$n" >/dev/null 2>&1; exit 1; }', "sh"]
        onExited: code => { w.joining = ""; if (code === 0) { Cute.sfx("ok"); w.note = ""; let c = sky.mapToItem(null, w.cx, w.cy); w.burst(c.x, c.y, true); ufoHop.go(); } else { Cute.sfx("bad"); w.note = code === 2 ? "couldn't save that network, sorry" : "didn't work: check the name and password"; } }
    }
    property string joining: ""
    function officeGo(n, user, pass) { joining = n.name; note = "logging in to " + n.name + "…"; officeJoin.ssid = n.name; officeJoin.command = officeJoin.command.slice(0, 4).concat([n.name, user, pass]); officeJoin.running = true; }

    // ---- cafés and hotels: is there a sign-in page in the way?
    property bool portal: false
    Process {
        id: portalCheck
        command: ["nmcli", "networking", "connectivity", "check"]
        stdout: StdioCollector { onStreamFinished: w.portal = text.trim() === "portal" }
    }
    Timer { running: w.shown && !w.blue && !!w.here; repeat: true; triggeredOnStart: true; interval: 20000; onTriggered: if (!portalCheck.running) portalCheck.running = true }
    onHereChanged: { portal = false; if (here && shown && !portalCheck.running) portalCheck.running = true; }

    // ---- Bluetooth pairing codes: bluetoothctl is the pairing helper while a new device pairs
    property string btctl: "bluetoothctl"
    property var code: null             // { mac, kind: confirm | enter | show, num }
    property string pairing: ""         // address being paired
    property string heard: ""
    function say(t) { if (pairer.running) pairer.write(t + "\n"); }
    function pairBt(d) {
        if (pairer.running) return;
        pairing = d.address; code = null; heard = ""; note = "pairing with " + (d.name || d.address) + "…";
        pairer.running = true;
        say("agent KeyboardDisplay"); say("default-agent"); say("pair " + d.address);
        pairWait.restart();
    }
    function pairEnd(ok, why) {
        pairWait.stop(); code = null;
        if (ok) { say("trust " + pairing); say("connect " + pairing); quitSoon.restart(); note = ""; }
        else { say("cancel-pairing " + pairing); say("quit"); quitSoon.restart(); Cute.sfx("bad"); note = why || "pairing didn't work, sorry"; }
        pairing = "";
    }
    Timer { id: pairWait; interval: 60000; onTriggered: w.pairEnd(false, "the device didn't answer") }
    Timer { id: quitSoon; interval: 6000; onTriggered: { w.say("quit"); if (pairer.running) killer.restart(); } }
    Timer { id: killer; interval: 1500; onTriggered: pairer.running = false }
    Process {
        id: pairer
        command: [w.btctl]
        stdinEnabled: true
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                w.heard = (w.heard + data.replace(/\x1b\[[0-9;]*[A-Za-z]/g, "").replace(/\x01|\x02/g, "")).slice(-600);
                let h = w.heard, m;
                if (!w.pairing) return;
                if ((m = /(?:Confirm passkey|Request confirmation[^0-9]*?)\s*(\d{4,6})/.exec(h))) { w.code = { mac: w.pairing, kind: "confirm", num: m[1].padStart(6, "0") }; w.heard = ""; Cute.sfx("open"); }
                else if (/Enter (?:PIN code|passkey)/.test(h)) { w.code = { mac: w.pairing, kind: "enter", num: "" }; w.heard = ""; Cute.sfx("open"); }
                else if ((m = /(?:Passkey|PIN code)\s*:?\s*(\d{4,6})\s/.exec(h)) && !/Enter/.test(h)) { w.code = { mac: w.pairing, kind: "show", num: m[1] }; w.heard = ""; Cute.sfx("open"); }
                else if (/Authorize service/.test(h)) { w.say("yes"); w.heard = ""; }
                else if (/Pairing successful/.test(h)) { w.heard = ""; w.pairEnd(true); }
                else if (/Failed to pair|AuthenticationFailed|AuthenticationCanceled|AuthenticationRejected|not available/.test(h)) { w.heard = ""; w.pairEnd(false); }
            }
        }
        onExited: { if (w.pairing) w.pairEnd(false); }
    }

    property var mine: ({})             // first joined from here: forgotten again if the password was wrong

    readonly property var here: wifi && power && !blue ? wifi.networks.values.find(n => n.connected) || null : null
    readonly property var around: {     // strongest eight, in a steady order so they don't swap places
        if (!power) return [];
        let l = blue ? bt.devices.values.filter(d => d.paired || d.connected || (bt.discovering && d.deviceName !== ""))
                     : wifi ? wifi.networks.values.filter(n => n.name !== "" && !n.connected) : [];
        l = l.slice().sort((a, b) => blue ? (b.connected - a.connected) || (b.paired - a.paired) : (b.known - a.known) || (b.signalStrength - a.signalStrength)).slice(0, 8);
        return l.sort((a, b) => String(a.name).localeCompare(String(b.name)));
    }
    onWifiChanged: if (wifi) wifi.scannerEnabled = true
    Component.onDestruction: { if (wifi) wifi.scannerEnabled = false; if (bt && bt.discovering) bt.discovering = false; if (pairer.running) { say("quit"); pairer.running = false; } }

    function isOpen(n) { return n.security === WifiSecurityType.Open || n.security === WifiSecurityType.Owe; }
    function office(n) { return [WifiSecurityType.Wpa2Eap, WifiSecurityType.WpaEap, WifiSecurityType.Wpa3SuiteB192, WifiSecurityType.DynamicWep, WifiSecurityType.Leap].indexOf(n.security) >= 0; }
    function flip(b) { if (b === blue) return; tip = ""; asking = null; note = ""; blue = b; Cute.sfx("tap"); }
    function toggle() { Cute.sfx(power ? "off" : "on"); asking = null; if (blue) { if (bt) bt.enabled = !bt.enabled; } else Networking.wifiEnabled = !Networking.wifiEnabled; }
    function needsHold(x) { return blue || x.known || isOpen(x); }      // everything that happens at once
    property string tip: ""             // under the alien while you point at a planet
    function tap(x) {
        note = ""; if (!needsHold(x)) Cute.click();
        if (blue) { if (x.connected) x.disconnect(); else if (x.paired) x.connect(); else pairBt(x); return; }
        if (x.stateChanging) return;
        if (joining) return;
        if (x.known || isOpen(x)) { asking = null; x.connect(); } else asking = x;
    }
    // keyboard: ← → (h l) Wi-Fi / Bluetooth · ↑ ↓ (k j) choose a planet or ship · Enter joins it
    property int pick: -1
    onAroundChanged: if (pick >= around.length) pick = around.length - 1
    function choose(d) {
        let n = around.length; if (!n) return;
        pick = pick < 0 ? (d > 0 ? 0 : n - 1) : (pick + d + n) % n;
        let x = around[pick]; tip = (x.name || x.address) + ": Enter to " + (x.connected ? "disconnect" : blue && !x.paired ? "pair" : "join");
        Cute.sfx("tick");
    }
    keys.Keys.onPressed: e => {
        if (w.asking || w.code) return;                       // a password box (or a pairing code) has the keys
        let k = Vim.key(e, false);
        if (k === Qt.Key_Left) { if (w.blue) { w.flip(false); w.pick = -1; } }
        else if (k === Qt.Key_Right) { if (!w.blue) { w.flip(true); w.pick = -1; } }
        else if (k === Qt.Key_Down) w.choose(1);
        else if (k === Qt.Key_Up) w.choose(-1);
        else if ((k === Qt.Key_Return || k === Qt.Key_Enter) && w.pick >= 0 && w.around[w.pick]) { w.tip = ""; w.tap(w.around[w.pick]); }
        else return;
        e.accepted = true;
    }

    readonly property real cx: bodyW / 2
    readonly property real cy: 196
    scene: [
        Canvas {                                // sky, moon, roofs
            anchors.fill: parent; renderStrategy: Canvas.Immediate
            readonly property string key: [width, height, Cute.base, Cute.isLight].join()
            onKeyChanged: requestPaint()
            onPaint: {
                let g = getContext("2d"), W = width, H = height, top = Cute.isLight ? Qt.tint("#ffffff", Qt.alpha("#7f76d8", 0.62)) : Qt.tint(Cute.shade, Qt.alpha("#1f2a5a", 0.55)), low = Cute.isLight ? Qt.tint("#ffffff", Qt.alpha("#f38cc4", 0.3)) : Qt.tint(Cute.base, Qt.alpha("#5a4a9a", 0.35));
                g.clearRect(0, 0, W, H);
                for (let i = 0; i < 8; i++) { g.fillStyle = String(Qt.tint(top, Qt.alpha(low, i / 7))); g.fillRect(0, Math.floor(i * H / 8 / 6) * 6, W, Math.ceil(H / 8 / 6) * 6 + 6); }
                g.fillStyle = "#fff0c2"; for (let y = 0; y < 9; y++) for (let x = 0; x < 9; x++) { let d = Math.hypot(x - 4, y - 4), e = Math.hypot(x - 6, y - 2.5); if (d <= 4.2 && e > 3.2) g.fillRect(W - 96 + x * 6, 36 + y * 6, 6, 6); }
                let roof = String(Cute.isLight ? Qt.tint("#ffffff", Qt.alpha("#a173e6", 0.6)) : Qt.tint(Cute.shade, Qt.alpha("#2a1f3f", 0.5))), lit = String(Cute.butter);
                for (let [x, w_, h, p] of [[0, 96, 70, 1], [90, 72, 50, 0], [156, 110, 84, 1], [262, 60, 56, 0], [W - 330, 80, 60, 1], [W - 254, 120, 88, 0], [W - 140, 70, 54, 1], [W - 76, 90, 76, 0]]) {
                    g.fillStyle = roof; g.fillRect(x, H - h, w_, h); for (let j = 0; j < 4; j++) g.fillRect(x + 6 + j * 6, H - h - 6 - j * 6, w_ - 12 - j * 12, 6);
                    if (p) for (let j = 0; j < 2; j++) { g.fillStyle = (x + j) % 3 ? lit : String(Qt.alpha(Cute.butter, 0.4)); g.fillRect(x + 18 + j * 30, H - h + 18, 12, 12); }
                }
            }
        },
        Repeater {
            model: 26
            Rectangle {
                required property int index
                property bool on: index % 3 === 0
                x: Math.round(((index * 0.618 + 0.05) % 1) * (w.bodyW + 40) / 6) * 6 + 4; y: Math.round(((index * 0.377 + 0.1) % 1) * 330 / 6) * 6 + 6
                width: index % 5 ? 4 : 6; height: width; color: "white"; opacity: on ? 0.85 : 0.35
                Timer { running: w.shown; repeat: true; interval: 900 + index * 137; onTriggered: parent.on = !parent.on }
            }
        },
        Item {                                  // shooting stars, now and then
            anchors.fill: parent
            Repeater {
                model: 2
                Item {
                    id: shoot
                    required property int index
                    property real t: -1
                    property real sx: 0
                    property real sy: 0
                    visible: t >= 0
                    Timer { running: w.shown; repeat: true; interval: 4200 + shoot.index * 2900
                        onTriggered: { if (Math.random() < 0.65) { shoot.sx = 60 + Math.random() * (w.bodyW - 200); shoot.sy = 20 + Math.random() * 120; go.restart(); } } }
                    NumberAnimation on t { id: go; running: false; from: 0; to: 1; duration: 700; onFinished: shoot.t = -1 }
                    Repeater {
                        model: 12
                        Rectangle {
                            required property int index
                            readonly property real p: Math.max(0, shoot.t - index * 0.03)
                            x: Math.round((shoot.sx + p * 300) / 4) * 4; y: Math.round((shoot.sy + p * 150) / 4) * 4
                            width: index ? 4 : 6; height: width; color: index < 2 ? "#ffffff" : Cute.butter
                            opacity: (1 - index / 12) * (shoot.t < 0.8 ? 1 : (1 - shoot.t) * 5)
                        }
                    }
                }
            }
        },
        Canvas {                                // the light under the UFO: sweeps side to side while it scans for networks
            readonly property real high: w.cy - 4 + 24
            property real sweep: 0
            SequentialAnimation on sweep { running: w.shown && !w.blue && w.power; loops: Animation.Infinite
                NumberAnimation { to: 1; duration: 1500; easing.type: Easing.InOutSine } NumberAnimation { to: -1; duration: 3000; easing.type: Easing.InOutSine } NumberAnimation { to: 0; duration: 1500; easing.type: Easing.InOutSine } }
            x: 24 + w.cx - 120 + Math.round(sweep * 30 / 6) * 6; y: high; width: 240; height: 120; opacity: w.power ? (w.lamp ? 0.2 : 0.14) : 0
            onPaint: { let g = getContext("2d"); g.clearRect(0, 0, width, height); g.fillStyle = String(Cute.butter); for (let y = 0; y < 20; y++) { let r = 30 + y * 4.5; g.fillRect(Math.round((120 - r) / 6) * 6, y * 6, Math.round(2 * r / 6) * 6, 6); } }
        }
    ]
    property int spin: 0                // planets turn: their bands move along
    Timer { running: w.shown && !w.blue && w.power; repeat: true; interval: 260; onTriggered: w.spin = (w.spin + 1) % 7 }
    property real turn: 0
    NumberAnimation on turn { from: 0; to: Math.PI * 2; duration: 210000; loops: Animation.Infinite; running: w.shown; paused: running && sky.busy > 0 }

    Item {
        id: sky
        property int busy: 0            // planets under the mouse: the galaxy waits
        anchors.fill: parent
        opacity: w.power ? 1 : 0.35
        Behavior on opacity { NumberAnimation { duration: 250 } }
        Item {                          // orbits and signal waves, drawn small and blown up = pixels
            width: w.bodyW; height: 400
            layer { enabled: true; smooth: false; textureSize: Qt.size(170, 100) }
            Repeater {
                model: 72
                Rectangle { required property int index; readonly property real a: index / 72 * Math.PI * 2; width: 4; height: 4; antialiasing: false; visible: index % 3 > 0; x: Math.round((w.cx + Math.cos(a) * 275) / 4) * 4; y: Math.round((w.cy + Math.sin(a) * 170) / 4) * 4; color: Qt.alpha(w.hue, 0.4) }
            }
            Repeater {
                model: 3
                PxRect {
                    id: ring
                    required property int index
                    property real t: 0
                    x: w.cx - width / 2; y: w.cy - height / 2
                    width: 250 + 210 * t; height: width * 0.68; radius: height / 2
                    antialiasing: false
                    color: "transparent"; border { width: 4; color: w.hue }
                    opacity: w.power ? 0.32 * (1 - t) : 0
                    SequentialAnimation on t {
                        running: w.shown; loops: Animation.Infinite
                        PauseAnimation { duration: ring.index * 1100 }
                        NumberAnimation { from: 0; to: 1; duration: 3300; easing.type: Easing.OutSine }
                        PropertyAction { value: 1 }
                        PauseAnimation { duration: (2 - ring.index) * 1100 }
                    }
                }
            }
        }
        Repeater {
            id: planets
            model: ScriptModel { values: w.blue ? [] : w.around }
            Item {
                id: pl
                required property var modelData
                required property int index
                readonly property real sig: w.blue ? (modelData.connected ? 1 : 0.4) : modelData.signalStrength
                readonly property real a: w.turn + Math.PI * 2 * index / Math.max(1, w.around.length) + 0.5
                readonly property real reach: 1.02 - sig * 0.14
                readonly property bool linked: modelData.connected
                readonly property bool chosen: w.pick === index
                readonly property bool working: w.blue ? modelData.pairing || modelData.state === BluetoothDeviceState.Connecting || modelData.state === BluetoothDeviceState.Disconnecting : modelData.stateChanging
                readonly property color hue: [Cute.mauve, Cute.peach, Cute.butter, Cute.pink, Cute.mint, Cute.accent][Math.max(0, index) % 6]
                property real pop: 0
                Component.onCompleted: pop = 1
                Behavior on pop { NumberAnimation { duration: 420; easing.type: Easing.OutBack } }
                x: w.cx + Math.cos(a) * 275 * reach; y: w.cy + Math.sin(a) * 170 * reach
                scale: pop
                property real hold: 0           // 0..1 while you keep pressing
                readonly property int lit: Math.round(hold * 24)
                onLitChanged: if (lit > 0 && lit % 6 === 0 && lit < 24) Cute.sfx("tick")
                function letGo() { if (fill.running) { fill.stop(); if (pm.containsMouse) w.tip = "keep holding…"; } hold = 0; }
                NumberAnimation on hold { id: fill; running: false; from: 0; to: 1; duration: 750; onFinished: { w.tip = ""; pl.hold = 0; let p = pl.mapToItem(null, 0, 0); w.burst(p.x, p.y, true); hop.go(); w.tap(pl.modelData); } }
                Loader {                        // ring of blocks: fills while holding, chases itself while connecting
                    active: pl.hold > 0 || pl.working
                    sourceComponent: Item {
                        id: halo
                        property int run: 0
                        Timer { running: pl.working; repeat: true; interval: 55; onTriggered: halo.run = (halo.run + 1) % 24 }
                        Repeater {
                            model: 24
                            Rectangle {
                                required property int index
                                readonly property real a: index / 24 * Math.PI * 2 - Math.PI / 2
                                readonly property bool on: pl.working ? (index - halo.run + 24) % 12 < 5 : index < pl.lit
                                width: 6; height: 6; x: Math.round(Math.cos(a) * 42 / 2) * 2 - 3; y: Math.round(Math.sin(a) * 42 / 2) * 2 - 3
                                color: on ? Cute.text : Qt.alpha(Cute.wash, 0.16)
                            }
                        }
                    }
                }
                Component.onDestruction: if (pm.containsMouse) sky.busy--
                Canvas {                // planet
                    id: ball
                    readonly property int n: 9 + Math.round(pl.sig * 2) * 2 + (pm.containsMouse || pl.chosen ? 2 : 0)
                    readonly property bool ringed: pl.index % 3 === 1
                    readonly property string key: [n, pl.hue, ringed, pl.linked || w.asking === pl.modelData || pl.chosen, w.spin].join()
                    width: 76; height: 76; x: -38 + (pl.hold > 0 ? (pl.lit % 2 ? 2 : -2) : 0); y: -38       // trembles while held
                    transform: Hop { id: hop }
                    onKeyChanged: requestPaint()
                    onPaint: {
                        let g = getContext("2d"), c = 4, m = 9, r = n / 2, sel = pl.linked || w.asking === pl.modelData || pl.chosen;
                        let tones = [Qt.lighter(pl.hue, 1.12), pl.hue, Qt.darker(pl.hue, 1.22), Qt.darker(pl.hue, 1.5)].map(String), band = String(Qt.lighter(pl.hue, 1.25)), ink = String(Cute.text);
                        g.clearRect(0, 0, width, height);
                        for (let y = 0; y < 19; y++)
                            for (let x = 0; x < 19; x++) {
                                let dx = x - m, dy = y - m, d = Math.hypot(dx, dy), fill = "";
                                if (d <= r) { let t = (dx + dy * 1.3) / r + ((x + y) % 2 ? 0.16 : -0.16); fill = tones[t < -0.95 ? 0 : t < 0.35 ? 1 : t < 1.1 ? 2 : 3];
                                    if (!ringed && (dy === 2 || dy === 3 || dy === -3) && (x + w.spin + pl.index + (dy < 0 ? 3 : 0)) % 6 < 3 && d < r - 0.5) fill = tones[3];      // a band of weather that turns with the planet
                                    if (sel && d > r - 1) fill = ink; }
                                if (ringed) { let q = Math.hypot(dx / (r + 2.6), (dy + dx * 0.3) / 2.1); if (q > 0.78 && q < 1.12 && (d > r || dy + dx * 0.3 > 0)) fill = band; }
                                if (fill) { g.fillStyle = fill; g.fillRect(x * c, y * c, c, c); }
                            }
                    }
                    SequentialAnimation on opacity { running: pl.working; loops: Animation.Infinite; alwaysRunToEnd: true; PropertyAction { value: 0.35 } PauseAnimation { duration: 300 } PropertyAction { value: 1 } PauseAnimation { duration: 300 } }
                    PixIcon {
                        visible: !heart.visible && !ball.ringed
                        anchors.centerIn: parent; size: 19.5; color: Cute.crust
                        icon: { let d = pl.modelData; if (!w.blue) return w.isOpen(d) ? "󰖩" : "󰌾"; let i = d.icon; return /head|audio/.test(i) ? "󰋋" : /mouse/.test(i) ? "󰍽" : /keyboard/.test(i) ? "󰌌" : /phone/.test(i) ? "󰄜" : /gaming|joystick/.test(i) ? "󰊴" : "󰂯"; }
                    }
                    PixSprite { id: heart; visible: !w.blue && pl.modelData.known; art: "heart"; c: 3; body: Cute.accent; x: 46; y: 8 }
                }
                Text {
                    y: pl.hold > 0 || pl.working ? 50 : ball.n * 2 + 6; x: -width / 2; width: Math.min(implicitWidth, 130)
                    elide: Text.ElideRight; textFormat: Text.PlainText
                    text: pl.working ? "one moment…" : pl.modelData.name || pl.modelData.address
                    color: pm.containsMouse || pl.linked || pl.chosen ? Cute.text : Cute.subtext
                    font { family: Cute.font; pixelSize: 14 }
                }
                MouseArea { id: pm; x: -38; y: -34; width: 76; height: 84; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onContainsMouseChanged: { sky.busy += containsMouse ? 1 : -1; w.tip = containsMouse ? what() : ""; if (!containsMouse) pl.letGo(); }
                    function what() { let d = pl.modelData; return !w.needsHold(d) ? "click to join" : "hold to " + (pl.linked ? "disconnect" : w.blue && !d.paired ? "pair" : "connect"); }
                    onPressed: { if (w.needsHold(pl.modelData) && !pl.working) { w.note = ""; w.tip = "keep holding…"; fill.restart(); } }
                    onReleased: pl.letGo()
                    onCanceled: pl.letGo()
                    onClicked: if (!w.needsHold(pl.modelData)) { hop.go(); w.tap(pl.modelData); }
                }
                Connections {
                    target: pl.modelData
                    ignoreUnknownSignals: true
                    function onConnectionFailed(reason) { let n = pl.modelData; Cute.sfx("bad"); w.note = "that didn't work, sorry"; if (w.mine[n.name]) { delete w.mine[n.name]; n.forget(); w.asking = n; w.note = "wrong password? try again"; } }
                    function onConnectedChanged() { Cute.sfx(pl.modelData.connected ? "ok" : "off"); if (pl.modelData.connected) { w.note = ""; let c = sky.mapToItem(null, w.cx, w.cy); w.burst(c.x, c.y, true); ufoHop.go(); } }
                    function onPairedChanged() { let d = pl.modelData; if (w.blue && d.paired && w.mine[d.address]) { delete w.mine[d.address]; d.trusted = true; d.connect(); } }
                }
            }
        }
        // ---- Bluetooth: a space dock. Devices are little ships; connected ones dock by the UFO on a glowing tether,
        // the others float in a parking orbit. Looking for new ones sweeps a radar and new ships fly in.
        Canvas {                        // radar sweep while looking
            id: radar
            visible: w.blue && w.power && !!w.bt && w.bt.discovering
            x: w.cx - 200; y: w.cy - 130; width: 400; height: 260
            property real ang: 0
            NumberAnimation on ang { running: radar.visible && w.shown; from: 0; to: Math.PI * 2; duration: 2600; loops: Animation.Infinite }
            onAngChanged: requestPaint()
            onPaint: {
                let g = getContext("2d"); g.clearRect(0, 0, width, height);
                for (let k = 0; k < 7; k++) {
                    let a = ang - k * 0.09;
                    g.fillStyle = String(Qt.alpha(Cute.mauve, 0.55 - k * 0.07));
                    for (let r = 46; r < 196; r += 8) { let x = Math.round((200 + Math.cos(a) * r) / 4) * 4, y = Math.round((130 + Math.sin(a) * r * 0.62) / 4) * 4; g.fillRect(x, y, 4, 4); }
                }
            }
        }
        Canvas {                        // energy tethers to docked ships, flowing
            id: tether
            anchors.fill: parent
            visible: w.power
            property int flow: 0
            property var ends: []
            Timer { running: tether.visible && w.shown && tether.ends.length > 0; repeat: true; interval: 90; onTriggered: { tether.flow = (tether.flow + 1) % 6; tether.requestPaint(); } }
            onPaint: {
                let g = getContext("2d"); g.clearRect(0, 0, width, height);
                for (let e of ends) {
                    let x0 = w.cx, y0 = w.cy - 10, L = Math.hypot(e.x - x0, e.y - y0), n = Math.floor(L / 6);
                    for (let i = 4; i < n - 3; i++) {
                        let t = i / n, x = Math.round((x0 + (e.x - x0) * t) / 4) * 4, y = Math.round((y0 + (e.y - y0) * t) / 4) * 4;
                        let on = (i + 6 - tether.flow) % 6 < 2;
                        g.fillStyle = String(Qt.alpha(on ? Cute.butter : Cute.mauve, on ? 0.95 : 0.4)); g.fillRect(x - 2, y - 2, on ? 6 : 4, on ? 6 : 4);
                    }
                }
            }
        }
        Timer {                         // where the docked ships are, for the tether
            running: w.shown; repeat: true; interval: 90
            onTriggered: {
                let l = [];
                if (w.blue) { for (let i = 0; i < ships.count; i++) { let s = ships.itemAt(i); if (s && s.linked) l.push({ x: s.x, y: s.y }); } }
                else for (let i = 0; i < planets.count; i++) { let p = planets.itemAt(i); if (p && (p.working || p.hold > 0.3)) l.push({ x: p.x, y: p.y }); }      // signal sparks to a planet you're joining
                tether.ends = l;
            }
        }
        property real bob: 0
        NumberAnimation on bob { running: w.blue && w.shown; from: 0; to: Math.PI * 2; duration: 3200; loops: Animation.Infinite }
        Repeater {
            id: ships
            model: ScriptModel { values: w.blue ? w.around : [] }
            Item {
                id: sh
                required property var modelData
                required property int index
                readonly property bool linked: modelData.connected
                readonly property bool working: modelData.pairing || modelData.state === BluetoothDeviceState.Connecting || modelData.state === BluetoothDeviceState.Disconnecting
                readonly property color hue: [Cute.mauve, Cute.peach, Cute.butter, Cute.mint, Cute.pink, Cute.accent][Math.max(0, index) % 6]
                readonly property real a: w.turn * 0.7 + Math.PI * 2 * index / Math.max(1, w.around.length) + 0.4
                property real near: linked ? 1 : 0
                Behavior on near { NumberAnimation { duration: 1100; easing.type: Easing.InOutCubic } }
                property real come: 0           // flies in from far away when it first shows up
                Component.onCompleted: come = 1
                Behavior on come { NumberAnimation { duration: 1200; easing.type: Easing.OutCubic } }
                readonly property real rx: (285 - 90 * near) * (1 + (1 - come) * 1.4)
                readonly property real ry: (168 - 50 * near) * (1 + (1 - come) * 1.4)
                x: Math.round((w.cx + Math.cos(a) * rx) / 2) * 2
                y: Math.round((w.cy + Math.sin(a) * ry + Math.sin(sky.bob + index * 1.7) * (linked ? 2 : 5)) / 2) * 2
                readonly property bool facesLeft: x > w.cx            // faces the UFO
                readonly property bool moving: come < 0.99 || near > 0.01 && near < 0.99 || working
                property real hold: 0
                readonly property int lit: Math.round(hold * 24)
                onLitChanged: if (lit > 0 && lit % 6 === 0 && lit < 24) Cute.sfx("tick")
                function letGo() { if (sfill.running) { sfill.stop(); if (sm.containsMouse) w.tip = "keep holding…"; } hold = 0; }
                NumberAnimation on hold { id: sfill; running: false; from: 0; to: 1; duration: 750; onFinished: { w.tip = ""; sh.hold = 0; let p = sh.mapToItem(null, 0, 0); w.burst(p.x, p.y, true); shop.go(); w.tap(sh.modelData); } }
                Loader {                        // the hold ring, or the chase while connecting
                    active: sh.hold > 0 || sh.working
                    sourceComponent: Item {
                        id: shalo
                        property int run: 0
                        Timer { running: sh.working; repeat: true; interval: 55; onTriggered: shalo.run = (shalo.run + 1) % 24 }
                        Repeater {
                            model: 24
                            Rectangle {
                                required property int index
                                readonly property real a: index / 24 * Math.PI * 2 - Math.PI / 2
                                readonly property bool on: sh.working ? (index - shalo.run + 24) % 12 < 5 : index < sh.lit
                                width: 6; height: 6; x: Math.round(Math.cos(a) * 46 / 2) * 2 - 3; y: Math.round(Math.sin(a) * 40 / 2) * 2 - 3
                                color: on ? Cute.text : Qt.alpha(Cute.wash, 0.16)
                            }
                        }
                    }
                }
                Canvas {                        // the ship
                    id: hull
                    width: 88; height: 48; x: -44 + (sh.hold > 0 ? (sh.lit % 2 ? 2 : -2) : 0); y: -24
                    transform: Hop { id: shop }
                    property bool flame: false
                    Timer { running: w.shown && (sh.moving || sh.linked); repeat: true; interval: 140; onTriggered: hull.flame = !hull.flame }
                    readonly property string key: [sh.hue, sh.facesLeft, flame, sh.moving || sh.linked, sm.containsMouse || w.pick === sh.index, sh.linked].join()
                    onKeyChanged: requestPaint()
                    onPaint: {
                        let g = getContext("2d"), c = 4; g.clearRect(0, 0, width, height);
                        let R = ["....oooo............",
                                 "...obbbbo...........",
                                 "...obddbooooooo.....",
                                 "..obbbbbbbbbbbbbo...",
                                 ".obbwwwwbbbbbllbbo..",
                                 "obbbwwwwbbbbblllbbbo",
                                 ".obbwwwwbbbbbllbbo..",
                                 "..obbbbbbbbbbbbbo...",
                                 "...obddbooooooo.....",
                                 "...obbbbo...........",
                                 "....oooo............"];
                        let col = { o: String(Qt.darker(sh.hue, 2.2)), b: String(sm.containsMouse || w.pick === sh.index ? Qt.lighter(sh.hue, 1.1) : sh.hue), w: String(Qt.tint(Cute.shade, Qt.alpha(sh.hue, 0.25))), d: String(Qt.darker(sh.hue, 1.3)), l: "#fff6fa" };
                        let ox = 2;
                        for (let y = 0; y < R.length; y++) for (let x = 0; x < 20; x++) {
                            let k = R[y][x]; if (k === ".") continue;
                            let px = sh.facesLeft ? 19 - x : x;
                            g.fillStyle = col[k] || col.b; g.fillRect((px + ox) * c - 4, (y + 0.5) * c, c, c);
                        }
                        if (sh.moving || sh.linked) {       // engine flame at the back
                            let f = flame ? ["yy", "yyz", "yy"] : ["y", "yyzz", "y"];
                            for (let j = 0; j < 3; j++) for (let i = 0; i < f[j].length; i++) {
                                g.fillStyle = String(f[j][i] === "y" ? Cute.peach : Cute.butter);
                                let px = sh.facesLeft ? 20 + i : -1 - i; g.fillRect((px + ox) * c - 4, (j + 4.5) * c, c, c);
                            }
                        }
                    }
                    PixIcon {
                        x: sh.facesLeft ? 52 : 22; y: 19; size: 13; color: Cute.text
                        icon: { let i = sh.modelData.icon || ""; return /head|audio/.test(i) ? "󰋋" : /mouse/.test(i) ? "󰍽" : /keyboard/.test(i) ? "󰌌" : /phone/.test(i) ? "󰄜" : /gaming|joystick/.test(i) ? "󰊴" : "󰂯"; }
                    }
                }
                Column {
                    x: -width / 2; y: 26; spacing: 3
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(implicitWidth, 130)
                        elide: Text.ElideRight; textFormat: Text.PlainText
                        text: sh.working ? "one moment…" : sh.modelData.name || sh.modelData.address
                        color: sm.containsMouse || sh.linked || w.pick === sh.index ? Cute.text : Cute.subtext
                        font { family: Cute.font; pixelSize: 14 }
                    }
                    Row {                       // fuel gauge = battery
                        visible: sh.modelData.batteryAvailable
                        anchors.horizontalCenter: parent.horizontalCenter; spacing: 2
                        readonly property real lvl: sh.modelData.battery || 0
                        Repeater { model: 5; Rectangle { required property int index; width: 6; height: 6; color: (index + 0.5) / 5 <= parent.lvl ? (parent.lvl <= 0.2 ? Cute.accent : parent.lvl <= 0.5 ? Cute.butter : Cute.mint) : Qt.alpha(Cute.wash, 0.18) } }
                    }
                    Text { visible: !sh.modelData.paired && !sh.working; anchors.horizontalCenter: parent.horizontalCenter; text: "new!"; color: Cute.butter; font { family: Cute.font; pixelSize: 12 } }
                }
                Component.onDestruction: if (sm.containsMouse) sky.busy--
                MouseArea { id: sm; x: -42; y: -26; width: 84; height: 70; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onContainsMouseChanged: { sky.busy += containsMouse ? 1 : -1; w.tip = containsMouse ? "hold to " + (sh.linked ? "undock" : !sh.modelData.paired ? "pair" : "dock") : ""; if (!containsMouse) sh.letGo(); }
                    onPressed: { if (!sh.working) { w.note = ""; w.tip = "keep holding…"; sfill.restart(); } }
                    onReleased: sh.letGo()
                    onCanceled: sh.letGo()
                }
                Connections {
                    target: sh.modelData
                    ignoreUnknownSignals: true
                    function onConnectedChanged() { Cute.sfx(sh.modelData.connected ? "ok" : "off"); if (sh.modelData.connected) { w.note = ""; let c = sky.mapToItem(null, w.cx, w.cy); w.burst(c.x, c.y, true); ufoHop.go(); } }
                    function onPairedChanged() { let d = sh.modelData; if (d.paired && w.mine[d.address]) { delete w.mine[d.address]; d.trusted = true; d.connect(); } }
                }
            }
        }
        PixSprite {
            transform: Hop { id: ufoHop; press: cm.pressed }
            art: "ufo"; c: 5; body: w.blue ? Cute.pink : Cute.mint; accent: w.power ? Cute.butter : Cute.overlay0; look: w.look; alive: w.shown && w.power
            x: w.cx - width / 2; y: w.cy - 64 + (lamp ? 4 : 0)
            mood: !w.power ? "sleepy" : cm.containsMouse ? "happy" : "awake"
            MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true }
        }
        Column {
            x: w.cx - width / 2; y: w.cy + 34
            Text { anchors.horizontalCenter: parent.horizontalCenter; textFormat: Text.PlainText; width: Math.min(implicitWidth, 210); elide: Text.ElideRight; color: Cute.text; font { family: Cute.font; pixelSize: 19 }
                text: !w.power ? "sleeping" : w.blue ? "mothership" : w.here ? w.here.name : "not connected" }
            Text { anchors.horizontalCenter: parent.horizontalCenter; color: Cute.isLight ? Qt.darker(w.hue, 1.9) : w.hue; font { family: Cute.font; pixelSize: 13 }
                text: w.note || w.tip || (!w.power ? "zzZ" : w.blue ? (w.bt.discovering ? "radar on, looking for ships…" : !w.around.length ? "no ships yet, press the magnifier!" : w.around.filter(d => d.connected).length ? w.around.filter(d => d.connected).length + " docked · hold a ship to undock" : "hold a ship to dock it") : w.here ? "connected · " + Math.round(w.here.signalStrength * 100) + "%" : w.around.length ? "pick a planet!" : "looking around…") }
        }
    }

    Row {                               // Wi-Fi | Bluetooth, on/off, find new
        visible: !w.asking && !w.code
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
        spacing: 10
        Item {
            width: 252; height: 48
            PixBox { anchors.fill: parent; radius: 16; color: Qt.alpha(Cute.shade, 0.7) }
            PixBox { x: w.blue ? 126 : 4; y: 4; width: 122; height: 40; radius: 12; color: w.hue; Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } } }
            Repeater {
                model: ["Wi-Fi", "Bluetooth"]
                Text { required property string modelData; required property int index; x: 4 + index * 122; width: 122; height: 48; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: modelData; color: (index === 1) === w.blue ? Cute.crust : Cute.subtext; font { family: Cute.font; pixelSize: 18 }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: w.flip(index === 1) } }
            }
        }
        Item {
            width: 48; height: 48
            transform: Hop { press: pw1.pressed }
            PixBox { anchors.fill: parent; radius: 16; color: w.power ? w.hue : Qt.alpha(Cute.shade, 0.7) }
            PixIcon { anchors.centerIn: parent; icon: "󰐥"; size: 26; color: w.power ? Cute.crust : Cute.text }
            MouseArea { id: pw1; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: w.toggle() }
        }
        Item {
            id: finder
            readonly property bool on: visible && w.bt.discovering
            visible: w.blue && w.power
            width: 48; height: 48
            transform: Hop { press: fm.pressed }
            PixBox { anchors.fill: parent; radius: 16; color: finder.on ? w.hue : Qt.alpha(Cute.shade, 0.7) }
            PixIcon { anchors.centerIn: parent; icon: "󰍉"; size: 26; color: finder.on ? Cute.crust : Cute.text }
            MouseArea { id: fm; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Cute.click(); w.bt.discovering = !w.bt.discovering; } }
        }
    }
    Item {                              // password (and for office networks, the name first)
        id: ask
        readonly property bool two: !!w.asking && w.office(w.asking)
        visible: !!w.asking
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
        width: two ? 600 : 420; height: 48
        PixBox { anchors.fill: parent; radius: 16; color: Cute.shade; line: w.hue }
        function go() {
            let n = w.asking; if (!n) return;
            if (two) { if (!user.text || !pw.text) { (user.text ? pw : user).forceActiveFocus(); return; } Cute.click(); w.officeUser = user.text; w.officeGo(n, user.text, pw.text); w.asking = null; w.focusSoon(); return; }
            if (pw.text.length < 8) return; Cute.click(); w.mine[n.name] = true; w.note = ""; n.connectWithPsk(pw.text); w.asking = null; w.focusSoon();
        }
        function stay(e, f) {               // a half-typed name or password stays: these don't reach the panel
            let k = Vim.key(e, true);
            if (ask.two && (k === Qt.Key_Tab || k === Qt.Key_Backtab)) { (f === user ? pw : user).forceActiveFocus(); e.accepted = true; return; }
            e.accepted = k === Qt.Key_Tab || k === Qt.Key_Backtab || (k === Qt.Key_Left && f.cursorPosition === 0) || (k === Qt.Key_Right && f.cursorPosition === f.text.length);
        }
        TextInput {
            id: user
            visible: ask.two
            x: 22; width: 190; anchors.verticalCenter: parent.verticalCenter
            clip: true; color: Cute.text; font { family: Cute.font; pixelSize: 16 }
            onVisibleChanged: { text = visible ? w.officeUser : ""; if (visible) forceActiveFocus(); }
            onAccepted: pw.forceActiveFocus()
            Keys.onEscapePressed: { w.asking = null; w.focusSoon(); }
            Keys.onPressed: e => ask.stay(e, user)
            Text { visible: !parent.text; width: parent.width; elide: Text.ElideRight; text: "your name / email"; color: Qt.alpha(Cute.subtext, 0.7); font: parent.font }
        }
        Rectangle { visible: ask.two; x: 222; y: 10; width: 4; height: 28; color: Qt.alpha(w.hue, 0.5) }
        TextInput {
            id: pw
            x: ask.two ? 240 : 22; width: parent.width - x - 98; anchors.verticalCenter: parent.verticalCenter
            echoMode: TextInput.Password; clip: true; color: Cute.text; font { family: Cute.font; pixelSize: 16 }
            onVisibleChanged: { text = ""; if (visible && !ask.two) forceActiveFocus(); }
            onAccepted: ask.go()
            Keys.onEscapePressed: { w.asking = null; w.focusSoon(); }
            Keys.onPressed: e => ask.stay(e, pw)
            Text { visible: !parent.text; width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: ask.two ? "password" : w.asking ? "password for " + w.asking.name : ""; color: Qt.alpha(Cute.subtext, 0.7); font: parent.font }
        }
        CuteChip { anchors { right: parent.right; rightMargin: 9; verticalCenter: parent.verticalCenter } text: ask.two ? "log in" : "join"; on: ask.two ? user.text !== "" && pw.text !== "" : pw.text.length >= 8; tint: w.hue; onTapped: ask.go() }
        Text { visible: ask.two; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.top; bottomMargin: 6 } text: "office / school Wi-Fi: log in with your account"; color: w.hue; font { family: Cute.font; pixelSize: 13 } }
    }

    Item {                              // a pairing code from a Bluetooth device
        id: codeBar
        visible: !!w.code
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
        width: 560; height: 48
        PixBox { anchors.fill: parent; radius: 16; color: Cute.shade; line: w.hue }
        Text {
            x: 20; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 240; elide: Text.ElideRight
            visible: !!w.code && w.code.kind !== "enter"
            text: !w.code ? "" : w.code.kind === "confirm" ? "does your device show this code?" : "type it on the device, then Enter"
            color: Cute.text; font { family: Cute.font; pixelSize: 15 }
        }
        TextInput {
            id: pin
            visible: !!w.code && w.code.kind === "enter"
            x: 20; width: parent.width - 240; anchors.verticalCenter: parent.verticalCenter
            clip: true; color: Cute.text; font { family: Cute.font; pixelSize: 16 }
            validator: RegularExpressionValidator { regularExpression: /[0-9]{0,16}/ }
            onVisibleChanged: { text = ""; if (visible) forceActiveFocus(); }
            onAccepted: if (text) { w.say(text); w.code = null; w.focusSoon(); }
            Keys.onEscapePressed: w.pairEnd(false, "pairing cancelled")
            Text { visible: !parent.text; text: "the PIN code for this device (often 0000)"; color: Qt.alpha(Cute.subtext, 0.7); font: parent.font }
        }
        Row {
            anchors { right: parent.right; rightMargin: 9; verticalCenter: parent.verticalCenter }
            spacing: 6
            CuteChip { visible: !!w.code && w.code.kind === "confirm"; text: "yes, same"; on: true; tint: w.hue; onTapped: { w.say("yes"); w.code = null; w.focusSoon(); } }
            CuteChip { visible: !!w.code && w.code.kind === "enter"; text: "send"; on: pin.text !== ""; tint: w.hue; onTapped: if (pin.text) { w.say(pin.text); w.code = null; w.focusSoon(); } }
            CuteChip { text: w.code && w.code.kind === "confirm" ? "no" : "cancel"; tint: w.hue; onTapped: { if (w.code && w.code.kind === "confirm") w.say("no"); w.pairEnd(false, "pairing cancelled"); } }
        }
    }
    Item {                              // the code itself, big, held up by the UFO
        visible: !!w.code && w.code.kind !== "enter"
        x: w.cx - width / 2 + 24; y: 18
        width: digits.implicitWidth + 40; height: 54
        PixBox { anchors.fill: parent; radius: 12; u: 4; color: "#fff6fa"; line: w.hue }
        Text { id: digits; anchors.centerIn: parent; text: w.code ? w.code.num.split("").join(" ") : ""; color: "#3a1f2b"; font { family: Cute.font; pixelSize: 30 } }
        Rectangle { x: parent.width / 2 - 2; y: parent.height; width: 4; height: 30; color: w.hue }
    }

    Item {                              // café / hotel Wi-Fi: a sign to sign in
        id: portalSign
        visible: w.portal && !w.blue && !w.code
        x: w.cx - width / 2 + 24; y: 14
        width: ps.implicitWidth + 40; height: 50
        property bool sway: false
        Timer { running: portalSign.visible && w.shown; repeat: true; interval: 700; onTriggered: portalSign.sway = !portalSign.sway }
        rotation: sway ? 2 : -2
        transform: Hop { press: psm.pressed }
        Rectangle { x: 18; y: -14; width: 4; height: 16; color: Cute.butter } Rectangle { x: parent.width - 22; y: -14; width: 4; height: 16; color: Cute.butter }
        PixBox { anchors.fill: parent; radius: 10; u: 4; color: psm.containsMouse ? Cute.butter : Qt.lighter(Cute.butter, 1.08); line: "#3a1f2b" }
        Text { id: ps; anchors.centerIn: parent; text: "this Wi-Fi wants you to sign in  ➜"; color: "#3a1f2b"; font { family: Cute.font; pixelSize: 15 } }
        MouseArea { id: psm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Cute.click(); w.close(); Quickshell.execDetached(["xdg-open", "http://nmcheck.gnome.org/check_network_status.txt"]); } }
    }

}
