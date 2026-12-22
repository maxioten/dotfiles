import QtQuick
import Quickshell
import Quickshell.Io
import Qt.labs.folderlistmodel
import "Talk.js" as Talk

// Burrow, my file manager: a mole's underground archive. Grass and the mole up top, the path as wooden signposts,
// your places as roots on the left, files and folders in the soil chamber. F1 lists every shortcut.
FocusScope {
    id: bw
    property string home: Store.home
    readonly property bool grid: Store.settings.grid
    readonly property int zoom: Store.settings.zoom
    readonly property bool hidden: Store.settings.hidden
    readonly property bool compact: width < 1000            // a small (tiled) window
    readonly property bool tiny: width < 780

    // ---------- where we are (one set per tab)
    property string here: home
    property string virt: ""                   // "recent://" or "tag://Name" when not looking at a folder
    property var past: []
    property var ahead: []
    property var tabs: [{ here: home, virt: "", past: [], ahead: [] }]
    property int tab: 0
    readonly property string at: virt || here
    readonly property bool inTrash: here === Store.trash && !virt
    readonly property bool searching: deep && query !== ""
    readonly property bool canMake: !virt && !searching && !inTrash

    property string query: ""
    property bool deep: false                  // search every folder below
    property bool inside: false                // search the words inside files
    property var sel: ({})                     // path -> true
    property int cur: -1
    property int anchorI: -1
    property var pendingSel: []
    readonly property alias listItems: items
    property string dragUris: ""
    property url dragPicUrl: ""                // the little picture that follows the mouse while dragging
    function prepDrag(kind, thumb, tint, art) {
        dragPic.kind = kind; dragPic.thumb = thumb; dragPic.tint = tint || Cute.pink; dragPic.art = art;
        dragPic.n = Math.max(1, selList().length);
        Qt.callLater(() => dragPic.grabToImage(r => bw.dragPicUrl = r.url));
    }
    property var trashFrom: ({})
    property var marks: []

    property string said: ""
    property string mood: "awake"
    property int look: 0
    property string free: ""
    property real rootUse: -1
    readonly property int count: items.count
    readonly property bool dialogUp: ask.open || confirm.open || props.open || withDlg.open || lookDlg.open || batch.open || setDlg.open || keysDlg.open || netDlg.open || spaceDlg.open || menu.open
    readonly property var me: bw             // what the parts below call "bw"
    signal closeMe()
    signal newWindow(string path)
    anchors.fill: parent
    focus: true
    // The list's own place for the keyboard. Focusing bw itself isn't enough: it's a FocusScope, so focus would go back to the
    // text box that had it last (search, rename, path...) and Delete would edit that text instead of the picked file.
    Item { id: hands; focus: true }
    function grabKeys() { hands.forceActiveFocus(); }

    // ---------- the list on screen (one model for folders, search, recent, tags and Trash)
    ListModel { id: items }
    FolderListModel {
        id: dir
        folder: bw.virt || bw.hashy ? "" : Store.url(bw.here)
        showDirsFirst: Store.settings.foldersFirst
        showDotAndDotDot: false
        showHidden: bw.hidden
        sortCaseSensitive: false
        sortReversed: Store.settings.sortReversed
        sortField: ({ name: FolderListModel.Name, time: FolderListModel.Time, size: FolderListModel.Size, type: FolderListModel.Type })[Store.settings.sortField] ?? FolderListModel.Name
        onStatusChanged: if (status === FolderListModel.Ready) resync.restart()
        onCountChanged: resync.restart()
        onDataChanged: resync.restart()
        onModelReset: resync.restart()             // a new folder with the same number of files sends no count change
        onRowsInserted: resync.restart()
        onRowsRemoved: resync.restart()
        onFolderChanged: resync.restart()
    }
    Timer { id: resync; interval: 40; onTriggered: bw.sync() }
    Timer { id: staleRetry; interval: 150; onTriggered: bw.sync() }
    // the folder loader sometimes ignores a change made while it is still busy (fast clicking): it then sits on the old folder
    // and the list stays empty. Watch for that and point it at the right folder again.
    readonly property bool loaderBehind: !virt && !hashy && !!here && decodeURIComponent(String(dir.folder)) !== "file://" + here
    Timer { id: folderDog; interval: 200; repeat: true; running: bw.loaderBehind
        onTriggered: { dir.folder = Store.url(bw.here); dir.folder = Qt.binding(() => bw.virt || bw.hashy ? "" : Store.url(bw.here)); resync.restart(); } }
    // Qt's folder loader can't open a path with "#" in it (it reads the rest as a web-page anchor), so Burrow's helper lists those
    readonly property bool hashy: !virt && here.indexOf("#") >= 0
    property int hashTicket: 0
    function loadHashy() {
        let at0 = here, t = ++hashTicket;
        Store.call(["ls", here, hidden ? "1" : "0"], r => {
            if (t !== bw.hashTicket || bw.here !== at0 || !bw.hashy || (bw.deep && bw.query)) return;
            if (!r.ok) { bw.fill([], true); return; }
            let q = bw.query.toLowerCase(), S = Store.settings, list = [];
            for (let e of r.items) {
                if (q && e.n.toLowerCase().indexOf(q) < 0) continue;
                if (bw.picking && !bw.allowed(e.n, e.d)) continue;
                list.push({ name: e.n, path: (at0 === "/" ? "" : at0) + "/" + e.n, dir: e.d, size: e.s, mod: e.m, note: "" });
            }
            let ext = n => { let i = n.lastIndexOf("."); return i > 0 ? n.slice(i + 1).toLowerCase() : ""; };
            let by = { time: (a, b) => b.mod - a.mod, size: (a, b) => b.size - a.size, type: (a, b) => ext(a.name).localeCompare(ext(b.name)) }[S.sortField];
            list.sort((a, b) => {
                if (S.foldersFirst && a.dir !== b.dir) return a.dir ? -1 : 1;
                let c = (by ? by(a, b) : 0) || a.name.toLowerCase().localeCompare(b.name.toLowerCase());
                return S.sortReversed ? -c : c;
            });
            bw.fill(list, true);
            if (bw.firstFill) { bw.firstFill = false; bw.chatter(); }
        });
    }
    Timer { interval: 2500; repeat: true; running: bw.hashy && bw.visible; onTriggered: bw.loadHashy() }
    Connections { target: Store; function onSettingsChanged() { if (bw.hashy) bw.loadHashy(); } }      // sort order, hidden files      // no folder watcher there: look again now and then
    property int staleTries: 0
    property bool firstFill: true
    function sync() {
        if (virt || (deep && query)) return;
        if (hashy) { loadHashy(); return; }
        let stale = false, q = query.toLowerCase(), list = [], inside = here === "/" ? "/" : here + "/";
        for (let i = 0; i < dir.count; i++) {
            let n = dir.get(i, "fileName"), fp = String(dir.get(i, "filePath"));
            if (fp !== inside + n) { stale = true; continue; }          // a row from the folder we just left: never show it here (in Trash it could be deleted for good)
            if (q && n.toLowerCase().indexOf(q) < 0) continue;
            if (picking && !allowed(n, dir.get(i, "fileIsDir"))) continue;
            let m = dir.get(i, "fileModified");
            list.push({ name: n, path: dir.get(i, "filePath"), dir: dir.get(i, "fileIsDir"), size: dir.get(i, "fileSize"), mod: m ? m.getTime() : 0,
                        note: inTrash && trashFrom[n] ? "from " + Store.dir(trashFrom[n]) : "" });
        }
        if (stale || String(dir.folder) !== String(Store.url(here)) && dir.status !== FolderListModel.Ready) {
            // the loader is still on the old folder: keep what's shown, look again soon, and after a while make it reload
            if (++staleTries % 6 === 0) { dir.folder = ""; dir.folder = Qt.binding(() => bw.virt ? "" : Store.url(bw.here)); }
            staleRetry.restart();
            if (!list.length) return;
        }
        staleTries = 0;
        fill(list, true);
        if (firstFill) { firstFill = false; chatter(); }
    }
    function fill(list, keepScroll) {
        let same = items.count === list.length;
        for (let i = 0; same && i < list.length; i++) if (items.get(i).path !== list[i].path) same = false;
        if (same) { for (let i = 0; i < list.length; i++) items.set(i, list[i]); }
        else { let y = files.contentY; items.clear(); items.append(list); if (keepScroll) files.contentY = Math.max(0, Math.min(y, files.contentHeight - files.height)); }
        if (cur >= items.count) cur = items.count - 1;
        if (pendingSel.length) {
            let s = {}, first = -1;
            for (let i = 0; i < items.count; i++) if (pendingSel.indexOf(items.get(i).path) >= 0) { s[items.get(i).path] = true; if (first < 0) first = i; }
            if (first >= 0) { sel = s; cur = first; anchorI = first; files.positionViewAtIndex(first, GridView.Contain); pendingSel = []; }
        } else {
            let s = {}, ch = false, have = {};
            for (let i = 0; i < items.count; i++) have[items.get(i).path] = true;
            for (let k in sel) { if (have[k]) s[k] = true; else ch = true; }
            if (ch) sel = s;
        }
    }
    function item(i) { return i >= 0 && i < items.count ? items.get(i) : null; }

    // ---------- moving around
    function go(p, keep) {
        if (!p) return;
        if (p.startsWith("~")) p = home + p.slice(1);
        let v = p.startsWith("recent://") || p.startsWith("tag://") ? p : "";
        if (!v) p = p.replace(/\/+$/, "") || "/";
        if (p === at && !query) { refresh(); return; }
        if (!keep) { past = past.concat([at]).slice(-50); ahead = []; }
        if (!v && at && p !== at) Store.sfx(p.startsWith(at + "/") ? "dig" : "up");
        stopSearch(); query = ""; search.text = ""; deep = false;
        sel = {}; cur = -1; anchorI = -1; firstFill = true;
        virt = v;
        if (!v) { here = p; Store.remember(p); }
        items.clear(); files.contentY = 0;
        hop.restart(); dfProc.running = false; dfProc.running = true;
        if (v) loadVirt();
        else if (here === Store.trash) loadTrash();
        else resync.restart();          // the loader may already be on this folder (fast jumping back): then it sends nothing, so redraw anyway
        saveTab();
    }
    function back() { if (!past.length) return; ahead = [at].concat(ahead); let p = past[past.length - 1]; past = past.slice(0, -1); go(p, true); }
    function forward() { if (!ahead.length) return; past = past.concat([at]); let p = ahead[0]; ahead = ahead.slice(1); go(p, true); }
    function up() { if (virt) { go(here); return; } if (here === "/") return; let from = here; go(Store.dir(here)); pendingSel = [from]; }
    function refresh() {
        if (virt) { loadVirt(); return; }
        if (deep && query) { runSearch(); return; }
        if (inTrash) loadTrash();
        if (hashy) loadHashy();
        let f = dir.folder; dir.folder = ""; dir.folder = f;
        Store.call(["drives"], r => { if (r.ok) Store.drives = r.drives; });
    }
    function loadVirt() {
        let v = virt;
        if (v === "recent://") Store.call(["recent"], r => { if (r.ok && bw.virt === v) { bw.fill(r.items.map(bw.fromEntry)); bw.chatter(); } });
        else {
            let n = v.slice(6), ps = Object.keys(Store.tagged).filter(p => Store.tagged[p].indexOf(n) >= 0);
            if (!ps.length) { fill([]); chatter(); return; }
            Store.call(["stat", ...ps], r => { if (r.ok && bw.virt === v) { bw.fill(r.items.map(bw.fromEntry)); bw.chatter(); } });
        }
    }
    function fromEntry(e) { return { name: Store.base(e.p), path: e.p, dir: e.d, size: e.s, mod: e.m, note: "in " + Store.dir(e.p).replace(bw.home, "~") }; }
    function loadTrash() { Store.call(["trashlist"], r => { if (r.ok) { let m = {}; for (let x of r.items) m[x.name] = x.orig; bw.trashFrom = m; bw.sync(); } }); }

    // search: this folder right away; every folder below (and inside files) when "deep" is on
    property var searchProc: null
    function stopSearch() { if (searchProc) { searchProc.signal(15); searchProc = null; } }
    function runSearch() {
        stopSearch();
        if (!(deep && query)) { sync(); return; }
        items.clear(); sel = {}; cur = -1;
        let q = query, found = 0;
        say("sniff sniff... digging for “" + q + "”", "awake");
        searchProc = Store.call(["search", here, q, hidden ? "1" : "0", inside ? "1" : "0"], r => {
            if (bw.query !== q) return;
            bw.searchProc = null;
            bw.say(found ? "found " + Store.things(found) + (r.more ? " (stopped at 3000)" : "") : "sniff sniff... nothing smells like “" + q + "”", found ? "happy" : "awake");
        }, l => { if (l.found && bw.query === q) { found += l.found.length; items.append(l.found.filter(x => bw.allowed(Store.base(x.p), x.d)).map(bw.fromEntry)); } });
    }
    Timer { id: searchSoon; interval: 300; onTriggered: bw.runSearch() }
    onQueryChanged: { if (deep && query) searchSoon.restart(); else { stopSearch(); sync(); if (query) chatter(); } }
    onDeepChanged: { if (query) { if (deep) runSearch(); else { stopSearch(); items.clear(); sync(); } } }
    onInsideChanged: if (deep && query) runSearch()

    // ---------- tabs
    function saveTab() { let t = tabs.slice(), c = []; if (!query) for (let i = 0; i < items.count; i++) c.push(Object.assign({}, items.get(i)));
        t[tab] = { here: here, virt: virt, past: past, ahead: ahead, cache: c }; tabs = t; }
    function loadTab(i) {
        let t = tabs[i]; tab = i;
        stopSearch(); query = ""; search.text = ""; deep = false; sel = {}; cur = -1; firstFill = true;
        past = t.past; ahead = t.ahead; virt = t.virt; here = t.here; items.clear(); staleTries = 0;
        if (t.cache && t.cache.length) items.append(t.cache);          // last known files, so the tab is never blank while it reloads
        if (virt) loadVirt(); else if (here === Store.trash) loadTrash(); else resync.restart();
        dfProc.running = false; dfProc.running = true;
    }
    function newTab(p, background) {
        saveTab();
        let v = p.startsWith("recent://") || p.startsWith("tag://");
        tabs = tabs.concat([{ here: v ? here : p, virt: v ? p : "", past: [], ahead: [] }]);
        if (!background) loadTab(tabs.length - 1);
        else say("opened “" + (v ? p.replace(/^\w+:\/\//, "") : Store.base(p)) + "” in a new tab");
    }
    function closeTab(i) {
        if (tabs.length === 1) { closeMe(); return; }
        if (i === tab) saveTab();
        Store.closedTabs = Store.closedTabs.concat([tabs[i]]).slice(-20);
        let t = tabs.slice(); t.splice(i, 1); tabs = t;
        if (i === tab) loadTab(Math.min(i, tabs.length - 1)); else if (i < tab) tab--;
    }
    function reopenTab() {
        if (!Store.closedTabs.length) return;
        let t = Store.closedTabs[Store.closedTabs.length - 1]; Store.closedTabs = Store.closedTabs.slice(0, -1);
        saveTab(); tabs = tabs.concat([t]); loadTab(tabs.length - 1);
    }
    function switchTab(i) { if (i === tab || i < 0 || i >= tabs.length) return; saveTab(); loadTab(i); }

    // ---------- picking
    function selList() { return selItems().map(x => x.path); }
    function selItems() {
        let l = [], any = Object.keys(sel).length > 0;
        for (let i = 0; i < items.count; i++) { let it = items.get(i); if (any ? sel[it.path] : i === cur) l.push({ name: it.name, path: it.path, dir: it.dir, size: it.size }); }
        return l;
    }
    function pickOnly(i) { let it = item(i); if (!it) return; let s = {}; s[it.path] = true; sel = s; cur = i; anchorI = i; }
    function togglePick(i) { let it = item(i); if (!it) return; let s = Object.assign({}, sel); if (s[it.path]) delete s[it.path]; else s[it.path] = true; sel = s; cur = i; anchorI = i; }
    function pickRange(i) {
        if (anchorI < 0) { pickOnly(i); return; }
        let s = {};
        for (let k = Math.min(anchorI, i); k <= Math.max(anchorI, i); k++) s[items.get(k).path] = true;
        sel = s; cur = i;
    }
    function pickAll() { let s = {}; for (let i = 0; i < items.count; i++) s[items.get(i).path] = true; sel = s; say("picked all " + Store.things(items.count)); }
    function pickFlip() { let s = {}; for (let i = 0; i < items.count; i++) { let p = items.get(i).path; if (!sel[p]) s[p] = true; } sel = s; }
    function moveCur(i, shift) {
        if (!items.count) return;
        i = Math.max(0, Math.min(items.count - 1, i));
        if (shift) pickRange(i); else pickOnly(i);
        files.positionViewAtIndex(i, GridView.Contain);
    }
    readonly property int perRow: grid ? Math.max(1, Math.floor(files.width / cellBase)) : 1

    // ---------- opening
    function open(i) {
        let it = item(i); if (!it) return;
        if (picking) { pickOpen(it); return; }
        let picked = selItems();
        if (picked.length > 1 && picked.some(x => x.path === it.path)) {
            for (let x of picked.filter(x => !x.dir).slice(0, 12)) openPath(x.path, false);
            let ds = picked.filter(x => x.dir);
            for (let k = 0; k < ds.length && k < 8; k++) newTab(ds[k].path, true);
            return;
        }
        openPath(it.path, it.dir);
    }
    function openPath(p, isDir) {
        if (isDir) { go(p); return; }
        if (picking) { pickOpen({ path: p, name: Store.base(p), dir: false }); return; }
        if (inTrash) { say("things in the Trash can't open. put it back first!", "awake"); return; }
        let app = Store.fileApps[p];
        if (!app && /\.(zip|7z|rar|tar|tgz|tar\.(gz|xz|zst|bz2))$/i.test(p)) {          // a packed file: unpack it into a new folder next to it
            if (Store.jobs.some(j => j.args[0] === "extract" && j.args[1] === p && (j.state === "run" || j.state === "wait"))) return;
            say("unpacking " + Store.base(p) + "!", "happy"); hop.restart();
            unpack(p, "-"); return;
        }
        say("opening " + Store.base(p) + "!", "happy"); hop.restart();
        if (app) Quickshell.execDetached(["gtk-launch", app.replace(/\.desktop$/, ""), p]);
        else if (/\.md$/i.test(p)) Quickshell.execDetached(["sh", "-c", noteSh, "sh", p, "obsidian://open?path=" + encodeURIComponent(p)]);
        else Quickshell.execDetached(["xdg-open", p]);
    }
    // a note inside an Obsidian vault opens there; Obsidian can't open other .md files, so those get the normal text app
    readonly property string noteSh: 'd=$1; while [ "$d" != / ] && [ -n "$d" ]; do d=$(dirname "$d"); [ -d "$d/.obsidian" ] && exec xdg-open "$2"; done; exec xdg-open "$1"'
    function openWithAsk(p) { let l = p ? [p] : selItems().filter(x => !x.dir).map(x => x.path); if (l.length) withDlg.show(l); }
    function terminal(p) { Quickshell.execDetached(["sh", "-c", (Store.settings.terminal || "kitty --directory") + ' "$1"', "sh", p]); say("a terminal, right here", "happy"); }
    function copyText(t) { Quickshell.execDetached(["wl-copy", "--", t]); }
    function showIn(p) { go(Store.dir(p)); pendingSel = [p]; }

    // ---------- picking a file for another app ("choose a file" / "save as" windows)
    property var pick: null                    // { id, out, title, app, mode: open|save|folder|savefiles, multiple, accept, filters, filter, folder, name, files }
    readonly property bool picking: pick !== null
    property int pickFilter: -1
    property bool answered: false
    signal answer(var res)
    onPickChanged: if (pick) {
        pickFilter = pick.filter >= 0 ? pick.filter : (pick.filters && pick.filters.length ? 0 : -1);
        let start = pick.folder || Store.pickDirs[pick.app] || home;
        go(start, true); past = [];
        saveName.text = pick.name || "";
        Qt.callLater(() => { if (pick && pick.mode === "save") { saveName.input.forceActiveFocus(); let d = saveName.text.lastIndexOf("."); saveName.input.select(0, d > 0 ? d : saveName.text.length); } });
        say(pick.mode === "save" ? "where should I keep it?" : pick.mode === "folder" || pick.mode === "savefiles" ? "pick a folder" + (pick.app ? " for " + appName : "") + "!"
            : "pick " + (pick.multiple ? "files" : "a file") + (pick.app ? " for " + appName : "") + "!", "happy");
    }
    readonly property string appName: pick && pick.app ? pick.app.replace(/\.desktop$/, "").split(".").pop() : ""
    onPickFilterChanged: if (picking) { items.clear(); sync(); if (deep && query) runSearch(); }
    function globRe(g) { return new RegExp("^" + g.replace(/[.+^${}()|\\]/g, "\\$&").replace(/\*/g, ".*").replace(/\?/g, ".") + "$", "i"); }
    readonly property var mimeExt: ({ "image/png": "png", "image/jpeg": "jpg jpeg jpe", "image/gif": "gif", "image/webp": "webp", "image/svg+xml": "svg svgz", "image/bmp": "bmp",
        "image/avif": "avif", "image/heic": "heic", "application/pdf": "pdf", "text/plain": "txt text log md", "text/csv": "csv", "text/html": "html htm", "application/json": "json",
        "application/zip": "zip", "application/x-7z-compressed": "7z", "video/mp4": "mp4 m4v", "video/webm": "webm", "video/x-matroska": "mkv", "audio/mpeg": "mp3",
        "audio/ogg": "ogg oga opus", "audio/flac": "flac", "audio/wav": "wav", "audio/x-wav": "wav", "application/msword": "doc",
        "application/vnd.openxmlformats-officedocument.wordprocessingml.document": "docx", "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet": "xlsx",
        "application/vnd.openxmlformats-officedocument.presentationml.presentation": "pptx", "application/vnd.ms-excel": "xls", "application/x-iso9660-image": "iso" })
    function mimeOk(m, n) {
        if (m === "*/*" || m === "application/octet-stream") return true;
        let e = n.indexOf(".") > 0 ? n.split(".").pop().toLowerCase() : "", major = m.split("/")[0], sub = m.split("/")[1] || "", k = kindOf(n, false);
        if (sub === "*") return (major === "image" && k === "image") || (major === "audio" && k === "audio") || (major === "video" && k === "video") || (major === "text" && (k === "text" || k === "code"));
        if (mimeExt[m]) return (" " + mimeExt[m] + " ").indexOf(" " + e + " ") >= 0;
        return e !== "" && (sub === e || sub.endsWith("-" + e) || sub.endsWith("+" + e) || sub.endsWith("." + e));
    }
    function allowed(n, d) {
        if (!picking) return true;
        if (pick.mode === "folder" || pick.mode === "savefiles") return d;
        if (d) return true;
        let f = pick.filters ? pick.filters[pickFilter] : null;
        if (!f || (!f.globs.length && !f.mimes.length)) return true;
        return f.globs.some(g => globRe(g).test(n)) || f.mimes.some(m => mimeOk(m, n));
    }
    function pickOpen(it) {
        if (it.dir) { go(it.path); return; }
        if (pick.mode === "save") { saveName.text = it.name; pickAccept(); return; }
        if (pick.mode === "open") pickAccept(it.path);
    }
    function pickAccept(one) {
        let m = pick.mode;
        if (m === "open") {
            let fl = one ? [one] : selItems().filter(x => !x.dir).map(x => x.path);
            if (!fl.length) { let it = item(cur); if (it && it.dir) go(it.path); else say("pick a file first", "awake"); return; }
            pickDone(pick.multiple ? fl : fl.slice(0, 1));
        } else if (m === "folder") {
            let ds = selItems().filter(x => x.dir).map(x => x.path);
            pickDone(ds.length ? (pick.multiple ? ds : ds.slice(0, 1)) : [here]);
        } else if (m === "savefiles") {
            if (!canMake) { say("pick a real folder", "awake"); return; }
            pickDone(pick.files.map(f => here + "/" + f));
        } else {
            let n = saveName.text.trim();
            if (!n) { say("give it a name first", "awake"); saveName.input.forceActiveFocus(); return; }
            let p = n.startsWith("/") ? n : n.startsWith("~/") ? home + n.slice(1) : here + "/" + n;
            if (!canMake && !n.startsWith("/")) { say("pick a real folder to save in", "awake"); return; }
            let clash = false;
            for (let i = 0; i < dir.count && !clash; i++) clash = dir.get(i, "filePath") === p;
            if (clash) confirm.show({ title: "replace it?", art: "ghost", danger: true, ok: "replace", body: "“" + Store.base(p) + "” is already here. Saving will replace it.", onOk: () => bw.pickDone([p]) });
            else pickDone([p]);
        }
    }
    function pickDone(paths) {
        if (answered) return;
        answered = true;
        if (pick.app && !virt) Store.setPickDir(pick.app, here);
        answer({ ok: true, paths: paths, filter: pickFilter });
    }
    function pickCancel() { if (answered) return; answered = true; answer({ ok: false }); }

    // ---------- changing things
    function trashPicked(forever) {
        let l = selList(); if (!l.length) return;
        if (!inTrash && !forever) Store.sfx("trash");
        let what = l.length === 1 ? "“" + Store.base(l[0]) + "”" : Store.things(l.length);
        if (inTrash && !forever) l = l.filter(p => p.startsWith(Store.trash + "/"));
        if (!l.length) return;
        if (inTrash || forever) {
            let go2 = () => Store.forever(l);
            if (Store.settings.confirmDelete) confirm.show({ title: "delete for good?", art: "ghost", danger: true, ok: "delete " + (l.length === 1 ? "it" : "them"),
                body: what + " will be gone forever. This can't be undone.", onOk: go2 });
            else go2();
            return;
        }
        let go1 = () => Store.toTrash(l);
        if (Store.settings.confirmTrash) confirm.show({ title: "move to Trash?", art: "ghost", ok: "yes", body: what + " will go to the Trash. You can put it back.", onOk: go1 });
        else go1();
    }
    function renameAsk() {
        let l = selList(); if (!l.length || virt === "recent://") return;
        if (l.length > 1) { batch.show(l); return; }
        let p = l[0];
        ask.show({ title: "rename", art: "chameleon", text: Store.base(p), select: "base", ok: "rename",
                   onOk: t => { if (t !== Store.base(p)) Store.rename([[p, Store.dir(p) + "/" + t]]); } });
    }
    function newFolderAsk() {
        if (!canMake) return;
        let d = here;
        ask.show({ title: "dig a new tunnel", art: "mole", text: "New folder", ok: "dig", onOk: t => Store.make("mkdir", d + "/" + t) });
    }
    function newFileAsk() {
        if (!canMake) return;
        let d = here;
        ask.show({ title: "make a new file", art: "chick", text: "new file.txt", select: "base", ok: "make", onOk: t => Store.make("touch", d + "/" + t) });
    }
    function compressAsk(ext) {
        let l = selList(); if (!l.length) return;
        let d = Store.dir(l[0]), nm = l.length === 1 ? Store.base(l[0]).replace(/\.[^.\/]+$/, "") : "Archive";
        if (l.some(p => Store.dir(p) !== d)) { say("I can only pack things from the same folder", "awake"); return; }
        ask.show({ title: "pack into a " + ext, art: "chest", text: nm + ext, select: "base", ok: "pack", onOk: t => Store.compress(d + "/" + t, l) });
    }
    function isArchive(n) { return /\.(zip|tar|tar\.gz|tgz|tar\.xz|tar\.zst|tar\.bz2|7z|rar|gz|xz|zst|bz2|iso)$/i.test(n); }
    function extractTo(p) {
        let stem = Store.base(p).replace(/\.(tar\.gz|tar\.xz|tar\.zst|tar\.bz2|tgz|zip|7z|rar|tar|gz|xz|zst|bz2|iso)$/i, "");
        ask.show({ title: "unpack to...", art: "chest", text: Store.dir(p) + "/" + stem, path: true, ok: "unpack", note: "Type the folder to unpack into. It's made if it isn't there.",
                   onOk: t => unpack(p, t.startsWith("~") ? home + t.slice(1) : t) });
    }
    // unpack, asking for a password when the archive has one. Several locked ones ask one after another.
    property var locked: []
    function unpack(p, dest, pw) { Store.extract(p, dest, wrong => { locked = locked.concat([{ p: p, dest: dest, wrong: wrong }]); askLocked(); }, pw); }
    function askLocked() {
        if (!locked.length || dialogUp) return;
        let l = locked[0]; locked = locked.slice(1);
        ask.show({ title: "unlock “" + Store.base(l.p) + "”", art: "dragon", secret: true, hint: "its password", ok: "unpack",
                   note: l.wrong ? "That password didn't open it. Try again?" : "This one is locked. Type its password to unpack it.",
                   onOk: pw => unpack(l.p, l.dest, pw) });
    }
    onDialogUpChanged: if (!dialogUp) Qt.callLater(askLocked)
    function newTagAsk(paths) {
        ask.show({ title: "a new tag", art: "bunny", text: "", hint: "tag name", ok: "make it", swatches: true,
                   onOk: (t, c) => { Store.addTag(t, c); if (paths.length) Store.toggleTag(paths, t); } });
    }
    function paste(into) {
        if (!into && !canMake) { say("I can only paste into a folder", "awake"); return; }
        Store.paste(into || here);
    }
    function pathsOf(d) { return (d.urls || []).map(u => String(u)).filter(u => u.startsWith("file://")).map(u => decodeURIComponent(u.slice(7))); }
    function dropInto(dest, d) {
        let ps = pathsOf(d).filter(p => p !== dest);
        if (!ps.length) { say("I can only carry files", "awake"); return; }
        let a = d.proposedAction;
        if (a === Qt.CopyAction) Store.copy(dest, ps);
        else if (a === Qt.LinkAction) Store.link(dest, ps);
        else Store.move(dest, ps);
        d.accept(a === Qt.CopyAction || a === Qt.LinkAction ? a : Qt.MoveAction);
    }
    function dropTrash(d) { let ps = pathsOf(d); if (ps.length) { Store.toTrash(ps); d.accept(Qt.MoveAction); } }
    function dropTag(n, d) { let ps = pathsOf(d); if (ps.length) { Store.toggleTag(ps.filter(p => Store.tagsOf(p).indexOf(n) < 0), n); say("tagged " + Store.things(ps.length) + " “" + n + "”", "happy"); d.accept(Qt.LinkAction); } }

    // drives
    function goRoot(r) {
        if (r.connect) { netDlg.show(null); return; }
        if (r.server && !r.on2) { netConnect(r.server, null); return; }
        if (r.drive && !r.drive.mp) { mountDrive(r.drive); return; }
        if (r.p) go(r.p);
    }
    // network drives (rclone)
    function netConnect(s, pw) {
        if (!Store.hasRclone) { say("network drives need rclone installed", "awake"); return; }
        if (pw === null && s.ask) { netDlg.show(s); return; }
        say("knocking on " + s.host + "'s door...", "awake");
        Store.call(["netmount", JSON.stringify(s)], r => {
            if (r.ok) { bw.say(s.name + " is open!", "happy"); bw.go(r.mp); }
            else { bw.say("couldn't reach " + s.name + ": " + r.err, "awake"); if (!pw) netDlg.show(s, r.err); }
            Store.call(["netlist"], x => { if (x.ok) Store.netMounts = x.mounts; });
        }, null, pw || "");
    }
    function netOff(mp) {
        if (!mp) return;
        if (here === mp || here.startsWith(mp + "/")) go(home);
        Store.call(["netumount", mp], r => {
            bw.say(r.ok ? Store.base(mp) + " is closed" : "couldn't close it: " + r.err, r.ok ? "happy" : "awake");
            Store.call(["netlist"], x => { if (x.ok) Store.netMounts = x.mounts; });
        });
    }
    function mountDrive(d) {
        if (d.locked) {
            ask.show({ title: "unlock “" + d.label + "”", art: "dragon", secret: true, hint: "the drive's password", ok: "unlock", note: "This drive is locked. Its own password opens it, then the dragon asks for yours.",
                       onOk: pw => { bw.say("unlocking " + d.label + "...", "awake"); Store.call(["unlock", d.dev], r => bw.mounted(r, d), null, pw); } });
            return;
        }
        say(d.removable && Store.driveHelper ? "opening " + d.label + "..." : "asking the dragon to open " + d.label + "...", "awake");
        Store.call(["mount", d.dev], r => mounted(r, d));
    }
    function mounted(r, d) {
        if (r.ok) { say(d.label + " is open!", "happy"); go(r.mp); }
        else say("couldn't open " + d.label + ": " + r.err, "awake");
        Store.call(["drives"], x => { if (x.ok) Store.drives = x.drives; });
    }
    function unmount(d, eject) {
        if (here === d.mp || here.startsWith(d.mp + "/")) go(home);
        say((eject ? "ejecting " : "closing ") + d.label + "...", "awake");
        Store.call([eject ? "eject" : "unmount", d.dev], r => {
            bw.say(r.ok ? (eject ? "you can unplug " + d.label + " now" : d.label + " is closed") : "couldn't: " + r.err, r.ok ? "happy" : "awake");
            Store.call(["drives"], x => { if (x.ok) Store.drives = x.drives; });
        });
    }

    // ---------- the mole talks
    function say(t, m) { said = t; mood = m || "awake"; moodBack.restart(); lastTalk = Date.now(); }
    Timer { id: moodBack; interval: 3200; onTriggered: bw.mood = items.count === 0 && !bw.query ? "sleepy" : "awake" }
    function chatter() {
        let n = items.count, dirs = 0;
        for (let i = 0; i < n; i++) if (items.get(i).dir) dirs++;
        let tun = d => d === 1 ? "1 tunnel" : d + " tunnels";
        if (virt === "recent://") { say(n ? "here's what you opened lately" : "you haven't opened anything lately", n ? "happy" : "sleepy"); return; }
        if (virt) { say(n ? Store.things(n) + " tagged “" + virt.slice(6) + "”" : "nothing has the “" + virt.slice(6) + "” tag yet. drop files on it!", n ? "happy" : "sleepy"); return; }
        if (query) { say(n ? "sniff sniff... " + Store.things(n) + " here. Enter digs deeper" : "nothing here smells like “" + query + "”. Enter digs deeper", n ? "happy" : "awake"); return; }
        if (inTrash) { say(n ? Store.things(n) + " in the Trash" : "the Trash is empty and clean", n ? "awake" : "happy"); return; }
        if (!greeted && !picking) {                       // the first words when the window opens: hello, then the folder
            greeted = true; say(Talk.hello(new Date()), "happy"); hop.restart();
            helloNext.restart(); return;
        }
        let kinds = { image: 0, audio: 0, video: 0, text: 0, code: 0, archive: 0, document: 0 };
        for (let i = 0; i < n; i++) {
            let it = items.get(i); if (it.dir) continue;
            let k = kindOf(it.name, false);
            if (k === "pdf" || k === "text") kinds.document++;
            if (kinds[k] !== undefined) kinds[k]++;
        }
        let r = Talk.folder({ name: Store.base(here) || "/", here: here, home: home, n: n, dirs: dirs, files: n - dirs, kinds: kinds });
        let dd = Store.due[here];
        if (dd) { let left = Store.daysLeft(dd); r = [Store.base(here) + " " + Store.dueWords(left) + (left <= 1 ? "! you've got this" : ". keep going!"), left <= 1 ? "awake" : "happy"]; }
        say(r[0], r[1]);
    }
    property bool greeted: false
    Timer { id: helloNext; interval: 2600; onTriggered: { bw.chatter(); nagNext.restart(); } }
    Timer { id: nagNext; interval: 3400; onTriggered: bw.dueNag() }
    // ---- the mole thinks out loud when nothing happens for a while (only while the window is on screen)
    property real lastTalk: Date.now()
    readonly property bool onScreen: Window.window !== null && Window.window.visible
    onOnScreenChanged: if (!onScreen) greeted = false
    Timer {
        running: bw.onScreen && !bw.working && !bw.dialogUp; repeat: true; interval: 20000
        onTriggered: if (Date.now() - bw.lastTalk > 75000 + Math.random() * 60000) { let r = Talk.idle(new Date()); bw.say(r[0], r[1]); }
    }
    function poke() { napping = false; Store.sfx("pop"); if (Math.random() < 0.3 && dueNag()) return; let r = Talk.poke(); say(r[0], r[1]); hop.restart(); }
    Connections {
        target: Store
        function onNews(t, m, canUndo) { bw.say(t + (canUndo ? "  (Ctrl+Z undoes it)" : ""), m); hop.restart(); }
        function onChanged(paths) { bw.pendingSel = paths.filter(p => Store.dir(p) === bw.here); if (bw.inTrash) bw.loadTrash(); else if (bw.virt) bw.loadVirt(); }
    }
    readonly property bool working: Store.jobs.some(j => j.state === "run")

    // ---------- deadlines: a due date on a folder or file shows a little calendar, and the mole reminds you
    function parseDay(t) {
        t = t.trim().toLowerCase();
        let now = new Date(), d = null, m;
        let ymd = x => x.getFullYear() + "-" + String(x.getMonth() + 1).padStart(2, "0") + "-" + String(x.getDate()).padStart(2, "0");
        let days = ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"];
        let months = ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"];
        if (t === "today") d = now;
        else if (t === "tomorrow") d = new Date(now.getTime() + 86400000);
        else if ((m = t.match(/^(?:in\s+)?(\d+)\s*(d|day|days|w|week|weeks)?$/))) d = new Date(now.getTime() + Number(m[1]) * (m[2] && m[2][0] === "w" ? 7 : 1) * 86400000);
        else if ((m = t.match(/^(\d{4})-(\d{1,2})-(\d{1,2})$/))) d = new Date(Number(m[1]), Number(m[2]) - 1, Number(m[3]));
        else if ((m = t.match(/^(\d{1,2})[\/.\-](\d{1,2})(?:[\/.\-](\d{2,4}))?$/))) {          // 20/12 or 20/12/2026 (day first)
            let y = m[3] ? (m[3].length === 2 ? 2000 + Number(m[3]) : Number(m[3])) : now.getFullYear();
            d = new Date(y, Number(m[2]) - 1, Number(m[1]));
            if (!m[3] && d < new Date(now.getFullYear(), now.getMonth(), now.getDate())) d.setFullYear(y + 1);
        } else if ((m = t.match(/^(\d{1,2})\s+([a-z]{3})[a-z]*$/)) && months.indexOf(m[2]) >= 0) {   // 20 dec
            d = new Date(now.getFullYear(), months.indexOf(m[2]), Number(m[1]));
            if (d < new Date(now.getFullYear(), now.getMonth(), now.getDate())) d.setFullYear(now.getFullYear() + 1);
        } else {
            let k = days.findIndex(x => x.startsWith(t.replace(/^next\s+/, "")) && t.replace(/^next\s+/, "").length >= 3);
            if (k >= 0) { let add = (k - now.getDay() + 7) % 7 || 7; d = new Date(now.getTime() + add * 86400000); }
        }
        return d && !isNaN(d) ? ymd(d) : "";
    }
    function dueAsk(paths) {
        let old = Store.due[paths[0]] || "";
        ask.show({ title: "when is it due?", art: "owl", text: old, path: true, ok: "set",
                   hint: "20/12, 2026-12-20, friday, tomorrow, 3 days...",
                   note: "I'll put a little calendar on it and remind you when it's close.",
                   onOk: t => {
                       let d = bw.parseDay(t);
                       if (!d) { bw.say("I couldn't read that date. try 20/12 or friday", "awake"); return; }
                       Store.setDue(paths, d);
                       let left = Store.daysLeft(d);
                       bw.say((paths.length === 1 ? Store.base(paths[0]) : Store.things(paths.length)) + " " + Store.dueWords(left) + ". I'll remember!", "happy");
                   } });
    }
    function dueNag() {
        let l = Store.dueSoon().filter(x => x.left <= 3);
        if (!l.length) return false;
        let x = l[0], late = x.left < 0;
        say((late ? "uh oh: " : x.left === 0 ? "don't forget: " : "psst: ") + Store.base(x.p) + " " + Store.dueWords(x.left) + (late ? "!" : x.left <= 1 ? "!!" : "!")
            + (l.length > 1 ? " (+" + (l.length - 1) + " more)" : ""), late || x.left <= 1 ? "awake" : "happy");
        hop.restart();
        return true;
    }

    // ---------- packing for handing in: one zip with a clean name, picked so it can be dragged into an upload page
    function handInAsk() {
        let its = selItems(); if (!its.length) return;
        let t = new Date(), day = t.getFullYear() + "-" + String(t.getMonth() + 1).padStart(2, "0") + "-" + String(t.getDate()).padStart(2, "0");
        let stem = its.length === 1 ? its[0].name.replace(/\.[^.]+$/, "") : Store.base(here);
        let name = stem.replace(/[^\w\-]+/g, "_").replace(/_+/g, "_").replace(/^_|_$/g, "") + "_" + day + ".zip";
        let l = its.map(x => x.path), dest = here;
        ask.show({ title: "pack for handing in", art: "chick", text: name, select: "base", ok: "pack it",
                   note: "One .zip with a tidy name. I'll pick it when it's ready, so you can drag it straight into the upload page.",
                   onOk: n => {
                       if (!/\.zip$/i.test(n)) n += ".zip";
                       Store.job(["compress", dest + "/" + n, ...l], { title: "packing " + n,
                           say: r => "ready to hand in: “" + Store.base(r.made[0]) + "”. drag it to the upload page!",
                           done: r => { if (r.ok && r.made) { Store.sfx("ding"); Qt.callLater(() => { bw.refresh(); bw.pendingSel = r.made; }); } },
                           undo: r => ({ label: "compress", undo: [["trash", ...r.made]], redo: [["compress", dest + "/" + n, ...l]] }) });
                   } });
    }

    // ---------- tidy up: loose files go where they belong (Downloads → Pictures/Documents/... "From Downloads")
    property bool sweeping: false
    Timer { id: sweepStop; interval: 2400; onTriggered: bw.sweeping = false }
    function tidyAsk() {
        if (!canMake) return;
        let d = here;
        Store.call(["tidyplan", d], r => {
            if (!r.ok) { bw.say("couldn't look around: " + r.err, "awake"); return; }
            if (!r.plan.length) { bw.say(pickTalk(["already tidy! nothing to sweep", "spotless! no loose files here", "nothing to tidy, nice!"]), "happy"); return; }
            let groups = {};
            for (let x of r.plan) { let to = Store.dir(x[1]); groups[to] = (groups[to] || 0) + 1; }
            let lines = Object.keys(groups).map(g => "• " + Store.things(groups[g]) + " → " + (Store.dir(g) === d ? Store.base(g) + " (here)" : g.startsWith(bw.home + "/") ? "~" + g.slice(bw.home.length) : g)).join("\n");
            confirm.show({ title: "tidy up?", art: "hedgehog", ok: "sweep!",
                body: "I'll move " + Store.things(r.plan.length) + " into place:\n" + lines + "\nFolders and files I don't know stay put. Ctrl+Z puts everything back.",
                onOk: () => {
                    bw.sweeping = true; sweepStop.restart(); Store.sfx("sweep");
                    let pairs = r.plan.map(x => [x[0], x[1]]);
                    Store.job(["pairs", JSON.stringify(pairs)], { title: "tidying",
                        say: x => "swept " + Store.things(x.done.length) + " into place! *dusts paws*",
                        done: x => { if (x.done) Store.follow(x.done); },
                        undo: x => ({ label: "tidy", undo: [["pairs", JSON.stringify(x.done.map(y => [y[1], y[0]]))], ["rmempty", ...Array.from(new Set(x.done.map(y => Store.dir(y[1]))))]],
                                      redo: [["pairs", JSON.stringify(x.done)]] }) });
                } });
        });
    }
    function pickTalk(l) { return Talk.pick("misc", l); }

    // ---------- the sky follows the real sun (lat/lon from ~/.config/cute/place.json, private, only read here)
    property real lat: -999
    property real lon: 0
    property real elev: 30
    property int hourNow: new Date().getHours()
    FileView {
        path: Quickshell.env("HOME") + "/.config/cute/place.json"; printErrors: false
        onLoaded: try { let j = JSON.parse(text()); bw.lat = j.lat; bw.lon = j.lon; bw.sunTick(); } catch (e) {}
    }
    function sunElev(t) {
        let rad = Math.PI / 180, d = t.getTime() / 86400000 - 10957.5;
        let g = (357.529 + 0.98560028 * d) * rad, q = 280.459 + 0.98564736 * d;
        let Ls = (q + 1.915 * Math.sin(g) + 0.020 * Math.sin(2 * g)) * rad, ob = (23.439 - 0.00000036 * d) * rad;
        let ra = Math.atan2(Math.cos(ob) * Math.sin(Ls), Math.cos(Ls)), dec = Math.asin(Math.sin(ob) * Math.sin(Ls));
        let gmst = (18.697374558 + 24.06570982441908 * d) % 24, ha = (gmst * 15 + lon) * rad - ra, la = lat * rad;
        return Math.asin(Math.sin(la) * Math.sin(dec) + Math.cos(la) * Math.cos(dec) * Math.cos(ha)) / rad;
    }
    function sunTick() {
        let t = new Date(); hourNow = t.getHours();
        if (lat > -91) elev = sunElev(t);
        else { let h = t.getHours() + t.getMinutes() / 60; elev = h >= 6 && h < 18 ? 40 - Math.abs(12 - h) * 6 : h >= 5 && h < 19 ? 2 : -30; }
    }
    Timer { running: bw.onScreen; repeat: true; interval: 60000; triggeredOnStart: true; onTriggered: bw.sunTick() }
    readonly property string skyPhase: !Store.settings.sunSky ? "" : elev > 12 ? "day" : elev > 2 ? "golden" : elev > -6 ? "sunset" : "night"
    readonly property bool bedtime: Store.settings.sunSky && (hourNow >= 23 || hourNow < 5)
    property bool napping: false
    Timer { running: bw.bedtime && bw.onScreen; repeat: true; interval: 4000; onTriggered: bw.napping = !bw.working && Date.now() - bw.lastTalk > 12000 }
    onBedtimeChanged: if (!bedtime) napping = false

    // ---------- folder friends: now and then a folder's character pops up next to the molehill to say hi
    property string visitorArt: ""
    property color visitorBody: Cute.pink
    Timer {
        running: bw.onScreen && Store.settings.visitors && !bw.working && !bw.dialogUp && !bw.picking; repeat: true
        interval: 30000
        onTriggered: {
            if (bw.visitorArt || Date.now() - bw.lastTalk < 40000 || Math.random() > 0.35) return;
            let ks = Object.keys(Store.looks).filter(k => Store.looks[k].art && Store.looks[k].art !== "mole");
            if (!ks.length) return;
            let k = ks[Math.floor(Math.random() * ks.length)], lk = Store.looks[k];
            bw.visitorBody = lk.color || Cute.pink; bw.visitorArt = lk.art; Store.sfx("pop");
            let r = Talk.visit(lk.art, Store.base(k));
            bw.say(r[0], "happy"); visitTalk.line = r[1]; visitTalk.restart(); visitBye.restart();
        }
    }
    Timer { id: visitTalk; property string line: ""; interval: 3000; onTriggered: bw.say(line, "happy") }
    Timer { id: visitBye; interval: 7500; onTriggered: bw.visitorArt = "" }

    // ---------- copies finished: a ding
    onWorkingChanged: if (!working) Store.sfx("ding")

    // ---------- small helpers
    function kindOf(name, isDir) {
        if (isDir) return "folder";
        let e = (name.split(".").length > 1 ? name.split(".").pop() : "").toLowerCase();
        if (/^(png|jpe?g|gif|webp|bmp|svg|avif|heic|ico|tiff?|ai|psd|kra|xcf)$/.test(e)) return "image";
        if (/^(mp3|flac|ogg|opus|wav|m4a|aac|wma)$/.test(e)) return "audio";
        if (/^(mp4|mkv|mov|webm|avi|m4v)$/.test(e)) return "video";
        if (/^(zip|tar|gz|xz|zst|bz2|7z|rar|deb|rpm|iso)$/.test(e)) return "archive";
        if (e === "pdf") return "pdf";
        if (/^(py|js|ts|qml|sh|c|cpp|h|rs|go|java|lua|rb|php|html|css|json|toml|ya?ml|xml|kt|swift|frag|vert)$/.test(e)) return "code";
        if (/^(txt|md|doc|docx|odt|rtf|csv|xls|xlsx|ods|ppt|pptx|odp|log|ini|conf)$/.test(e)) return "text";
        if (/^(appimage|exe|desktop|bin|run)$/.test(e)) return "app";
        return "file";
    }
    function sizeOf(b) { return Store.sizeOf(b); }
    function whenOf(ms) {
        if (!ms) return "";
        let d = new Date(ms);
        if (!Store.settings.relativeDates) return Qt.formatDateTime(d, "d MMM yyyy HH:mm");
        let now = new Date(), days = Math.floor((new Date(now.getFullYear(), now.getMonth(), now.getDate()) - new Date(d.getFullYear(), d.getMonth(), d.getDate())) / 86400000);
        if (days <= 0) return "today " + Qt.formatTime(d, "HH:mm");
        if (days === 1) return "yesterday";
        if (days < 7) return days + " days ago";
        if (days < 30) return Math.floor(days / 7) + (days < 14 ? " week ago" : " weeks ago");
        return Qt.formatDate(d, "d MMM yyyy");
    }
    function g(cp) { return String.fromCodePoint(cp); }

    // ---------- menus
    FolderListModel { id: tpl; folder: Store.url(bw.home + "/Templates"); showDirs: false; showHidden: false }
    function templates() { let l = []; for (let i = 0; i < tpl.count; i++) l.push({ n: tpl.get(i, "fileName"), p: tpl.get(i, "filePath") }); return l; }
    function sortRows() {
        let f = Store.settings.sortField;
        return [
            { t: "name", check: f === "name", act: () => Store.set("sortField", "name") }, { t: "size", check: f === "size", act: () => Store.set("sortField", "size") },
            { t: "when it changed", check: f === "time", act: () => Store.set("sortField", "time") }, { t: "kind", check: f === "type", act: () => Store.set("sortField", "type") },
            { sep: true }, { t: "backwards", check: Store.settings.sortReversed, act: () => Store.set("sortReversed", !Store.settings.sortReversed) },
            { t: "folders first", check: Store.settings.foldersFirst, act: () => Store.set("foldersFirst", !Store.settings.foldersFirst) } ];
    }
    function tagRows(l) {
        return Store.tagNames.map(t => ({ t: t.n, dot: t.c, check: l.every(p => Store.tagsOf(p).indexOf(t.n) >= 0), act: () => Store.toggleTag(l, t.n) }))
            .concat([{ sep: true }, { t: "new tag...", g: 0xF0415, act: () => bw.newTagAsk(l) }, { t: "take all tags off", g: 0xF0156, on: l.some(p => Store.tagsOf(p).length), act: () => Store.setTags(l, []) }]);
    }
    function itemMenu(pos) {
        let its = selItems(); if (!its.length) return;
        let l = its.map(x => x.path), one = its.length === 1, it = its[0], dirs = its.filter(x => x.dir), fl = its.filter(x => !x.dir);
        let rows;
        if (inTrash) rows = [
            { t: "put back", g: 0xF0450, act: () => Store.restore(l.map(Store.base)) },
            { t: "delete for good", g: 0xF0A7A, k: "Delete", danger: true, act: () => bw.trashPicked(true) },
            { sep: true }, { t: "properties", g: 0xF02FC, k: "Alt+Enter", act: () => props.show(l) } ];
        else rows = [
            { t: "open", g: 0xF0379, k: "Enter", act: () => bw.open(bw.cur) },
            { t: "open in new tab", g: 0xF0415, on: dirs.length > 0, act: () => { for (let d of dirs) bw.newTab(d.path, true); } },
            { t: "open in new window", g: 0xF05B6, on: one && it.dir, act: () => bw.newWindow(it.path) },
            { t: "open with...", g: 0xF0379, k: "Ctrl+Shift+O", on: fl.length > 0, act: () => withDlg.show(fl.map(x => x.path)) },
            { t: "quick look", g: 0xF0208, k: "Space", on: one, act: () => peek.show(it.path, it.dir) },
            { t: "show in its folder", g: 0xF024B, on: one && (bw.virt !== "" || bw.searching), act: () => bw.showIn(it.path) },
            { t: "terminal here", g: 0xF018D, k: "F4", on: one && it.dir, act: () => bw.terminal(it.path) },
            { sep: true },
            { t: "cut", g: 0xF0190, k: "Ctrl+X", on: bw.virt !== "recent://", act: () => Store.setClip(l, true) },
            { t: "copy", g: 0xF018F, k: "Ctrl+C", act: () => Store.setClip(l, false) },
            { t: "paste into it", g: 0xF0192, on: one && it.dir, act: () => bw.paste(it.path) },
            { t: "copy path", g: 0xF0339, act: () => { bw.copyText(l.join("\n")); bw.say(one ? "path copied" : Store.things(l.length) + " paths copied"); } },
            { t: "send to phone", g: 0xF011C, on: fl.length > 0, act: () => { Quickshell.execDetached(["localsend"].concat(fl.map(x => x.path))); bw.say("opening LocalSend: pick your phone!", "happy"); } },   // LocalSend opens on Send with these picked
            { t: "duplicate", g: 0xF0191, k: "Ctrl+D", act: () => Store.dup(l) },
            { t: "make a link", g: 0xF0339, act: () => Store.link(Store.dir(l[0]), l) },
            { t: one ? "rename..." : "rename " + l.length + " things...", g: 0xF03EB, k: "F2", on: bw.virt !== "recent://", act: () => bw.renameAsk() },
            { sep: true },
            { t: "pack into", g: 0xF05C4, sub: () => [".zip", ".tar.gz", ".tar.xz", ".7z"].map(e => ({ t: e, act: () => bw.compressAsk(e) })) },
            { t: "unpack here", g: 0xF06EB, on: fl.length > 0 && fl.length === its.length && fl.every(x => bw.isArchive(x.name)), act: () => { for (let x of fl) bw.unpack(x.path, "-"); } },
            { t: "unpack to...", g: 0xF06EB, on: one && !it.dir && bw.isArchive(it.name), act: () => bw.extractTo(it.path) },
            { t: "tags", g: 0xF04F9, sub: () => bw.tagRows(l) },
            { t: "dress up the folder...", g: 0xF0E09, on: dirs.length === its.length, act: () => lookDlg.show(dirs.map(x => x.path)) },
            { t: l.some(p => Store.due[p]) ? "change the due date..." : "due date...", g: 0xF00F0, act: () => bw.dueAsk(l) },
            { t: "no due date", g: 0xF00F3, on: l.some(p => Store.due[p]), act: () => { Store.setDue(l, ""); bw.say("due date taken off", "happy"); } },
            { t: "pack for handing in...", g: 0xF05C4, on: bw.virt !== "recent://", act: () => bw.handInAsk() },
            { t: Store.pins.indexOf(it.path) >= 0 ? "unpin from the roots" : "pin to the roots", g: 0xF0403, k: "Ctrl+B", on: one && it.dir,
              act: () => Store.pins.indexOf(it.path) >= 0 ? Store.unpin(it.path) : Store.pin(it.path) },
            { t: "set as wallpaper", g: 0xF0E09, on: one && /\.(png|jpe?g|webp|gif)$/i.test(it.name), act: () => bw.wallpaper(it.path) },
            { sep: true },
            { t: "move to Trash", g: 0xF0A79, k: "Delete", danger: true, on: bw.virt !== "recent://", act: () => bw.trashPicked(false) },
            { t: "delete for good", g: 0xF0A7A, k: "Shift+Del", danger: true, on: bw.virt !== "recent://", act: () => bw.trashPicked(true) },
            { sep: true },
            { t: "properties", g: 0xF02FC, k: "Alt+Enter", act: () => props.show(l) } ];
        menu.show(rows, pos.x, pos.y);
    }
    function wallpaper(p) {
        Quickshell.execDetached(["sh", "-c", 'if command -v cute-wall >/dev/null; then cute-wall set "$1"; else awww img "$1"; fi', "sh", p]);
        say("new wallpaper!", "happy");
    }
    function bgMenu(pos) {
        let rows = [
            { t: "new folder", g: 0xF024B, k: "Ctrl+Shift+N", on: bw.canMake, act: () => bw.newFolderAsk() },
            { t: "new file", g: 0xF0224, on: bw.canMake, sub: () => [{ t: "empty file", k: "Ctrl+Alt+N", act: () => bw.newFileAsk() }]
                .concat(bw.templates().map(x => ({ t: x.n, act: () => Store.fromTemplate(x.p, bw.here) })))
                .concat([{ sep: true }, { t: bw.templates().length ? "open my templates" : "make a Templates folder", g: 0xF024B, act: () => { Quickshell.execDetached(["mkdir", "-p", bw.home + "/Templates"]); bw.go(bw.home + "/Templates"); } }]) },
            { t: "paste", g: 0xF0192, k: "Ctrl+V", on: bw.canMake, act: () => bw.paste() },
            { sep: true },
            { t: "pick everything", g: 0xF0486, k: "Ctrl+A", act: () => bw.pickAll() },
            { t: "flip what's picked", g: 0xF0486, k: "Ctrl+Shift+I", act: () => bw.pickFlip() },
            { t: "sort by", g: 0xF04BA, sub: () => bw.sortRows() },
            { t: "view", g: 0xF0279, sub: () => [
                { t: "grid", check: bw.grid, act: () => Store.set("grid", true) }, { t: "list", check: !bw.grid, act: () => Store.set("grid", false) },
                { sep: true }, { t: "bigger", k: "Ctrl+=", act: () => bw.zoomBy(1) }, { t: "smaller", k: "Ctrl+-", act: () => bw.zoomBy(-1) },
                { sep: true }, { t: "hidden things", check: bw.hidden, k: "Ctrl+H", act: () => Store.set("hidden", !bw.hidden) },
                { t: "little pictures", check: Store.settings.thumbnails, act: () => Store.set("thumbnails", !Store.settings.thumbnails) },
                { t: "undo", k: "Ctrl+Z", on: bw.compact && Store.undos.length > 0, act: () => Store.undo() },
                { t: "the roots", check: Store.settings.sidebar, act: () => Store.set("sidebar", !Store.settings.sidebar) } ] },
            { sep: true },
            { t: "terminal here", g: 0xF018D, k: "F4", on: !bw.virt, act: () => bw.terminal(bw.here) },
            { t: Store.pins.indexOf(bw.here) >= 0 ? "unpin this folder" : "pin this folder", g: 0xF0403, k: "Ctrl+B", on: !bw.virt && !bw.inTrash,
              act: () => Store.pins.indexOf(bw.here) >= 0 ? Store.unpin(bw.here) : Store.pin(bw.here) },
            { t: "dress up this folder...", g: 0xF0E09, on: !bw.virt && !bw.inTrash, act: () => lookDlg.show([bw.here]) },
            { t: Store.due[bw.here] ? "change this folder's due date..." : "due date for this folder...", g: 0xF00F0, on: !bw.virt && !bw.inTrash, act: () => bw.dueAsk([bw.here]) },
            { t: "tidy up this folder", g: 0xF00E2, on: bw.canMake, act: () => bw.tidyAsk() },
            { t: "what's taking up space?", g: 0xF02D1, on: !bw.virt && !bw.inTrash, act: () => spaceDlg.show(bw.here) },
            { t: "empty the Trash", g: 0xF0A7A, danger: true, on: bw.inTrash && items.count > 0, act: () => bw.emptyAsk() },
            { t: "undo", g: 0xF054C, k: "Ctrl+Z", on: Store.undos.length > 0, act: () => Store.undo() },
            { t: "redo", g: 0xF044E, k: "Ctrl+Y", on: Store.redos.length > 0, act: () => Store.redo() },
            { sep: true },
            { t: "properties", g: 0xF02FC, on: !bw.virt, act: () => props.show([bw.here]) },
            { t: "settings", g: 0xF0493, k: "Ctrl+,", act: () => setDlg.show() },
            { t: "shortcuts", g: 0xF030C, k: "F1", act: () => keysDlg.show() } ];
        menu.show(rows, pos.x, pos.y);
    }
    function rootMenu(r, pos) {
        let isPath = !!r.p && r.p.startsWith("/");
        let rows = [
            { t: "open", g: 0xF0379, on: !!r.p || !!r.drive, act: () => bw.goRoot(r) },
            { t: "open in new tab", g: 0xF0415, on: !!r.p, act: () => bw.newTab(r.p, false) },
            { t: "open in new window", g: 0xF05B6, on: isPath, act: () => bw.newWindow(r.p) },
            { t: "move up", g: 0xF005D, on: !!r.pin, act: () => Store.movePin(r.p, -1) },
            { t: "move down", g: 0xF0045, on: !!r.pin, act: () => Store.movePin(r.p, 1) },
            { t: "unpin", g: 0xF0156, on: !!r.pin, act: () => Store.unpin(r.p) },
            { t: "pin to the roots", g: 0xF0403, on: isPath && !r.pin && !r.trash && !r.drive && Store.pins.indexOf(r.p) < 0 && r.p !== "/", act: () => Store.pin(r.p) },
            { t: "forget this tag", g: 0xF0156, danger: true, on: !!r.tag, act: () => { Store.dropTag(r.n); if (bw.virt === r.p) bw.go(bw.home); } },
            { t: "open the drive", g: 0xF0379, on: !!r.drive && !r.drive.mp, act: () => bw.mountDrive(r.drive) },
            { t: "close the drive", g: 0xF01EA, on: !!r.drive && !!r.drive.mp, act: () => bw.unmount(r.drive, false) },
            { t: "eject", g: 0xF01EA, on: !!r.drive && r.drive.removable, act: () => bw.unmount(r.drive, true) },
            { t: "empty the Trash", g: 0xF0A7A, danger: true, on: !!r.trash, act: () => bw.emptyAsk() },
            { t: "connect", g: 0xF0318, on: !!r.server && !r.on2 && !!r.server.host, act: () => bw.netConnect(r.server, null) },
            { t: "disconnect", g: 0xF01EA, on: !!r.on2, act: () => bw.netOff(r.p) },
            { t: "edit the server...", g: 0xF03EB, on: !!r.server && !!r.server.host, act: () => netDlg.show(r.server) },
            { t: "forget the server", g: 0xF0156, danger: true, on: !!r.server && !!r.server.host, act: () => { if (r.on2) bw.netOff(r.p); Store.forgetServer(r.server.name); } },
            { t: "terminal here", g: 0xF018D, on: isPath && !r.trash, act: () => bw.terminal(r.p) },
            { t: "properties", g: 0xF02FC, on: isPath, act: () => props.show([r.p]) } ];
        menu.show(rows, pos.x, pos.y);
    }
    function showProps(l) { props.show(l); }
    function emptyAsk() { confirm.show({ title: "empty the Trash?", art: "ghost", danger: true, ok: "empty it", body: "Everything in the Trash will be gone forever.", onOk: () => Store.emptyTrash() }); }
    function zoomBy(d) { Store.set("zoom", Math.max(2, Math.min(6, zoom + d))); }

    // ---------- keys
    property string typed: ""
    Timer { id: typedClear; interval: 900; onTriggered: bw.typed = "" }
    function typeAhead(ch) {
        typed += ch.toLowerCase(); typedClear.restart();
        let n = items.count, from = typed.length === 1 ? cur + 1 : Math.max(0, cur);
        for (let k = 0; k < n; k++) { let i = (from + k) % n; if (items.get(i).name.toLowerCase().startsWith(typed)) { moveCur(i); return; } }
    }
    property string vimPend: ""
    Timer { id: vimClear; interval: 1200; onTriggered: bw.vimPend = "" }
    function vimKey(t, ctrl) {             // true = it was a vim key
        if (ctrl) { if (t === "r" || t === "\x12") { Store.redo(); return true; } return false; }
        let two = vimPend + t;
        vimPend = ""; vimClear.stop();
        if (two === "gg") { moveCur(0); return true; }
        if (two === "gh") { go(home); return true; }
        if (two === "gt") { switchTab((tab + 1) % tabs.length); return true; }
        if (two === "gT") { switchTab((tab + tabs.length - 1) % tabs.length); return true; }
        if (two === "yy") { let l = selList(); if (l.length) Store.setClip(l, false); return true; }
        if (two === "dd") { let l = selList(); if (l.length && virt !== "recent://") Store.setClip(l, true); return true; }
        if (t === "g" || t === "y" || t === "d") { vimPend = t; vimClear.restart(); return true; }
        let one = {
            j: () => moveCur(cur < 0 ? 0 : cur + perRow), k: () => moveCur(cur < 0 ? 0 : cur - perRow),
            h: () => up(), l: () => open(cur), G: () => moveCur(items.count - 1),
            p: () => paste(), x: () => trashPicked(false), u: () => Store.undo(), r: () => renameAsk(),
            v: () => { if (cur >= 0) togglePick(cur); }, V: () => pickAll(), o: () => { let it = item(cur); if (it) peek.show(it.path, it.dir); },
            n: () => newFolderAsk(), q: () => closeMe()
        }[t];
        if (one) { one(); return true; }
        return false;
    }
    Keys.onPressed: e => {
        if (dialogUp) return;
        let ctrl = e.modifiers & Qt.ControlModifier, alt = e.modifiers & Qt.AltModifier, shift = e.modifiers & Qt.ShiftModifier, k = e.key;
        if (Store.settings.vim && !alt && !peek.open && (e.text.length === 1 && e.text > " " || (ctrl && k === Qt.Key_R)) && e.text !== "/" && e.text !== "?"
            && vimKey(ctrl && k === Qt.Key_R ? "r" : e.text, !!ctrl)) { e.accepted = true; return; }
        if (peek.open) {
            if (k === Qt.Key_Space || k === Qt.Key_Escape) peek.close();
            else if (k === Qt.Key_Delete) { peek.close(); trashPicked(!!shift); }
            else if (k === Qt.Key_Right || k === Qt.Key_Down || k === Qt.Key_Left || k === Qt.Key_Up) {
                moveCur(cur + (k === Qt.Key_Right || k === Qt.Key_Down ? 1 : -1)); let it = item(cur); if (it) peek.show(it.path, it.dir);
            } else if (k === Qt.Key_Return || k === Qt.Key_Enter) { let it = item(cur); peek.close(); if (it) openPath(it.path, it.dir); }
            e.accepted = true; return;
        }
        if (alt && k === Qt.Key_Left) back();
        else if (alt && k === Qt.Key_Right) forward();
        else if ((alt && k === Qt.Key_Up) || k === Qt.Key_Backspace) up();
        else if (alt && (k === Qt.Key_Return || k === Qt.Key_Enter)) props.show(selList().length ? selList() : [here]);
        else if (ctrl && shift && k === Qt.Key_N) newFolderAsk();
        else if (ctrl && alt && k === Qt.Key_N) newFileAsk();
        else if (ctrl && shift && k === Qt.Key_T) reopenTab();
        else if (ctrl && shift && k === Qt.Key_I) pickFlip();
        else if (ctrl && shift && k === Qt.Key_O) openWithAsk();
        else if (ctrl && shift && k === Qt.Key_Z) Store.redo();
        else if (ctrl && (k === Qt.Key_Tab || k === Qt.Key_Backtab)) switchTab((tab + (shift || k === Qt.Key_Backtab ? tabs.length - 1 : 1)) % tabs.length);
        else if (ctrl && k === Qt.Key_Z) Store.undo();
        else if (ctrl && k === Qt.Key_Y) Store.redo();
        else if (ctrl && k === Qt.Key_C) { let l = selList(); if (l.length) Store.setClip(l, false); }
        else if (ctrl && k === Qt.Key_X) { let l = selList(); if (l.length && virt !== "recent://") Store.setClip(l, true); }
        else if (ctrl && k === Qt.Key_V) paste();
        else if (ctrl && k === Qt.Key_A) pickAll();
        else if (ctrl && k === Qt.Key_D) { let l = selList(); if (l.length) Store.dup(l); }
        else if (ctrl && k === Qt.Key_B) { let l = selItems().filter(x => x.dir); let p = l.length ? l[0].path : here; if (Store.pins.indexOf(p) >= 0) Store.unpin(p); else Store.pin(p); }
        else if (ctrl && k === Qt.Key_H) { Store.set("hidden", !hidden); say(hidden ? "peeking at the hidden things too" : "hidden things tucked away again"); }
        else if ((ctrl && k === Qt.Key_F) || (!ctrl && k === Qt.Key_Slash)) { search.forceActiveFocus(); search.selectAll(); }
        else if (ctrl && k === Qt.Key_L) { pathBox.editing = true; pathEdit.text = here; pathEdit.forceActiveFocus(); pathEdit.selectAll(); }
        else if (ctrl && k === Qt.Key_T) newTab(here, false);
        else if (ctrl && k === Qt.Key_W) closeTab(tab);
        else if (ctrl && k === Qt.Key_N) newWindow(here);
        else if (ctrl && k === Qt.Key_1) Store.set("grid", true);
        else if (ctrl && k === Qt.Key_2) Store.set("grid", false);
        else if (ctrl && (k === Qt.Key_Equal || k === Qt.Key_Plus)) zoomBy(1);
        else if (ctrl && k === Qt.Key_Minus) zoomBy(-1);
        else if (ctrl && k === Qt.Key_Comma) setDlg.show();
        else if (k === Qt.Key_F1 || k === Qt.Key_Question) keysDlg.show();
        else if (k === Qt.Key_F2) renameAsk();
        else if (k === Qt.Key_F4) terminal(here);
        else if (k === Qt.Key_F5) { refresh(); say("dusted off the shelves"); }
        else if (k === Qt.Key_Delete) trashPicked(!!shift);
        else if (k === Qt.Key_Menu || (shift && k === Qt.Key_F10)) { let o = files.mapToItem(bw, 0, 0); if (selList().length) itemMenu(Qt.point(o.x + 60, o.y + 60)); else bgMenu(Qt.point(o.x + 60, o.y + 60)); }
        else if (k === Qt.Key_Space) { let it = item(cur); if (it) peek.show(it.path, it.dir); }
        else if ((k === Qt.Key_Return || k === Qt.Key_Enter) && picking && (Object.keys(sel).length > 1 || pick.mode !== "open" && !(item(cur) && item(cur).dir))) pickAccept();
        else if (k === Qt.Key_Return || k === Qt.Key_Enter) open(cur);
        else if (k === Qt.Key_Escape) { if (query) { search.text = ""; deep = false; } else if (Object.keys(sel).length) sel = {}; else closeMe(); }
        else if (k === Qt.Key_Right) moveCur(cur < 0 ? 0 : cur + (grid ? 1 : 0), shift);
        else if (k === Qt.Key_Left) moveCur(cur < 0 ? 0 : cur - (grid ? 1 : 0), shift);
        else if (k === Qt.Key_Down) moveCur(cur < 0 ? 0 : cur + perRow, shift);
        else if (k === Qt.Key_Up) moveCur(cur < 0 ? 0 : cur - perRow, shift);
        else if (k === Qt.Key_Home) moveCur(0, shift);
        else if (k === Qt.Key_End) moveCur(items.count - 1, shift);
        else if (k === Qt.Key_PageDown) moveCur(cur + perRow * Math.max(1, Math.floor(files.height / cellH)), shift);
        else if (k === Qt.Key_PageUp) moveCur(cur - perRow * Math.max(1, Math.floor(files.height / cellH)), shift);
        else if (!ctrl && !alt && e.text.length === 1 && e.text > " ") { if (Store.settings.typeAhead) typeAhead(e.text); else { search.forceActiveFocus(); search.text += e.text; } }
        else return;
        e.accepted = true;
    }

    // ---------- sizes
    readonly property int cellBase: grid ? Math.max(104, 16 * zoom + 52) : Math.max(1, files.width)
    readonly property real cellW: grid ? files.width / Math.max(1, Math.floor(files.width / cellBase)) : files.width
    readonly property int cellH: grid ? 16 * zoom + 66 : 44
    readonly property int colsW: 300

    // ================= the scene =================
    Item {                                      // what a drag looks like (drawn here, hidden under the scene, grabbed as a picture)
        id: dragPic
        width: 96; height: 96
        property string kind: "file"
        property string thumb: ""
        property color tint: Cute.pink
        property string art: ""
        property int n: 1
        Item {
            x: 16; y: 16; width: 64; height: 64
            PixBox { visible: dragPic.n > 1; x: 8; y: -6; width: 64; height: 64; radius: 8; color: Qt.alpha(Cute.pink, 0.55); line: Qt.darker(Cute.crust, 1.2) }
            FileIcon { visible: dpImg.status !== Image.Ready; kind: dragPic.kind; c: 4; tint: dragPic.tint }
            PixSprite { visible: dragPic.art !== "" && dpImg.status !== Image.Ready; art: dragPic.art || "mole"; c: 2; body: Qt.lighter(dragPic.tint, 1.1); accent: Cute.accent; mood: "happy"; x: 64 - width * 0.62; y: 64 - height + 4 }
            Rectangle { visible: dpImg.status === Image.Ready; anchors.centerIn: dpImg; width: dpImg.paintedWidth + 8; height: dpImg.paintedHeight + 8; color: "#fff6fa"; border { width: 2; color: Qt.darker(Cute.crust, 1.25) } }
            Image { id: dpImg; anchors.fill: parent; anchors.margins: 4; source: dragPic.thumb; sourceSize { width: 128; height: 128 } fillMode: Image.PreserveAspectFit; asynchronous: false; smooth: false }
        }
        Item {
            visible: dragPic.n > 1; x: 62; y: 4; width: 30; height: 26
            PixBox { anchors.fill: parent; radius: 6; color: Cute.accent; line: Qt.darker(Cute.crust, 1.2) }
            Text { anchors.centerIn: parent; text: dragPic.n; color: Cute.crust; font { family: Cute.font; pixelSize: 14 } }
        }
    }
    Rectangle { anchors.fill: parent; color: Cute.shade }

    // ---- up on the surface: sky, grass, the mole's hill
    Item {
        id: surface
        width: parent.width; height: 112
        Rectangle {
            anchors.fill: parent
            color: Cute.isLight ? (({ day: Qt.tint("#ffffff", Qt.alpha("#7fc4ff", 0.42)), golden: Qt.tint("#ffffff", Qt.alpha("#f0b93a", 0.3)),
                      sunset: Qt.tint("#ffffff", Qt.alpha("#ff8fb1", 0.4)), night: Qt.tint("#ffffff", Qt.alpha("#7f76d8", 0.5)) })[bw.skyPhase] || Qt.tint("#ffffff", Qt.alpha(Cute.mauve, 0.25)))     // light mode: clean pastel skies
                 : ({ day: Qt.tint(Cute.base, Qt.alpha("#a6d8ff", 0.34)), golden: Qt.tint(Cute.base, Qt.alpha("#fbe5b8", 0.16)),
                      sunset: Qt.tint(Cute.base, Qt.alpha("#ff8fb1", 0.20)), night: Qt.darker(Cute.base, 1.35) })[bw.skyPhase] || Qt.tint(Cute.base, Qt.alpha(Cute.mauve, 0.10))
            Behavior on color { ColorAnimation { duration: 1500 } }
        }
        Rectangle {                                    // a glow at the horizon around sunset
            visible: bw.skyPhase === "sunset" || bw.skyPhase === "golden"
            y: parent.height - 50; width: parent.width; height: 30
            gradient: Gradient { GradientStop { position: 0; color: "transparent" } GradientStop { position: 1; color: Qt.alpha(bw.skyPhase === "sunset" ? "#ff8fb1" : "#ffc39f", 0.22) } }
        }
        Repeater {                                     // night: twinkling pixel stars
            model: bw.skyPhase === "night" ? 18 : 0
            Rectangle {
                required property int index
                x: (index * 211 + 37) % Math.max(1, surface.width - 20); y: 6 + (index * 53) % 58
                width: index % 4 === 0 ? 4 : 2; height: width; color: Cute.text
                SequentialAnimation on opacity { loops: Animation.Infinite; running: bw.onScreen
                    PauseAnimation { duration: 400 + (index * 377) % 2600 }
                    NumberAnimation { to: 0.25; duration: 700 } NumberAnimation { to: 0.9; duration: 700 } }
            }
        }
        Canvas {                                       // the sun (day / golden / sunset, sinking as it gets late) or the moon
            visible: bw.skyPhase !== ""
            width: 28; height: 28
            x: hill.x + (bw.tiny ? 2 : 6); y: bw.skyPhase === "day" ? 4 : bw.skyPhase === "golden" ? 10 : bw.skyPhase === "sunset" ? 18 : 4
            property string phase: bw.skyPhase
            onPhaseChanged: requestPaint()
            onPaint: {
                let g2 = getContext("2d"); g2.clearRect(0, 0, width, height);
                let rows = [[8, 20], [4, 24], [0, 28], [0, 28], [0, 28], [4, 24], [8, 20]];
                g2.fillStyle = phase === "night" ? "#fff1f6" : phase === "day" ? "#fbe5b8" : phase === "golden" ? "#ffc39f" : "#ff8fb1";
                for (let i = 0; i < rows.length; i++) g2.fillRect(rows[i][0], i * 4, rows[i][1] - rows[i][0], 4);
                if (phase === "night") { g2.fillStyle = String(Qt.darker(Cute.base, 1.35)); g2.fillRect(14, 0, 14, 4); g2.fillRect(18, 4, 10, 20); g2.fillRect(14, 24, 14, 4); }
            }
        }
        Canvas {
            anchors.fill: parent
            property color ink: Qt.alpha(Cute.wash, 0.10)
            onInkChanged: requestPaint()
            onWidthChanged: requestPaint()
            onPaint: {
                let g2 = getContext("2d"); g2.clearRect(0, 0, width, height); g2.fillStyle = String(ink);
                for (let k = 0; k < 6; k++) { let x = (k * 397 + 120) % Math.max(1, width - 80), y = 10 + (k * 37) % 40;
                    g2.fillRect(x, y + 8, 56, 8); g2.fillRect(x + 8, y, 32, 8); g2.fillRect(x + 16, y - 8, 16, 8); }
            }
        }
        Canvas {
            y: parent.height - 24; width: parent.width; height: 24
            property color a: Cute.mint
            onAChanged: requestPaint()
            onWidthChanged: requestPaint()
            onPaint: {
                let g2 = getContext("2d"); g2.clearRect(0, 0, width, height);
                g2.fillStyle = String(Qt.darker(a, 1.35)); g2.fillRect(0, 12, width, 12);
                g2.fillStyle = String(a); g2.fillRect(0, 8, width, 8);
                for (let x = 0; x < width; x += 8) { let h = [4, 8, 0, 12, 4, 0, 8][(x / 8) % 7]; if (h) g2.fillRect(x, 8 - h, 4, h); }
                g2.fillStyle = String(Qt.lighter(a, 1.15));
                for (let x = 4; x < width; x += 24) g2.fillRect(x, 8, 4, 4);
            }
        }
        Item {
            id: hill
            x: bw.tiny ? 4 : 20; y: surface.height - 96; width: bw.tiny ? 96 : 128; height: 96
            Canvas {
                anchors.fill: parent
                property color soil: (Cute.isLight ? Qt.tint("#fdebf3", Qt.alpha(Cute.pink, 0.42)) : Qt.tint(Cute.mantle, Qt.alpha(Cute.peach, 0.18)))
                onSoilChanged: requestPaint()
                onPaint: {
                    let g2 = getContext("2d"); g2.clearRect(0, 0, width, height);
                    let rows = [[40, 88], [24, 104], [12, 116], [4, 124], [0, 128]];
                    g2.fillStyle = String(soil);
                    for (let i = 0; i < rows.length; i++) g2.fillRect(rows[i][0], 64 + i * 8, rows[i][1] - rows[i][0], 8);
                    g2.fillStyle = String(Qt.darker(soil, 1.3)); g2.fillRect(36, 64, 56, 8);
                }
            }
            PixSprite {
                id: mole
                art: "mole"; c: bw.tiny ? 3 : 4; body: Qt.tint("#8f6a82", Qt.alpha(Cute.mauve, 0.15)); accent: Cute.accent
                alive: true; mood: bw.working ? "happy" : bw.napping ? "sleepy" : bw.mood; look: bw.look
                x: (hill.width - width) / 2; y: (bw.tiny ? 32 : 18) - Math.round(jump.v * 14)
                QtObject { id: jump; property real v: 0 }
                SequentialAnimation {
                    id: hop
                    NumberAnimation { target: jump; property: "v"; to: 1; duration: 140; easing.type: Easing.OutQuad }
                    NumberAnimation { target: jump; property: "v"; to: 0; duration: 220; easing.type: Easing.OutBounce }
                }
                Timer { running: bw.working; repeat: true; interval: 520; onTriggered: hop.restart() }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: bw.poke() }   // poke the mole
                Item {                                 // bedtime: a little striped blanket and floating z's
                    visible: bw.napping
                    anchors.fill: parent
                    PixBox { x: -6; y: parent.height * 0.55; width: parent.width + 12; height: parent.height * 0.5; radius: 6; color: Cute.pink; line: Qt.darker(Cute.crust, 1.2) }
                    Repeater { model: 3
                        Rectangle { required property int index; x: 2 + index * ((mole.width) / 3); y: mole.height * 0.55 + 6; width: 6; height: mole.height * 0.5 - 10; color: Qt.alpha(Cute.text, 0.45) } }
                    Text {
                        id: zz; x: parent.width - 6; text: "z"; color: Cute.text; font { family: Cute.font; pixelSize: 16 }
                        SequentialAnimation on y { loops: Animation.Infinite; running: bw.napping
                            NumberAnimation { from: 0; to: -26; duration: 1800 } }
                        SequentialAnimation on opacity { loops: Animation.Infinite; running: bw.napping
                            NumberAnimation { from: 1; to: 0; duration: 1800 } }
                    }
                }
                Item {                                 // tidying: a broom sweeping back and forth
                    visible: bw.sweeping
                    x: parent.width - 6; y: parent.height * 0.2; width: 10; height: parent.height
                    transformOrigin: Item.Top
                    SequentialAnimation on rotation { loops: Animation.Infinite; running: bw.sweeping
                        NumberAnimation { from: -25; to: 25; duration: 260 } NumberAnimation { from: 25; to: -25; duration: 260 } }
                    Rectangle { x: 3; width: 4; height: parent.height * 0.75; color: "#c9925f" }
                    Rectangle { x: -4; y: parent.height * 0.7; width: 18; height: parent.height * 0.3; color: "#fbe5b8"; border { width: 2; color: Qt.darker(Cute.crust, 1.2) } }
                }
            }
        }
        Item {                                         // a folder friend visiting: pops up out of the grass next to the hill
            id: visitor
            x: hill.x + hill.width - 4; width: vs.width; height: surface.height - 16
            clip: true
            visible: vs.art !== ""
            PixSprite {
                id: vs
                art: bw.visitorArt; c: 3; body: bw.visitorBody; accent: Cute.accent; alive: bw.visitorArt !== ""; mood: "happy"
                y: bw.visitorArt ? parent.height - height : parent.height + 4
                Behavior on y { NumberAnimation { duration: 380; easing.type: Easing.OutBack } }
            }
        }
        Item {
            x: hill.x + hill.width + 12 + (bw.visitorArt ? vs.width : 0); y: Math.max(8, 44 - height / 2)
            Behavior on x { NumberAnimation { duration: 300; easing.type: Easing.OutQuad } }
            width: Math.max(80, Math.min(talk.implicitWidth + 32, surface.width - x - nav.width - 40)); height: Math.max(44, talk.height + 18)
            visible: bw.said !== "" && surface.width - x - nav.width - 40 > 150
            PixBox { anchors.fill: parent; radius: 12; color: Cute.paper; line: Qt.darker(Cute.crust, 1.2) }
            Rectangle { x: -8; y: 26; width: 12; height: 8; color: Cute.paper }
            Rectangle { x: -12; y: 30; width: 4; height: 4; color: Cute.paper }
            Text {
                id: talk
                anchors { verticalCenter: parent.verticalCenter; left: parent.left; leftMargin: 16; right: parent.right; rightMargin: 16 }
                text: bw.said; elide: Text.ElideRight; textFormat: Text.PlainText; wrapMode: Text.Wrap; maximumLineCount: 2
                color: Cute.crust; font { family: Cute.ui; pixelSize: bw.said.length > 44 ? 15 : 17 }
            }
        }
        Row {
            id: nav
            anchors { right: parent.right; rightMargin: bw.tiny ? 8 : 16; top: parent.top; topMargin: 20 }
            spacing: bw.tiny ? 5 : 8
            Repeater {
                model: [
                    { g: 0xF004D, on: bw.past.length > 0, act: () => bw.back() },
                    { g: 0xF0054, on: bw.ahead.length > 0, act: () => bw.forward() },
                    { g: 0xF005D, on: bw.here !== "/" || bw.virt !== "", act: () => bw.up() },
                    { g: 0xF054C, on: Store.undos.length > 0, act: () => Store.undo(), extra: true },
                    { g: bw.hidden ? 0xF0208 : 0xF0209, on: true, act: () => { Store.set("hidden", !bw.hidden); bw.say(bw.hidden ? "peeking at the hidden things too" : "hidden things tucked away again"); }, extra: true },
                    { g: bw.grid ? 0xF0279 : 0xF0570, on: true, act: () => Store.set("grid", !bw.grid), extra: true },
                    { g: 0xF035C, on: true, act: () => bw.bgMenu(Qt.point(bw.width - 300, 70)) }
                ]
                delegate: Item {
                    required property var modelData
                    visible: !(modelData.extra && bw.compact)
                    width: bw.tiny ? 38 : 44; height: width; y: (44 - height) / 2
                    opacity: modelData.on ? 1 : 0.4
                    PixBox { anchors.fill: parent; radius: 8; color: ma.containsMouse && modelData.on ? Cute.peach : Qt.tint(Cute.peach, Qt.alpha(Cute.shade, 0.35)); line: Qt.darker(Cute.crust, 1.2) }
                    Text { anchors.centerIn: parent; text: bw.g(modelData.g); color: Cute.crust; font { family: Cute.icons; pixelSize: 22 } }
                    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; enabled: modelData.on; cursorShape: Qt.PointingHandCursor; onClicked: { modelData.act(); bw.grabKeys(); } }
                }
            }
            Item {
                width: bw.tiny ? 170 : bw.compact ? 210 : 250; height: 44
                PixBox { anchors.fill: parent; radius: 8; color: Cute.paper; line: search.activeFocus ? Cute.accent : Qt.darker(Cute.crust, 1.2) }
                Text { x: 12; anchors.verticalCenter: parent.verticalCenter; text: bw.g(0xF0349); color: Cute.surface2; font { family: Cute.icons; pixelSize: 20 } }
                TextInput {
                    id: search
                    anchors { left: parent.left; leftMargin: 40; right: deepB.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
                    color: Cute.crust; font { family: Cute.ui; pixelSize: 17 }
                    clip: true; selectByMouse: true; selectionColor: Cute.pink
                    onTextChanged: bw.query = text
                    Keys.onPressed: e => {
                        if (e.key === Qt.Key_Escape) { text = ""; bw.deep = false; bw.grabKeys(); e.accepted = true; }
                        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { if (!bw.deep && text) bw.deep = true; else { bw.grabKeys(); bw.moveCur(0); } e.accepted = true; }
                        else if (e.key === Qt.Key_Down) { bw.grabKeys(); bw.moveCur(0); e.accepted = true; }
                    }
                    Text { visible: !search.text; text: "sniff for..."; color: Qt.alpha(Cute.shade, 0.45); font: search.font }
                }
                Item {
                    id: deepB
                    anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } width: 32; height: 32
                    PixBox { anchors.fill: parent; radius: 6; color: bw.deep ? Cute.pink : dm.containsMouse ? Qt.alpha(Cute.pink, 0.5) : "transparent" }
                    Text { anchors.centerIn: parent; text: bw.g(0xF024B); color: Cute.crust; opacity: bw.deep ? 1 : 0.5; font { family: Cute.icons; pixelSize: 18 } }
                    MouseArea { id: dm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { bw.deep = !bw.deep; search.forceActiveFocus(); } }
                }
            }
        }
    }

    // ---- the path, as wooden signposts (drop things on one to move them there)
    Item {
        id: pathBox
        property bool editing: false
        y: surface.height; width: parent.width; height: 52
        Rectangle { anchors.fill: parent; color: Cute.isLight ? Qt.tint("#fdebf3", Qt.alpha(Cute.pink, 0.3)) : Qt.tint(Cute.mantle, Qt.alpha(Cute.peach, 0.12)) }
        Flickable {
            visible: !pathBox.editing
            anchors { fill: parent; leftMargin: 16; rightMargin: 16 + (chips.visible ? chips.width + 10 : 0) }
            contentWidth: crumbs.width; clip: true
            onContentWidthChanged: contentX = Math.max(0, contentWidth - width)
            Row {
                id: crumbs
                height: parent.height; spacing: 6
                readonly property var parts: {
                    if (bw.virt === "recent://") return [{ n: "Recent", p: "recent://" }];
                    if (bw.virt) return [{ n: "tag: " + bw.virt.slice(6), p: bw.virt }];
                    let p = bw.here, out = [];
                    if (p === Store.trash) return [{ n: "Trash", p: p }];
                    if (p === bw.home || p.startsWith(bw.home + "/")) { out.push({ n: "Home", p: bw.home }); p = p.slice(bw.home.length); }
                    else out.push({ n: "/", p: "/" });
                    let acc = out[0].p === "/" ? "" : bw.home;
                    for (let s of p.split("/").filter(x => x)) { acc += "/" + s; out.push({ n: s, p: acc }); }
                    if (bw.searching) out.push({ n: "“" + bw.query + "”" + (bw.inside ? " inside files" : " everywhere below"), p: "", search: true });
                    return out;
                }
                Repeater {
                    model: crumbs.parts
                    delegate: Row {
                        required property var modelData
                        required property int index
                        spacing: 6; anchors.verticalCenter: parent.verticalCenter
                        Text { visible: index > 0; text: modelData.search ? bw.g(0xF0349) : "›"; color: Cute.peach; font { family: modelData.search ? Cute.icons : Cute.font; pixelSize: 20 } anchors.verticalCenter: parent.verticalCenter }
                        Item {
                            width: plank.implicitWidth + 28; height: 40
                            readonly property bool last: index === crumbs.parts.length - 1
                            Rectangle { x: parent.width / 2 - 3; y: 28; width: 6; height: 12; color: Qt.darker(Cute.peach, 1.8) }
                            PixBox { width: parent.width; height: 30; radius: 6
                                color: cdz.containsDrag ? Cute.mint : parent.last ? (modelData.search ? Cute.pink : Cute.peach) : cm.containsMouse ? Qt.tint(Cute.peach, Qt.alpha(Cute.shade, 0.15)) : Qt.tint(Cute.peach, Qt.alpha(Cute.shade, 0.45))
                                line: Qt.darker(Cute.crust, 1.2) }
                            Rectangle { x: 6; y: 6; width: 3; height: 3; color: Qt.alpha(Cute.shade, 0.5) }
                            Rectangle { x: parent.width - 9; y: 6; width: 3; height: 3; color: Qt.alpha(Cute.shade, 0.5) }
                            Text { id: plank; x: 14; y: 5; text: modelData.n; color: Cute.crust; font { family: Cute.ui; pixelSize: 16; bold: parent.last } }
                            MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                onClicked: m => { if (modelData.search) return; if (m.button === Qt.MiddleButton) bw.newTab(modelData.p, true); else bw.go(modelData.p); bw.grabKeys(); }
                                onDoubleClicked: { pathBox.editing = true; pathEdit.text = bw.here; pathEdit.forceActiveFocus(); pathEdit.selectAll(); } }
                            DropArea { id: cdz; anchors.fill: parent; enabled: !modelData.search && modelData.p.startsWith("/") && modelData.p !== bw.here; onDropped: d => bw.dropInto(modelData.p, d) }
                        }
                    }
                }
            }
        }
        Row {
            id: chips
            anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
            spacing: 8
            visible: bw.query !== "" && !pathBox.editing
            Btn { small: true; text: bw.deep ? "every folder below" : "just this folder"; primary: bw.deep; onClicked: bw.deep = !bw.deep }
            Btn { small: true; text: "inside files too"; primary: bw.inside; on: bw.deep; onClicked: bw.inside = !bw.inside }
        }
        Item {
            visible: pathBox.editing
            anchors { fill: parent; margins: 8; leftMargin: 16; rightMargin: 16 }
            PixBox { anchors.fill: parent; radius: 8; color: Cute.paper; line: Cute.accent }
            TextInput {
                id: pathEdit
                anchors { fill: parent; leftMargin: 14; rightMargin: 14 } verticalAlignment: TextInput.AlignVCenter
                color: Cute.crust; font { family: Cute.ui; pixelSize: 17 }
                selectByMouse: true; selectionColor: Cute.pink; clip: true
                onActiveFocusChanged: if (!activeFocus) pathBox.editing = false
                Keys.onPressed: e => {
                    if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { pathBox.editing = false; bw.go(text.trim()); bw.grabKeys(); e.accepted = true; }
                    else if (e.key === Qt.Key_Escape) { pathBox.editing = false; bw.grabKeys(); e.accepted = true; }
                    else if (e.key === Qt.Key_Tab) {                       // finish a folder name
                        let t = text, d = t.slice(0, t.lastIndexOf("/") + 1);
                        complete.want = t.slice(d.length).toLowerCase(); complete.base = d;
                        let f = Store.url(d.startsWith("~") ? bw.home + d.slice(1) : d || "/");
                        if (complete.folder === f) complete.finish(); else complete.folder = f;
                        e.accepted = true;
                    }
                }
            }
            FolderListModel {
                id: complete
                property string want: ""
                property string base: ""
                showFiles: false; showHidden: true
                function finish() {
                    for (let i = 0; i < count; i++) { let n = get(i, "fileName"); if (n.toLowerCase().startsWith(want)) { pathEdit.text = base + n + "/"; break; } }
                }
                onStatusChanged: if (status === FolderListModel.Ready) finish()
            }
        }
    }

    // ---- underground: roots on the left, the chamber on the right
    Item {
        id: under
        y: pathBox.y + pathBox.height; width: parent.width; height: parent.height - y - (bw.picking ? 68 : Store.settings.statusBar ? 30 : 0)

        Canvas {
            anchors.fill: parent
            property color soil: Cute.isLight ? "#fdebf3" : Cute.mantle       // light: a crisp blush floor
            onSoilChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                let g2 = getContext("2d"); g2.fillStyle = String(soil); g2.fillRect(0, 0, width, height);
                let seed = 7, rnd = () => { seed = (seed * 16807) % 2147483647; return seed / 2147483647; };
                let peb = Cute.isLight ? ["#fffafc", Qt.tint(soil, Qt.alpha(Cute.pink, 0.4)), Qt.tint(soil, Qt.alpha(Cute.peach, 0.3))] : [Qt.lighter(soil, 1.18), Qt.darker(soil, 1.15), Qt.tint(soil, Qt.alpha(Cute.peach, 0.2))];   // light: no darkening, it greys pastels
                for (let k = 0; k < width * height / 2600; k++) {
                    g2.fillStyle = String(peb[k % 3]); let x = Math.floor(rnd() * width / 4) * 4, y = Math.floor(rnd() * height / 4) * 4;
                    g2.fillRect(x, y, rnd() < 0.5 ? 4 : 8, 4);
                }
            }
        }

        Roots { id: roots; bw: me; slim: bw.tiny; visible: Store.settings.sidebar; width: visible ? (bw.tiny ? 58 : bw.compact ? 200 : 240) : 0; height: parent.height }

        Item {
            id: chamber
            anchors { fill: parent; leftMargin: roots.width }

            Row {                                    // tabs, when there's more than one
                id: tabRow
                visible: bw.tabs.length > 1
                x: 14; y: 8; height: visible ? 36 : 0; spacing: 6
                Repeater {
                    model: bw.tabs
                    delegate: Item {
                        required property var modelData
                        required property int index
                        readonly property bool on: index === bw.tab
                        readonly property var t: on ? { here: bw.here, virt: bw.virt } : modelData
                        readonly property string label: t.virt ? (t.virt === "recent://" ? "Recent" : t.virt.slice(6)) : t.here === Store.trash ? "Trash" : t.here === bw.home ? "Home" : Store.base(t.here)
                        width: Math.min(200, tl.implicitWidth + 50); height: 34
                        PixBox { anchors.fill: parent; radius: 8; color: tdz.containsDrag ? Cute.mint : parent.on ? Cute.pink : tm.containsMouse ? Qt.alpha(Cute.pink, 0.35) : Qt.alpha(Cute.pink, 0.15); line: parent.on ? Qt.darker(Cute.crust, 1.2) : "transparent" }
                        Text { id: tl; x: 12; width: Math.min(implicitWidth, 150); anchors.verticalCenter: parent.verticalCenter; text: parent.label; elide: Text.ElideRight; color: parent.on ? Cute.crust : Cute.text; font { family: Cute.ui; pixelSize: 15 } }
                        MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.MiddleButton; cursorShape: Qt.PointingHandCursor
                            onClicked: m => { if (m.button === Qt.MiddleButton) bw.closeTab(index); else bw.switchTab(index); bw.grabKeys(); } }
                        Text { anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } text: "×"; color: xm.containsMouse ? Cute.accent : parent.on ? Cute.crust : Cute.subtext; font { family: Cute.font; pixelSize: 18 }
                            MouseArea { id: xm; anchors { fill: parent; margins: -6 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bw.closeTab(index) } }
                        DropArea { id: tdz; anchors.fill: parent; enabled: !parent.on && !modelData.virt; onEntered: bw.switchTab(index) }
                    }
                }
                Item {
                    width: 34; height: 34
                    PixBox { anchors.fill: parent; radius: 8; color: nm.containsMouse ? Qt.alpha(Cute.pink, 0.35) : Qt.alpha(Cute.pink, 0.15) }
                    Text { anchors.centerIn: parent; text: "+"; color: Cute.text; font { family: Cute.font; pixelSize: 20 } }
                    MouseArea { id: nm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bw.newTab(bw.here, false) }
                }
            }

            Row {                                    // list headings (click to sort)
                visible: !bw.grid
                x: 24; y: tabRow.height + 12; height: 22; width: chamber.width - 48
                component Head: Text {
                    property string field
                    color: Store.settings.sortField === field ? Cute.pink : Cute.peach; font { family: Cute.font; pixelSize: 15 }
                    text: (field === "name" ? "name" : field === "size" ? "size" : "changed") + (Store.settings.sortField === field ? (Store.settings.sortReversed ? " ▴" : " ▾") : "")
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: { if (Store.settings.sortField === parent.field) Store.set("sortReversed", !Store.settings.sortReversed); else { Store.set("sortField", parent.field); Store.set("sortReversed", false); } } }
                }
                Head { field: "name"; width: parent.width - bw.colsW + 26 }
                Head { field: "size"; width: 120 }
                Head { field: "time" }
            }

            // the soil you can lasso on, scroll on and drop on
            MouseArea {
                id: ground
                anchors { fill: parent; topMargin: tabRow.height + (bw.grid ? 8 : 38) }
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                property point a
                property bool band: false
                property var base0: ({})
                property real lx: 0
                property real ly: 0
                onPressed: m => {
                    bw.grabKeys();
                    if (m.button === Qt.RightButton) return;
                    a = Qt.point(m.x, m.y + files.contentY); band = true;
                    base0 = (m.modifiers & (Qt.ControlModifier | Qt.ShiftModifier)) ? Object.assign({}, bw.sel) : {};
                    if (!(m.modifiers & (Qt.ControlModifier | Qt.ShiftModifier))) { bw.sel = {}; bw.cur = -1; }
                }
                onPositionChanged: m => { if (band && pressed) lasso(m.x, m.y); }
                onReleased: { band = false; lassoBox.visible = false; scroller.running = false; }
                onClicked: m => { if (m.button === Qt.RightButton) { bw.sel = {}; bw.cur = -1; bw.bgMenu(mapToItem(bw, m.x, m.y)); } }
                onWheel: w => {
                    if (w.modifiers & Qt.ControlModifier) { bw.zoomBy(w.angleDelta.y > 0 ? 1 : -1); return; }
                    let dy = w.pixelDelta.y !== 0 ? w.pixelDelta.y : w.angleDelta.y / 120 * bw.cellH * 0.9;
                    files.contentY = Math.max(0, Math.min(files.contentHeight - files.height, files.contentY - dy));
                }
                function lasso(mx, my) {
                    lx = mx; ly = my;
                    let b = Qt.point(mx, my + files.contentY);
                    let x0 = Math.min(a.x, b.x) - files.x, x1 = Math.max(a.x, b.x) - files.x, y0 = Math.min(a.y, b.y), y1 = Math.max(a.y, b.y);
                    lassoBox.visible = Math.abs(b.x - a.x) + Math.abs(b.y - a.y) > 6;
                    lassoBox.x = Math.min(a.x, b.x); lassoBox.y = y0 - files.contentY; lassoBox.width = x1 - x0; lassoBox.height = y1 - y0;
                    if (!lassoBox.visible) return;
                    let s = Object.assign({}, base0), cols = bw.perRow;
                    for (let i = 0; i < items.count; i++) {
                        let cx = (i % cols) * bw.cellW, cy = Math.floor(i / cols) * bw.cellH;
                        if (cx + bw.cellW - 8 > x0 && cx + 8 < x1 && cy + bw.cellH - 8 > y0 && cy + 8 < y1) s[items.get(i).path] = true;
                    }
                    bw.sel = s;
                    scroller.running = my < 20 || my > height - 20;
                }
                Timer { id: scroller; interval: 30; repeat: true; onTriggered: { let d = ground.ly < 20 ? -14 : 14; files.contentY = Math.max(0, Math.min(files.contentHeight - files.height, files.contentY + d)); ground.lasso(ground.lx, ground.ly); } }

                DropArea { anchors.fill: parent; enabled: bw.canMake; onDropped: d => bw.dropInto(bw.here, d) }

                GridView {
                    id: files
                    anchors { fill: parent; leftMargin: 14; rightMargin: 18; bottomMargin: 6 }
                    model: items; interactive: false; clip: true
                    cellWidth: bw.cellW; cellHeight: bw.cellH
                    cacheBuffer: 400
                    delegate: Cell { bw: me }
                }
                Rectangle { id: lassoBox; visible: false; color: Qt.alpha(Cute.pink, 0.15); border { width: 2; color: Cute.pink } }
                Item {                              // pixel scrollbar
                    visible: files.contentHeight > files.height
                    anchors { right: parent.right; rightMargin: 4; top: parent.top; bottom: parent.bottom; bottomMargin: 6 } width: 8
                    Rectangle { anchors.fill: parent; color: Qt.alpha(Cute.shade, 0.4) }
                    Rectangle {
                        width: parent.width; color: sbm.pressed || sbm.containsMouse ? Cute.pink : Qt.alpha(Cute.pink, 0.6)
                        height: Math.max(30, parent.height * files.height / Math.max(1, files.contentHeight))
                        y: (parent.height - height) * files.contentY / Math.max(1, files.contentHeight - files.height)
                    }
                    MouseArea {
                        id: sbm; anchors { fill: parent; leftMargin: -6 } hoverEnabled: true
                        function to(y) { files.contentY = Math.max(0, Math.min(1, y / height)) * Math.max(0, files.contentHeight - files.height); }
                        onPressed: m => to(m.y)
                        onPositionChanged: m => { if (pressed) to(m.y); }
                    }
                }
                Item {                              // empty tunnel: a little worm keeps the mole company
                    visible: items.count === 0 && !bw.searchProc
                    anchors.centerIn: parent; width: 300; height: 120
                    Repeater {
                        model: 6
                        Rectangle {
                            required property int index
                            x: 108 + index * 12; y: 40 + Math.round(Math.sin((wig.t + index) * 0.9) * 5)
                            width: 12; height: 12; color: index === 5 ? Qt.lighter(Cute.pink, 1.05) : Cute.pink
                        }
                    }
                    QtObject { id: wig; property real t: 0 }
                    Timer { running: parent.visible; repeat: true; interval: 120; onTriggered: wig.t += 0.5 }
                    Text { y: 74; width: parent.width; horizontalAlignment: Text.AlignHCenter
                        text: bw.query ? "nothing smells like that here" : bw.inTrash ? "the Trash is empty" : bw.virt ? "nothing here yet" : "an empty tunnel"
                        color: Cute.subtext; font { family: Cute.ui; pixelSize: 16 } }
                }
            }
        }
    }

    // ---- bottom strip: what's here, what's picked, jobs, room left
    Item {
        visible: Store.settings.statusBar && !bw.picking
        y: parent.height - 30; width: parent.width; height: 30
        Rectangle { anchors.fill: parent; color: Cute.isLight ? Cute.surface1 : Qt.darker(Cute.shade, 1.1) }
        Text {
            x: 16; anchors.verticalCenter: parent.verticalCenter
            text: {
                let n = Object.keys(bw.sel).length, s = Store.things(items.count);
                if (n > 1) s += "   ·   " + n + " picked";
                else { let it = bw.item(bw.cur); if (it) s += "   ·   " + it.name + (it.dir ? "" : "  (" + bw.sizeOf(it.size) + ")"); }
                return s;
            }
            width: parent.width / 2 - 30; elide: Text.ElideRight
            color: Cute.subtext; font { family: Cute.font; pixelSize: 14 }
        }
        Row {
            anchors { right: roomT.left; rightMargin: 24; verticalCenter: parent.verticalCenter } spacing: 14
            Repeater {
                model: Store.jobs.filter(j => j.state !== "done").slice(0, 3)
                Row {
                    required property var modelData
                    spacing: 8
                    Text { text: modelData.state === "fail" ? "✗ " + modelData.title : modelData.title + (modelData.f ? ": " + modelData.f : ""); width: Math.min(implicitWidth, 260); elide: Text.ElideRight
                        color: modelData.state === "fail" ? Cute.warn : Cute.text; font { family: Cute.font; pixelSize: 13 } anchors.verticalCenter: parent.verticalCenter }
                    Item { width: 120; height: 10; anchors.verticalCenter: parent.verticalCenter; visible: modelData.state === "run" || modelData.state === "wait"
                        Rectangle { anchors.fill: parent; color: Qt.alpha(Cute.wash, 0.15) }
                        Rectangle { width: parent.width * modelData.p; height: parent.height; color: Cute.pink } }
                    Text { visible: modelData.state === "run" || modelData.state === "wait"; text: "×"; color: jx.containsMouse ? Cute.accent : Cute.subtext; font { family: Cute.font; pixelSize: 16 } anchors.verticalCenter: parent.verticalCenter
                        MouseArea { id: jx; anchors { fill: parent; margins: -6 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Store.cancel(modelData.id) } }
                }
            }
        }
        Text { id: roomT; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } text: bw.free ? bw.free + " of room left" : ""; color: Cute.subtext; font { family: Cute.font; pixelSize: 14 } }
    }

    // ---- the pick bar (only in "choose a file" windows)
    Item {
        visible: bw.picking
        y: parent.height - 68; width: parent.width; height: 68
        Rectangle { anchors.fill: parent; color: Cute.isLight ? Qt.tint("#fdebf3", Qt.alpha(Cute.pink, 0.3)) : Qt.tint(Cute.mantle, Qt.alpha(Cute.peach, 0.12)) }
        Rectangle { width: parent.width; height: 4; color: Qt.darker(Cute.peach, 1.9) }
        Row {
            id: pickLeft
            x: 16; anchors.verticalCenter: parent.verticalCenter; spacing: 10
            Btn {
                id: filterBtn
                visible: bw.picking && bw.pick.filters && bw.pick.filters.length > 0 && bw.pick.mode !== "folder" && bw.pick.mode !== "savefiles"
                small: true; glyph: 0xF0232
                text: bw.picking && bw.pickFilter >= 0 && bw.pick.filters[bw.pickFilter] ? bw.pick.filters[bw.pickFilter].name : "everything"
                onClicked: { let p = mapToItem(bw, 0, 0); menu.show(bw.pick.filters.map((f, i) => ({ t: f.name, check: i === bw.pickFilter, act: () => bw.pickFilter = i })), p.x, p.y - 200); }
            }
            Text { visible: bw.picking && bw.pick.mode === "save"; text: "name"; color: Cute.peach; font { family: Cute.font; pixelSize: 14 } anchors.verticalCenter: parent.verticalCenter }
            Field { id: saveName; visible: bw.picking && bw.pick.mode === "save"; width: Math.max(120, Math.min(420, pickRight.x - 70 - (filterBtn.visible ? filterBtn.width + 10 : 0) - 16 - 20)); onAccepted: bw.pickAccept(); onEscaped: bw.grabKeys() }
            Text {
                visible: bw.picking && bw.pick.mode !== "save"; anchors.verticalCenter: parent.verticalCenter
                width: Math.max(40, Math.min(implicitWidth, pickRight.x - 16 - (filterBtn.visible ? filterBtn.width + 10 : 0) - 20)); elide: Text.ElideMiddle
                text: {
                    if (!bw.picking) return "";
                    if (bw.pick.mode === "savefiles") return Store.things(bw.pick.files.length) + " will be saved in “" + Store.base(bw.here) + "”";
                    if (bw.pick.mode === "folder") { let d = bw.selItems().filter(x => x.dir); return "pick: " + (d.length ? d[0].name : Store.base(bw.here)); }
                    let f = bw.selItems().filter(x => !x.dir);
                    return f.length ? (f.length === 1 ? f[0].name : f.length + " files") : (bw.pick.multiple ? "pick one or more files" : "pick a file");
                }
                color: Cute.text; font { family: Cute.ui; pixelSize: 15 }
            }
        }
        Row {
            id: pickRight
            anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } spacing: 10
            Btn { text: "never mind"; onClicked: bw.closeMe() }
            Btn {
                primary: true
                text: bw.picking ? (bw.pick.accept || ({ open: "choose", save: "save", folder: "choose this folder", savefiles: "save here" })[bw.pick.mode]) : ""
                onClicked: bw.pickAccept()
            }
        }
    }

    Process {
        id: dfProc
        command: ["df", "-B1", "--output=avail,size", bw.virt ? bw.home : bw.here, "/"]
        stdout: StdioCollector { onStreamFinished: {
            let l = text.trim().split("\n").slice(1).map(x => x.trim().split(/\s+/).map(Number));
            if (l.length) bw.free = Store.sizeOf(l[0][0]);
            if (l.length > 1 && l[1][1]) bw.rootUse = 1 - l[1][0] / l[1][1];
        } }
    }
    Component.onCompleted: dfProc.running = true

    // bookmarks you made in other file managers (GTK list)
    FileView {
        path: bw.home + "/.config/gtk-3.0/bookmarks"; printErrors: false; watchChanges: true
        onFileChanged: reload()
        onLoaded: bw.marks = text().split("\n").filter(l => l.startsWith("file://")).map(l => {
            let sp = l.indexOf(" "), u = sp > 0 ? l.slice(0, sp) : l, p = decodeURIComponent(u.slice(7));
            return { p: p, n: sp > 0 ? l.slice(sp + 1) : p.split("/").pop() };
        }).filter(m => Store.pins.indexOf(m.p) < 0)
    }

    // ---- on top
    Menu { id: menu; onOpenChanged: if (!open) bw.grabKeys() }
    QtObject {                                 // quick look loads only while it's in use (it holds a video player)
        id: peek
        property bool open: peekL.item ? peekL.item.open : false
        function show(p, d) { peekL.active = true; peekL.item.show(p, d); }
        function close() { if (peekL.item) peekL.item.close(); peekL.active = false; }
    }
    Loader { id: peekL; anchors.fill: parent; active: false; z: 45; sourceComponent: Peek { bw: me } }
    AskDlg { id: ask; onClosed: bw.grabKeys() }
    ConfirmDlg { id: confirm; onClosed: bw.grabKeys() }
    PropsDlg { id: props; bw: me; onClosed: bw.grabKeys() }
    WithDlg { id: withDlg; bw: me; onClosed: bw.grabKeys() }
    LookDlg { id: lookDlg; onClosed: bw.grabKeys() }
    BatchDlg { id: batch; bw: me; onClosed: bw.grabKeys() }
    SetDlg { id: setDlg; onClosed: bw.grabKeys() }
    KeysDlg { id: keysDlg; onClosed: bw.grabKeys() }
    NetDlg { id: netDlg; bw: me; onClosed: bw.grabKeys() }
    SpaceDlg { id: spaceDlg; bw: me; onClosed: bw.grabKeys() }

    // for testing (ipc)
    function test(k) {
        if (k === "menu") itemMenu(Qt.point(400, 300));
        else if (k === "bg") bgMenu(Qt.point(400, 300));
        else if (k === "props") props.show(selList().length ? selList() : [here]);
        else if (k === "look") lookDlg.show(selList());
        else if (k === "keys") keysDlg.show();
        else if (k === "set") setDlg.show();
        else if (k === "with") openWithAsk();
        else if (k === "peek") { let it = item(cur); if (it) peek.show(it.path, it.dir); }
        else if (k === "rename") renameAsk();
        else if (k === "net") netDlg.show(null);
        else if (k === "poke") poke();
        else if (k === "visit") { Store.set("visitors", true); bw.lastTalk = 0; let ks = Object.keys(Store.looks).filter(x => Store.looks[x].art); let lk = Store.looks[ks[0]];
            bw.visitorBody = lk.color || Cute.pink; bw.visitorArt = lk.art; let r = Talk.visit(lk.art, Store.base(ks[0])); bw.say(r[0], "happy"); visitTalk.line = r[1]; visitTalk.restart(); visitBye.restart(); }
        else if (k.startsWith("elev ")) { bw.elev = Number(k.slice(5)); }
        else if (k.startsWith("hour ")) { bw.hourNow = Number(k.slice(5)); bw.lastTalk = 0; bw.napping = bw.bedtime; }
        else if (k === "space") spaceDlg.show(here);
        else if (k === "tidy") tidyAsk();
        else if (k === "handin") handInAsk();
        else if (k.startsWith("due ")) { let d = parseDay(k.slice(4)); Store.setDue(selList().length ? selList() : [here], d); say("due " + d); }
        else if (k === "nag") dueNag();
        else if (k === "confirmok") confirm.ok();
        else if (k === "askok") ask.ok();
        else if (k.startsWith("pick ")) { let n = k.slice(5); for (let i = 0; i < items.count; i++) if (items.get(i).name === n) { pickOnly(i); break; } }
        else if (k === "idle") { let r = Talk.idle(new Date()); say(r[0], r[1]); }
        else if (k.startsWith("savename ")) saveName.text = k.slice(9);
        else if (k.startsWith("dragpic ")) { let it = item(cur >= 0 ? cur : 0); prepDrag(kindOf(it.name, it.dir), "", "", ""); Qt.callLater(() => dragPic.grabToImage(r => r.saveToFile(k.slice(8)))); }
        else if (k.startsWith("vim ")) for (let c of k.slice(4)) vimKey(c, false);
        else if (k.startsWith("tab ")) newTab(k.slice(4), false);
        else if (k.startsWith("switch ")) switchTab(parseInt(k.slice(7)));
        else if (k.startsWith("go ")) go(k.slice(3));
        else if (k === "up") up();
        else if (k === "list") console.log("BURROW-LIST", tab, here, inTrash, "DIR=" + dir.folder + "#" + dir.count + "#" + dir.status + "#behind=" + loaderBehind, JSON.stringify(Array.from({ length: items.count }, (_, i) => items.get(i).path)));
        else if (k === "close") { menu.close(); peek.close(); for (let d of [ask, confirm, props, withDlg, lookDlg, batch, setDlg, keysDlg, netDlg, spaceDlg]) d.open = false; }
    }
}
