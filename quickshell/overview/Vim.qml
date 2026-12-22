pragma Singleton
import QtQuick
import Quickshell

// Vim keys in my pop-ups: h j k l work like ← ↓ ↑ →.
// Where you type (a search box, a note) or where the pop-up uses letters itself, plain letters still type:
// there it's Ctrl + J / Ctrl + K for down / up. Pop-ups ask with Vim.key(e, typing) instead of e.key.
Singleton {
    readonly property var arrows: ({ [Qt.Key_H]: Qt.Key_Left, [Qt.Key_J]: Qt.Key_Down, [Qt.Key_K]: Qt.Key_Up, [Qt.Key_L]: Qt.Key_Right })
    function key(e, typing) {
        let m = e.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier | Qt.ShiftModifier);
        if (!typing && m === 0) return arrows[e.key] ?? e.key;
        if (m === Qt.ControlModifier && (e.key === Qt.Key_J || e.key === Qt.Key_K)) return e.key === Qt.Key_J ? Qt.Key_Down : Qt.Key_Up;
        return e.key;
    }
}
