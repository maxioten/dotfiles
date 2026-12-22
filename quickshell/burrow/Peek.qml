import QtQuick
import QtMultimedia
import Quickshell.Io

// Quick look (Space): a big look at a picture, video, song, PDF page, text file or folder. ← → look at the next one.
Item {
    id: q
    property var bw
    property bool open: false
    property string path: ""
    property bool dir: false
    property string big: ""                       // a big PDF / video picture
    readonly property string name: Store.base(path)
    readonly property string ext: name.indexOf(".") > 0 ? name.split(".").pop().toLowerCase() : ""
    readonly property string kind: bw.kindOf(name, dir)
    readonly property bool isPic: /^(png|jpe?g|gif|webp|bmp|svg|ico|tiff?)$/.test(ext)
    readonly property bool isText: !dir && (kind === "text" || kind === "code" || /^(log|conf|ini|cfg|desktop|service|lua|env|gitignore)$/.test(ext) || name.indexOf(".") < 0)
    readonly property bool isMedia: kind === "video" || kind === "audio"
    visible: open
    function show(p, d) {
        path = p; dir = d; big = ""; open = true; words.text = "";
        player.stop();
        if (ext === "pdf") Store.call(["thumb", p, "900"], r => { if (r.ok && q.path === p) q.big = "file://" + r.thumb; });
        else if (isMedia) { player.source = Store.url(p); player.play(); }
        if (isText) { reader.path = ""; reader.path = p; }
        if (d) Store.call(["size", p], r => { if (r.ok && q.path === p) q.info = Store.things(r.files) + " · " + bw.sizeOf(r.bytes); });
        else info = "";
    }
    property string info: ""
    function close() { open = false; player.stop(); player.source = ""; reader.path = ""; }
    FileView { id: reader; printErrors: false; preload: true; onLoaded: { let t = text(); words.text = t.length > 60000 ? t.slice(0, 60000) + "\n..." : t; } }
    MediaPlayer { id: player; audioOutput: AudioOutput {} videoOutput: video; loops: MediaPlayer.Infinite }

    Rectangle { anchors.fill: parent; color: Qt.alpha(Cute.shade, 0.75) }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: q.close(); onWheel: w => w.accepted = true }
    Item {
        id: card
        anchors.centerIn: parent
        width: Math.min(parent.width - 80, 1000); height: Math.min(parent.height - 60, 760)
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
        PixBox { anchors.fill: parent; radius: 16; color: Cute.base; line: Qt.darker(Cute.crust, 1.25) }
        Text { x: 24; y: 16; width: parent.width - 220; text: q.name; elide: Text.ElideMiddle; color: Cute.text; font { family: Cute.ui; pixelSize: 19 } }
        Row {
            anchors { right: parent.right; rightMargin: 16; top: parent.top; topMargin: 10 } spacing: 8
            Btn { small: true; glyph: 0xF0379; text: "open"; onClicked: { let p = q.path; q.close(); q.bw.openPath(p, q.dir); } }
            Btn { small: true; glyph: 0xF0156; onClicked: q.close() }
        }
        Item {
            id: stage
            x: 20; y: 56; width: parent.width - 40; height: parent.height - 76
            clip: true
            Image { visible: q.isPic || q.big !== ""; anchors.fill: parent; source: q.open ? (q.isPic ? Store.url(q.path) : q.big) : ""; fillMode: Image.PreserveAspectFit; asynchronous: true
                sourceSize { width: 1600; height: 1600 } smooth: q.isPic && !/^(png|gif)$/.test(q.ext) }
            VideoOutput { id: video; visible: q.kind === "video"; anchors.fill: parent }
            Column {
                visible: q.kind === "audio"; anchors.centerIn: parent; spacing: 16
                PixSprite { anchors.horizontalCenter: parent.horizontalCenter; art: "cat"; c: 6; alive: true; mood: player.playbackState === MediaPlayer.PlayingState ? "happy" : "awake"; body: Cute.mauve; accent: Cute.accent }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: Math.floor(player.position / 60000) + ":" + String(Math.floor(player.position / 1000) % 60).padStart(2, "0") + " / " + Math.floor(player.duration / 60000) + ":" + String(Math.floor(player.duration / 1000) % 60).padStart(2, "0"); color: Cute.subtext; font { family: Cute.font; pixelSize: 16 } }
            }
            Rectangle {
                visible: q.isMedia; anchors { bottom: parent.bottom; left: parent.left; right: parent.right } height: 8; color: Qt.alpha(Cute.wash, 0.15)
                Rectangle { width: parent.width * (player.duration ? player.position / player.duration : 0); height: parent.height; color: Cute.pink }
                MouseArea { anchors { fill: parent; topMargin: -8 } cursorShape: Qt.PointingHandCursor; onClicked: m => player.position = player.duration * m.x / width }
            }
            Flickable {
                visible: q.isText && !q.isPic; anchors.fill: parent; contentHeight: words.implicitHeight; contentWidth: width; clip: true; boundsBehavior: Flickable.StopAtBounds
                Text { id: words; width: parent.width; wrapMode: Text.WrapAnywhere; textFormat: Text.PlainText; color: Cute.text; font { family: "monospace"; pixelSize: 14 } }
            }
            Column {
                visible: !q.isPic && q.big === "" && !q.isMedia && !q.isText; anchors.centerIn: parent; spacing: 14
                FileIcon { anchors.horizontalCenter: parent.horizontalCenter; kind: q.kind; c: 8; tint: Store.looks[q.path] && Store.looks[q.path].color ? Store.looks[q.path].color : Cute.pink }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: q.info; color: Cute.subtext; font { family: Cute.ui; pixelSize: 16 } }
            }
        }
    }
}
