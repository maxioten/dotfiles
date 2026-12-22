import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs
import "../pixelui" // PIXEL

//  [art]  NOW PLAYING ♪
//         Song Title
//         artist
//         ━━━━━━──────  0:13 / 0:22
//         ⏮  ▶  ⏭
Card {
    id: root
    implicitWidth: 380
    implicitHeight: 160

    readonly property var players: Mpris.players.values
    readonly property var player: {
        let list = root.players;
        for (let i = 0; i < list.length; i++) if (list[i].isPlaying) return list[i];
        return list.length > 0 ? list[0] : null;
    }
    readonly property bool has: root.player !== null && (root.player.trackTitle || "") !== ""

    Timer {
        interval: 1000
        repeat: true
        running: root.has && root.player.isPlaying && !Sys.covered
        onTriggered: root.player.positionChanged()
    }

    function fmt(sec) {
        sec = Math.max(0, Math.floor(sec || 0));
        return Math.floor(sec / 60) + ":" + String(sec % 60).padStart(2, "0");
    }

    RowLayout {
        anchors.fill: parent
        spacing: 16

        Item {
            Layout.preferredWidth: 118
            Layout.preferredHeight: 118
            PxRect {
                anchors.fill: parent
                radius: 18
                color: Qt.alpha(Theme.surface1, 0.85)
                clip: true
                Image {
                    anchors.fill: parent
                    source: root.has ? (root.player.trackArtUrl || "") : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: 236
                    visible: status === Image.Ready
                }
                Text {
                    anchors.centerIn: parent
                    visible: !root.has || !root.player.trackArtUrl
                    text: "♪"
                    color: Theme.accent
                    font.pixelSize: 46
                }
            }
            Text {   // sticker heart on the cover corner
                text: "♥"
                color: Theme.accent
                style: Text.Outline
                styleColor: Theme.text
                font.pixelSize: 22
                x: parent.width - 16
                y: -10
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 2

            Tag { text: root.has && root.player.isPlaying ? "now playing  ♪" : "paused  ♪"; color: Theme.accent }
            Text {
                Layout.fillWidth: true
                text: root.has ? root.player.trackTitle : "nothing playing"
                color: Theme.text
                font.family: Theme.font
                font.weight: Font.DemiBold
                font.pixelSize: 20
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                text: root.has ? (root.player.trackArtist || "") : "put on a song ♡"
                color: Theme.subtext
                font.family: Theme.font
                font.pixelSize: 14
                elide: Text.ElideRight
            }

            Item { Layout.fillHeight: true }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                PxRect {
                    Layout.fillWidth: true
                    height: 4
                    radius: 2
                    color: Qt.alpha(Theme.text, 0.2)
                    PxRect {
                        height: parent.height
                        radius: 2
                        color: Theme.accent
                        width: root.has && root.player.length > 0 ? parent.width * Math.min(1, root.player.position / root.player.length) : 0
                    }
                }
                Tag {
                    text: root.has ? root.fmt(root.player.position) + " / " + root.fmt(root.player.length) : ""
                    font.pixelSize: 11
                    font.letterSpacing: 1
                }
            }

            Row {
                spacing: 14
                topPadding: 4
                Btn { glyph: "⏮"; enabled: root.has && root.player.canGoPrevious; onClicked: root.player.previous() }
                Btn { glyph: root.has && root.player.isPlaying ? "⏸" : "▶"; big: true; enabled: root.has && root.player.canTogglePlaying; onClicked: root.player.togglePlaying() }
                Btn { glyph: "⏭"; enabled: root.has && root.player.canGoNext; onClicked: root.player.next() }
            }
        }
    }

    component Btn: Item {
        id: b
        property string glyph
        property bool big: false
        signal clicked
        width: big ? 34 : 26
        height: 34
        opacity: enabled ? 1 : 0.4
        PxRect {
            anchors.centerIn: parent
            width: 34; height: 34; radius: 17
            visible: b.big
            color: Theme.accent
        }
        Text {
            anchors.centerIn: parent
            text: b.glyph
            color: b.big ? Theme.crust : (bm.containsMouse ? Theme.accent : Theme.text)
            font.pixelSize: b.big ? 15 : 14
        }
        MouseArea {
            id: bm
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: b.clicked()
        }
    }
}
