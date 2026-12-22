import QtQuick
import Quickshell

// One screen of the lock. The face (LockFace) is built just after the lock starts. If cute-lock left a screenshot
// of this screen, that sits on top, so locking looks instant, and melts down in pixel columns once the face is
// ready. Without a screenshot the face just fades in.
FocusScope {
    id: body
    required property var lockUI
    required property var root
    property string backgroundPath: ""
    property string shotPath: ""                  // cute-lock's screenshot of this screen ("" = none)
    property bool keepShot: false                 // test: don't delete it
    readonly property alias face: faceLoader.item
    readonly property alias melt: melt
    anchors.fill: parent
    focus: true

    Loader {
        id: faceLoader
        anchors.fill: parent
        active: false
        focus: true
        sourceComponent: Component { LockFace { lockUI: body.lockUI; root: body.root; backgroundPath: body.backgroundPath; live: !melt.on || melt.ended } }
        Timer { running: true; interval: 60; onTriggered: faceLoader.active = true }        // after the first frame is on screen
        property bool late: false
        Timer { running: faceLoader.status === Loader.Ready; interval: 2500; onTriggered: faceLoader.late = true }   // go anyway if the video is slow
        readonly property bool shown: !!item && (item.ready || late)
        onLoaded: item.restoreFocus()                       // the keyboard goes to the password box as soon as it exists
        opacity: melt.on || shown ? 1 : 0
        Behavior on opacity { enabled: !melt.on; NumberAnimation { duration: 450; easing.type: Easing.OutQuad } }
    }

    Image {
        id: shotImg
        anchors.fill: parent
        visible: false
        source: body.shotPath ? "file://" + body.shotPath : ""
        asynchronous: false                       // it has to be there in the very first frame
        cache: false
    }
    ShaderEffect {
        id: melt
        readonly property bool on: shotImg.status === Image.Ready
        anchors.fill: parent
        visible: on && t < 1
        property variant shot: shotImg
        property real t: 0
        property real cols: Math.max(1, Math.round(width / 12))
        property real rim: 4 / Math.max(1, height)
        property color rimCol: "#f7a8cb"
        fragmentShader: Qt.resolvedUrl("melt.frag.qsb")
        NumberAnimation on t { id: fall; running: melt.on && faceLoader.shown; to: 1; duration: 1300 }
        property bool ended: false                          // stays true once the melt has finished
        onTChanged: if (t >= 1 && !ended) { ended = true; if (!body.keepShot) Quickshell.execDetached(["rm", "-f", body.shotPath]); }
    }
}
