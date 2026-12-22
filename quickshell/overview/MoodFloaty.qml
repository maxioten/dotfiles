import QtQuick

// a tiny heart/sparkle drifting up behind the mood check-in, very faint. `going` = run it.
PixSprite {
    id: fl
    property bool going: false
    property int lane: 0
    property int span: 400
    c: 2; opacity: 0.22; accent: Cute.accent; body: Cute.pink
    SequentialAnimation on y {
        running: fl.going; loops: Animation.Infinite
        PauseAnimation { duration: fl.lane * 900 }
        NumberAnimation { from: fl.span; to: -20; duration: 7000 + fl.lane * 1300; easing.type: Easing.Linear }
    }
    property real sway: 0
    transform: Translate { x: fl.sway }
    SequentialAnimation on sway {
        running: fl.going; loops: Animation.Infinite
        NumberAnimation { from: -6; to: 6; duration: 1400; easing.type: Easing.InOutSine }
        NumberAnimation { from: 6; to: -6; duration: 1400; easing.type: Easing.InOutSine }
    }
}
