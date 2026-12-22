// The wallpaper on one screen: a picture, gif or video, with the day/night light (pixel room) or the following eyes (neon pop) on top.
// The choice is in ~/.cache/cute/wallpaper/current_<screen>, the same file Serpantinum uses.
// Videos rest while windows are open on the workspace (every frame makes Hyprland blur all windows again).
import QtQuick
import QtMultimedia
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
    id: w
    required property var modelData
    screen: modelData
    property bool stopped: false
    WlrLayershell.namespace: "wallpaper-bg"
    WlrLayershell.layer: WlrLayer.Background
    exclusionMode: ExclusionMode.Ignore
    color: "#2b1620"
    anchors { top: true; bottom: true; left: true; right: true }

    readonly property string dir: Quickshell.env("HOME") + "/.cache/cute/wallpaper"
    readonly property string tool: Quickshell.env("HOME") + "/.local/bin/cute-wall"
    property string want: ""
    property string currentWallpaperPath: ""        // the names the effects know
    readonly property int activeLayer: 0
    readonly property bool isPreloading: false
    readonly property real transitionProgress: 1
    readonly property bool playbackPaused: stopped
    function isVideo(p) { return /\.(mp4|mkv|mov|webm)$/i.test(p); }

    FileView {
        path: w.dir + "/current_" + w.screen.name
        watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: { let p = text().trim(); if (p) w.go(p); }
        onLoadFailed: if (!w.want) w.go(w.dir + "/current_wallpaper.png")
    }

    // ---- changing: keep a photo of the old one, load the new one under it, then let the photo fall apart
    function go(p) {
        if (p === want) return;
        want = p;
        if (!currentWallpaperPath) { currentWallpaperPath = p; return; }
        fall.stop(); wait.stop();
        photo.sourceItem = scene; cover.progress = 0; cover.visible = true;
        photo.scheduleUpdate(); shot.restart();
    }
    Timer { id: shot; interval: 80; onTriggered: { w.currentWallpaperPath = w.want; wait.tries = 0; wait.restart(); } }
    Timer {
        id: wait
        property int tries: 0
        interval: 60; repeat: true
        onTriggered: if (w.ready && tries > 2 || ++tries > 60) { stop(); fall.restart(); }
    }
    readonly property bool ready: !!media.item && media.item.ready && (!fx.sourceComponent || !!fx.item && (fx.item.visible || !fx.item.wanted))
    NumberAnimation { id: fall; target: cover; property: "progress"; from: 0; to: 1; duration: 1100; easing.type: Easing.InOutQuad; onFinished: { cover.visible = false; photo.sourceItem = null; } }

    // ---- resting
    readonly property var mon: Hyprland.monitorFor(screen)
    readonly property var ws: mon ? mon.activeWorkspace : null
    property bool special: false                    // a special workspace (Alt+A / Z / X) is open on top
    readonly property bool resting: stopped || special || !!ws && ws.toplevels.values.length > 0
    Connections { target: Hyprland; function onRawEvent(e) { if (e.name === "activespecial") { let d = e.data.split(","); if (d[d.length - 1] === w.screen.name) w.special = d[0] !== ""; } } }

    Item {
        id: scene
        anchors.fill: parent
        Item {
            id: layer0
            anchors.fill: parent
            Loader {
                id: media
                anchors.fill: parent
                property string path: w.currentWallpaperPath
                sourceComponent: !path ? null : w.isVideo(path) ? video : /\.gif$/i.test(path) ? gif : still
            }
        }
        Loader {
            id: fx
            anchors.fill: parent
            readonly property string p: w.currentWallpaperPath
            sourceComponent: p.indexOf("wallpaper-wallsflow-com") >= 0 && w.isVideo(p) ? light : p.indexOf("neon-pop") >= 0 ? eyes : null
        }
    }
    Component { id: light; DayNight { barWindow: w; layerA: layer0; videoLoaderA: media } }
    Component { id: eyes; Eyes { barWindow: w; layerA: layer0; videoLoaderA: media } }
    Component {
        id: still
        Image {
            property bool ready: status === Image.Ready
            property bool lost: false
            Connections { target: w; function onCurrentWallpaperPathChanged() { lost = false; } }
            source: lost ? "file://" + w.dir + "/current_wallpaper.png" : "file://" + w.currentWallpaperPath
            onStatusChanged: if (status === Image.Error && !lost) lost = true        // the file is gone: show the last picture of it
            asynchronous: true; cache: false; fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(Math.round(w.screen.width * w.screen.devicePixelRatio), Math.round(w.screen.height * w.screen.devicePixelRatio))
        }
    }
    Component { id: gif; AnimatedImage { property bool ready: status === Image.Ready; source: "file://" + w.currentWallpaperPath; asynchronous: true; cache: false; fillMode: Image.PreserveAspectCrop; paused: w.resting && ready } }
    Component {
        id: video
        Item {
            id: v
            property bool ready: false
            property bool bad: false
            property bool here: true                // the player is loaded; after a long rest only its last frame is kept (saves ~200 MB)
            property int at: 0
            property string path: w.currentWallpaperPath
            onPathChanged: { nap.stop(); off.stop(); held.live = false; ready = false; bad = false; at = 0; held.visible = false; here = false; here = true; }
            property int playerPosition: box.item ? box.item.position : at
            function rest() { if (!here || !ready || bad) return; box.item.pause(); held.live = true; held.visible = true; nap.restart(); }
            function wake() { nap.stop(); if (!here) here = true; else if (box.item) { held.visible = false; box.item.play(); } }
            Item {
                id: frame
                anchors.fill: parent
                VideoOutput { id: out; anchors.fill: parent; fillMode: VideoOutput.PreserveAspectCrop; visible: v.here }
            }
            Loader {
                id: box
                active: v.here
                sourceComponent: MediaPlayer {
                    source: "file://" + v.path
                    videoOutput: out; loops: MediaPlayer.Infinite
                    onErrorOccurred: (e, s) => { console.warn("video:", s); v.bad = true; }
                    property bool back: v.at > 0
                    onMediaStatusChanged: if (back && (mediaStatus === MediaPlayer.LoadedMedia || mediaStatus === MediaPlayer.BufferedMedia)) { back = false; position = v.at; }
                    Component.onCompleted: play()
                }
            }
            ShaderEffectSource { id: held; anchors.fill: parent; sourceItem: frame; live: false; visible: false }
            Connections { target: out.videoSink; function onVideoFrameChanged() { if (!v.here) return; v.ready = true; if (held.visible && box.item && !box.item.back && !w.resting) held.visible = false; } }
            Image { anchors.fill: parent; visible: v.bad; source: v.bad ? "file://" + w.dir + "/current_wallpaper.png" : ""; fillMode: Image.PreserveAspectCrop }
            Timer { interval: 1500; running: w.resting && v.ready && v.here && !!box.item && box.item.playbackState === MediaPlayer.PlayingState; onTriggered: v.rest() }
            Timer { id: nap; interval: 8000; onTriggered: if (w.resting && v.ready && box.item) { v.at = box.item.position; held.live = false; off.restart(); } }
            Timer { id: tidy; interval: 1500; onTriggered: gc() }
            Timer { id: off; interval: 200; onTriggered: if (w.resting && !held.live) { v.here = false; tidy.restart(); } else if (!w.resting) held.visible = false; }
            Connections { target: w; function onRestingChanged() { if (!w.resting) v.wake(); } }
        }
    }

    ShaderEffectSource { id: photo; live: false; visible: false; anchors.fill: parent }
    ShaderEffect {
        id: cover
        property real progress: 0
        property variant src: photo
        property vector2d size: Qt.vector2d(width, height)
        property color tint: "#ffc8e6"
        visible: false
        anchors.fill: parent
        fragmentShader: Qt.resolvedUrl("dissolve.frag.qsb")
    }

    // ---- right click: the hedgehog's menu (overview/DeskMenu.qml).
    // Drop a picture or video here to use it.
    property bool menu: false
    function ask(x, y) {
        Quickshell.execDetached(["sh", "-c", 'qs -c overview ipc call deskmenu at "$1" "$2" "$3" 2>/dev/null', "sh", w.screen.name, String(x), String(y)]);
    }
    MouseArea {
        anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: e => { if (e.button === Qt.RightButton) { w.menu = true; w.ask(Math.round(e.x), Math.round(e.y)); } else if (w.menu) { w.menu = false; w.bridge(-1, -1); } }
    }
    DropArea {
        anchors.fill: parent
        onDropped: d => {
            let u = d.hasUrls ? String(d.urls[0]) : d.hasText ? d.text.trim().split("\n")[0].trim() : "";
            if (u.startsWith("file://") || u[0] === "/") { d.accept(); Quickshell.execDetached([w.tool, "set", decodeURIComponent(u.replace(/^file:\/\//, ""))]); }
        }
    }
}
