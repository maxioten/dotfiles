pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Burrow's shared brain (one for all its windows): settings, pins, tags, folder looks, the clipboard,
// undo / redo, and the job queue that runs burrow.py. Kept in ~/.config/burrow/state.json.
Singleton {
    id: st
    readonly property string home: Quickshell.env("HOME")
    readonly property string worker: Quickshell.shellPath("burrow.py")
    readonly property string trash: (Quickshell.env("BURROW_TRASH") || (Quickshell.env("XDG_DATA_HOME") || home + "/.local/share") + "/Trash") + "/files"
    readonly property string file: Quickshell.env("BURROW_STATE") || home + "/.config/burrow/state.json"
    property bool loaded: false

    // ---------- what is kept
    property var settings: ({
        hidden: false, foldersFirst: true, singleClick: false, confirmDelete: true, automount: true, confirmTrash: false, relativeDates: true,
        thumbnails: true, extensions: true, grid: true, zoom: 3, sortField: "name", sortReversed: false, typeAhead: true,
        queueCopies: true, terminal: "kitty --directory", sidebar: true, statusBar: true, animations: true, vim: false, sounds: false, visitors: true, sunSky: true
    })
    property var pins: []                  // folder paths
    // showcase mode (cute-showcase, Super+R): the roots show make-believe pins (~/.config/cute/showcase.json); mine stay saved
    property bool showcase: false
    property var demoPins: []
    readonly property var shownPins: showcase ? demoPins.map(n => home + "/" + n) : pins
    FileView {
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/cute/showcase.json"; watchChanges: true; printErrors: false
        onFileChanged: reload(); onLoaded: { try { st.showcase = JSON.parse(text()).on === true; } catch (e) { st.showcase = false; } } onLoadFailed: st.showcase = false
    }
    FileView {
        path: Quickshell.env("HOME") + "/.config/cute/showcase.json"; watchChanges: true; printErrors: false
        onFileChanged: reload(); onLoaded: { try { st.demoPins = JSON.parse(text()).pins || []; } catch (e) {} }
    }
    property var looks: ({})               // path -> { color: "#hex" or "", art: "owl" or "" }
    property var tagNames: [
        { n: "Important", c: "#ff8a99" }, { n: "Work", c: "#ffc39f" }, { n: "Fun", c: "#a3e6da" },
        { n: "Later", c: "#fbe5b8" }, { n: "Love", c: "#ffc8e6" }, { n: "Ideas", c: "#dcbdff" } ]
    property var tagged: ({})              // path -> ["Work", ...] (also written to the file's xdg tags)
    property var fileApps: ({})            // path -> desktop id (from ski's "open with" memory)
    property var lastDirs: []
    property var servers: []
    property var pickDirs: ({})
    property var due: ({})                 // path -> "YYYY-MM-DD": deadline flags on folders and files            // app -> the folder it picked from last time               // { name, type, host, user, port, path } (passwords are never kept)

    // ---------- what lives only while running
    property var clip: ({ paths: [], cut: false })
    onClipChanged: if (clipFile.loaded) clipFile.setText(JSON.stringify(clip))
    FileView {                             // Burrow quits when its last window closes: this keeps "cut" files cut across that
        id: clipFile
        property bool loaded: false
        path: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/burrow-clip.json"
        printErrors: false; blockLoading: true
        onLoaded: { try { let c = JSON.parse(text()); if (c && c.paths) st.clip = c; } catch (e) {} loaded = true; }
        onLoadFailed: loaded = true
    }
    property var undos: []
    property var redos: []
    property var jobs: []                  // { id, title, p, f, state: "wait" | "run" | "done" | "fail", err }
    property var closedTabs: []
    property var drives: []
    property int jobSeq: 0
    signal news(string text, string mood, bool canUndo)
    signal changed(var paths)              // something was made / moved here (to select it)

    function set(k, v) { let s = Object.assign({}, settings); s[k] = v; settings = s; save(); }
    function setLook(p, k, v) { let l = Object.assign({}, looks), o = Object.assign({ color: "", art: "" }, l[p] || {}); o[k] = v; if (!o.color && !o.art) delete l[p]; else l[p] = o; looks = l; save(); }
    function pin(p) { if (pins.indexOf(p) < 0) { pins = pins.concat([p]); save(); news("pinned “" + base(p) + "” to the roots", "happy", false); } }
    function unpin(p) { pins = pins.filter(x => x !== p); save(); }
    function movePin(p, d) { let l = pins.slice(), i = l.indexOf(p), j = i + d; if (i < 0 || j < 0 || j >= l.length) return; l.splice(i, 1); l.splice(j, 0, p); pins = l; save(); }
    function tagColor(n) { let t = tagNames.find(x => x.n === n); return t ? t.c : "#bd7f93"; }
    function tagsOf(p) { return tagged[p] || []; }
    function setTags(paths, tags) {
        let t = Object.assign({}, tagged);
        for (let p of paths) { if (tags.length) t[p] = tags.slice(); else delete t[p]; }
        tagged = t; save();
        call(["settags", tags.join(","), ...paths], null);
    }
    function toggleTag(paths, n) {
        let all = paths.every(p => tagsOf(p).indexOf(n) >= 0);
        let t = Object.assign({}, tagged);
        for (let p of paths) {
            let l = (t[p] || []).filter(x => x !== n);
            if (!all) l.push(n);
            if (l.length) t[p] = l; else delete t[p];
            call(["settags", l.join(","), p], null);
        }
        tagged = t; save();
    }
    function addTag(n, c) { if (!n || tagNames.find(x => x.n === n)) return; tagNames = tagNames.concat([{ n: n, c: c }]); save(); }
    function dropTag(n) { tagNames = tagNames.filter(x => x.n !== n); let t = {}; for (let p in tagged) { let l = tagged[p].filter(x => x !== n); if (l.length) t[p] = l; } tagged = t; save(); }
    function remember(p) { lastDirs = [p].concat(lastDirs.filter(x => x !== p)).slice(0, 30); saveSoon.restart(); }

    // moved / renamed / trashed things keep their pins, looks and tags
    function follow(pairs) {
        let ch = false, pl = pins.slice(), lk = Object.assign({}, looks), tg = Object.assign({}, tagged), du = Object.assign({}, due);
        let swap = (p, a, b) => p === a ? b : p.startsWith(a + "/") ? b + p.slice(a.length) : null;
        for (let [a, b] of pairs) {
            for (let i = 0; i < pl.length; i++) { let n = swap(pl[i], a, b); if (n !== null) { pl[i] = n; ch = true; } }
            for (let k of Object.keys(lk)) { let n = swap(k, a, b); if (n !== null) { lk[n] = lk[k]; delete lk[k]; ch = true; } }
            for (let k of Object.keys(tg)) { let n = swap(k, a, b); if (n !== null) { tg[n] = tg[k]; delete tg[k]; ch = true; } }
            for (let k of Object.keys(du)) { let n = swap(k, a, b); if (n !== null) { du[n] = du[k]; delete du[k]; ch = true; } }
        }
        if (ch) { pins = pl; looks = lk; tagged = tg; due = du; save(); }
    }

    function base(p) { return String(p || "").split("/").filter(x => x).pop() || "/"; }
    function dir(p) { return String(p || "").split("/").slice(0, -1).join("/") || "/"; }
    function url(p) { return "file://" + p.split("/").map(encodeURIComponent).join("/"); }
    function things(n) { return n === 1 ? "1 thing" : n + " things"; }
    function sizeOf(b) {
        if (b < 1024) return b + " B";
        let u = ["KB", "MB", "GB", "TB"], i = -1;
        do { b /= 1024; i++; } while (b >= 1024 && i < u.length - 1);
        return (b < 10 ? b.toFixed(1) : Math.round(b)) + " " + u[i];
    }
    property var sizes: ({})                 // folder sizes worked out (shown in list view)
    function setSize(p, b) { let s = Object.assign({}, sizes); s[p] = sizeOf(b); sizes = s; }

    // ---------- saving
    function save() { if (loaded) saveSoon.restart(); }
    Timer {
        id: saveSoon; interval: 300
        onTriggered: store.setText(JSON.stringify({ settings: st.settings, pins: st.pins, looks: st.looks, tagNames: st.tagNames, tagged: st.tagged, fileApps: st.fileApps, lastDirs: st.lastDirs, servers: st.servers, pickDirs: st.pickDirs, due: st.due }, null, 1))
    }
    FileView {
        id: store
        path: st.file; printErrors: false; atomicWrites: true
        onLoaded: {
            if (!text().trim()) { st.loaded = true; st.importSki = true; return; }
            try {
                let j = JSON.parse(text());
                st.settings = Object.assign({}, st.settings, j.settings || {});
                st.pins = j.pins || []; st.looks = j.looks || {}; st.tagged = j.tagged || {}; st.fileApps = j.fileApps || {}; st.lastDirs = j.lastDirs || []; st.servers = j.servers || []; st.pickDirs = j.pickDirs || {}; st.due = j.due || {};
                if (j.tagNames && j.tagNames.length) st.tagNames = j.tagNames;
            } catch (e) {}
            st.loaded = true;
        }
        onLoadFailed: { st.loaded = true; st.importSki = true; }      // first run: bring over ski's pins
    }
    property bool importSki: false
    FileView { id: skiPins; path: st.importSki ? st.home + "/.config/ski/pins.json" : ""; printErrors: false
        onLoaded: { try { st.pins = JSON.parse(text()); st.save(); } catch (e) {} } }
    FileView { id: skiApps; path: st.importSki ? st.home + "/.config/ski/open_with.json" : ""; printErrors: false
        onLoaded: { try { st.fileApps = JSON.parse(text()); st.save(); } catch (e) {} } }
    Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", dir(file)])

    // ---------- running the worker
    Component {
        id: procC
        Process {
            id: pr
            property var line: null
            property var done: null
            property var last: null
            property string pw: ""
            stdinEnabled: pw !== ""
            onStarted: if (pw) { write(pw + "\n"); pw = ""; }
            stdout: SplitParser {
                onRead: data => {
                    let j; try { j = JSON.parse(data); } catch (e) { return; }
                    if (j.ok !== undefined) pr.last = j;
                    if (pr.line) pr.line(j);
                }
            }
            onExited: code => {
                let r = pr.last || { ok: false, err: code ? "the helper stopped (" + code + ")" : "no answer" };
                if (pr.done) pr.done(r);
                Qt.callLater(() => pr.destroy());
            }
        }
    }
    // a quick question to the worker: cb(result), each progress / partial line to line(j)
    function call(args, cb, line, pw) {
        let p = procC.createObject(st, { command: ["python3", worker, ...args], done: cb || null, line: line || null, pw: pw || "" });
        p.running = true;
        return p;
    }

    // a job that changes files: shows in the job strip, runs one at a time when queueCopies is on
    // o: { title, undo: res => entry | null, done: res => void, say: res => "text" }
    function job(args, o) {
        o = o || {};
        let j = { id: ++jobSeq, title: o.title || "working", p: 0, f: "", state: "wait", err: "", args: args, o: o, proc: null };
        jobs = jobs.concat([j]);
        pump();
        return j.id;
    }
    function touchJobs() { jobs = jobs.slice(); }
    function pump() {
        let busy = jobs.some(x => x.state === "run");
        for (let j of jobs) {
            if (j.state !== "wait") continue;
            if (busy && settings.queueCopies) break;
            j.state = "run"; busy = true;
            j.proc = call(j.args, r => finish(j, r), l => { if (l.p !== undefined) { j.p = l.p; j.f = l.f || ""; touchJobs(); } }, j.o.pw);
            j.o.pw = "";
        }
        touchJobs();
    }
    function finish(j, r) {
        j.state = r.ok ? "done" : "fail"; j.err = r.err || ""; j.p = 1; j.proc = null;
        if (r.ok) {
            let e = j.o.undo ? j.o.undo(r) : null;
            if (e) { undos = undos.concat([e]).slice(-60); redos = []; }
            if (j.o.done) j.o.done(r);
            let s = j.o.say ? j.o.say(r) : "";
            if (s) news(s, "happy", !!e);
            if (r.made && r.made.length) changed(r.made);
        } else if (r.needpw && j.o.needpw) {          // locked: ask for its password; the jobs behind it carry on
            j.state = "done"; j.o.needpw(!!r.wrong);
        } else {
            news("oops: " + (r.err || "that didn't work"), "awake", false);
            if (j.o.failed) j.o.failed(r);
        }
        pump();
        clean.restart();
    }
    function cancel(id) {
        let j = jobs.find(x => x.id === id);
        if (!j) return;
        if (j.proc) j.proc.signal(15);
        j.state = "fail"; j.err = "stopped";
        news("stopped " + j.title, "awake", false);
        pump();
    }
    Timer { id: clean; interval: 2500; onTriggered: { st.jobs = st.jobs.filter(x => x.state === "run" || x.state === "wait"); } }

    // ---------- the jobs, with their undo
    function pairsOf(r) { return r.made.map((m, i) => [r.frm[i], m]); }
    function copy(dest, paths) {
        if (!paths.length) return;
        job(["copy", dest, ...paths], { title: "copying " + things(paths.length),
            say: r => "copied " + things(r.made.length) + "!",
            undo: r => ({ label: "copy", undo: [["trash", ...r.made]], redo: [["copy", dest, ...r.frm]] }) });
    }
    function move(dest, paths) {
        paths = paths.filter(p => dir(p) !== dest);
        if (!paths.length) return;
        job(["move", dest, ...paths], { title: "moving " + things(paths.length),
            say: r => "moved " + things(r.made.length) + "!",
            done: r => follow(pairsOf(r)),
            undo: r => r.made.length ? ({ label: "move", undo: [["pairs", JSON.stringify(r.made.map((m, i) => [m, r.frm[i]]))]], redo: [["pairs", JSON.stringify(pairsOf(r))]] }) : null });
    }
    function link(dest, paths) {
        job(["link", dest, ...paths], { title: "making links", say: r => "made " + (r.made.length === 1 ? "a link" : r.made.length + " links"),
            undo: r => ({ label: "link", undo: [["trash", ...r.made]], redo: [["link", dest, ...paths]] }) });
    }
    function dup(paths) {
        job(["dup", ...paths], { title: "duplicating", say: r => "made " + (r.made.length === 1 ? "a twin" : r.made.length + " twins") + "!",
            undo: r => ({ label: "duplicate", undo: [["trash", ...r.made]], redo: [["dup", ...paths]] }) });
    }
    function rename(pairs) {
        pairs = pairs.filter(x => x[0] !== x[1]);
        if (!pairs.length) return;
        job(["pairs", JSON.stringify(pairs)], { title: "renaming",
            say: r => pairs.length === 1 ? "renamed to “" + base(pairs[0][1]) + "”" : "renamed " + things(r.done.length),
            done: r => { follow(r.done); changed(r.done.map(x => x[1])); },
            undo: r => ({ label: "rename", undo: [["pairs", JSON.stringify(r.done.map(x => [x[1], x[0]]))]], redo: [["pairs", JSON.stringify(r.done)]] }) });
    }
    function toTrash(paths) {
        if (!paths.length) return;
        job(["trash", ...paths], { title: "moving to Trash",
            say: r => things(r.got.length) + " went to the Trash",
            undo: r => ({ label: "trash", undo: [["untrash", ...r.got.map(x => x[0])]], redo: [["trash", ...r.got.map(x => x[0])]] }) });
    }
    function forever(paths) {
        job(["delete", ...paths], { title: "deleting " + things(paths.length), say: r => "gone for good: " + things(paths.length) });
    }
    function restore(names) {
        job(["restore", ...names], { title: "putting back", say: r => "put back " + things(r.back.length) + "!",
            undo: r => ({ label: "restore", undo: [["trash", ...r.back]], redo: [["untrash", ...r.back]] }) });
    }
    function emptyTrash() { job(["empty"], { title: "emptying the Trash", say: r => "the Trash is empty and clean" }); }
    function make(kind, path) {     // kind: mkdir | touch
        job([kind, path], { title: kind === "mkdir" ? "digging a tunnel" : "making a file",
            say: r => (kind === "mkdir" ? "dug a new tunnel: “" : "made “") + base(r.made[0]) + "”",
            undo: r => ({ label: "new", undo: [["trash", ...r.made]], redo: [[kind, path]] }) });
    }
    function fromTemplate(tpl, dest) {
        job(["template", tpl, dest], { title: "making a file", say: r => "made “" + base(r.made[0]) + "”",
            undo: r => ({ label: "new", undo: [["trash", ...r.made]], redo: [["template", tpl, dest]] }) });
    }
    function compress(out, paths) {
        job(["compress", out, ...paths], { title: "packing " + base(out), say: r => "packed into “" + base(r.made[0]) + "”",
            undo: r => ({ label: "compress", undo: [["trash", ...r.made]], redo: [["compress", out, ...paths]] }) });
    }
    // needpw(wrong): called when the archive is locked (wrong = the password given didn't open it)
    function extract(arc, dest, needpw, pw) {
        job(["extract", arc, dest].concat(pw ? ["pw"] : []), { needpw: needpw, pw: pw || "", title: "unpacking " + base(arc), say: r => "unpacked into “" + base(r.made[0]) + "”",
            undo: r => ({ label: "extract", undo: [["trash", ...r.made]], redo: [["extract", arc, dest]] }) });
    }

    function undo() {
        if (!undos.length) { news("nothing to undo", "awake", false); return; }
        let e = undos[undos.length - 1]; undos = undos.slice(0, -1);
        runAll(e.undo, () => { redos = redos.concat([e]); news("undid the " + e.label, "happy", false); });
    }
    function redo() {
        if (!redos.length) { news("nothing to redo", "awake", false); return; }
        let e = redos[redos.length - 1]; redos = redos.slice(0, -1);
        runAll(e.redo, r => {
            // a redo makes fresh files: undo must remove those
            if (r && r.made) e = Object.assign({}, e, { undo: [["trash", ...r.made]] });
            if (r && r.got) e = Object.assign({}, e, { undo: [["untrash", ...r.got.map(x => x[0])]] });
            undos = undos.concat([e]); news("did the " + e.label + " again", "happy", false);
        });
    }
    function runAll(cmds, end) {
        let i = 0, lastR = null;
        let next = () => {
            if (i >= cmds.length) { end(lastR); return; }
            let c = cmds[i++];
            job(c, { title: "tidying up", done: r => { lastR = r; if (r.done) follow(r.done); next(); } });
        };
        next();
    }

    // ---------- clipboard (also shared with other apps as a list of files)
    function setClip(paths, cut) {
        clip = { paths: paths.slice(), cut: cut };
        Quickshell.execDetached(["sh", "-c", 'printf "%s" "$1" | wl-copy -t text/uri-list', "sh", paths.map(url).join("\r\n")]);
        news((cut ? "holding " : "copied ") + things(paths.length) + (cut ? " to move" : "") + " — paste where you like", "happy", false);
    }
    function paste(dest) {
        // files another app copied win over ours, if they're newer
        let p = procC.createObject(st, { command: ["sh", "-c", "wl-paste -n -t text/uri-list 2>/dev/null"] });
        let got = "";
        p.stdout.read.connect(d => got += d + "\n");
        p.done = () => {
            let theirs = got.split(/\r?\n/).filter(l => l.startsWith("file://")).map(l => decodeURIComponent(l.slice(7)));
            let ours = clip.paths;
            let same = theirs.length === ours.length && theirs.every((x, i) => x === ours[i]);
            let list = theirs.length && !same ? theirs : ours;
            if (!list.length) { news("nothing to paste yet", "awake", false); return; }
            if (clip.cut && (same || !theirs.length)) { move(dest, list); clip = { paths: [], cut: false }; }
            else copy(dest, list);
        };
        p.running = true;
    }

    // ---------- thumbnails for videos and PDFs (pictures load by themselves)
    property var thumbs: ({})
    property var thumbQ: []
    property int thumbRun: 0
    function thumb(p) {
        if (thumbs[p] !== undefined) return thumbs[p];
        thumbs[p] = ""; thumbQ.push(p); thumbPump();
        return "";
    }
    function thumbPump() {
        while (thumbRun < 2 && thumbQ.length) {
            let p = thumbQ.shift(); thumbRun++;
            call(["thumb", p], r => { thumbRun--; if (r.ok) { let t = Object.assign({}, thumbs); t[p] = "file://" + r.thumb; thumbs = t; } thumbPump(); });
        }
    }

    // ---------- drives (checked every few seconds while a window is open)
    property bool watching: false
    property var netMounts: []
    property bool hasRclone: true
    Timer { running: st.watching; repeat: true; triggeredOnStart: true; interval: 4000
        onTriggered: { st.call(["drives"], r => { if (r.ok) st.drives = r.drives; }); st.call(["netlist"], r => { if (r.ok) { st.netMounts = r.mounts; st.hasRclone = r.rclone; } }); } }
    // ---- automount: a removable drive that turns up gets opened (no password: system/burrow-drive + polkit rule).
    // One you close yourself stays closed until it is unplugged and comes back.
    property var seenDrives: ({})
    property bool driveHelper: false
    Process { running: true; command: ["test", "-x", "/usr/local/bin/burrow-drive"]; onExited: c => st.driveHelper = c === 0 }
    Timer { running: st.settings.automount !== false && st.driveHelper; repeat: true; triggeredOnStart: true; interval: 3000
        onTriggered: st.call(["drives"], r => {
            if (!r.ok) return;
            st.drives = r.drives;
            let now = {};
            for (let d of r.drives) {
                if (!d.removable) continue;
                let key = d.dev + "|" + d.fs + "|" + d.size;
                now[key] = true;
                if (st.seenDrives[key] || d.mp || d.locked) continue;
                st.call(["mount", d.dev, "auto"], m => {
                    if (!m.ok) return;
                    st.call(["drives"], x => { if (x.ok) st.drives = x.drives; });
                    if (st.watching) st.news(d.label + " just arrived! it's open in the roots, under drives", "happy", false);
                    else Quickshell.execDetached(["notify-send", "-a", "Burrow", "-i", "drive-removable-media", d.label + " is ready", m.mp]);
                });
            }
            st.seenDrives = now;
        }) }
    readonly property string netDir: (Quickshell.env("XDG_CACHE_HOME") || home + "/.cache") + "/burrow/net"
    function serverMp(s) { return netDir + "/" + (s.name || s.host).replace(/\//g, "_"); }
    function saveServer(s) { let l = servers.filter(x => x.name !== s.name); l.push(s); servers = l; save(); }
    // ---- deadlines
    function setDue(paths, day) { let m = Object.assign({}, due); for (let p of paths) { if (day) m[p] = day; else delete m[p]; } due = m; save(); }
    function daysLeft(day) {                // whole days from today (0 = today, negative = late)
        let p = day.split("-").map(Number), t = new Date(), a = new Date(t.getFullYear(), t.getMonth(), t.getDate());
        return Math.round((new Date(p[0], p[1] - 1, p[2]) - a) / 86400000);
    }
    function dueSoon() {                    // [{p, day, left}] still to come or late by under a week, nearest first
        return Object.keys(due).map(p => ({ p: p, day: due[p], left: daysLeft(due[p]) })).filter(x => x.left >= -7).sort((a, b) => a.left - b.left);
    }
    function dueWords(left) {
        return left < -1 ? "was due " + -left + " days ago" : left === -1 ? "was due yesterday" : left === 0 ? "is due today" : left === 1 ? "is due tomorrow" : "is due in " + left + " days";
    }
    // ---- little sounds (settings: sounds), made by sounds/make.py
    property real _sfxAt: 0
    function sfx(name) {
        if (!settings.sounds) return;
        let now = Date.now(); if (now - _sfxAt < 70) return; _sfxAt = now;
        Quickshell.execDetached(["pw-play", "-P", '{"application.id":"burrow","application.name":"Burrow","media.role":"event"}', "--volume=0.3", Quickshell.shellPath("sounds/" + name + ".wav")]);
    }
    function setPickDir(app, d) { let m = Object.assign({}, pickDirs); m[app] = d; pickDirs = m; save(); }
    function forgetServer(n) { servers = servers.filter(x => x.name !== n); save(); }
}
