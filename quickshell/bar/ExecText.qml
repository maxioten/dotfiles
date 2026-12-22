import QtQuick
import Quickshell.Io

Item {
    id: root

    property string command: ""
    property int interval: 2000
    property string text: ""

    visible: false
    implicitWidth: 0
    implicitHeight: 0

    Process {
        id: proc
        command: ["sh", "-c", root.command]
        stdout: StdioCollector {
            onStreamFinished: root.text = this.text.trim()
        }
        onExited: retry.start()
    }

    Timer {
        id: retry
        interval: root.interval
        repeat: false
        onTriggered: proc.running = true
    }

    Component.onCompleted: proc.running = true
}
