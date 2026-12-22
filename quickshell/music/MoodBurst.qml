import QtQuick

// three little hearts (or sparkles) that float up and fade; go() plays it. Used by MoodCheck.qml.
Item {
    id: bu
    property string art: "heart"
    property color tint: "#ff8fb1"
    function go() { for (let i = 0; i < 3; i++) bits.itemAt(i).fly.restart(); }
    width: 1; height: 1
    Repeater {
        id: bits
        model: 3
        PixSprite {
            id: bit
            required property int index
            property alias fly: up
            art: bu.art; c: 2; accent: bu.tint; body: bu.tint; opacity: 0
            x: -width / 2 + (index - 1) * 18
            ParallelAnimation {
                id: up
                NumberAnimation { target: bit; property: "y"; from: 0; to: -30 - (bit.index % 2) * 14; duration: 720; easing.type: Easing.OutQuad }
                NumberAnimation { target: bit; property: "x"; from: -bit.width / 2 + (bit.index - 1) * 8; to: -bit.width / 2 + (bit.index - 1) * 22; duration: 720; easing.type: Easing.OutQuad }
                SequentialAnimation {
                    PauseAnimation { duration: bit.index * 60 }
                    NumberAnimation { target: bit; property: "opacity"; from: 0; to: 1; duration: 110 }
                    PauseAnimation { duration: 280 }
                    NumberAnimation { target: bit; property: "opacity"; to: 0; duration: 260 }
                }
            }
        }
    }
}
