import QtQuick

// One question with a text box: rename, new folder, new file, new tag, pack name, a drive password...
//   show({ title, art, text, hint, select: "base" | "all", ok: "words", secret, swatches, note, onOk: (text, color) => ... })
Dialog {
    id: a
    property var o: ({})
    property string chosen: ""
    readonly property var colors: ["#ff8fb1", "#ff8a99", "#ffc39f", "#fbe5b8", "#a3e6da", "#ffc8e6", "#dcbdff", "#a6d8ff"]
    title: o.title || ""
    art: o.art || ""
    function show(opts) {
        o = opts; chosen = opts.color || colors[0]; field.text = opts.text || ""; open = true;
        Qt.callLater(() => {
            field.input.forceActiveFocus();
            let t = field.text, dot = t.lastIndexOf(".");
            if (o.select === "base" && dot > 0 && !t.endsWith("/")) field.input.select(0, t.endsWith(".tar.gz") || t.endsWith(".tar.xz") ? t.length - 7 : dot);
            else field.input.selectAll();
        });
    }
    function ok() {
        let t = field.text.trim();
        if (!t && !o.allowEmpty) return;
        if (!o.secret && !o.path && t.indexOf("/") >= 0) { warn.text = "names can't have a “/” in them"; return; }
        let f = o.onOk; close(); if (f) f(o.secret ? field.text : t, chosen);
    }
    onOpenChanged: warn.text = ""
    Text { visible: !!a.o.note; width: parent.width; text: a.o.note || ""; wrapMode: Text.Wrap; color: Cute.subtext; font { family: Cute.ui; pixelSize: 15 } }
    Field { id: field; width: parent.width; hint: a.o.hint || ""; secret: !!a.o.secret; onAccepted: a.ok(); onEscaped: a.close() }
    Row {
        visible: !!a.o.swatches; spacing: 8
        Repeater {
            model: a.colors
            Item {
                required property var modelData
                width: 30; height: 30
                Rectangle { anchors.fill: parent; color: parent.modelData; border { width: a.chosen === parent.modelData ? 4 : 2; color: a.chosen === parent.modelData ? Cute.text : Qt.darker(Cute.crust, 1.2) } }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: a.chosen = parent.modelData }
            }
        }
    }
    Text { id: warn; visible: text !== ""; color: Cute.warn; font { family: Cute.ui; pixelSize: 14 } }
    Row {
        anchors.right: parent.right; spacing: 10
        Btn { text: "never mind"; onClicked: a.close() }
        Btn { text: a.o.ok || "okay"; primary: true; onClicked: a.ok() }
    }
}
