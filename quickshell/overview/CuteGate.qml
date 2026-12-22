// The admin password pop-up (polkit): a little dragon guards the treasure door. Type your password, Enter opens the door.
// Only one program can answer these questions: switch with ~/.local/bin/cute-polkit on | off (patches/polkit-patch.py
// keeps Serpantinum's own one quiet while this is on).
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Services.Polkit

Scope {
    id: g
    required property var theme
    property bool mine: false                       // gate.json {"on": true}: this one answers, Serpantinum's stays quiet
    FileView { path: Quickshell.shellPath("gate.json"); printErrors: false; onLoaded: { try { g.mine = JSON.parse(text()).on === true; } catch (e) {} } }
    property bool polkit: true                      // false in askpass.qml: the sudo pop-up borrows this card, never polkit
    property var stand: null
    property bool hold: false                       // askpass.qml: keep the window mapped so the fade-in is seen                        // askpass.qml: a pretend agent { isActive, flow }
    property string askerName: ""
    readonly property var agent: stand ? stand : al.item
    readonly property var flow: agent ? agent.flow : null
    readonly property bool on: !!agent && agent.isActive && !!flow
    property bool busy: false           // password sent, waiting for the answer
    property bool wrong: false
    property bool opened: false         // the right password: the door swings open before the window goes
    property string err: ""
    property int tries: 0
    readonly property string asker: askerName ? askerName : g.parse()
    function parse() {
        let m = flow && flow.message ? String(flow.message) : "", r = m.match(/run [`'"](.+?)['"`] as the super ?user/);
        if (r) { let p = r[1].split(/\s+/).filter(t => /\/s?bin\/[^\/]+$/.test(t) && !/\/env$/.test(t))[0] || ""; if (p) return p.split("/").pop(); }
        return "";
    }
    property string who: flow && flow.selectedIdentity ? String(flow.selectedIdentity.displayName || flow.selectedIdentity.name || "") : ""
    LazyLoader {
        id: al
        active: g.polkit && g.mine
        PolkitAgent { onAuthenticationRequestStarted: { g.busy = false; g.wrong = false; g.err = ""; g.tries = 0; g.opened = false; } }
    }
    IpcHandler {
        target: "gate"
        enabled: g.polkit
        function status(): string { return !g.mine ? "off" : g.agent && g.agent.isRegistered ? "on" : "on but not registered"; }
    }
    Connections {
        target: g.flow
        ignoreUnknownSignals: true
        function onAuthenticationFailed() { g.busy = false; g.wrong = true; g.tries++; g.err = g.flow && g.flow.supplementaryMessage ? g.flow.supplementaryMessage : "that wasn't it, try again"; Cute.sfx("bad"); shake.restart(); win.clear(); }
        function onAuthenticationSucceeded() { g.opened = true; g.wrong = false; g.err = ""; Cute.sfx("ok"); }
        function onSupplementaryMessageChanged() { if (g.flow && g.flow.supplementaryIsError && g.flow.supplementaryMessage) g.err = g.flow.supplementaryMessage; }
        function onIsResponseRequiredChanged() { if (g.flow && g.flow.isResponseRequired) { g.busy = false; win.clear(); } }
    }
    function send(text) { if (!flow || busy || !text) return; if (flow.isResponseRequired === false) return; busy = true; wrong = false; flow.submit(text); }
    function cancel() { if (flow) flow.cancelAuthenticationRequest(); }

    PanelWindow {
        id: win
        property real f: g.on ? 1 : 0
        Behavior on f { NumberAnimation { duration: g.on ? 300 : (g.opened ? 420 : 150); easing.type: Easing.OutCubic } }
        function clear() { pass.text = ""; pass.forceActiveFocus(); }
        onVisibleChanged: if (visible) { pass.text = ""; Qt.callLater(() => pass.forceActiveFocus()); }
        visible: g.on || f > 0 || g.hold
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "cute-gate"
        WlrLayershell.keyboardFocus: g.on ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
        mask: g.on ? null : none
        Region { id: none }
        property alias wrap: wrap_

        Item {
            id: wrap_
            anchors.fill: parent
            Rectangle { anchors.fill: parent; color: Qt.rgba(0.13, 0.06, 0.10, 0.6); opacity: win.f; MouseArea { anchors.fill: parent; enabled: g.on && !g.busy; onClicked: g.cancel() } }
            Item {
                id: card
                width: 560; height: 404
                x: (parent.width - width) / 2 + shake.dx; y: (parent.height - height) / 2 - 30 + (1 - win.f) * 24
                opacity: win.f; scale: 0.95 + 0.05 * win.f
                MouseArea { anchors.fill: parent }
                PixBox { anchors.fill: parent; anchors.topMargin: 10; anchors.bottomMargin: -10; radius: 30; u: 6; color: Qt.alpha(Cute.drop, 0.75) }
                PixBox { id: shape; anchors.fill: parent; radius: 30; u: 6; color: Cute.base }
                Canvas {                    // a treasure cave: stone wall, coins on the floor
                    anchors { fill: parent; margins: 6 } renderStrategy: Canvas.Immediate
                    onPaint: {
                        let c = getContext("2d"), W = width, H = height, rock = Qt.tint(Cute.base, Qt.alpha("#6a5a8a", 0.3));
                        c.clearRect(0, 0, W, H); c.fillStyle = String(rock); c.fillRect(24, 0, W - 48, H); c.fillRect(0, 24, W, H - 48); c.fillRect(8, 8, W - 16, H - 16);
                        c.fillStyle = String(Qt.lighter(rock, 1.1)); for (let y = 0, r = 0; y < H - 70; y += 30, r++) for (let x = r % 2 * 36; x < W; x += 72) { if (y + 28 < 264) c.fillRect(x + 6, y + 6, 60, 22); }
                        c.fillStyle = String(Qt.darker(rock, 1.25)); c.fillRect(8, 264, W - 16, 24);
                        for (let i = 0; i < 14; i++) { c.fillStyle = i % 3 ? "#fbd45f" : "#e0a030"; c.fillRect(210 + (i * 37) % 120 + (i % 2) * 6, 270 - (i % 4 < 2 ? 0 : 6) - (i % 7 === 0 ? 12 : 0), 12, 6); }
                        c.fillStyle = String(Cute.base); c.fillRect(8, 288, W - 16, H - 296);
                    }
                }
                PixBox { anchors.fill: parent; radius: 30; u: 6; color: "transparent"; line: Qt.alpha(Cute.accent, 0.5) }

                // the door, it opens when the password is right
                Item {
                    x: 330; y: 78; width: 192; height: 192
                    Rectangle { x: 12; y: 12; width: 168; height: 168; color: "#1a0f15" }
                    Repeater { model: g.opened ? 8 : 0; Rectangle { required property int index; x: 24 + index * 18; y: 130 + index * 7 % 40; width: 12; height: 8; color: "#fbd45f" } }
                    PixSprite {
                        art: "door"; c: 12; body: "#a8703f"; accent: Cute.butter
                        transform: Scale { xScale: g.opened ? 0.18 : 1; Behavior on xScale { NumberAnimation { duration: 380; easing.type: Easing.OutBack } } }
                    }
                    Rectangle { visible: g.opened; x: 12; y: 12; width: 168; height: 168; color: "#fff0c2"; opacity: 0.25 }
                }
                // the dragon on its gold: breathes, flaps now and then, watches you type, hops per letter,
                // flaps fast while checking, shakes its head when it's wrong, jumps for joy when the door opens
                Item {
                    id: pet
                    property int flap: 0            // wing beats left to do
                    property bool up: false
                    property bool breath: false
                    property real hop: 0            // 0..1, one little jump
                    property int shakes: 0
                    property int joy: 0             // big jumps left
                    readonly property int eyes: {
                        if (shakes > 0) return shakes % 2 ? -1 : 1;
                        if (!pass.text) return g.busy || g.opened ? 0 : idleLook;
                        let x = pass.x + pass.cursorRectangle.x;
                        return x < 200 ? -1 : x < 360 ? 0 : 1;
                    }
                    property int idleLook: 0
                    x: 238; y: 270 - dragon.height - (breath ? 4 : 0) - Math.round(hop * (joy > 0 ? 30 : 8))
                    width: dragon.width; height: dragon.height
                    PixSprite {
                        id: dragon
                        art: pet.up ? "dragonb" : "dragon"; c: 6; body: "#ff9fbd"; accent: Cute.mauve; alive: g.on
                        mood: g.opened ? "happy" : g.wrong && pet.shakes === 0 ? "sleepy" : "awake"
                        look: pet.eyes
                    }
                    SequentialAnimation on hop {
                        id: hopSeq; running: false
                        NumberAnimation { to: 1; duration: pet.joy > 0 ? 200 : 70; easing.type: Easing.OutQuad }
                        NumberAnimation { to: 0; duration: pet.joy > 0 ? 220 : 90; easing.type: Easing.InQuad }
                        onFinished: if (pet.joy > 0 && --pet.joy > 0) hopSeq.restart()
                    }
                    Timer { running: g.on; repeat: true; interval: 900; onTriggered: pet.breath = !pet.breath }
                    Timer {                         // wings
                        running: g.on && (pet.flap > 0 || g.busy || g.opened); repeat: true
                        interval: g.busy || g.opened ? 130 : 200
                        onTriggered: { pet.up = !pet.up; if (!pet.up && pet.flap > 0) pet.flap--; }
                        onRunningChanged: if (!running) pet.up = false
                    }
                    Timer {                         // now and then: a few flaps, a look around
                        running: g.on && !g.busy && !g.opened; repeat: true; interval: 2600 + Math.random() * 1800
                        onTriggered: { if (Math.random() < 0.55) pet.flap = 2 + Math.floor(Math.random() * 2); pet.idleLook = [0, 1, -1, 0][Math.floor(Math.random() * 4)]; }
                    }
                    Timer { id: shakeT; interval: 110; repeat: true; running: pet.shakes > 0; onTriggered: pet.shakes-- }
                    Repeater {                      // hearts when the door opens
                        model: 3
                        PixSprite {
                            required property int index
                            property real t: 0
                            art: "heart"; c: 3; body: Cute.accent; accent: Cute.accent
                            x: 20 + index * 30; y: -10 - t * 60 - index * 6; opacity: g.opened ? 1 - t : 0
                            NumberAnimation on t { running: g.opened; from: 0; to: 1; duration: 1100 + index * 150; loops: Animation.Infinite }
                        }
                    }
                    Connections {
                        target: pass
                        function onTextChanged() { if (pass.text) { pet.joy = 0; hopSeq.restart(); } }
                    }
                    Connections {
                        target: g
                        function onWrongChanged() { if (g.wrong) pet.shakes = 6; }
                        function onOpenedChanged() { if (g.opened) { pet.joy = 3; hopSeq.restart(); } }
                    }
                }
                Repeater {                  // smoke when it's wrong
                    model: g.wrong ? 4 : 0
                    Rectangle { required property int index; x: 282 + index * 12; y: 196 - index * 12 - puff.t * 30; width: 12 - index * 2; height: width; color: "#d8c8d0"; opacity: 0.7 - puff.t * 0.6 }
                }
                NumberAnimation { id: puff; property real t: 0; target: puff; property: "t"; from: 0; to: 1; duration: 900; running: g.wrong }

                Column {
                    x: 34; y: 30; width: 288; spacing: 6
                    Text { text: "admin password"; color: Cute.butter; font { family: g.theme.font; pixelSize: 15 } }
                    Text { width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight; textFormat: Text.PlainText; text: g.asker ? g.asker + " wants to\nrun as admin" : g.flow ? g.flow.message : ""; color: Cute.text; font { family: g.theme.font; pixelSize: 21 } }
                    Text { visible: !!g.asker && !!g.flow; width: parent.width; elide: Text.ElideMiddle; textFormat: Text.PlainText; text: g.flow ? String(g.flow.message) : ""; color: Qt.alpha(Cute.subtext, 0.7); font { family: g.theme.font; pixelSize: 12 } }
                }
                Item {                      // the password: each letter is a little heart
                    x: 34; y: 306; width: 492; height: 48
                    PixBox { anchors.fill: parent; radius: 14; u: 4; color: Cute.crust; line: g.wrong ? Cute.warn : pass.activeFocus ? Cute.accent : Cute.surface1 }
                    TextInput {
                        id: pass
                        x: 16; width: parent.width - 120; anchors.verticalCenter: parent.verticalCenter; clip: true
                        echoMode: g.flow && g.flow.responseVisible ? TextInput.Normal : TextInput.Password; passwordCharacter: "♥"
                        color: Cute.pink; font { family: g.theme.font; pixelSize: 19 }
                        enabled: g.on && !g.busy && !g.opened; focus: true
                        onTextChanged: if (text) g.wrong = false
                        Keys.onPressed: e => {
                            if (e.key === Qt.Key_Escape) { g.cancel(); e.accepted = true; }
                            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { g.send(text); e.accepted = true; }
                        }
                        Text { visible: !parent.text; text: g.opened ? "it's open ♥" : g.busy ? "checking..." : g.flow && g.flow.inputPrompt && !/^password:?$/i.test(g.flow.inputPrompt.trim()) ? g.flow.inputPrompt : "password" + (g.who ? " for " + g.who : ""); color: Qt.alpha(Cute.subtext, 0.6); font: parent.font }
                    }
                    Item {
                        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } width: 92; height: 36
                        transform: Hop { press: om.pressed }
                        PixBox { anchors.fill: parent; radius: 10; u: 4; color: om.containsMouse ? Qt.lighter(Cute.accent, 1.06) : Cute.accent }
                        Text { anchors.centerIn: parent; text: "open"; color: Cute.crust; font { family: g.theme.font; pixelSize: 17 } }
                        MouseArea { id: om; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: g.send(pass.text) }
                    }
                }
                Text {
                    x: 36; y: 364; width: 360; elide: Text.ElideRight; textFormat: Text.PlainText
                    text: g.err ? g.err + (g.tries >= 2 ? "  (3 wrong = 10 min wait)" : "") : "Enter open    Esc no thanks"
                    color: g.err ? Cute.warn : Qt.alpha(Cute.text, 0.6); font { family: g.theme.font; pixelSize: 12 }
                }
                Item {
                    anchors { right: parent.right; rightMargin: 34 } y: 358; width: 110; height: 28
                    PixBox { anchors.fill: parent; radius: 9; u: 3; color: Qt.alpha(Cute.wash, cm.containsMouse ? 0.16 : 0.08) }
                    Text { anchors.centerIn: parent; text: "no thanks"; color: Cute.subtext; font { family: g.theme.font; pixelSize: 15 } }
                    MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: g.cancel() }
                }
            }
            SequentialAnimation {
                id: shake
                property real dx: 0
                NumberAnimation { target: shake; property: "dx"; to: -12; duration: 50 } NumberAnimation { target: shake; property: "dx"; to: 12; duration: 70 }
                NumberAnimation { target: shake; property: "dx"; to: -6; duration: 60 } NumberAnimation { target: shake; property: "dx"; to: 0; duration: 50 }
            }
        }
    }
}
