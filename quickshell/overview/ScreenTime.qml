pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Screen time: every 30 s the app in front gets 30 s more, unless I've been away (no input for 2 min; a playing
// video keeps me "here" because it blocks idle). Kept per day in ~/.local/state/cute/screentime.json,
// { "YYYY-MM-DD": { "appId": seconds } }, only the last 14 days. The system panel (Super+B) draws it.
Singleton {
    id: st
    property var days: ({})
    property bool loaded: false
    readonly property int keep: 14
    readonly property int step: 30
    readonly property bool away: idle.isIdle          // also used by the bar's pet to nap

    function key(d) { return Qt.formatDate(d, "yyyy-MM-dd"); }
    function today() { return st.days[st.key(new Date())] || {}; }
    function total(day) { let s = 0; for (let k in day || {}) s += day[k]; return s; }
    function name(id) { let e = DesktopEntries.heuristicLookup(id); return e && e.name ? e.name : id; }
    function icon(id) { let e = DesktopEntries.heuristicLookup(id); return e && e.icon ? Quickshell.iconPath(e.icon, true) : ""; }
    function top(day, n) { return Object.keys(day || {}).map(k => ({ id: k, secs: day[k] })).sort((a, b) => b.secs - a.secs).slice(0, n); }
    function week() {                     // the last 7 days, oldest first: [{ key, label, secs }]
        let out = [];
        for (let i = 6; i >= 0; i--) { let d = new Date(); d.setDate(d.getDate() - i); out.push({ key: st.key(d), label: i === 0 ? "today" : Qt.formatDate(d, "ddd").toLowerCase(), secs: st.total(st.days[st.key(d)]) }); }
        return out;
    }

    IdleMonitor { id: idle; timeout: 120; respectInhibitors: true }

    Timer {
        interval: st.step * 1000; running: st.loaded; repeat: true
        onTriggered: {
            let t = ToplevelManager.activeToplevel;
            if (idle.isIdle || !t || !t.appId) return;
            let all = Object.assign({}, st.days), k = st.key(new Date()), d = Object.assign({}, all[k] || {});
            d[t.appId] = (d[t.appId] || 0) + st.step;
            all[k] = d;
            let cut = new Date(); cut.setDate(cut.getDate() - st.keep + 1); cut = st.key(cut);
            for (let x in all) if (x < cut) delete all[x];
            st.days = all;
            if (!saver.running) saver.start();                  // written to disk every 5 min, not every tick
        }
    }

    Timer { id: saver; interval: 300000; onTriggered: file.setText(JSON.stringify(st.days)) }
    Component.onDestruction: if (saver.running) file.setText(JSON.stringify(st.days))
    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.local/state/cute/screentime.json"
        printErrors: false; atomicWrites: true
        onLoaded: { try { st.days = JSON.parse(text()) || {}; } catch (e) { st.days = {}; } st.loaded = true; }
        onLoadFailed: st.loaded = true
    }
}
