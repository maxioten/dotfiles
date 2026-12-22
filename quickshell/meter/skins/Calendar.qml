import QtQuick
import qs
import "../pixelui" // PIXEL

//  DECEMBER 2026 ✿
//  ✦──────────────
//  MO TU WE TH FR SA SU
//  01 02 03 ...
Card {
    id: root
    implicitWidth: 310
    implicitHeight: 300

    property date now: new Date()
    Timer { interval: 600000; running: true; repeat: true; onTriggered: root.now = new Date() }

    readonly property int year: now.getFullYear()
    readonly property int month: now.getMonth()
    readonly property int today: now.getDate()
    readonly property int lead: (new Date(year, month, 1).getDay() + 6) % 7
    readonly property int days: new Date(year, month + 1, 0).getDate()

    Column {
        anchors.fill: parent
        spacing: 10

        Row {
            spacing: 10
            Text {
                id: mname
                text: Qt.formatDate(root.now, "MMMM").toUpperCase()
                color: Theme.text
                font.family: Theme.display
                font.pixelSize: 24
                font.letterSpacing: 5
            }
            Text {
                text: root.year
                color: Theme.accent
                font.family: Theme.pixel
                font.pixelSize: 14
                anchors.baseline: mname.baseline
            }
            Text { text: "✿"; color: Theme.pink; font.pixelSize: 15; anchors.verticalCenter: mname.verticalCenter }
        }

        Rule { length: 240 }

        Grid {
            columns: 7
            columnSpacing: 4
            rowSpacing: 4

            Repeater {
                model: ["mo", "tu", "we", "th", "fr", "sa", "su"]
                Tag {
                    required property string modelData
                    required property int index
                    width: 36
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    font.pixelSize: 11
                    font.letterSpacing: 1
                    color: index >= 5 ? Theme.accent : Theme.subtext
                }
            }

            Repeater {
                model: root.lead + root.days
                Item {
                    id: cell
                    required property int index
                    readonly property int day: index - root.lead + 1
                    readonly property bool isToday: day === root.today
                    readonly property bool past: day > 0 && day < root.today
                    width: 36; height: 28
                    PxRect {
                        anchors.centerIn: parent
                        width: 32; height: 24; radius: 12
                        visible: cell.isToday
                        color: Theme.accent
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: cell.day > 0
                        text: String(cell.day).padStart(2, "0")
                        color: cell.isToday ? Theme.crust : ((cell.index % 7) >= 5 ? Theme.pink : Theme.text)
                        opacity: cell.past ? 0.45 : 1
                        font.family: Theme.pixel
                        font.pixelSize: 15
                    }
                    Text {
                        visible: cell.isToday
                        text: "♡"
                        color: Theme.text
                        font.pixelSize: 10
                        x: cell.width - 6
                        y: -5
                    }
                }
            }
        }
    }
}
