// sudo password popup (SUDO_ASKPASS), launched by ~/.local/bin/sudo-askpass.
// The password is written into the FIFO named by $ASKPASS_FIFO through a `cat` child's stdin,
// so it never touches disk. Esc / click outside = cancel (nothing written).
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "pixelui" // PIXEL

ShellRoot {
    id: root
    readonly property bool retry: Quickshell.env("ASKPASS_RETRY") === "1"
    readonly property string fifo: Quickshell.env("ASKPASS_FIFO") || ""
    readonly property color bg: "#" + (Quickshell.env("ASKPASS_BG") || "5c3647")
    readonly property color fg: "#" + (Quickshell.env("ASKPASS_FG") || "fff2f6")
    readonly property color pink: "#ff8fb1"
    readonly property color pale: "#ffc8e6"
    readonly property color red: "#ff6b8b"
    property bool sent: false

    // let go of the keyboard softly first, or Hyprland drags the last app's special workspace open
    property bool leaving: false
    function leave() { leaving = true; bye.start(); }
    Timer { id: bye; interval: 60; onTriggered: Qt.quit() }
    function submit() {
        if (sent || input.text.length === 0 || fifo === "") return;
        sent = true;
        writer.running = true;
    }

    Process {
        id: writer
        command: ["sh", "-c", 'cat > "$1"', "sh", root.fifo]
        stdinEnabled: true
        onStarted: { write(input.text + "\n"); stdinEnabled = false; input.text = ""; }
        onExited: root.leave()
    }

    PanelWindow {
        id: win
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "sudo-askpass"
        WlrLayershell.keyboardFocus: root.leaving ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.Exclusive

        // soft dim behind the card; clicking it cancels
        Rectangle {
            anchors.fill: parent
            color: "#000000"
            opacity: win.shown ? 0.35 : 0
            Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            MouseArea { anchors.fill: parent; onClicked: root.leave() }
        }

        property bool shown: false
        Component.onCompleted: shown = true

        Item {
            id: card
            width: 420
            height: col.implicitHeight + 56
            anchors.centerIn: parent
            opacity: win.shown ? 1 : 0
            scale: win.shown ? 1 : 0.92
            Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }

            PxRect {
                id: panel
                anchors.fill: parent
                radius: 22
                color: Qt.rgba(root.bg.r, root.bg.g, root.bg.b, 0.94)
                border.width: 1.5
                border.color: Qt.rgba(root.pink.r, root.pink.g, root.pink.b, 0.55)
                layer.enabled: true
                layer.effect: MultiEffect {
                    shadowEnabled: true; shadowColor: "#80000000"
                    shadowBlur: 0.8; shadowVerticalOffset: 6
                }
                MouseArea { anchors.fill: parent }   // don't cancel when clicking the card
            }

            Column {
                id: col
                anchors.centerIn: parent
                width: parent.width - 56
                spacing: 10

                PixHeart {
                    anchors.horizontalCenter: parent.horizontalCenter
                    color: root.pink
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: "Administrator privileges required"
                    color: root.fg
                    font { family: "Pixelon UI"; pixelSize: 19; weight: Font.DemiBold }
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: root.retry ? "Wrong password, try again" : "Enter your sudo password to continue"
                    color: root.retry ? root.red : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.75)
                    font { family: "Pixelon UI"; pixelSize: 14 }
                }

                Item { width: 1; height: 4 }

                PxRect {
                    id: field
                    width: parent.width
                    height: 46
                    radius: 14
                    color: Qt.rgba(0, 0, 0, 0.22)
                    border.width: 1.5
                    border.color: root.retry ? root.red : (input.activeFocus ? root.pink : Qt.rgba(1, 1, 1, 0.15))
                    Behavior on border.color { ColorAnimation { duration: 150 } }

                    TextInput {
                        id: input
                        anchors.fill: parent
                        anchors.leftMargin: 16; anchors.rightMargin: 16
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password
                        passwordCharacter: "•"
                        color: root.fg
                        selectionColor: root.pink
                        font { family: "Pixelon UI"; pixelSize: 18; letterSpacing: 2 }
                        focus: true
                        Component.onCompleted: forceActiveFocus()
                        Keys.onReturnPressed: root.submit()
                        Keys.onEnterPressed: root.submit()
                        Keys.onEscapePressed: root.leave()
                    }
                    Text {
                        anchors.left: parent.left; anchors.leftMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        visible: input.text.length === 0
                        text: "password"
                        color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.35)
                        font { family: "Pixelon UI"; pixelSize: 15 }
                    }
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: "Enter to authenticate · Esc to cancel"
                    color: Qt.rgba(root.pale.r, root.pale.g, root.pale.b, 0.6)
                    font { family: "Pixelon UI"; pixelSize: 12 }
                }
            }
        }
    }
}
