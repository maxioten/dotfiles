import QtQuick

// The roots on the left: places, pins, bookmarks, tags and drives. Drop files on a root to move them there
// (on Trash to throw them away). Right-click a root for more.
Item {
    id: r
    property var bw
    property bool slim: false                   // icons only, for small windows
    readonly property string home: Store.home
    readonly property var places: {
        let h = home;
        return [
            { n: "Home", p: h, g: 0xF02DC }, { n: "Recent", p: "recent://", g: 0xF02DA }, { n: "Desktop", p: h + "/Desktop", g: 0xF01C4 },
            { n: "Documents", p: h + "/Documents", g: 0xF0219 }, { n: "Downloads", p: h + "/Downloads", g: 0xF01DA }, { n: "Pictures", p: h + "/Pictures", g: 0xF02E9 },
            { n: "Music", p: h + "/Music", g: 0xF075A }, { n: "Videos", p: h + "/Videos", g: 0xF0567 }, { n: "Trash", p: Store.trash, g: 0xF0A79, trash: true } ];
    }
    readonly property var sections: {
        let s = [{ head: "", rows: places }];
        if (Store.shownPins.length) s.push({ head: "pinned", rows: Store.shownPins.map(p => ({ n: Store.base(p), p: p, g: 0xF0403, pin: true })) });
        if (bw.marks.length) s.push({ head: "bookmarks", rows: bw.marks.map(m => ({ n: m.n, p: m.p, g: 0xF00C0 })) });
        s.push({ head: "tags", rows: Store.tagNames.map(t => ({ n: t.n, p: "tag://" + t.n, dot: t.c, tag: true })) });
        let d = [{ n: "Computer", p: "/", g: 0xF0379, use: bw.rootUse }];
        for (let x of Store.drives) d.push({ n: x.label, p: x.mp || "", g: x.locked ? 0xF033E : x.removable ? 0xF07CE : 0xF02CA, drive: x,
                                             use: x.mp && x.size ? 1 - x.free / x.size : -1 });
        s.push({ head: "drives", rows: d });
        let net = Store.servers.map(x => ({ n: x.name, p: Store.netMounts.indexOf(Store.serverMp(x)) >= 0 ? Store.serverMp(x) : "", g: 0xF0318, server: x,
                                            on2: Store.netMounts.indexOf(Store.serverMp(x)) >= 0 }));
        for (let m of Store.netMounts) if (!Store.servers.some(x => Store.serverMp(x) === m)) net.push({ n: Store.base(m), p: m, g: 0xF0318, server: { name: Store.base(m) }, on2: true });
        net.push({ n: "connect to a server", p: "", g: 0xF0415, connect: true });
        s.push({ head: "network", rows: net });
        return s;
    }

    Rectangle { anchors.fill: parent; color: Qt.alpha(Cute.shade, 0.35) }
    Rectangle { x: parent.width - 4; width: 4; height: parent.height; color: Qt.darker(Cute.peach, 1.9) }
    Flickable {
        anchors { fill: parent; topMargin: 10; bottomMargin: 10; rightMargin: 4 }
        contentHeight: col.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
        Column {
            id: col; width: parent.width
            Repeater {
                model: r.sections
                delegate: Column {
                    required property var modelData
                    width: col.width
                    Item {
                        visible: modelData.head !== ""; width: parent.width; height: r.slim ? 12 : 34
                        opacity: r.slim ? 0 : 1
                        Text { x: 20; y: 12; text: modelData.head; color: Qt.alpha(Cute.peach, 0.8); font { family: Cute.font; pixelSize: 13 } }
                        Rectangle { x: 20 + headW.width + 8; y: 19; width: parent.width - x - 14; height: 2; color: Qt.alpha(Cute.peach, 0.18) }
                        TextMetrics { id: headW; text: modelData.head; font { family: Cute.font; pixelSize: 13 } }
                    }
                    Repeater {
                        model: modelData.rows
                        delegate: Item {
                            id: root
                            required property var modelData
                            readonly property bool on: modelData.p !== "" && (bw.virt ? bw.virt === modelData.p : bw.here === modelData.p && !modelData.tag)
                            readonly property bool locked: (!!modelData.drive && !modelData.drive.mp) || (!!modelData.server && !modelData.on2)
                            width: col.width; height: modelData.use !== undefined && modelData.use >= 0 && !r.slim ? 46 : 36
                            PixBox { x: r.slim ? 6 : 10; width: parent.width - (r.slim ? 12 : 20); height: parent.height; radius: 8; visible: root.on || pm.containsMouse || dz.containsDrag
                                color: dz.containsDrag ? Qt.alpha(Cute.mint, 0.5) : root.on ? Cute.pink : Qt.alpha(Cute.pink, 0.16) }
                            Rectangle { visible: !r.slim; x: 0; y: 16; width: 10; height: 4; color: Qt.darker(Cute.peach, 1.9) }
                            Rectangle { visible: !!root.modelData.dot; x: r.slim ? (parent.width - 14) / 2 : 24; y: 12; width: 14; height: 14; color: root.modelData.dot || "transparent"; border { width: 2; color: Qt.darker(Cute.crust, 1.2) } }
                            Text { visible: !root.modelData.dot; x: r.slim ? (parent.width - implicitWidth) / 2 : 22; y: 7; text: String.fromCodePoint(root.modelData.g || 0xF024B); color: root.on ? Cute.crust : Cute.peach; opacity: root.locked ? 0.55 : 1; font { family: Cute.icons; pixelSize: 19 } }
                            Text { visible: !r.slim; x: 52; y: 8; width: parent.width - 66 - (ej.visible ? 26 : 0); text: root.modelData.n; elide: Text.ElideRight
                                color: root.on ? Cute.crust : Cute.text; opacity: root.locked ? 0.6 : 1; font { family: Cute.ui; pixelSize: 16 } }
                            Item {                                     // free space
                                visible: root.modelData.use !== undefined && root.modelData.use >= 0 && !r.slim
                                x: 52; y: 32; width: parent.width - 72; height: 6
                                Rectangle { anchors.fill: parent; color: root.on ? Qt.alpha(Cute.shade, 0.25) : Qt.alpha(Cute.wash, 0.12) }
                                Rectangle { width: parent.width * Math.max(0, Math.min(1, root.modelData.use || 0)); height: parent.height; color: (root.modelData.use || 0) > 0.9 ? Cute.warn : root.on ? Cute.crust : Cute.mint }
                            }
                            Text {                                     // eject
                                id: ej
                                visible: ((!!root.modelData.drive && !!root.modelData.drive.mp) || !!root.modelData.on2) && !r.slim
                                anchors { right: parent.right; rightMargin: 18 } y: 8
                                text: String.fromCodePoint(0xF01EA); color: ejm.containsMouse ? Cute.accent : root.on ? Cute.crust : Cute.subtext; font { family: Cute.icons; pixelSize: 17 }
                                MouseArea { id: ejm; anchors { fill: parent; margins: -4 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.modelData.server ? bw.netOff(root.modelData.p) : bw.unmount(root.modelData.drive, root.modelData.drive.removable) }
                            }
                            MouseArea {
                                id: pm; anchors { fill: parent; rightMargin: ej.visible ? 40 : 0 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                                onClicked: m => {
                                    bw.grabKeys();
                                    if (m.button === Qt.RightButton) { bw.rootMenu(root.modelData, mapToItem(bw, m.x, m.y)); return; }
                                    if (m.button === Qt.MiddleButton) { if (root.modelData.p) bw.newTab(root.modelData.p, true); return; }
                                    bw.goRoot(root.modelData);
                                }
                            }
                            DropArea {
                                id: dz; anchors.fill: parent
                                enabled: root.modelData.p !== "" && !root.modelData.p.startsWith("recent://")
                                onDropped: d => {
                                    if (root.modelData.trash) { bw.dropTrash(d); return; }
                                    if (root.modelData.tag) { bw.dropTag(root.modelData.n, d); return; }
                                    bw.dropInto(root.modelData.p, d);
                                }
                            }
                        }
                    }
                }
            }
            Item {                                             // make a tag
                visible: !r.slim; width: col.width; height: 34
                Text { x: 52; y: 7; text: "+ new tag"; color: nt.containsMouse ? Cute.accent : Qt.alpha(Cute.subtext, 0.8); font { family: Cute.ui; pixelSize: 14 } }
                MouseArea { id: nt; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bw.newTagAsk([]) }
            }
        }
    }
}
