import QtQuick

// Burrow's right-click menu: a pixel card with rows. A row is
//   { t: "words", g: 0xF0000 (icon), k: "Ctrl+C", act: () => ..., sub: [rows] or () => [rows], on: true, check: bool, dot: "#color", danger: bool }
// or { sep: true }. A row with `sub` opens its list in the same card, with a "‹ back" row on top.
Item {
    id: m
    property bool open: false
    property var rows: []
    property var stack: []               // [{ title, rows }]
    property int cur: -1
    readonly property var shown: stack.length ? stack[stack.length - 1].rows : rows
    readonly property string subTitle: stack.length ? stack[stack.length - 1].title : ""
    anchors.fill: parent
    visible: open
    z: 40

    function show(list, x, y) {
        rows = list.filter(r => r && r.on !== false);
        while (rows.length && rows[rows.length - 1].sep) rows = rows.slice(0, -1);
        stack = []; cur = -1; open = true;
        Qt.callLater(() => { card.x = Math.max(6, Math.min(x, m.width - card.width - 6)); card.y = Math.max(6, Math.min(y, m.height - card.height - 6)); });
        card.forceActiveFocus();
    }
    function close() { open = false; stack = []; }
    function pick(r) {
        if (!r || r.sep || r.off) return;
        if (r.sub) {
            let l = typeof r.sub === "function" ? r.sub() : r.sub;
            stack = stack.concat([{ title: r.t, rows: l.filter(x => x && x.on !== false) }]); cur = -1;
            Qt.callLater(() => { card.y = Math.max(6, Math.min(card.y, m.height - card.height - 6)); });
            return;
        }
        if (!r.stay) close();
        if (r.act) r.act();
    }
    function step(d) {
        let n = shown.length; if (!n) return;
        let i = cur;
        for (let k = 0; k < n; k++) { i = (i + d + n) % n; if (!shown[i].sep && !shown[i].off) break; }
        cur = i;
    }

    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: m.close(); onWheel: w => w.accepted = true }
    FocusScope {
        id: card
        width: Math.max(230, list.wantW + 16); height: col.implicitHeight + 16
        Keys.onPressed: e => {
            if (e.key === Qt.Key_Escape || (e.key === Qt.Key_Left && !m.stack.length)) m.close();
            else if (e.key === Qt.Key_Left || e.key === Qt.Key_Backspace) { m.stack = m.stack.slice(0, -1); m.cur = -1; }
            else if (e.key === Qt.Key_Down) m.step(1);
            else if (e.key === Qt.Key_Up) m.step(-1);
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Right || e.key === Qt.Key_Space) { if (m.cur >= 0) m.pick(m.shown[m.cur]); }
            else return;
            e.accepted = true;
        }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
        PixBox { anchors.fill: parent; radius: 10; color: Cute.base; line: Qt.darker(Cute.crust, 1.25) }
        Column {
            id: col; x: 8; y: 8; width: parent.width - 16
            Item {
                visible: m.stack.length > 0; width: parent.width; height: 34
                PixBox { anchors.fill: parent; radius: 6; visible: bk.containsMouse; color: Qt.alpha(Cute.pink, 0.18) }
                Text { x: 10; anchors.verticalCenter: parent.verticalCenter; text: "‹  " + m.subTitle; color: Cute.peach; font { family: Cute.font; pixelSize: 15 } }
                MouseArea { id: bk; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { m.stack = m.stack.slice(0, -1); m.cur = -1; } }
            }
            Column {
                id: list; width: parent.width
                property real wantW: { let w = 0; for (let i = 0; i < rep.count; i++) { let it = rep.itemAt(i); if (it) w = Math.max(w, it.need); } return w; }
                Repeater {
                    id: rep
                    model: m.shown
                    delegate: Item {
                        id: row
                        required property var modelData
                        required property int index
                        readonly property bool hot: !modelData.sep && !modelData.off && (ra.containsMouse || m.cur === index)
                        readonly property real need: modelData.sep ? 0 : 44 + words.implicitWidth + (keyT.text ? keyT.implicitWidth + 28 : 0) + (modelData.sub ? 24 : 0) + 12
                        width: list.width; height: modelData.sep ? 10 : 34
                        Rectangle { visible: row.modelData.sep === true; x: 8; y: 4; width: parent.width - 16; height: 2; color: Qt.alpha(Cute.peach, 0.25) }
                        PixBox { anchors.fill: parent; radius: 6; visible: row.hot; color: row.modelData.danger ? Qt.alpha(Cute.warn, 0.85) : Cute.pink }
                        Rectangle { visible: !!row.modelData.dot; x: 14; width: 12; height: 12; anchors.verticalCenter: parent.verticalCenter; color: row.modelData.dot || "transparent"; border { width: 2; color: Qt.darker(Cute.crust, 1.2) } }
                        Text {
                            visible: !row.modelData.sep && !row.modelData.dot; x: 10; width: 24; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter
                            text: row.modelData.check === true ? String.fromCodePoint(0xF012C) : row.modelData.g ? String.fromCodePoint(row.modelData.g) : ""
                            color: row.hot ? Cute.crust : row.modelData.danger ? Cute.warn : Cute.peach; font { family: Cute.icons; pixelSize: 17 }
                        }
                        Text {
                            id: words; visible: !row.modelData.sep; x: 42; anchors.verticalCenter: parent.verticalCenter
                            text: row.modelData.t || ""; color: row.hot ? Cute.crust : row.modelData.off ? Qt.alpha(Cute.text, 0.4) : Cute.text; font { family: Cute.ui; pixelSize: 16 }
                            width: Math.min(implicitWidth, 420); elide: Text.ElideMiddle
                        }
                        Text {
                            id: keyT; visible: !row.modelData.sep; anchors { right: parent.right; rightMargin: row.modelData.sub ? 30 : 12; verticalCenter: parent.verticalCenter }
                            text: row.modelData.k || ""; color: row.hot ? Qt.alpha(Cute.shade, 0.7) : Cute.subtext; font { family: Cute.font; pixelSize: 13 }
                        }
                        Text { visible: !!row.modelData.sub; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: "›"; color: row.hot ? Cute.crust : Cute.peach; font { family: Cute.font; pixelSize: 18 } }
                        MouseArea { id: ra; anchors.fill: parent; hoverEnabled: true; enabled: !row.modelData.sep; cursorShape: row.modelData.off ? Qt.ArrowCursor : Qt.PointingHandCursor
                            onEntered: m.cur = row.index; onClicked: m.pick(row.modelData) }
                    }
                }
            }
        }
    }
}
