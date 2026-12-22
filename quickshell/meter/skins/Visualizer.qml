import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import qs

// The speaker next to the desk clock: its front lights up with the music, and goes dark when it's quiet.
// The audio side follows Serpantinum: it wakes when a music player is playing OR any app is making sound.
Art {
    id: root
    aw: 15; ah: 9; ax: 137; ay: 154

    readonly property int count: 8

    property var levels: []
    function zeros() { let a = []; for (let i = 0; i < root.count; i++) a.push(0); return a; }

    // ---- "is audio playing", the Serpantinum way ----
    readonly property bool mprisPlaying: {
        let list = Mpris.players.values;
        for (let i = 0; i < list.length; i++) if (list[i].isPlaying) return true;
        return false;
    }
    PwObjectTracker { objects: Pipewire.nodes.values.filter(n => n.isStream && n.audio) }
    readonly property bool streamPlaying: {
        let ns = Pipewire.nodes.values;
        for (let i = 0; i < ns.length; i++) {
            let n = ns[i];
            if (!n || !n.isStream || !n.audio) continue;
            let p = n.properties || {};
            if (p["media.class"] !== "Stream/Output/Audio") continue;
            if (p["application.id"] === "org.PulseAudio.pavucontrol") continue;
            if (String(p["application.name"] || "").toLowerCase().indexOf("quickshell") >= 0) continue;
            if (p["pulse.corked"] === "true" || p["pulse.corked"] === true) continue;
            if (n.audio.muted || n.audio.volume <= 0.001) continue;
            return true;
        }
        return false;
    }
    readonly property bool playing: mprisPlaying || streamPlaying

    // short decay after playback stops
    property bool decaying: false
    onPlayingChanged: { if (playing) { decaying = false; decay.stop(); } else { decaying = true; decay.restart(); } }
    Timer { id: decay; interval: 1200; onTriggered: root.decaying = false }

    readonly property bool active: (playing || decaying) && !Sys.covered
    onActiveChanged: if (!active) root.levels = root.zeros()
    Component.onCompleted: root.levels = root.zeros()

    // fade away completely when nothing is playing
    opacity: (playing || decaying) ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 600; easing.type: Easing.InOutQuad } }

    Process {
        id: proc
        running: root.active
        command: [Quickshell.env("HOME") + "/.local/bin/cute-vis", "--bars", String(root.count), "--framerate", "20", "--sensitivity", "150"]     // my own (pw-record + numpy)
        stdout: SplitParser {
            onRead: line => {
                try {
                    let v = JSON.parse(line);
                    if (Array.isArray(v) && v.length === root.count) root.levels = v;
                } catch (e) {}
            }
        }
    }

    onLevelsChanged: redraw()
    glow: g => {
        for (let i = 0; i < count; i++) {
            let n = Math.max(1, Math.round(Math.min(1, levels[i] || 0) * ah));
            for (let y = 0; y < n; y++) g.box(i * 2, ah - 1 - y, 1, 1, y > 6 ? "#a98a58" : y > 3 ? "#7a69ab" : "#b2606f");
        }
    }
}
