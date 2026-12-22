import QtQuick

// One day of the calendar panel: what's on, and a line to add something. `day` = "2026-12-16".
Item {
    id: p
    property string day: ""
    property color tint: Cute.peach
    property bool alive: true
    property string editing: ""         // id of the event being changed
    property string repeat: ""
    property var gone: null             // last one removed, for undo
    readonly property var events: day ? Events.on(day) : []
    readonly property date d: day ? Events.date(day) : new Date()
    signal back()
    signal move(int by)
    function focusLine() { line.forceActiveFocus(); }
    function clear() { editing = ""; repeat = ""; line.text = ""; }
    function edit(e) { Cute.click(); editing = e.id; repeat = e.repeat || ""; line.text = (e.time ? e.time + " " : "") + e.title; line.cursorPosition = line.text.length; focusLine(); }
    function save() { if (!line.text.trim()) return; if (Events.add(day, line.text, repeat, editing)) { Cute.sfx("ok"); gone = null; clear(); } else Cute.sfx("bad"); }
    function drop(e) { if (editing === e.id) clear(); if (Events.remove(e.id)) { Cute.sfx("off"); gone = e; } else Cute.sfx("bad"); focusLine(); }     // (here, because the row is gone right after)
    onDayChanged: { clear(); gone = null; }

    PixBox { anchors.fill: parent; radius: 18; color: Qt.alpha(Cute.shade, 0.55) }
    Text { id: big; x: 22; y: 16; text: p.d.toLocaleDateString(Qt.locale("en_US"), "dddd"); color: Cute.text; font { family: Cute.font; pixelSize: 28 } }
    Text {
        x: 22; y: 50
        readonly property int away: p.day ? Events.days(p.day) - Events.days(Events.iso(new Date())) : 0
        text: p.d.toLocaleDateString(Qt.locale("en_US"), "d MMMM") + (away === 0 ? " · today" : away === 1 ? " · tomorrow" : away === -1 ? " · yesterday" : away > 1 ? " · in " + away + " days" : " · " + -away + " days ago")
        color: p.tint; font { family: Cute.font; pixelSize: 16 }
    }
    CuteChip { anchors { right: parent.right; rightMargin: 18 } y: 20; text: "weather"; onTapped: p.back() }

    Column {                            // nothing yet
        visible: !p.events.length
        anchors.horizontalCenter: parent.horizontalCenter; y: 124; spacing: 12
        PixSprite { anchors.horizontalCenter: parent.horizontalCenter; art: "frog"; c: 5; body: Cute.frog; mood: line.text ? "happy" : "sleepy"; alive: p.alive }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: line.text ? "ooh, what is it?" : "nothing planned"; color: Cute.subtext; font { family: Cute.font; pixelSize: 16 } }
    }
    ListView {
        x: 16; y: 86; width: parent.width - 32; height: 196
        clip: true; spacing: 6; boundsBehavior: Flickable.StopAtBounds
        model: p.events
        delegate: Item {
            id: row
            required property var modelData
            readonly property bool on: p.editing === modelData.id
            width: ListView.view.width; height: 44
            PixBox { anchors.fill: parent; radius: 12; color: row.on ? Qt.alpha(p.tint, 0.3) : Qt.alpha(Cute.wash, rm.containsMouse ? 0.14 : 0.07) }
            MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: row.on ? p.clear() : p.edit(row.modelData) }
            Rectangle { x: 12; y: 12; width: 4; height: 20; color: row.modelData.time ? p.tint : Cute.mauve }
            Text { id: at; x: 26; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.time; color: p.tint; font { family: Cute.font; pixelSize: 17 } }
            Text {
                anchors { left: at.right; leftMargin: row.modelData.time ? 10 : 0; right: rep.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
                text: row.modelData.title; textFormat: Text.PlainText; elide: Text.ElideRight; color: Cute.text; font { family: Cute.font; pixelSize: 17 }
            }
            PixIcon { id: rep; visible: !!row.modelData.repeat; anchors { right: del.left; rightMargin: 2; verticalCenter: parent.verticalCenter } width: visible ? 13 * c : 0; icon: "󰑖"; size: 16; color: Cute.subtext }
            Item {
                id: del
                anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                width: 36; height: 36
                PixSprite { anchors.centerIn: parent; art: "cross"; c: 2; accent: dm.containsMouse ? Cute.accent : Qt.alpha(Cute.subtext, 0.7) }
                MouseArea { id: dm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: p.drop(row.modelData) }
            }
        }
    }

    Row {
        x: 18; y: 294; spacing: 6
        CuteChip { text: p.repeat ? "every " + p.repeat : "just once"; on: p.repeat !== ""; tint: p.tint; onTapped: { p.repeat = Events.repeats[(Events.repeats.indexOf(p.repeat) + 1) % 4]; p.focusLine(); } }
        CuteChip { visible: p.editing !== ""; text: "cancel"; onTapped: { p.clear(); p.focusLine(); } }
        CuteChip { visible: !!p.gone && !p.editing; text: "undo"; tint: Cute.accent; on: true; onTapped: { if (Events.put(Events.list.concat([p.gone]))) p.gone = null; p.focusLine(); } }
    }
    Text { anchors { right: parent.right; rightMargin: 20 } y: 300; text: Events.trouble || (line.text.trim() ? Events.parse(line.text).time : ""); color: Events.trouble ? Cute.warn : p.tint; font { family: Cute.font; pixelSize: 15 } }
    Item {
        x: 16; y: 330; width: parent.width - 32; height: 44
        PixBox { anchors.fill: parent; radius: 14; color: Cute.shade; line: Qt.alpha(p.tint, line.text ? 0.9 : 0.4) }
        TextInput {
            id: line
            x: 16; width: parent.width - 90; anchors.verticalCenter: parent.verticalCenter
            clip: true; color: Cute.text; selectionColor: Cute.accent; maximumLength: 200
            font { family: Cute.font; pixelSize: 17 }
            Keys.onReturnPressed: p.save()      // (handled here, or the panel would jump to today as well)
            Keys.onEnterPressed: p.save()
            Keys.onEscapePressed: if (p.editing || text) p.clear(); else p.back()
            Keys.onPressed: e => {
                let k = Vim.key(e, true), by = { [Qt.Key_Up]: -7, [Qt.Key_Down]: 7, [Qt.Key_Left]: -1, [Qt.Key_Right]: 1 }[k];
                if (!text && by) { p.move(by); e.accepted = true; }                    // empty line: the arrows walk through the days
                else if (text && (k === Qt.Key_Tab || k === Qt.Key_Backtab || k === Qt.Key_Up || k === Qt.Key_Down || (k === Qt.Key_Left && cursorPosition === 0) || (k === Qt.Key_Right && cursorPosition === text.length))) e.accepted = true;     // half-typed things stay
                else e.accepted = false;
            }
            Text { visible: !parent.text; text: "dentist 14:00"; color: Qt.alpha(Cute.subtext, 0.5); font: parent.font }
        }
        CuteChip { anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } text: p.editing ? "save" : "add"; on: line.text.trim() !== ""; tint: p.tint; onTapped: { p.save(); p.focusLine(); } }
    }
}
