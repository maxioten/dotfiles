pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Candy.js" as Candy

// Colours of my own panels (CutePanel, MusicPanel...): follows the Serpantinum palette live, so Super+T light/dark carries over.
Singleton {
    id: t

    property var c: ({
        crust: "#36202a", mantle: "#3f2531", base: "#482a37", surface0: "#5c3647", surface1: "#6d4254",
        overlay0: "#bd7f93", subtext0: "#f2c6d3", subtext1: "#f8d8e2", text: "#fff2f6",
        red: "#ff8fb1", pink: "#ffc8e6", mauve: "#dcbdff", peach: "#ffc39f", yellow: "#fbe5b8", teal: "#a3e6da", maroon: "#ff8a99"
    })

    readonly property color base: c.base
    readonly property color crust: c.crust
    readonly property color mantle: c.mantle ?? "#3f2531"
    readonly property color surface0: c.surface0
    readonly property color surface1: c.surface1
    readonly property color surface2: c.surface2 ?? c.surface1
    function candy(c, a) { return Qt.tint("#ffffff", Qt.alpha(c, a)); }      // a clean pastel: colour c at strength a on white (light-mode walls and fills)
    readonly property color floorLight: candy("#ffa36b", 0.5)                // the apricot floor of every light-mode room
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

    readonly property color frog: Qt.tint(mint, Qt.alpha(butter, 0.45))
    readonly property string font: "Pixelon"
    readonly property string soft: me.softFont === "pixel" ? font : "Fredoka"        // long texts (lyrics, letters): soft or pixel, chosen in the workshop
    // my own choices, from the settings workshop (Workshop.qml writes me.json)
    property var me: ({})
    readonly property var meDefaults: ({ name: "", softFont: "soft", barSong: true, barClock: "hover", barSeconds: true, barBattery: true, notesCorner: "bottom right", osdSpot: "bottom", wallEvery: 0 })
    function pref(k) { return me[k] ?? meDefaults[k]; }
    function setPref(k, v) { let m = Object.assign({}, me); m[k] = v; me = m; meFile.setText(JSON.stringify(m, null, 2) + "\n"); }
    FileView { id: meFile; path: Quickshell.shellPath("me.json"); watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: try { t.me = JSON.parse(text()); } catch (e) {} }
    readonly property string icons: "Pixel Symbols"

    // a few more settings the panels show (written by Serpantinum, so they follow at once)
    property string avatar: ""
    property bool dnd: false
    // my own tiny sounds; volume and mute switch are Serpantinum's (Settings > sounds)
    property real sfxVolume: 0.22
    readonly property string sfxDir: Quickshell.shellPath("sounds/")      // sounds/make.py
    property real _sfxAt: 0
    function sfx(name, volume) {
        let now = Date.now();
        if (sfxVolume <= 0 || now - _sfxAt < 60) return;
        _sfxAt = now;
        Quickshell.execDetached(["pw-play", "-P", '{"application.id":"cute-sfx","application.name":"cute-sfx","media.role":"event"}', "--volume=" + (sfxVolume * (volume ?? 1)).toFixed(3), sfxDir + name + ".wav"]);
    }
    function click() { sfx("tap"); }
    // Fuente del reproductor para mostrar en la ventana y en el pill ("MPD", "música de internet", ...)
    function isMpd(p) {
        if (!p) return false;
        return /(^|[.\/])mpd([.$]|$)/i.test(String(p.dbusName || "")) || /^mpd$/i.test(String(p.identity || ""));
    }
    function sourceName(p) {
        if (!p) return "";
        if (isMpd(p)) return "MPD";
        // nombre del navegador/reproductor tal cual lo reporta MPRIS (Helium, Firefox, Spotify...)
        let id = String(p.identity || "").trim();
        if (id) return id;
        return String(p.dbusName || "player").split(".")[0];
    }
    property string bell: ""                // the sound of a new notification (cute-set ding / bell)
    property real _bellAt: 0
    function ping() { let now = Date.now(); if (!bell || sfxVolume <= 0 || now - _bellAt < 700) return; _bellAt = now; Quickshell.execDetached(["pw-play", "-P", '{"application.id":"cute-sfx","application.name":"cute-sfx","media.role":"event"}', "--volume=" + sfxVolume.toFixed(3), bell]); }
    property bool awake: false
    property bool night: false

    FileView {                              // my settings (~/.local/bin/cute-set)
        path: Quickshell.env("HOME") + "/.config/cute/settings.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                let j = JSON.parse(text());
                t.avatar = j.avatar ?? "";
                t.sfxVolume = j.sfx === false ? 0 : Math.max(0, Math.min(1, (j.sfxVol ?? 100) / 100));
                t.dnd = j.dnd === true;
                t.bell = j.ding === false ? "" : j.bell ?? "";
                t.awake = j.awake === true;
                t.night = j.night === true;
            } catch (e) {}
        }
    }
    FileView {                              // my colours (~/.local/bin/cute-colors)
        path: Quickshell.env("HOME") + "/.config/cute/colors.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { let cols = JSON.parse(text()); if (cols && cols.base) t.c = Object.assign({}, t.c, Candy.shell(cols)); } catch (e) {} }
    }
}
