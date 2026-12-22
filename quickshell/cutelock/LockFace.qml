import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

// One screen of my lock: the backdrop, the Kirby title-screen face (CuteLock.qml) and the hidden password field.
// The face reads the same names Serpantinum's lock gave it (screenRoot.*), so it moved over unchanged.
FocusScope {
    id: face
    required property var lockUI                 // shared state in shell.qml
    required property var root                   // battery + fingerprint facts
    property string backgroundPath: ""
    readonly property alias field: field
    property bool isUnlocking: lockUI.unlocking
    property bool inputActive: lockUI.inputActive
    onInputActiveChanged: { lockUI.inputActive = inputActive; reveal.to = inputActive ? 1 : 0; reveal.restart(); }
    Connections { target: face.lockUI; function onInputActiveChanged() { face.inputActive = face.lockUI.inputActive; } }
    property bool isPlayingIntro: false
    property real centerReveal: 0
    property real foldScaleY: 1
    readonly property string currentUser: Quickshell.env("USER")
    property string faceIconPath: ""             // my avatar (cute-set avatar FILE)
    FileView {
        path: Quickshell.env("HOME") + "/.config/cute/settings.json"; printErrors: false
        onLoaded: try { let a = JSON.parse(text()).avatar; face.faceIconPath = a ? "file://" + a : ""; } catch (e) {}
    }
    readonly property var player: Mpris.players.values.find(p => p && p.isPlaying) || Mpris.players.values[0] || null
    readonly property bool isMediaActive: player !== null && player.playbackState !== MprisPlaybackState.Stopped && (player.trackTitle || "") !== ""
    anchors.fill: parent
    focus: true

    NumberAnimation { id: reveal; target: face; property: "centerReveal"; duration: 150; easing.type: Easing.OutBack }
    // when it's you: the bunny's joy jumps (900 ms), then the box folds away and the lock lets go
    SequentialAnimation {
        id: leave
        PauseAnimation { duration: 900 }
        ParallelAnimation {
            NumberAnimation { target: face; property: "foldScaleY"; to: 0; duration: 250; easing.type: Easing.InBack }
            NumberAnimation { target: face; property: "centerReveal"; to: 0; duration: 250 }
            NumberAnimation { target: face; property: "opacity"; to: 0; duration: 350 }
        }
        ScriptAction { script: face.lockUI.done() }
    }
    onIsUnlockingChanged: if (isUnlocking) leave.start()

    function restoreFocus() {
        if (isUnlocking) return;
        face.forceActiveFocus();
        if (inputActive) field.forceActiveFocus();
    }
    Component.onCompleted: { Qt.callLater(restoreFocus); maybeStart(); }

    function key(event) {
        if (event.isAutoRepeat && event.key !== Qt.Key_Backspace) { event.accepted = true; return; }
        if (isUnlocking) { event.accepted = true; return; }
        if (!inputActive) {
            if (event.key === Qt.Key_Escape) return;
            inputActive = true;
            if (event.text.length > 0 && [Qt.Key_Return, Qt.Key_Enter, Qt.Key_Tab, Qt.Key_Backspace].indexOf(event.key) < 0) field.insert(field.cursorPosition, event.text);
            restoreFocus();
            event.accepted = true;
            return;
        }
        if (event.key === Qt.Key_Escape) { field.clear(); inputActive = false; restoreFocus(); event.accepted = true; }
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { lockUI.submit(field.text); event.accepted = true; }
        else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) event.accepted = true;
    }
    Keys.onPressed: event => face.key(event)

    property bool live: true                     // start the video + light (LockBody holds them back until the melt is done)
    // the video and the still-grab each stall the screen a moment, so they wait until you're not typing
    // (latched: once the video runs it keeps running). Unlock straight away and the video never starts.
    readonly property bool calm: !inputActive && field.text.length === 0
    property bool started: false
    function maybeStart() { if (live && calm) started = true; }
    onLiveChanged: maybeStart()
    onCalmChanged: maybeStart()
    Backdrop { id: backdrop; path: face.backgroundPath; live: face.started; busy: !face.calm }
    readonly property bool ready: backdrop.quick

    MouseArea {
        anchors.fill: parent
        enabled: !face.isUnlocking
        onPressed: face.restoreFocus()
        onClicked: { if (!face.inputActive) face.inputActive = true; face.restoreFocus(); }
    }

    TextInput {                                  // never drawn: what you type lives here
        id: field
        width: 1; height: 1; opacity: 0
        echoMode: TextInput.Password
        enabled: !face.lockUI.authenticating && !face.isUnlocking
        Keys.onPressed: event => face.key(event)
        onTextChanged: if (text.length) idleHide.restart()
    }
    Timer { id: idleHide; interval: 15000; running: face.inputActive && field.text.length === 0; onTriggered: { face.inputActive = false; face.restoreFocus(); } }

    CuteLock { screenRoot: face }
}
