import QtQuick
import Quickshell

// Open with...: apps that know this kind of file first, then every other app. Tick the box to make it the usual one.
Dialog {
    id: w
    property var bw
    property var paths: []
    property var apps: []
    property var others: []
    property string desc: ""
    property bool all: false
    property bool always: false
    property string q: ""
    title: "open with..."
    art: "puppy"
    artBody: Cute.peach
    cardWidth: 500
    readonly property var list: (all || q ? apps.concat(others) : apps).filter(a => !q || a.name.toLowerCase().indexOf(q.toLowerCase()) >= 0)
    function show(list) {
        paths = list; apps = []; others = []; all = false; always = false; q = ""; find.text = ""; open = true;
        Store.call(["apps", list[0]], r => { if (r.ok) { w.apps = r.apps; w.others = r.others; w.desc = r.desc || r.mime; if (!r.apps.length) w.all = true; } });
        Qt.callLater(() => find.input.forceActiveFocus());
    }
    function launch(a) {
        if (always) Store.call(["setdefault", paths[0], a.id], r => { if (r.ok) bw.say("“" + a.name + "” opens " + (w.desc || "these") + " from now on", "happy"); });
        else bw.say("opening with " + a.name + "!", "happy");
        if (a.file) Quickshell.execDetached(["gio", "launch", a.file, ...paths]);
        else Quickshell.execDetached(["gtk-launch", a.id.replace(/\.desktop$/, ""), ...paths]);
        close();
    }
    Field { id: find; width: parent.width; hint: "find an app..."; onTextChanged: w.q = text; onAccepted: if (w.list.length) w.launch(w.list[0]); onEscaped: w.close() }
    ListView {
        width: parent.width; height: Math.min(330, Math.max(40, contentHeight)); clip: true; model: w.list; spacing: 2; boundsBehavior: Flickable.StopAtBounds
        delegate: Item {
            required property var modelData
            required property int index
            width: ListView.view.width; height: 38
            PixBox { anchors.fill: parent; radius: 8; visible: am.containsMouse || (index === 0 && w.q !== ""); color: Qt.alpha(Cute.pink, am.containsMouse ? 0.3 : 0.15) }
            Text { x: 12; anchors.verticalCenter: parent.verticalCenter; text: modelData.name; color: Cute.text; font { family: Cute.ui; pixelSize: 16 } }
            Text { visible: modelData.default; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: "the usual one"; color: Cute.peach; font { family: Cute.font; pixelSize: 13 } }
            MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: w.launch(modelData) }
        }
    }
    Text { visible: !w.all && !w.q && w.others.length > 0; text: "+ show every app"; color: sa.containsMouse ? Cute.accent : Cute.subtext; font { family: Cute.ui; pixelSize: 14 }
        MouseArea { id: sa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: w.all = true } }
    Check { text: "always open " + (w.desc || "these") + " with it"; checked: w.always; onToggled: v => w.always = v }
}
