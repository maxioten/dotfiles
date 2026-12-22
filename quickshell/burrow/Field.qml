import QtQuick

// A pixel text box.
Item {
    id: f
    property alias text: inp.text
    property alias input: inp
    property string hint: ""
    property bool secret: false
    signal accepted()
    signal escaped()
    implicitWidth: 300; implicitHeight: 42
    PixBox { anchors.fill: parent; radius: 8; color: Cute.paper; line: inp.activeFocus ? Cute.accent : Qt.darker(Cute.crust, 1.2) }
    TextInput {
        id: inp
        anchors { fill: parent; leftMargin: 14; rightMargin: 14 } verticalAlignment: TextInput.AlignVCenter
        color: Cute.crust; font { family: Cute.ui; pixelSize: 17 }
        selectByMouse: true; selectionColor: Cute.pink; selectedTextColor: Cute.crust; clip: true
        echoMode: f.secret ? TextInput.Password : TextInput.Normal
        Keys.onReturnPressed: f.accepted()
        Keys.onEnterPressed: f.accepted()
        Keys.onEscapePressed: f.escaped()
        Text { visible: !inp.text; text: f.hint; color: Qt.alpha(Cute.shade, 0.45); font: inp.font; anchors.verticalCenter: parent.verticalCenter }
    }
}
