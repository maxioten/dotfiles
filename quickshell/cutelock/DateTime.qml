pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: dt
    property date now: new Date()
    Timer { interval: 1000; repeat: true; running: true; onTriggered: dt.now = new Date() }
}
