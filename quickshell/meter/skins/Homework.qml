import QtQuick
import Quickshell
import Quickshell.Io
import qs

// A sticky note on the corner of the paper calendar: what's due soon, one thing at a time (it flips every 4 s).
// Due dates you set in Burrow (~/.config/burrow/state.json "due") and calendar events, next two weeks, nearest first.
// Late ones are written in red. Hover it to read it whole; click a Burrow one to open it.
Art {
    id: r
    aw: 32; ah: 19; ax: 62; ay: 40
    property var due: ({})
    property var events: []
    property date now: new Date()
    Timer { interval: 600000; running: true; repeat: true; onTriggered: { r.now = new Date(); r.redraw(); } }
    onItemsChanged: redraw()

    function dayNum(s) { let p = String(s).split("-").map(Number); return p.length === 3 ? new Date(p[0], p[1] - 1, p[2]).getTime() : NaN; }
    function daysTo(s) { let t = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime(); return Math.round((dayNum(s) - t) / 86400000); }
    function words(n) { return n < -1 ? (-n) + " days late" : n === -1 ? "due yesterday" : n === 0 ? "due today" : n === 1 ? "due tomorrow" : "in " + n + " days"; }
    // showcase mode (cute-showcase): make-believe plans from ~/.config/cute/showcase.json instead of mine
    property bool showcase: false
    property var demo: []
    readonly property var items: {
        let l = [];
        if (showcase) { for (let e of demo) l.push({ title: e.title || "event", n: e.in || 0, time: e.time || "" }); return l.sort((a, b) => a.n - b.n).slice(0, 5); }
        for (let p in due) { let n = daysTo(due[p]); if (!isNaN(n) && n >= -7 && n <= 14) l.push({ title: p.split("/").filter(x => x).pop() || p, n: n, path: p }); }
        for (let e of events) { let n = daysTo(e.date); if (!isNaN(n) && n >= 0 && n <= 14 && !e.repeat) l.push({ title: e.title || "event", n: n, time: e.time || "" }); }
        return l.sort((a, b) => a.n - b.n).slice(0, 5);
    }
    FileView {
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/cute/showcase.json"; watchChanges: true; printErrors: false
        onFileChanged: reload(); onLoaded: { try { r.showcase = JSON.parse(text()).on === true; } catch (e) { r.showcase = false; } } onLoadFailed: r.showcase = false
    }
    FileView {
        path: Quickshell.env("HOME") + "/.config/cute/showcase.json"; watchChanges: true; printErrors: false
        onFileChanged: reload(); onLoaded: { try { r.demo = JSON.parse(text()).events || []; } catch (e) {} }
    }
    FileView {
        path: Quickshell.env("HOME") + "/.config/burrow/state.json"; watchChanges: true; printErrors: false
        onFileChanged: reload(); onLoaded: { try { r.due = JSON.parse(text()).due || {}; } catch (e) {} }
    }
    FileView {
        path: Quickshell.env("HOME") + "/.local/share/cute-calendar/events.json"; watchChanges: true; printErrors: false
        onFileChanged: reload(); onLoaded: { try { let j = JSON.parse(text()); r.events = Array.isArray(j) ? j : []; } catch (e) {} }
    }

    property int at: 0
    readonly property var cur: items.length ? items[at % items.length] : null
    onCurChanged: redraw()
    Timer { interval: 4000; repeat: true; running: r.items.length > 1 && !Sys.covered && !hover.containsMouse; onTriggered: r.at = (r.at + 1) % r.items.length }
    function tag(n) { return n < 0 ? "LATE" : n === 0 ? "TODAY" : n === 1 ? "TMRW" : n + " DAYS"; }
    readonly property int bx: 2
    readonly property int by: 2
    draw: g => {                                        // a yellow sticky note, a strip of tape
        if (!cur) return;
        g.wall(bx);                                    // lean with the wall, like the calendar under it
        g.box(bx + 1, by + 15, 27, 1, "#120b10");       // its shadow on the calendar / wall
        g.box(bx, by, 27, 15, "#6f6040"); g.box(bx, by + 14, 27, 1, "#5d5036");
        g.box(bx + 10, by - 2, 8, 3, "#3d3b40");
        let name = fit(cur.title, 24);
        let ink = cur.n < 0 ? "#5e1622" : "#1c1214";
        g.text(bx + 2, by + 2, name, ink);
        g.text(bx + 2, by + 8, tag(cur.n), cur.n <= 1 ? "#5e1622" : "#3a2a22");
        if (items.length > 1) for (let i = 0; i < items.length; i++) g.box(bx + 25 - (items.length - 1 - i) * 2, by + 13, 1, 1, i === at % items.length ? "#3a2a22" : "#5d5036");
    }
    MouseArea {
        id: hover
        x: r.bx * r.c; y: r.by * r.c; width: 27 * r.c; height: 15 * r.c
        hoverEnabled: true; cursorShape: r.cur && r.cur.path ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: if (r.cur && r.cur.path) Quickshell.execDetached(["qs", "-c", "burrow", "ipc", "call", "burrow", "open", r.cur.path])
    }
    Rectangle { visible: tip.visible; x: tip.x - 4; y: tip.y - 2; width: tip.width + 8; height: tip.height + 4; color: "#120b10" }
    Text {
        id: tip; visible: hover.containsMouse && !!r.cur; x: 4; y: r.height - height - 2
        text: r.cur ? r.cur.title + " · " + r.words(r.cur.n) + (r.cur.time ? " " + r.cur.time : "") : ""
        color: "#e9dbe2"; font { family: "Pixelon UI"; pixelSize: 13 }
    }
}
