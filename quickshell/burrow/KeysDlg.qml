import QtQuick

// Every shortcut (F1 or ?).
Dialog {
    id: k
    title: "shortcuts"
    art: "mouse"
    artBody: Cute.mauve
    cardWidth: 860
    function show() { open = true; }
    readonly property var keys: [
        ["Enter", "open"], ["Space", "quick look"], ["Backspace / Alt+↑", "up a level"], ["Alt+← / →", "back / forward"],
        ["Ctrl+C / X / V", "copy / cut / paste"], ["Ctrl+Z / Ctrl+Y", "undo / redo"], ["Delete", "move to Trash"], ["Shift+Delete", "delete for good"],
        ["F2", "rename"], ["Ctrl+Shift+N", "new folder"], ["Ctrl+Alt+N", "new file"], ["Ctrl+D", "duplicate"],
        ["Ctrl+A", "pick everything"], ["Ctrl+Shift+I", "flip what's picked"], ["Alt+Enter", "properties"], ["Ctrl+Shift+O", "open with..."],
        ["Ctrl+T / Ctrl+W", "new tab / close tab"], ["Ctrl+Shift+T", "bring back a tab"], ["Ctrl+Tab", "next tab"], ["Ctrl+N", "new window"],
        ["Ctrl+L", "type a place"], ["/ or Ctrl+F", "search"], ["Ctrl+H", "hidden things"], ["Ctrl+1 / Ctrl+2", "grid / list"],
        ["Ctrl+= / Ctrl+-", "bigger / smaller"], ["F4", "terminal here"], ["Ctrl+B", "pin to the roots"], ["F5", "refresh"],
        ["Ctrl+,", "settings"], ["Esc", "unpick / close"], ["Shift+F10 / Menu", "right-click menu"], ["F1 or ?", "this list"] ]
    Grid {
        columns: 2; columnSpacing: 30; rowSpacing: 6; width: parent.width
        Repeater {
            model: k.keys
            Row {
                required property var modelData
                spacing: 12
                Text { width: 170; text: parent.modelData[0]; color: Cute.peach; font { family: Cute.font; pixelSize: 14 } }
                Text { width: 190; text: parent.modelData[1]; color: Cute.text; font { family: Cute.ui; pixelSize: 15 } }
            }
        }
    }
    Text {
        visible: Store.settings.vim; width: parent.width; wrapMode: Text.Wrap; color: Cute.mint; font { family: Cute.ui; pixelSize: 14 }
        text: "Vim keys are on: j / k down / up · h up a level · l open · gg / G top / bottom · yy copy · dd cut · p paste · x move to Trash · v pick / unpick · V pick all · u undo · Ctrl+R redo · r rename · o quick look · / search · n new folder · gh home · gt / gT next / previous tab · q close"
    }
    Text { width: parent.width; wrapMode: Text.Wrap; text: "Mouse: Ctrl+click picks more, Shift+click picks a run, drag on empty soil to lasso. Drag things onto a folder or a root to move them (hold Ctrl to copy), or out to another app. Middle-click a folder to open it in a new tab. Ctrl+scroll changes the size."
        color: Cute.subtext; font { family: Cute.ui; pixelSize: 14 } }
    Row { anchors.right: parent.right; Btn { text: "got it"; primary: true; onClicked: k.close() } }
}
