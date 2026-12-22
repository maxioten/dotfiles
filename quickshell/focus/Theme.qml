pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Candy.js" as Candy

// Follows the cute palette live (colors.json through Candy.js), so light/dark carries over.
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
    readonly property bool light: c.light === true      // set by Candy.shell, same test as overview's Cute.isLight
    readonly property color ink: "#3a1f2b"
    readonly property color wall: light ? "#ead6f3" : Qt.tint("#9a6fb0", Qt.alpha(crust, 0.6))      // the calculator's lilac-plum wall
    // a soft candy version of a colour: same hue, gentle saturation, light (never mixed with grey or black)
    function soft(c, l) {
        let h = String(c).replace("#", "").slice(-6), r = parseInt(h.slice(0, 2), 16) / 255, g = parseInt(h.slice(2, 4), 16) / 255, b = parseInt(h.slice(4, 6), 16) / 255;
        let mx = Math.max(r, g, b), mn = Math.min(r, g, b), d = mx - mn, L = (mx + mn) / 2, S = d ? d / (1 - Math.abs(2 * L - 1)) : 0, H = 0;
        if (d) H = (mx === r ? ((g - b) / d + 6) % 6 : mx === g ? (b - r) / d + 2 : (r - g) / d + 4) / 6;
        return Qt.hsla(H, Math.min(0.62, S * 0.3 + 0.35), l, 1);
    }

    readonly property string font: "Pixelon UI"       // cute prose
    readonly property string display: "ESPACION"   // cool headings / big numbers
    readonly property string pixel: "Pixelon"      // tiny labels & data
    readonly property real radius: 22
    readonly property real cardAlpha: 0.80

    // same colours file and Candy.js as overview: in light mode the accents become candy fills, not the apps' deep text inks
    FileView {
        path: Quickshell.env("HOME") + "/.config/cute/colors.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                let j = JSON.parse(text());
                if (j && j.base) t.c = Object.assign({}, t.c, Candy.shell(j));
            } catch (e) {}
        }
    }
}
