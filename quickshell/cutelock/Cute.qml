pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Colours for the lock face: my palette (~/.config/cute/colors.json), so light/dark carries over.
Singleton {
    id: me
    property var c: ({ base: "#482a37", crust: "#36202a", surface0: "#5a3445", surface1: "#6b3f52", text: "#ffe6ef", subtext0: "#e8c3d2", red: "#ff7aa2", pink: "#ff9ec4", mauve: "#d7a6ff", peach: "#ffb38a", yellow: "#ffe08a" })
    readonly property color base: c.base
    readonly property color crust: c.crust
    readonly property color surface0: c.surface0
    readonly property color surface1: c.surface1
    readonly property color text: c.text
    readonly property color subtext: c.subtext0
    readonly property color accent: c.red
    readonly property color pink: c.pink
    readonly property color mauve: c.mauve
    readonly property color peach: c.peach
    readonly property color butter: c.yellow
    readonly property string font: "Pixelon"
    FileView {
        path: Quickshell.env("HOME") + "/.config/cute/colors.json"
        printErrors: false
        onLoaded: try { let j = JSON.parse(text()); if (j.base) me.c = Object.assign({}, me.c, j); } catch (e) {}
    }
}
