pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Notifications

// All notifications: my own notification program.
// `list` is what the bell and the system panel show; `up` are the ones popping up right now (CuteNotes.qml).
Singleton {
    id: r
    readonly property bool mine: true        // my letters are the only notification program
    property bool known: false
    property var items: []                  // { uid, n, time }, newest first
    property var up: []                     // uids
    property var filed: []
    property int count: 0
    readonly property bool panelOpen: Panels.current === "system"
    onPanelOpenChanged: if (panelOpen) up = []
    readonly property var list: Showcase.on ? Showcase.letters : mine ? items.map(i => ({ uid: i.uid, app: app(i.n), title: i.n.summary, body: plain(i.n.body), icon: pic(i.n), time: i.time, urgent: i.n.urgency === NotificationUrgency.Critical })) : filed

    FileView { path: Quickshell.shellPath("notes.json"); watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: { try { } catch (e) {} r.known = true; } onLoadFailed: r.known = true }
    function bridge(...a) {}

    LazyLoader {                            // only one program can receive notifications
        active: r.mine
        NotificationServer {
            keepOnReload: true; persistenceSupported: true
            bodySupported: true; actionsSupported: true; imageSupported: true
            onNotification: n => r.take(n)
        }
    }
    Connections { target: r; function onMineChanged() { if (!r.mine) { r.items = []; r.up = []; } } }

    function take(n) {
        n.tracked = true;
        let uid = ++count;
        items = [{ uid: uid, n: n, time: n.lastGeneration ? Date.now() - 60000 : Date.now() }].concat(items);
        n.closed.connect(() => r.forget(uid));
        if (n.lastGeneration) return;       // carried over a reload: already seen
        // the same message updated by its app (download progress...): show it again
        n.summaryChanged.connect(() => r.pop(uid)); n.bodyChanged.connect(() => r.pop(uid));
        pop(uid);
        for (let o of items.slice(60)) o.n.dismiss();
    }
    function get(uid) { return items.find(i => i.uid === uid) ?? null; }
    function pop(uid) {
        let i = get(uid);
        if (!i || panelOpen || (Cute.dnd || Showcase.on) && i.n.urgency !== NotificationUrgency.Critical) return;      // showcase mode: no chats sliding in mid-film
        if (up.indexOf(uid) < 0) { up = [uid].concat(up).slice(0, 4); if (!(i.n.hints ?? {})["suppress-sound"] && !Cute.dnd) Cute.ping(); }
    }
    function hide(uid) { if (up.indexOf(uid) >= 0) up = up.filter(x => x !== uid); let i = get(uid); if (i && i.n.transient) i.n.expire(); }
    function forget(uid) { up = up.filter(x => x !== uid); items = items.filter(i => i.uid !== uid); }
    function dismiss(uid) { if (!mine) { filed = filed.filter(x => x.uid !== uid); bridge("dismiss", String(uid)); return; } let i = get(uid); if (i) i.n.dismiss(); }
    function clear() { if (Showcase.on) return; if (!mine) { filed = []; return; } for (let i of items.slice()) i.n.dismiss(); }

    // a click: do what the app wants, and bring its window up (also from a special workspace)
    function activate(uid) {
        if (!mine) { bridge("activate", String(uid)); return; }
        let i = get(uid); if (!i) return;
        let e = entry(i.n);
        finder.names = [i.n.desktopEntry, i.n.appName, e ? e.id : "", e ? e.startupClass : ""].filter(x => x).map(x => String(x).toLowerCase());
        let a = i.n.actions.find(x => x.identifier === "default");
        if (!/screen|theme|hyprland|focus mode|calendar|update|weather|battery/i.test(i.n.appName)) finder.running = true;
        if (a) a.invoke(); 
        if (get(uid)) i.n.dismiss();
    }
    function act(uid, a) { a.invoke(); let i = get(uid); if (i && !i.n.resident) i.n.dismiss(); }
    Process {
        id: finder
        property var names: []
        command: ["hyprctl", "-j", "clients"]
        stdout: StdioCollector {
            onStreamFinished: {
                let l; try { l = JSON.parse(text); } catch (e) { return; }
                let w = l.filter(c => finder.names.some(n => { let k = String(c.class).toLowerCase(); return k === n || k.split(".").pop() === n; })).sort((a, b) => a.focusHistoryID - b.focusHistoryID)[0];
                if (w) Hyprland.dispatch('hl.dsp.focus({window="address:' + w.address + '"})');
            }
        }
    }

    function entry(n) { return (n.desktopEntry ? DesktopEntries.byId(n.desktopEntry) : null) ?? (n.appName ? DesktopEntries.heuristicLookup(n.appName) : null); }
    function app(n) { let e = entry(n); return e ? e.name : !n.appName || n.appName === "notify-send" ? "System" : n.appName; }
    function url(i) { i = String(i || "").replace(/^image:\/\/icon\/(?=\/)/, ""); return !i ? "" : /^(file|image|qrc):/.test(i) ? i : i[0] === "/" ? "file://" + i : Quickshell.iconPath(i, true); }
    function pic(n) { let e = entry(n); return url(n.image) || url(n.appIcon) || (e ? url(e.icon) : ""); }
    function big(n) { return /screen/i.test(n.appName) && /^(file:\/\/)?\/.*\.(png|jpe?g|webp)$/i.test(url(n.image || n.appIcon)); }       // screenshots get a proper preview
    function plain(s) { return String(s || "").replace(/<br\s*\/?>/gi, "\n").replace(/<[^>]*>/g, "").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&#39;|&apos;/g, "'").replace(/&amp;/g, "&").trim(); }

    IpcHandler {
        target: "notes"
        function status(): string { return JSON.stringify({ mine: r.mine, kept: r.list.length, popping: r.up.length, muted: Cute.dnd }); }
        function clear(): void { r.clear(); }
    }
}
