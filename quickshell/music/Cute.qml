pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Candy.js" as Candy

// Colours of my own panels (CutePanel, MusicPanel...): follows the Serpantinum palette live, so Super+T light/dark carries over.
Singleton {
    id: t

    readonly property var defaultC: ({
        crust: "#36202a", mantle: "#3f2531", base: "#482a37", surface0: "#5c3647", surface1: "#6d4254",
        overlay0: "#bd7f93", subtext0: "#f2c6d3", subtext1: "#f8d8e2", text: "#fff2f6",
        red: "#ff8fb1", pink: "#ffc8e6", mauve: "#dcbdff", peach: "#ffc39f", yellow: "#fbe5b8", teal: "#a3e6da", maroon: "#ff8a99"
    })
    property var c: defaultC

    // Paletas tematizadas de la ventana de musica (una por tema de la barra).
    // Token = los nombres de Cute: base = fondo de la tarjeta, crust = tinta/sombra, red = acento, etc.
    readonly property var themeColors: ({
        orange: { crust: "#1f1513", mantle: "#271b18", base: "#2e2020", surface0: "#3a2824", surface1: "#4a3229", surface2: "#5a3c30", overlay0: "#9c6a52", subtext0: "#dcae95", subtext1: "#efc5ae", text: "#fff1e6", red: "#d3815b", pink: "#ffb86c", mauve: "#e8a879", peach: "#ff9d66", yellow: "#ffcf8a", teal: "#a9c68a", maroon: "#ff7f5c", blue: "#d3815b", sapphire: "#ffb86c", green: "#a9c68a" },
        cyan: { crust: "#03070c", mantle: "#050b12", base: "#08111a", surface0: "#0e1e2c", surface1: "#163046", surface2: "#1f4360", overlay0: "#4a86a8", subtext0: "#9fdcf2", subtext1: "#c2e9f8", text: "#e8fcff", red: "#00e5ff", pink: "#7dd3fc", mauve: "#5cc8ff", peach: "#6ad7ff", yellow: "#b3f0ff", teal: "#00e5ff", maroon: "#ff5c8a", blue: "#0066ff", sapphire: "#00e5ff", green: "#66ffd9" },
        white: { crust: "#e9e2d0", mantle: "#f2ede0", base: "#f7f6f1", surface0: "#fffdf8", surface1: "#ece6d8", surface2: "#ddd4c2", overlay0: "#8a8375", subtext0: "#4a4438", subtext1: "#322d24", text: "#111111", red: "#b3261e", pink: "#c9382f", mauve: "#8a4a8f", peach: "#b85c1e", yellow: "#8c5d00", teal: "#0e6b66", maroon: "#8a1f18", blue: "#1f4fb4", sapphire: "#0e6b9c", green: "#2f6b3a", paper: "#fdfcf8", shade: "#f2eee4", drop: "#cfc7b4", dim: "#2a2620", pastel: { red: "#d0463c", pink: "#e06a7f", mauve: "#a06ab8", peach: "#e08a4a", yellow: "#d9a52a", teal: "#3aa89f", blue: "#5a8fd8", green: "#5cae6a", maroon: "#b83a3a", sapphire: "#4aa6c8" } },
        red: { crust: "#050000", mantle: "#0a0000", base: "#100202", surface0: "#200707", surface1: "#300b0b", surface2: "#421010", overlay0: "#8a3a3a", subtext0: "#e0a3a3", subtext1: "#f5caca", text: "#ffecec", red: "#ff1a1a", pink: "#ff5c5c", mauve: "#d95a5a", peach: "#ff7a4d", yellow: "#ffb070", teal: "#c9a078", maroon: "#cc0000", blue: "#ff4d4d", sapphire: "#ff8080", green: "#b07070" },
        sertraline: { crust: "#0a0a10", mantle: "#101018", base: "#14141c", surface0: "#1d1d2a", surface1: "#282838", surface2: "#333348", overlay0: "#5f5878", subtext0: "#b8b8cc", subtext1: "#d4d4e2", text: "#e6e6e8", red: "#f7768e", pink: "#e6a6c8", mauve: "#9d7cd8", peach: "#e0af68", yellow: "#e0af68", teal: "#41a6b5", maroon: "#c95a78", blue: "#7aa2f7", sapphire: "#7dcfff", green: "#73daca" },
        madoka: { crust: "#120516", mantle: "#1a0720", base: "#220a2a", surface0: "#34113f", surface1: "#4a1a58", surface2: "#5e2470", overlay0: "#a05fae", subtext0: "#e0b8ea", subtext1: "#f0d5f5", text: "#fff1fb", red: "#ff9fd4", pink: "#ffc2e8", mauve: "#c9b2ff", peach: "#ffb0d0", yellow: "#ffe0b0", teal: "#a8d8e8", maroon: "#ff6fb0", blue: "#c9b2ff", sapphire: "#e0c8ff", green: "#a8e8d0" },
        aero: { crust: "#06101c", mantle: "#0b1728", base: "#102338", surface0: "#16304a", surface1: "#1e4062", surface2: "#28527a", overlay0: "#6f9dc4", subtext0: "#b8d4ec", subtext1: "#d6e8f8", text: "#f2f8ff", red: "#5ac8f4", pink: "#8fdcff", mauve: "#a8d8f0", peach: "#9fd0ff", yellow: "#cfeaff", teal: "#5ac8f4", maroon: "#4a9fd8", blue: "#1e6fb8", sapphire: "#9fdcff", green: "#7fe0d0" },
        blacksouls: { crust: "#050203", mantle: "#090406", base: "#0d0608", surface0: "#1a0c0f", surface1: "#2a1418", surface2: "#3a1a20", overlay0: "#8a4a52", subtext0: "#d8b0a8", subtext1: "#edd8d0", text: "#f7ece4", red: "#d33a4f", pink: "#d95a67", mauve: "#b85a7a", peach: "#d98060", yellow: "#d9b070", teal: "#a8a090", maroon: "#b51d38", blue: "#c04050", sapphire: "#d36070", green: "#a89a80" },
        rezero: { crust: "#070a12", mantle: "#0c101b", base: "#101726", surface0: "#18233a", surface1: "#22304d", surface2: "#2c3d60", overlay0: "#6a86ad", subtext0: "#b8c9e6", subtext1: "#d5e0f2", text: "#eaf4ff", red: "#f2a35c", pink: "#ffc487", mauve: "#8cc8ff", peach: "#ffb373", yellow: "#ffd49b", teal: "#8cc8ff", maroon: "#e08a4a", blue: "#8cc8ff", sapphire: "#a8d4ff", green: "#9fd8b0" }
    })
    property string deskTheme: ""
    property var cfgColors: null
    function refreshPalette() {
        let pal = null;
        if (deskTheme && deskTheme !== "pinxie" && themeColors[deskTheme]) pal = themeColors[deskTheme];
        else if (cfgColors) pal = cfgColors;
        if (!pal || !pal.base) { t.c = Object.assign({}, t.defaultC); return; }
        let o = Candy.shell(pal);
        if (pal.paper) o.paper = pal.paper;
        if (pal.shade) o.shade = pal.shade;
        if (pal.drop) o.drop = pal.drop;
        if (pal.dim) o.dim = pal.dim;
        t.c = Object.assign({}, t.defaultC, o);
    }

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
    FileView {                              // tema activo (~/.config/waybar/.current-theme)
        path: Quickshell.env("HOME") + "/.config/waybar/.current-theme"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { t.deskTheme = text().trim(); t.refreshPalette(); }
        onLoadFailed: { t.deskTheme = ""; t.refreshPalette(); }
    }
    FileView {                              // colores de pinxie (solo se usan en el tema 0)
        path: Quickshell.env("HOME") + "/.config/cute/colors.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { t.cfgColors = JSON.parse(text()); t.refreshPalette(); } catch (e) {} }
    }
}
