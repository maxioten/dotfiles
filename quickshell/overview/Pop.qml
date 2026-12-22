// Small pop-up card in the middle of the screen (used by QuickNote and EmojiPicker). Click outside or Esc closes it.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import "pixelui" // PIXEL

PanelWindow {
    id: w
    required property var theme
    property bool open: false
    property string title: ""
    property string face: ""          // small text, or...
    property string art: ""           // ...a drawing from pixel/make.py
    property color artBody: "#fbe3a6"
    property int cardWidth: 460
    property color ears: theme.cCard
    property int artSize: 2
    default property alias content: body.data
    property alias back: behind.data      // drawn on the card, behind everything
    readonly property real fade: f
    property string tool: ""              // one of the tools (Toolbox.qml): a row with the others hangs under the card, Tab goes to the next
    property var box: null
    property color sign: "transparent"    // a little board behind the title, for busy walls
    function toolKey(e) {                 // Tab / Shift+Tab; true = handled
        if (!box || e.key !== Qt.Key_Tab && e.key !== Qt.Key_Backtab) return false;
        box.step(e.key === Qt.Key_Backtab || e.modifiers & Qt.ShiftModifier ? -1 : 1); e.accepted = true; return true;
    }
    property real f: open ? 1 : 0
    function close() { open = false; }
    Behavior on f { NumberAnimation { duration: w.open ? 200 : 140; easing.type: Easing.OutCubic } }

    visible: open || f > 0
    color: "transparent"
    mask: open ? null : nothing           // closing: clicks already go to what is behind
    Region { id: nothing }
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "cute-pop"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand

    Rectangle {
        anchors.fill: parent
        opacity: w.f
        color: Qt.rgba(0.13, 0.06, 0.10, 0.45)
        MouseArea { anchors.fill: parent; enabled: w.open; onClicked: w.close() }
    }
    Item {
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.max(24, Math.min(parent.height * 0.22, (parent.height - height - (w.box ? 70 : 0)) / 2))
        width: w.cardWidth; height: card.height
        opacity: w.f
        scale: 0.94 + 0.06 * w.f
        MouseArea { anchors.fill: parent }          // clicks on the card don't close it
        Repeater {                                  // cat ears
            model: [0.78, 0.88]
            PixSprite {
                required property real modelData
                art: "topcat"; c: 4; body: w.ears; accent: w.theme.cAccent
                x: w.cardWidth * modelData - width / 2; y: 4 - height
            }
        }
        PxRect {
            id: card
            width: parent.width; height: col.height + 34; radius: 24
            color: w.theme.cCard
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Qt.rgba(0.1, 0, 0.05, 0.45); shadowBlur: 0; shadowVerticalOffset: 5 }
            Item { id: behind; anchors.fill: parent }
            Column {
                id: col
                x: 18; y: 15; width: parent.width - 36
                spacing: 12
                Item {
                    width: parent.width; height: 26
                    PixBox { visible: w.sign.a > 0 || Cute.isLight; x: -8; y: -4; width: ttl.implicitWidth + 16; height: 30; radius: 8; u: 4; color: Cute.isLight ? Cute.paper : w.sign; line: Cute.isLight ? Cute.surface2 : "transparent" }      // light: a cream board (crust is ink there)
                    Text { id: ttl; text: w.title; color: w.theme.cAccent2; font { family: w.theme.font; pixelSize: 19; weight: Font.DemiBold } }
                    Text { anchors.right: parent.right; y: 3; text: w.face; color: w.theme.cAccent; font { family: w.theme.font; pixelSize: 14 } }
                    PixSprite { anchors.right: parent.right; y: -2; visible: w.art !== ""; art: w.art; c: w.artSize; body: w.artBody; accent: "#ff9f6b"; alive: w.open }
                }
                Column { id: body; width: parent.width; spacing: 12 }
            }
        }
        Row {                                       // the other tools
            visible: !!w.box
            anchors.horizontalCenter: parent.horizontalCenter
            y: card.height + 14; spacing: 10
            Repeater {
                model: w.box ? w.box.tools : []
                Item {
                    id: tab
                    required property var modelData
                    readonly property bool on: modelData.id === w.tool
                    width: 58; height: 54
                    transform: Hop { press: tm.pressed }
                    PixBox { anchors.fill: parent; radius: 14; u: 4; color: tab.on ? modelData.tint : tm.containsMouse ? Cute.surface1 : Cute.surface0; line: tab.on ? "#fff6fa" : "transparent" }
                    Item { anchors.centerIn: parent; width: 40; height: 36; clip: true
                        PixSprite { art: tab.modelData.art; c: 2; body: tab.modelData.body; accent: tab.modelData.accent; anchors.horizontalCenter: parent.horizontalCenter; y: Math.max(0, (36 - height) / 2) } }
                    MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (!tab.on) w.box.go(tab.modelData.id) }
                    Text { visible: tm.containsMouse; anchors.horizontalCenter: parent.horizontalCenter; y: 57; text: tab.modelData.id; color: "#fff6fa"; font { family: w.theme.font; pixelSize: 12 } }
                }
            }
        }
    }
}
