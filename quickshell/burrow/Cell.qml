import QtQuick

// One thing in the chamber (grid tile or list row). Pictures show as tiny framed photos, videos / PDFs get a
// thumbnail, folders wear their own colour and character, tags show as little squares.
Item {
    id: cell
    required property int index
    required property string name
    required property string path
    required property bool dir
    required property real size
    required property real mod
    required property string note
    property var bw
    readonly property bool grid: bw.grid
    readonly property int c: bw.zoom
    readonly property bool picked: bw.sel[path] === true
    readonly property bool current: bw.cur === index
    readonly property bool cut: Store.clip.cut && Store.clip.paths.indexOf(path) >= 0
    readonly property string kind: bw.kindOf(name, dir)
    readonly property var look: dir ? (Store.looks[path] || null) : null
    readonly property var tags: Store.tagged[path] || []
    readonly property string ext: name.indexOf(".") > 0 ? name.split(".").pop().toLowerCase() : ""
    readonly property bool photo: Store.settings.thumbnails && /^(png|jpe?g|gif|webp|bmp|svg|ico|tiff?)$/.test(ext)
    readonly property bool needThumb: Store.settings.thumbnails && (kind === "video" || ext === "pdf")
    readonly property string thumbUrl: photo ? Store.url(path) : needThumb ? (Store.thumbs[path] || "") : ""
    function askThumb() { if (needThumb && Store.thumbs[path] === undefined) Store.thumb(path); }
    onPathChanged: Qt.callLater(askThumb)
    onNeedThumbChanged: Qt.callLater(askThumb)
    Component.onCompleted: Qt.callLater(askThumb)
    readonly property string shownName: Store.settings.extensions || dir || name.startsWith(".") || name.indexOf(".") < 0 ? name : name.slice(0, name.lastIndexOf("."))
    width: bw.cellW; height: bw.cellH
    opacity: cut ? 0.5 : 1

    PixBox {
        anchors { fill: parent; margins: 3 } radius: 10
        visible: cell.picked || hov.containsMouse || drop.containsDrag || (cell.current && bw.activeFocus)
        color: drop.containsDrag ? Qt.alpha(Cute.mint, 0.4) : cell.picked ? Qt.alpha(Cute.pink, 0.30) : Qt.alpha(Cute.pink, 0.12)
        line: drop.containsDrag ? Cute.mint : cell.picked ? Cute.pink : cell.current && bw.activeFocus ? Qt.alpha(Cute.pink, 0.6) : "transparent"
    }

    // ---- the picture
    Item {
        id: pic
        readonly property int s: cell.grid ? 16 * cell.c : 32
        width: s; height: s
        x: cell.grid ? (cell.width - s) / 2 : 10
        y: cell.grid ? 10 : (cell.height - s) / 2
        FileIcon {
            visible: !thumbImg.visible
            kind: cell.kind; c: cell.grid ? cell.c : 2; dim: cell.name.startsWith(".")
            tint: cell.look && cell.look.color ? cell.look.color : Cute.pink
        }
        // the folder's character, sitting in front of it
        PixSprite {
            visible: !!cell.look && !!cell.look.art
            readonly property int u: cell.grid ? Math.max(1, Math.round(cell.c * 0.6)) : 1
            art: cell.look && cell.look.art ? cell.look.art : "mole"
            c: u; alive: false; mood: cell.picked ? "happy" : "awake"; look: hov.containsMouse ? -1 : 0
            body: Qt.lighter(cell.look && cell.look.color ? cell.look.color : Cute.pink, 1.1); accent: Cute.accent
            x: Math.round(pic.s - width * 0.62); y: Math.round(pic.s - height + (cell.grid ? cell.c : 2))
            z: 2
        }
        // photo / thumbnail in a little white pixel frame
        Item {
            id: thumbImg
            visible: img.status === Image.Ready
            anchors.fill: parent
            Rectangle {
                x: (parent.width - width) / 2; y: (parent.height - height) / 2
                width: img.paintedWidth + (cell.grid ? 8 : 4); height: img.paintedHeight + (cell.grid ? 8 : 4)
                color: "#fff6fa"; border { width: 2; color: Qt.darker(Cute.crust, 1.25) }
            }
            Image {
                id: img
                anchors { fill: parent; margins: cell.grid ? 4 : 2 }
                source: cell.thumbUrl
                sourceSize { width: 160; height: 160 }
                asynchronous: true; cache: true; fillMode: Image.PreserveAspectFit; smooth: false
                opacity: cell.name.startsWith(".") ? 0.6 : 1
            }
            Text {
                visible: cell.kind === "video"; anchors.centerIn: parent
                text: String.fromCodePoint(0xF040A); color: "#fff6fa"; style: Text.Outline; styleColor: Cute.crust
                font { family: Cute.icons; pixelSize: cell.grid ? 8 + cell.c * 4 : 14 }
            }
        }
        Row {                                                  // tags
            visible: cell.tags.length > 0
            x: cell.grid ? -4 : pic.s - 6; y: cell.grid ? -4 : pic.s - 8; spacing: 2
            Repeater { model: cell.tags; Rectangle { required property var modelData; width: 10; height: 10; color: Store.tagColor(modelData); border { width: 2; color: Qt.darker(Cute.crust, 1.2) } } }
        }
        Item {                                                 // a due date: a tiny calendar page with the days left
            readonly property string day: Store.due[cell.path] || ""
            readonly property int dl: day ? Store.daysLeft(day) : 0
            visible: day !== ""
            z: 3
            width: cell.grid ? 30 : 22; height: cell.grid ? 30 : 20
            x: cell.grid ? pic.s - width + 6 : pic.s - 4; y: cell.grid ? -6 : -4
            PixBox { anchors.fill: parent; radius: 4; color: "#fff6fa"; line: Qt.darker(Cute.crust, 1.25) }
            Rectangle { x: 2; y: 2; width: parent.width - 4; height: cell.grid ? 7 : 5
                        color: parent.dl < 0 ? "#ff5d73" : parent.dl <= 1 ? "#ff8a99" : parent.dl <= 3 ? "#ffc39f" : "#a3e6da" }
            Text {
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: cell.grid ? 2 : 0 }
                text: parent.dl < 0 ? "!" : parent.dl > 99 ? "99" : parent.dl === 0 ? "!" : parent.dl
                color: Cute.crust; font { family: Cute.font; pixelSize: cell.grid ? 15 : 12 }
            }
        }
        Text {                                                 // a link
            visible: cell.note === "link"; x: pic.s - 12; y: pic.s - 14
            text: String.fromCodePoint(0xF0339); color: Cute.text; style: Text.Outline; styleColor: Cute.crust; font { family: Cute.icons; pixelSize: 14 }
        }
    }

    // ---- words (grid)
    Text {
        visible: cell.grid
        x: 6; y: pic.y + pic.height + 6; width: parent.width - 12; height: parent.height - y - 4
        text: cell.shownName; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WrapAnywhere; maximumLineCount: 2; elide: Text.ElideRight
        color: cell.picked ? Cute.text : Cute.subtext; font { family: Cute.ui; pixelSize: 15 }
    }
    // ---- words (list)
    Column {
        visible: !cell.grid
        x: 54; width: parent.width - 54 - bw.colsW; anchors.verticalCenter: parent.verticalCenter; spacing: 0
        Text { width: parent.width; text: cell.shownName; elide: Text.ElideRight; color: Cute.text; font { family: Cute.ui; pixelSize: 16 } }
        Text { visible: cell.note !== "" && cell.note !== "link"; width: parent.width; text: cell.note; elide: Text.ElideMiddle; color: Qt.alpha(Cute.subtext, 0.8); font { family: Cute.ui; pixelSize: 12 } }
    }
    Text { visible: !cell.grid; x: parent.width - bw.colsW + 8; width: 110; anchors.verticalCenter: parent.verticalCenter
        text: cell.dir ? (Store.sizes[cell.path] !== undefined ? Store.sizes[cell.path] : "tunnel") : bw.sizeOf(cell.size); color: Cute.subtext; font { family: Cute.ui; pixelSize: 15 } }
    Text { visible: !cell.grid; x: parent.width - bw.colsW + 128; width: 170; anchors.verticalCenter: parent.verticalCenter
        text: bw.whenOf(cell.mod); color: Cute.subtext; font { family: Cute.ui; pixelSize: 15 } }

    // ---- mouse: click, ctrl / shift click, double click, right click, drag
    Item {
        id: dragger
        Drag.dragType: Drag.Automatic
        Drag.supportedActions: Qt.CopyAction | Qt.MoveAction | Qt.LinkAction
        Drag.proposedAction: Qt.MoveAction
        Drag.imageSource: bw.dragPicUrl
        Drag.hotSpot.x: 48
        Drag.hotSpot.y: 48
        Drag.mimeData: ({ "text/uri-list": bw.dragUris })
        Drag.active: hov.drag.active
        Drag.onDragStarted: bw.say("carrying " + Store.things(bw.selList().length) + "...", "happy")
        Drag.onDragFinished: dropAction => { dragger.x = 0; dragger.y = 0; }
    }
    MouseArea {
        id: hov
        anchors.fill: parent; hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        drag.target: dragger; drag.threshold: 10
        cursorShape: Store.settings.singleClick ? Qt.PointingHandCursor : Qt.ArrowCursor
        onPressed: m => {
            bw.grabKeys();
            if (m.button === Qt.LeftButton && !(m.modifiers & (Qt.ControlModifier | Qt.ShiftModifier)) && !cell.picked) bw.pickOnly(cell.index);
            bw.dragUris = bw.selList().map(Store.url).join("\r\n");
            if (m.button === Qt.LeftButton) bw.prepDrag(cell.kind, cell.thumbUrl, cell.look && cell.look.color ? cell.look.color : "", cell.look && cell.look.art ? cell.look.art : "");
        }
        onClicked: m => {
            if (m.button === Qt.RightButton) { if (!cell.picked) bw.pickOnly(cell.index); bw.itemMenu(mapToItem(bw, m.x, m.y)); return; }
            if (m.button === Qt.MiddleButton) { if (cell.dir) bw.newTab(cell.path, true); return; }
            if (m.modifiers & Qt.ControlModifier) bw.togglePick(cell.index);
            else if (m.modifiers & Qt.ShiftModifier) bw.pickRange(cell.index);
            else { bw.pickOnly(cell.index); if (Store.settings.singleClick) bw.open(cell.index); }
        }
        onDoubleClicked: m => { if (m.button === Qt.LeftButton && !Store.settings.singleClick) bw.open(cell.index); }
        onEntered: bw.look = mapToItem(bw, width / 2, 0).x < bw.width / 2 ? -1 : 1
    }
    DropArea {
        id: drop
        anchors.fill: parent
        enabled: cell.dir && !cell.picked
        onDropped: d => bw.dropInto(cell.path, d)
    }
}
