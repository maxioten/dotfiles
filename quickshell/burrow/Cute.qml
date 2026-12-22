pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Candy.js" as Candy

// Colours for Burrow: my palette (~/.config/cute/colors.json), so light/dark carries over live.
Singleton {
    id: me
    property var c: ({ base: "#482a37", mantle: "#3f2531", crust: "#36202a", surface0: "#5c3647", surface1: "#6d4254", surface2: "#7f4f62", overlay0: "#bd7f93",
                       text: "#fff2f6", subtext0: "#f2c6d3", red: "#ff8fb1", pink: "#ffc8e6", mauve: "#dcbdff", peach: "#ffc39f", yellow: "#fbe5b8", teal: "#a3e6da", maroon: "#ff8a99" })
    readonly property color base: c.base
    readonly property color mantle: c.mantle
    readonly property color crust: c.crust
    readonly property color surface0: c.surface0
    readonly property color surface1: c.surface1
    readonly property color surface2: c.surface2
    readonly property color overlay0: c.overlay0
    readonly property color text: c.text
    readonly property color subtext: c.subtext0
    readonly property color accent: c.red
    readonly property color pink: c.pink
    readonly property color mauve: c.mauve
    readonly property color peach: c.peach
    readonly property color butter: c.yellow
    readonly property color mint: c.teal
    readonly property color warn: c.maroon
    readonly property color paper: c.paper ?? c.text        // light boxes (fields, speech bubbles) in both modes
    readonly property color shade: c.shade ?? c.crust       // plain backgrounds; crust itself is the outline ink
    readonly property color drop: c.drop ?? c.crust         // the hard shadow under cards
    readonly property color dim: c.dim ?? c.crust           // the veil behind a pop-up
    readonly property bool isLight: c.light === true
    readonly property color wash: isLight ? c.red : c.text     // faint fills: a pink wash in light mode (a plum wash greys the pink)
    readonly property bool light: (0.2126 * base.r + 0.7152 * base.g + 0.0722 * base.b) > 0.5
    readonly property string font: "Pixelon"
    readonly property string ui: "Pixelon UI"
    readonly property string icons: "Pixel Symbols"
    FileView {
        path: Quickshell.env("HOME") + "/.config/cute/colors.json"
        watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: try { let j = JSON.parse(text()); if (j.base) me.c = Object.assign({}, me.c, Candy.shell(j)); } catch (e) {}
    }
}
