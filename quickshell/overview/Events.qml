pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// My calendar events, in ~/.local/share/cute-calendar/events.json (the paper calendar on the wallpaper reads it too):
//   [{ id, date: "2026-12-16", time: "14:00" or "", title, repeat: "" | "week" | "month" | "year" }]
Singleton {
    id: r
    property var mine: []               // my real events
    readonly property var list: Showcase.on ? Showcase.events : mine       // what everything shows (make-believe in showcase mode)
    property bool ready: false          // read once without trouble; before that nothing is ever written
    property string trouble: ""
    readonly property var repeats: ["", "week", "month", "year"]

    function pad(n) { return String(n).padStart(2, "0"); }
    function iso(d) { return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate()); }
    function date(s) { let p = s.split("-").map(Number); return new Date(p[0], p[1] - 1, p[2]); }
    function days(s) { let p = s.split("-").map(Number); return Date.UTC(p[0], p[1] - 1, p[2]) / 86400000; }
    function happens(e, s) {
        if (e.date === s) return true;
        if (!e.repeat || s < e.date) return false;
        if (e.repeat === "week") return (days(s) - days(e.date)) % 7 === 0;
        return e.repeat === "month" ? s.slice(8) === e.date.slice(8) : s.slice(5) === e.date.slice(5);
    }
    function on(s) { return list.filter(e => happens(e, s)).sort((a, b) => a.time < b.time ? -1 : a.time > b.time ? 1 : a.title.localeCompare(b.title)); }

    // "dentist 14:00", "class at 9am", "rapat jam 10" -> time and title
    function parse(text) {
        let t = text.trim().replace(/\s+/g, " "), time = "", m, h;
        if ((m = /(?:\b(?:at|jam|pukul)\s+|@\s*)?\b([01]?\d|2[0-3])[:.]([0-5]\d)(?:\s*(am|pm))?\b/i.exec(t))) h = +m[1];
        else if ((m = /(?:\b(?:at|jam|pukul)\s+|@\s*)?\b(1[0-2]|0?[1-9])()\s*(am|pm)\b/i.exec(t))) h = +m[1];
        else if ((m = /(?:\b(?:at|jam|pukul)\s+|@\s*)([01]?\d|2[0-3])()()\b/i.exec(t))) h = +m[1];
        if (m) {
            let ap = (m[3] || "").toLowerCase();
            if (ap && h <= 12) h = h % 12 + (ap === "pm" ? 12 : 0);
            time = pad(h) + ":" + (m[2] || "00");
            t = (t.slice(0, m.index) + " " + t.slice(m.index + m[0].length)).replace(/\s+/g, " ").replace(/^[\s,-]+|[\s,-]+$/g, "");
        }
        return { time: time, title: t || text.trim() };
    }
    function put(l) { if (!ready || Showcase.on) return false; mine = l; file.setText(JSON.stringify(l, null, 1) + "\n"); return true; }
    function add(s, text, repeat, replaces) {       // replaces = id of the one being changed
        if (!text.trim() || !/^\d{4}-\d\d-\d\d$/.test(s)) return false;
        let p = parse(text), old = mine.find(e => e.id === replaces);
        return put(mine.filter(e => e !== old).concat([{ id: old ? old.id : Date.now().toString(36) + Math.floor(Math.random() * 1296).toString(36), date: old ? old.date : s, time: p.time, title: p.title, repeat: repeat || "" }]));
    }
    function remove(id) { return put(mine.filter(e => e.id !== id)); }

    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.local/share/cute-calendar/events.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                let j = JSON.parse(text());
                if (!Array.isArray(j)) throw 0;
                r.mine = j.filter(e => e && e.id && e.date && e.title); r.ready = true; r.trouble = "";
            } catch (e) { r.ready = false; r.trouble = "events.json can't be read"; }       // never overwritten while it's broken
        }
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) { r.ready = true; mk.running = true; } else r.trouble = "events.json can't be read"; }
        onSaveFailed: r.trouble = "couldn't save!"
        onSaved: r.trouble = ""
    }
    Process { id: mk; command: ["sh", "-c", 'mkdir -p "$HOME/.local/share/cute-calendar" && [ -e "$HOME/.local/share/cute-calendar/events.json" ] || echo "[]" > "$HOME/.local/share/cute-calendar/events.json"']; onExited: file.reload() }

    // a notification 10 minutes before anything with a time
    property var told: ({})
    function remind() {
        let soon = new Date(Date.now() + 600000), now = new Date(), s = iso(soon), hm = d => pad(d.getHours()) + ":" + pad(d.getMinutes());
        for (let e of mine.filter(x => happens(x, s))) {      // my real ones, also in showcase mode
            if (!e.time) continue;
            let at = date(s); at.setHours(+e.time.slice(0, 2), +e.time.slice(3));
            let key = e.id + s + e.time;
            if (told[key] || at > soon || at < now) continue;
            told[key] = true;
            let left = Math.max(1, Math.round((at - now) / 60000));
            Quickshell.execDetached(["notify-send", "-a", "Calendar", "-i", "x-office-calendar", "--", e.title, "at " + e.time + ", in " + left + (left === 1 ? " minute" : " minutes")]);
        }
    }
    Timer { interval: 20000; repeat: true; running: r.mine.some(e => e.time); triggeredOnStart: true; onTriggered: r.remind() }
}
