pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Candy.js" as Candy

// Follows the Serpantinum palette live (so SUPER+T light/dark carries over).
Singleton {
    id: t

    property var c: ({
        crust: "#36202a", mantle: "#3f2531", base: "#482a37", surface0: "#5c3647", surface1: "#6d4254",
        overlay0: "#bd7f93", subtext0: "#f2c6d3", subtext1: "#f8d8e2", text: "#fff2f6",
        red: "#ff8fb1", pink: "#ffc8e6", mauve: "#dcbdff", peach: "#ffc39f", yellow: "#fbe5b8", teal: "#a3e6da", maroon: "#ff8a99"
    })

    readonly property color base: c.base
    readonly property color crust: c.crust
    readonly property color surface0: c.surface0
    readonly property color surface1: c.surface1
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
    readonly property color shade: c.shade ?? c.crust       // shadows; crust is the outline ink

    readonly property string font: "Pixelon UI"       // cute prose
    readonly property string display: "Pixelon UI"   // cool headings / big numbers
    readonly property string pixel: "Pixelon"      // tiny labels & data
    readonly property real radius: 22
    readonly property real cardAlpha: 0.80

    FileView {
        path: Quickshell.env("HOME") + "/.config/cute/colors.json"      // my palette (cute-colors, theme-toggle)
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                let cols = JSON.parse(text());
                if (cols && cols.base) t.c = Object.assign({}, t.c, Candy.shell(cols));
            } catch (e) {}
        }
    }
}
