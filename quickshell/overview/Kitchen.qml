pragma Singleton
// What is in the oven: the timer, stopwatch and pomodoro behind Oven.qml. Keeps running when the window is closed and after a
// restart of the shell (times are kept as "ends at", in ~/.local/state/cute-timer.json).
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: k
    property string mode: "timer"           // timer | watch | pomo
    property real now: Date.now()

    property real end: 0                    // timer: when it is done (0 = not running)
    property real left: 300000              // what is left while it stands still
    property real full: 300000
    property bool ding: false               // done, the cake is waiting

    property real t0: 0                     // stopwatch
    property real before: 0
    property var laps: []

    property real pEnd: 0                   // pomodoro
    property real pLeft: 1500000
    property int phase: 0                   // 0 work, 1 short break, 2 long break
    property int count: 0                   // tomatoes done in this round
    property var plan: [25, 5, 15, 4]       // work, short, long, rounds

    readonly property real timeLeft: end ? Math.max(0, end - now) : left
    readonly property real watch: before + (t0 ? Math.max(0, now - t0) : 0)
    readonly property real pomoLeft: pEnd ? Math.max(0, pEnd - now) : pLeft
    readonly property real phaseLen: plan[phase] * 60000
    readonly property bool running: end > 0 || t0 > 0 || pEnd > 0
    readonly property bool active: mode === "timer" ? end > 0 : mode === "watch" ? t0 > 0 : pEnd > 0
    property bool watching: false           // the window is open: count smoothly
    property bool loaded: false

    function status() { return mode + " " + (mode === "timer" ? clock(timeLeft) : mode === "watch" ? clock(watch) : clock(pomoLeft) + " round " + (count + 1)) + (active ? " running" : " still"); }
    function clock(ms) { let s = Math.ceil(ms / 1000 - 0.001), h = Math.floor(s / 3600), p = x => String(x).padStart(2, "0"); return (h ? h + ":" : "") + p(Math.floor(s % 3600 / 60)) + ":" + p(s % 60); }
    function exact(ms) { let s = Math.floor(ms / 1000), h = Math.floor(s / 3600), p = x => String(x).padStart(2, "0"); return (h ? h + ":" : "") + p(Math.floor(s % 3600 / 60)) + ":" + p(s % 60) + "." + Math.floor(ms % 1000 / 100); }

    function set(ms) { ding = false; end = 0; full = left = Math.max(1000, Math.min(359999000, ms)); save(); }
    function add(ms) { if (end) { let l = Math.max(1000, end - Date.now() + ms); end = Date.now() + l; full = Math.max(full, l); now = Date.now(); save(); } else set(left + ms); }
    function toggle() {
        now = Date.now();
        if (mode === "timer") { if (ding) { ding = false; left = full; } if (end) { left = end - now; end = 0; } else { if (left <= 0) left = full; end = now + left; } }
        else if (mode === "watch") { if (t0) { before += now - t0; t0 = 0; } else t0 = now; }
        else if (pEnd) { pLeft = pEnd - now; pEnd = 0; } else { if (pLeft <= 0) pLeft = phaseLen; pEnd = now + pLeft; }
        save();
    }
    function reset() {
        if (mode === "timer") { end = 0; left = full; ding = false; }
        else if (mode === "watch") { t0 = 0; before = 0; laps = []; }
        else { pEnd = 0; phase = 0; count = 0; pLeft = plan[0] * 60000; }
        save();
    }
    function lap() { if (!watch) return; laps = [watch].concat(laps).slice(0, 99); save(); }
    function skip() { next(false); }
    function setPlan(i, d) {
        let p = plan.slice(), top = [180, 60, 90, 8][i]; p[i] = Math.max(1, Math.min(top, p[i] + d)); let untouched = !pEnd && pLeft === phaseLen; plan = p;
        if (untouched) pLeft = phaseLen; if (i === 3 && count >= p[3]) count = 0; save();
    }
    function next(rang) {                   // work -> break -> work; the next part starts by itself only when the last one rang
        if (phase === 0) { count++; phase = count >= plan[3] ? 2 : 1; } else { if (phase === 2) count = 0; phase = 0; }
        pLeft = phaseLen; pEnd = rang || pEnd ? Date.now() + pLeft : 0; now = Date.now(); save();
    }
    function tell(title, body) {
        Quickshell.execDetached(["notify-send", "-a", "Oven", "-i", "preferences-system-time", title, body]);
        Cute.sfx("ok", 2); again.n = 2; again.restart();
    }
    Timer { id: again; property int n: 0; interval: 650; onTriggered: { Cute.sfx("ok", 2); if (--n > 0) restart(); } }
    Timer {                                 // ticks only while something runs: 10 times a second when you look at it, otherwise once
        running: k.running; repeat: true; interval: k.watching ? 100 : 1000
        onTriggered: {
            k.now = Date.now();
            if (k.end && k.now >= k.end) { k.end = 0; k.left = 0; k.ding = true; k.mode = "timer"; k.tell("Ding! It's ready", k.clock(k.full) + " is over"); k.save(); }
            if (k.pEnd && k.now >= k.pEnd) {
                let was = k.phase; k.next(true);
                k.tell(was === 0 ? "Time for a break" : "Back to work", was === 0 ? (k.phase === 2 ? "All " + k.plan[3] + " tomatoes done! Rest for " : "Tomato " + k.count + " done. Rest for ") + k.plan[k.phase] + " minutes" : "The next tomato is in the oven: " + k.plan[0] + " minutes");
            }
        }
    }
    onWatchingChanged: now = Date.now()
    onModeChanged: save()
    FileView {
        id: file
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/cute-timer.json"; blockLoading: true; printErrors: false
        onLoaded: {
            try {
                let d = JSON.parse(text());
                for (let x of ["mode", "end", "left", "full", "ding", "t0", "before", "laps", "pEnd", "pLeft", "phase", "count", "plan"]) if (d[x] !== undefined) k[x] = d[x];
            } catch (e) {}
            k.loaded = true;
        }
        onLoadFailed: k.loaded = true
    }
    function save() { if (!loaded) return; let d = {}; for (let x of ["mode", "end", "left", "full", "ding", "t0", "before", "laps", "pEnd", "pLeft", "phase", "count", "plan"]) d[x] = k[x]; file.setText(JSON.stringify(d)); }
}
