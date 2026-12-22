import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    property var theme: null
    property string icon: ""
    property string value: ""
    property int valueMaxWidth: 0
    property int iconSize: 12
    property color customFg: "transparent"

    signal activated()

    implicitHeight: theme ? theme.barHeight - 8 : 24
    implicitWidth: content.implicitWidth + (theme ? theme.modulePadH * 2 : 16)
    color: theme ? theme.moduleBg : "transparent"
    radius: theme ? theme.moduleRadius : 0

    RowLayout {
        id: content
        anchors.centerIn: parent
        spacing: 4

        Text {
            visible: root.icon.length > 0
            text: root.icon
            color: root.customFg.a > 0
                ? root.customFg
                : (root.theme ? root.theme.fg : "white")
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: root.iconSize
        }

        Text {
            text: root.value
            width: root.valueMaxWidth > 0
                ? Math.min(implicitWidth, root.valueMaxWidth)
                : implicitWidth
            elide: Text.ElideRight
            color: root.customFg.a > 0
                ? root.customFg
                : (root.theme ? root.theme.fg : "white")
            font.family: root.theme ? root.theme.font : "JetBrainsMono Nerd Font"
            font.pixelSize: root.theme ? root.theme.fontSize : 11
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activated()
    }
}
