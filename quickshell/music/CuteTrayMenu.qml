// The menu of a tray icon (right click), in pixels. Click outside or Esc closes it.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
    id: w
    property var entry: null            // QsMenuHandle of the icon
    property real at: 0                 // middle of the icon
    property var barWindow: null
    property var path: []               // submenus walked into
    signal gone()
    WlrLayershell.namespace: "cute-tray-menu"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    anchors { top: true; left: true }
    margins { top: 41; left: Math.max(8, Math.min((barWindow ? barWindow.width : 1440) - implicitWidth - 8, at - implicitWidth / 2)) }
    implicitWidth: 250; implicitHeight: Math.min(col.height + 20, 700)
    HyprlandFocusGrab { active: true; windows: [w]; onCleared: w.gone() }
    QsMenuOpener { id: menu; menu: w.path.length ? w.path[w.path.length - 1] : w.entry }

    component Line: Item {
        id: l
        property string text
        property string mark
        property bool usable: true
        signal tapped()
        width: col.width; height: 30
        PixBox { anchors.fill: parent; radius: 9; u: 3; color: lm.containsMouse && l.usable ? Cute.surface1 : "transparent" }
        Text { x: 12; width: parent.width - 40; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; text: l.text; textFormat: Text.PlainText; color: l.usable ? Cute.text : Cute.overlay0; font { family: Cute.font; pixelSize: 15 } }
        PixSprite { visible: l.mark !== ""; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } art: l.mark; c: l.mark === "love" ? 2 : 2; accent: Cute.accent }
        MouseArea { id: lm; anchors.fill: parent; hoverEnabled: true; enabled: l.usable; cursorShape: Qt.PointingHandCursor; onClicked: { Cute.click(); l.tapped(); } }
    }

    PixBox {
        anchors.fill: parent
        radius: 18; u: 3; color: Cute.base; line: Cute.surface1
        focus: true
        Keys.onEscapePressed: w.gone()
        Flickable {
            anchors { fill: parent; margins: 10 }
            contentHeight: col.height; clip: true; interactive: contentHeight > height
            Column {
                id: col
                width: w.width - 20
                Line { visible: w.path.length > 0; text: "back"; mark: "larr"; onTapped: w.path = w.path.slice(0, -1) }
                Repeater {
                    model: menu.children
                    Item {
                        id: e
                        required property var modelData
                        width: col.width; height: modelData.isSeparator ? 11 : 30
                        Row { visible: e.modelData.isSeparator; anchors.centerIn: parent; spacing: 4; Repeater { model: 26; Rectangle { width: 4; height: 2; color: Cute.surface1 } } }
                        Line {
                            visible: !e.modelData.isSeparator
                            text: String(e.modelData.text).replace(/_(?=\w)/, "").replace(/&(?=\w)/, "")
                            usable: e.modelData.enabled
                            mark: e.modelData.hasChildren ? "rarr" : e.modelData.checkState === Qt.Checked ? "love" : ""
                            onTapped: if (e.modelData.hasChildren) w.path = w.path.concat([e.modelData]); else { e.modelData.triggered(); w.gone(); }
                        }
                    }
                }
            }
        }
    }
}
