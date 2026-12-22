import QtQuick

// Click animation for buttons:  transform: Hop { press: someMouseArea.pressed }   down while pressed, then two little hops.
Translate {
    id: h
    property bool press: false
    property int high: 6
    function go() { a.restart(); }
    onPressChanged: if (press) { a.stop(); y = 3; } else a.restart()
    property SequentialAnimation _a: SequentialAnimation {
        id: a
        PropertyAction { target: h; property: "y"; value: -h.high }
        PauseAnimation { duration: 70 }
        PropertyAction { target: h; property: "y"; value: -Math.round(h.high / 2) }
        PauseAnimation { duration: 45 }
        PropertyAction { target: h; property: "y"; value: 0 }
        PauseAnimation { duration: 60 }
        PropertyAction { target: h; property: "y"; value: -2 }
        PauseAnimation { duration: 55 }
        PropertyAction { target: h; property: "y"; value: 0 }
    }
}
