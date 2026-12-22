import QtQuick

// Burrow's settings (Ctrl+,).
Dialog {
    id: s
    title: "how the burrow works"
    art: "baker"
    artBody: Cute.butter
    cardWidth: 620
    function show() { open = true; }
    readonly property var opts: [
        ["hidden", "show hidden things", "names starting with a dot"],
        ["foldersFirst", "folders first", ""],
        ["extensions", "show file endings", "like .png and .pdf"],
        ["thumbnails", "little pictures", "photos, videos and PDFs show what's inside"],
        ["relativeDates", "friendly dates", "“yesterday” instead of a date"],
        ["singleClick", "open with one click", ""],
        ["typeAhead", "typing jumps to a name", "off: typing searches"],
        ["confirmTrash", "ask before moving to Trash", ""],
        ["confirmDelete", "ask before deleting for good", ""],
        ["queueCopies", "one copy at a time", "big copies wait in a line"],
        ["sidebar", "show the roots", "the list on the left"],
        ["statusBar", "show the bottom strip", ""],
        ["vim", "vim keys", "h j k l, gg, G, yy, dd, p... (F1 lists them)"],
        ["sounds", "little sounds", "digging, the Trash, a ding when copies finish"],
        ["visitors", "folder friends visit", "now and then a folder's character pops up to say hi"],
        ["sunSky", "sky follows the real sun", "morning, sunset and night, like the wallpaper"],
        ["automount", "open USB drives by themselves", "sticks and SD cards open when plugged in"] ]
    Grid {
        columns: 2; columnSpacing: 20; rowSpacing: 12; width: parent.width
        Repeater {
            model: s.opts
            Check { required property var modelData; width: 266; text: modelData[1]; sub: modelData[2]; checked: !!Store.settings[modelData[0]]; onToggled: v => Store.set(modelData[0], v) }
        }
    }
    Row {
        spacing: 10
        Text { text: "terminal"; color: Cute.peach; font { family: Cute.font; pixelSize: 14 } anchors.verticalCenter: parent.verticalCenter }
        Field { id: term; width: 300; text: Store.settings.terminal; hint: "kitty --directory"; onAccepted: Store.set("terminal", text.trim() || "kitty --directory") }
        Btn { small: true; text: "save"; onClicked: Store.set("terminal", term.text.trim() || "kitty --directory") }
    }
    Row { anchors.right: parent.right; Btn { text: "done"; primary: true; onClicked: s.close() } }
}
