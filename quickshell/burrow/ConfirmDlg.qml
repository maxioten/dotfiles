import QtQuick

// "Are you sure?"   show({ title, body, ok, danger, art, onOk })
Dialog {
    id: c
    property var o: ({})
    title: o.title || ""
    art: o.art || ""
    artBody: o.danger ? Cute.warn : Cute.pink
    function show(opts) { o = opts; open = true; Qt.callLater(() => keys.forceActiveFocus()); }
    function ok() { let f = o.onOk; close(); if (f) f(); }
    Item { id: keys; width: 1; height: 1; focus: true; Keys.onReturnPressed: c.ok(); Keys.onEnterPressed: c.ok(); Keys.onEscapePressed: c.close() }
    Text { width: parent.width; text: c.o.body || ""; wrapMode: Text.Wrap; color: Cute.text; font { family: Cute.ui; pixelSize: 16 } }
    Row {
        anchors.right: parent.right; spacing: 10
        Btn { text: "never mind"; onClicked: c.close() }
        Btn { text: c.o.ok || "yes"; danger: !!c.o.danger; primary: !c.o.danger; onClicked: c.ok() }
    }
}
