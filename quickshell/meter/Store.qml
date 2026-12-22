pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Remembers which skins are on, where they sit, and whether positions are locked.
Singleton {
    id: st

    readonly property var allSkins: ["Clock", "Meters", "Media", "Network", "Calendar", "Visualizer", "Homework", "Quests"]
    readonly property var defaults: ({
        Clock: { enabled: true, x: 136, y: 140 },
        Calendar: { enabled: false, x: 48, y: 282 },
        Meters: { enabled: true, x: 572, y: 656 },
        Network: { enabled: true, x: 360, y: 624 },
        Media: { enabled: false, x: 752, y: 716 },
        Visualizer: { enabled: true, x: 548, y: 616 },
        Homework: { enabled: true, x: 248, y: 160 },
        Quests: { enabled: false, x: 200, y: 388 }
    })

    property var skins: JSON.parse(JSON.stringify(st.defaults))
    property bool locked: false
    property bool hidden: false        // hide/show every skin at once (desktop right-click menu)
    property bool ready: false
    readonly property var enabledSkins: st.allSkins.filter(n => st.skins[n] && st.skins[n].enabled)

    function get(name) { return st.skins[name] || st.defaults[name]; }

    function update(name, patch) {
        let all = Object.assign({}, st.skins);
        all[name] = Object.assign({}, st.get(name), patch);
        st.skins = all;
        saveTimer.restart();
    }

    function setLocked(v) { st.locked = v; saveTimer.restart(); }
    function setHidden(v) { st.hidden = v; saveTimer.restart(); flag.setText(v ? "1" : "0"); }
    function toggle(name) { st.update(name, { enabled: !st.get(name).enabled }); }
    function resetPositions() { st.skins = JSON.parse(JSON.stringify(st.defaults)); saveTimer.restart(); }

    Timer {
        id: saveTimer
        interval: 400
        onTriggered: file.setText(JSON.stringify({ locked: st.locked, hidden: st.hidden, skins: st.skins }, null, 2))
    }

    FileView {
        id: file
        path: Quickshell.statePath("skins.json")
        printErrors: false
        onLoaded: {
            try {
                let d = JSON.parse(text());
                let merged = JSON.parse(JSON.stringify(st.defaults));
                for (let k in d.skins || {}) if (merged[k]) merged[k] = Object.assign(merged[k], d.skins[k]);
                st.skins = merged;
                st.locked = !!d.locked;
                st.hidden = !!d.hidden;
                flag.setText(st.hidden ? "1" : "0");
            } catch (e) {}
            st.ready = true;
        }
        onLoadFailed: st.ready = true
    }

    // tiny flag file Serpantinum's desktop menu watches to label its Hide/Show button
    FileView {
        id: flag
        path: Quickshell.env("HOME") + "/.cache/meter-hidden"
        printErrors: false
    }
}
