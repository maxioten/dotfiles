// Frame for my own panels: a pixel card wearing its character's ears (Pix.js "top..."), dithered glow, twinkling stars,
// and the switcher floats underneath like a little dock. Give it `panel`, `bodyW`, `bodyH` and put the content inside.
// Opened and closed by Panels.qml; it exists only while it is on screen.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: w
    property string panel: ""
    readonly property bool open: Panels.current === panel
    property bool ready: false          // so it fades in when created
    Component.onCompleted: { ready = true; focusSoon(); }
    function close() { if (open) Panels.current = ""; }
    function focusSoon() { Qt.callLater(() => body.forceActiveFocus()); }
    onOpenChanged: if (open) focusSoon()
    Binding { target: Panels; property: "info"; value: w.bodyW + "x" + w.bodyH; when: w.open }
    property real bodyW: 400
    property real bodyH: 400
    default property alias content: body.data
    property alias keys: body           // focus item: attach Keys here
    property alias scene: sceneSlot.data    // a little world drawn on the card behind the content (card coordinates: the content starts at 24, 24)
    readonly property bool dressed: sceneSlot.children.length > 0
    property real mouseX: width / 2
    readonly property int look: mouseX < width / 2 - 90 ? -1 : mouseX > width / 2 + 90 ? 1 : 0      // where characters look
    readonly property var tops: ({ music: ["topcat", Cute.butter], volume: ["topbunny", Cute.pink], network: ["topufo", Cute.mint], calendar: ["topfrog", Cute.frog], system: ["topghost", Cute.accent] })
    readonly property bool shown: open || f > 0
    readonly property var panels: [
        { id: "music", icon: "󰝚", tint: Cute.mauve }, { id: "volume", icon: "󰕾", tint: Cute.accent }, { id: "network", icon: "󰤨", tint: Cute.mint },
        { id: "calendar", icon: "󰸗", tint: Cute.peach }, { id: "system", icon: "󰒓", tint: Cute.pink }]
    readonly property color tint: (panels.find(p => p.id === panel) || panels[0]).tint
    signal gone()

    property real f: ready && open ? 1 : 0
    Behavior on f { NumberAnimation { duration: w.open ? 260 : 140; easing.type: Easing.OutCubic; onRunningChanged: if (!running && !w.open) w.gone() } }

    visible: shown
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "cute-panel"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand

    Rectangle {
        anchors.fill: parent
        opacity: w.f
        color: Qt.alpha(Cute.dim, Cute.isLight ? 0.24 : 0.62)      // light: a soft plum dim; a white veil washed everything out
        MouseArea { anchors.fill: parent; enabled: w.open; onClicked: w.close() }
        HoverHandler { onPointChanged: w.mouseX = point.position.x }
    }
    Item {
        id: card
        anchors { centerIn: parent; verticalCenterOffset: -18 + (1 - w.f) * 26 }
        width: w.bodyW + 48; height: w.bodyH + 48
        opacity: w.f
        scale: 0.94 + 0.06 * w.f
        Behavior on width { enabled: w.f === 1; NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on height { enabled: w.f === 1; NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

        PixBox { anchors.fill: parent; anchors.topMargin: 10; anchors.bottomMargin: -10; radius: 36; u: 6; color: Qt.alpha(Cute.drop, 0.75) }     // hard shadow
        Repeater {                          // ears
            model: w.panel === "system" ? [0] : [0, 1]
            PixSprite {
                required property int modelData
                readonly property bool bow: w.panel === "system"
                art: w.tops[w.panel][0]; body: w.tops[w.panel][1]; accent: w.panel === "volume" ? Cute.accent : w.panel === "system" ? Cute.pink : w.tint; c: bow ? 5 : 6
                x: modelData || bow ? card.width - 46 - width : 46
                y: bow ? -12 : 6 - height + (w.f - 1) * -20
                transform: Scale { origin.x: width / 2; xScale: modelData ? -1 : 1 }
                z: bow ? 2 : 0
            }
        }
        PixBox { anchors.fill: parent; radius: 36; u: 6; color: Cute.base }
        Item {
            id: sceneSlot; anchors.fill: parent; visible: w.dressed
            layer.enabled: w.dressed; layer.smooth: false
            layer.effect: MultiEffect { maskEnabled: true; maskSource: shape; maskThresholdMin: 0.5 }
        }
        PixBox { id: shape; anchors.fill: parent; radius: 36; u: 6; color: "white"; visible: false; layer.enabled: w.dressed }
        Canvas {                            // glow that fades out in a checker pattern
            id: glow
            visible: !w.dressed
            width: parent.width; height: 108
            readonly property string key: width + w.tint
            onKeyChanged: requestPaint()
            onPaint: {
                let g = getContext("2d"), c = 6, B = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
                g.clearRect(0, 0, width, height);
                g.fillStyle = String(Qt.tint(Cute.base, Qt.alpha(w.tint, 0.1)));
                for (let y = 1; y < height / c; y++)
                    for (let x = 1; x < width / c - 1; x++) {
                        if (y < 6 && (x < 7 - y || x > width / c - 8 + y)) continue;
                        if (1 - y * c / height > (B[(y % 4) * 4 + x % 4] + 0.5) / 16) g.fillRect(x * c, y * c, c, c);
                    }
            }
        }
        Repeater {
            model: 12
            PixSprite {
                id: star
                required property int index
                visible: !w.dressed
                art: "star"; c: index % 4 ? 1 : 2; accent: w.tint
                x: Math.round(card.width * ((index * 0.618 + 0.07) % 1) * 0.94 + 12); y: Math.round(card.height * ((index * 0.381 + 0.06) % 1) * 0.92 + 12)
                opacity: 0.2
                Timer { running: w.open; repeat: true; interval: 700 + star.index * 170; onTriggered: star.opacity = star.opacity > 0.3 ? 0.12 : 0.4 }
            }
        }
        PixBox { anchors.fill: parent; radius: 36; u: 6; color: "transparent"; line: Qt.alpha(w.tint, 0.45) }
        MouseArea { anchors.fill: parent; onClicked: body.forceActiveFocus() }      // clicks on the card don't close it
        FocusScope { id: body; focus: true; Keys.onEscapePressed: w.close(); x: 24; y: 24; width: parent.width - 48; height: w.bodyH }
    }
    Item {                                  // glass on top that only watches clicks: a little burst wherever you press
        anchors.fill: parent; z: 99
        PointHandler { acceptedButtons: Qt.LeftButton; onActiveChanged: if (active) w.burst(point.pressPosition.x, point.pressPosition.y, false) }
        Repeater { id: bursts; model: 3; Burst { art: ({ music: "note", volume: "love", network: "sparkle", calendar: "flower", system: "bow" })[w.panel] || "star"; tint: w.tint } }
    }
    property int _b: 0
    function burst(x, y, big) { _b = (_b + 1) % 3; bursts.itemAt(_b).go(x, y, big); }
    Item {                                  // dock (oculta en la ventana de musica: no hay otros paneles)
        visible: false
        anchors { horizontalCenter: parent.horizontalCenter; top: card.bottom; topMargin: 22 }
        width: tabs.width + 16; height: 56
        opacity: w.f
        PixBox { anchors.fill: parent; anchors.topMargin: 6; anchors.bottomMargin: -6; radius: 16; color: Qt.alpha(Cute.drop, 0.75) }
        PixBox { anchors.fill: parent; radius: 16; color: Cute.base; line: Qt.alpha(w.tint, 0.45) }
        MouseArea { anchors.fill: parent }
        Row {
            id: tabs
            x: 8; y: 8
            spacing: 4
            Repeater {
                model: w.panels
                Item {
                    id: tab
                    required property var modelData
                    readonly property bool on: modelData.id === w.panel
                    width: on ? 60 : 44; height: 40
                    transform: Hop { id: hop; press: tm.pressed }
                    Component.onCompleted: if (on) hop.go()         // the one you just opened says hi
                    PixBox { anchors.fill: parent; radius: 12; color: tab.on ? tab.modelData.tint : Qt.alpha(tab.modelData.tint, tm.containsMouse ? 0.22 : 0) }
                    PixIcon { anchors.centerIn: parent; anchors.verticalCenterOffset: tm.pressed ? 2 : 0; icon: tab.modelData.icon; size: 26; color: tab.on ? Cute.crust : tab.modelData.tint }
                    MouseArea {
                        id: tm
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: Panels.open(tab.modelData.id)
                    }
                }
            }
        }
    }
}
