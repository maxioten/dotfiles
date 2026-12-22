import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "pixelui" // PIXEL

// One desktop layer per skin. Drag with the left mouse button (unless locked),
// right-click for the menu.
PanelWindow {
    id: win
    required property string skin

    readonly property var pos: Store.get(win.skin)
    property real dragX: pos.x
    property real dragY: pos.y

    screen: Quickshell.screens[0]
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "meter"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    anchors { top: true; left: true }
    margins { left: Math.round(win.dragX / 4) * 4; top: Math.round(win.dragY / 4) * 4 }      // stay on the wallpaper's pixel grid
    implicitWidth: loader.item ? loader.item.implicitWidth : 10
    implicitHeight: loader.item ? loader.item.implicitHeight : 10

    // hide/show-all: fade out, then unmap the layer; fade back in when shown
    property real shown: Store.hidden ? 0 : 1
    Behavior on shown { NumberAnimation { duration: 260; easing.type: Easing.InOutQuad } }
    visible: shown > 0.001

    Loader {
        id: loader
        source: "skins/" + win.skin + ".qml"
        opacity: win.shown
    }

    MouseArea {
        id: dragArea
        anchors.fill: parent
        z: -1                                   // skins' own buttons stay on top
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Store.locked ? Qt.ArrowCursor : (pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor)
        property point start
        property point origin
        onPressed: mouse => {
            if (mouse.button === Qt.RightButton) {
                menu.openAt(mouse.x, mouse.y);
                return;
            }
            start = mapToGlobal(mouse.x, mouse.y);
            origin = Qt.point(win.dragX, win.dragY);
        }
        onPositionChanged: mouse => {
            if (Store.locked || !(pressedButtons & Qt.LeftButton)) return;
            let p = mapToGlobal(mouse.x, mouse.y);
            let sw = win.screen ? win.screen.width : 1440, sh = win.screen ? win.screen.height : 900;
            win.dragX = Math.max(0, Math.min(sw - win.width, origin.x + p.x - start.x));
            win.dragY = Math.max(0, Math.min(sh - win.height, origin.y + p.y - start.y));
        }
        onReleased: mouse => {
            if (mouse.button === Qt.LeftButton && !Store.locked)
                Store.update(win.skin, { x: Math.round(win.dragX), y: Math.round(win.dragY) });
        }
    }

    Connections {
        target: Store
        function onSkinsChanged() {
            if (!dragArea.pressed) { win.dragX = win.pos.x; win.dragY = win.pos.y; }
        }
    }

    // ---- right-click menu ----
    // A transparent full-screen overlay sits behind the menu while it's open:
    // clicking anywhere outside the menu (or pressing Esc) just closes it.
    PanelWindow {
        id: menu
        property real mx: 0
        property real my: 0
        function openAt(x, y) { mx = win.dragX + x; my = win.dragY + y; visible = true; }
        function close() { visible = false; }

        visible: false
        screen: win.screen
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "meter-menu"
        WlrLayershell.keyboardFocus: menu.visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"

        // click-catcher: any button, anywhere outside the menu → cancel
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onPressed: menu.close()
        }

        Item {
            anchors.fill: parent
            focus: menu.visible
            Keys.onEscapePressed: menu.close()
        }

        PxRect {
            id: menuBox
            width: 210
            height: col.implicitHeight + 16
            x: Math.max(4, Math.min(menu.width - width - 4, menu.mx))
            y: Math.max(4, Math.min(menu.height - height - 4, menu.my))
            radius: 16

            MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }   // clicks on the menu's padding don't cancel
            color: Theme.base
            border.color: Qt.alpha(Theme.accent, 0.6)
            border.width: 1.5

            Column {
                id: col
                anchors.fill: parent
                anchors.margins: 8
                spacing: 2

                MenuItem { label: Store.locked ? "✧  Unlock positions" : "✦  Lock positions"; onClicked: Store.setLocked(!Store.locked) }
                MenuItem { label: "✕  Hide " + win.skin; onClicked: Store.toggle(win.skin) }
                Rectangle { width: parent.width; height: 1; color: Qt.alpha(Theme.accent, 0.25) }
                Text { text: "skins"; color: Theme.overlay0; font.family: Theme.font; font.pixelSize: 11; leftPadding: 10; topPadding: 4 }
                Repeater {
                    model: Store.allSkins
                    MenuItem {
                        required property string modelData
                        label: (Store.get(modelData).enabled ? "♥  " : "♡  ") + modelData
                        onClicked: Store.toggle(modelData)
                    }
                }
                Rectangle { width: parent.width; height: 1; color: Qt.alpha(Theme.accent, 0.25) }
                MenuItem { label: "↺  Reset positions"; onClicked: Store.resetPositions() }
                MenuItem { label: "⟳  Reload"; onClicked: Quickshell.reload(true) }
            }
        }
    }

    component MenuItem: PxRect {
        id: mi
        property string label
        signal clicked
        width: col.width
        height: 30
        radius: 10
        color: ma.containsMouse ? Qt.alpha(Theme.accent, 0.25) : "transparent"
        Text {
            anchors.verticalCenter: parent.verticalCenter
            leftPadding: 10
            text: mi.label
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: 13
        }
        MouseArea {
            id: ma
            anchors.fill: parent
            hoverEnabled: true
            onClicked: { mi.clicked(); menu.close(); }
        }
    }
}
