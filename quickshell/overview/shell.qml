// Workspace overview (like Mission Control), in the Rhodochrosite pink palette.
// Started at login by ~/.config/hypr/config/autostart.lua:  qs -c overview -d
// Toggle (Super+Tab):  qs -c overview ipc call overview toggle
// Click a card, or use arrows + Enter (1-9 jump straight to a workspace), Esc / Super+Tab closes.
// Window previews are captured once each time it opens (not live), to keep the GPU cool.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "pixelui" // PIXEL

ShellRoot {
    id: root

    // palette: Rhodochrosite Light (see ~/.config/cute/colors.json)
    // dark mode keeps its fixed colours; light mode follows my pastel palette
    readonly property color cBase: Cute.isLight ? Cute.base : "#482a37"
    readonly property color cCard: Cute.isLight ? Cute.mantle : "#3f2531"
    readonly property color cWin: Cute.isLight ? Cute.surface1 : "#5a3646"
    readonly property color cAccent: Cute.isLight ? Cute.accent : "#ff8fb1"
    function wsHue(id) { return Cute.isLight ? cAccent : ["#ff8fb1", "#ffb38f", "#c9a0ff", "#8fdccd", "#f5dfa8", "#ff9fd0"][((id || 1) - 1) % 6]; }      // each workspace its own candy colour
    readonly property color cAccent2: Cute.isLight ? Cute.pink : "#ffc8e6"
    readonly property color cText: Cute.isLight ? Cute.text : "#fff2f6"
    readonly property color cSub: Cute.isLight ? Cute.subtext : "#d8b4c3"
    readonly property string font: "Pixelon UI"

    property bool open: false
    property bool shown: false          // true while open or fading out
    property int sel: 0
    // a soft bloop (from the UI sound kit) when the selection moves
    onSelChanged: if (root.open) Quickshell.execDetached(["pw-play", "--volume=0.25",
        Quickshell.env("HOME") + "/.config/cute/sounds/kit/reusables/draggable/tick.wav"])
    readonly property var titles: ["where to next?", "pick a workspace", "hop hop!", "your little rooms"]
    readonly property var titleArt: ["love", "flower", "sparkle", "bow"]
    property int mood: 0
    property var wsList: []
    property int rev: 0                 // bumps on each open, so previews are captured fresh

    // window + workspace data comes straight from hyprctl (Quickshell's cached copy can lag behind
    // moves that don't switch workspace). Refreshed on open, after our own changes, and on Hyprland events.
    property var info: ({ c: ({}), w: [] })
    property bool selectCurrent: false
    property bool fetchAgain: false
    Process {
        id: fetcher
        command: ["sh", "-c", "printf '{\"c\":'; hyprctl -j clients; printf ',\"w\":'; hyprctl -j workspaces; printf '}'"]
        stdout: StdioCollector { onStreamFinished: if (!swapper.running) root.parseInfo(text) }
        onExited: if (root.fetchAgain) { root.fetchAgain = false; root.fetch(); }
    }
    function fetch() {
        if (swapper.running) return;   // mid-swap the layout is half-moved: wait, swapper refreshes when done
        if (fetcher.running) root.fetchAgain = true; else fetcher.running = true;
    }
    function parseInfo(text) {
        let d;
        try { d = JSON.parse(text); } catch (e) { return; }
        let c = {};
        (d.c || []).forEach(x => { c[String(x.address).replace(/^0x/, "")] = x; });
        let ids = (d.w || []).filter(w => typeof w.id === "number" && w.id > 0 && w.id !== 77).map(w => w.id).sort((a, b) => a - b);
        root.info = { c: c, w: ids };
        // only rebuild the cards when the set of workspaces changed (no flicker / pop-in replay)
        if (ids.join(",") !== root.wsList.map(w => w.id).join(",")) {
            let keep = root.wsList[root.sel] ? root.wsList[root.sel].id : -1;
            root.wsList = ids.map(id => ({ id: id }));
            let want = root.selectCurrent ? (Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1) : keep;
            root.sel = Math.max(0, ids.indexOf(want));
        } else if (root.selectCurrent) {
            let cur = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1;
            root.sel = Math.max(0, ids.indexOf(cur));
        }
        root.selectCurrent = false;
        root.rev++;
    }
    function clientOf(t) { root.rev; return (t && root.info.c[String(t.address).replace(/^0x/, "")]) || null; }
    function wsOf(t) { let c = root.clientOf(t); return c && c.workspace ? c.workspace.id : -1; }
    Connections {   // live: refresh while open whenever windows/workspaces change
        target: Hyprland
        function onRawEvent(ev) {
            if (root.open && /^(openwindow|closewindow|movewindow|createworkspace|destroyworkspace|changefloatingmode|fullscreen|resizewindow)/.test(ev.name))
                liveFetch.restart();
        }
    }
    Timer { id: liveFetch; interval: 30; onTriggered: { root.fetch(); settle.restart(); } }

    function rebuild() {
        Hyprland.refreshMonitors();
        Hyprland.refreshToplevels();
        root.selectCurrent = true;
        root.fetch();
        root.mood = Math.floor(Math.random() * 4);
    }
    function toggle() { if (root.open) root.close(); else { root.rebuild(); root.shown = true; root.open = true; } }
    function close() { root.open = false; }
    function go(i) {
        let w = root.wsList[i];
        if (!w) return;
        root.close();
        Hyprland.dispatch('hl.dsp.focus({workspace="' + w.id + '"})');
    }
    // closing apps: middle-click a window preview, or Ctrl+Q closes the target window
    // (the one under the mouse, else the most recently used one on the selected workspace)
    property var hoverWin: null
    readonly property var target: {
        root.rev;
        let ws = root.wsList[root.sel];
        if (!ws) return null;
        if (root.hoverWin && root.wsOf(root.hoverWin) === ws.id) return root.hoverWin;
        let list = root.windowsOf(ws).slice().sort((a, b) =>
            (root.clientOf(a).focusHistoryID ?? 99) - (root.clientOf(b).focusHistoryID ?? 99));
        return list.length ? list[0] : null;
    }
    function closeWin(t) {
        if (!t) return;
        if (root.hoverWin === t) root.hoverWin = null;
        if (t.wayland && typeof t.wayland.close === "function") t.wayland.close();
        else Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.window.close({ window = \"address:0x" + String(t.address).replace(/^0x/, "") + "\" })"]);
        Quickshell.execDetached(["pw-play", "--volume=0.3",
            Quickshell.env("HOME") + "/.config/cute/sounds/kit/reusables/dropdown/click.wav"]);
        afterClose.restart();
    }
    Timer {   // let the app close, then refresh the previews
        id: afterClose
        interval: 350
        onTriggered: { root.refreshAll(); settle.restart(); }
    }

    // reorder: swap two workspaces' windows (Hyprland sorts workspaces by number, so "moving" a
    // workspace means trading its windows with the other one). follow = false: you stay where you are.
    property int dragFrom: -1
    property int dropOn: -1
    function swap(i, j) {
        let a = root.wsList[i], b = root.wsList[j];
        if (!a || !b || i === j) return;
        if (swapper.running) return;
        let wa = root.windowsOf(a).map(t => t.address), wb = root.windowsOf(b).map(t => t.address);
        // one move at a time, in order, through a parking workspace, so the two sets never mix:
        // A -> park, B -> A, park -> B
        const PARK = 77;
        let mv = (addr, ws) => "hyprctl dispatch 'hl.dsp.window.move({ window = \"address:0x"
            + String(addr).replace(/^0x/, "") + "\", workspace = " + ws + ", follow = false })' >/dev/null; sleep 0.02";
        let steps = [].concat(wa.map(x => mv(x, PARK)), wb.map(x => mv(x, a.id)), wa.map(x => mv(x, b.id)));
        if (!steps.length) return;
        swapper.command = ["sh", "-c", steps.join("; ")];
        root.popIds = [a.id, b.id];
        // show the result right away; the real moves catch up in the background
        let A = new Set(wa.map(x => String(x).replace(/^0x/, ""))), B = new Set(wb.map(x => String(x).replace(/^0x/, "")));
        root.patchClients((k, c) => A.has(k) ? { workspace: { id: b.id, name: String(b.id) } }
                                  : B.has(k) ? { workspace: { id: a.id, name: String(a.id) } } : null);
        swapper.running = true;
        root.sel = j;
        Quickshell.execDetached(["pw-play", "--volume=0.3",
            Quickshell.env("HOME") + "/.config/cute/sounds/kit/reusables/switch/sfx.wav"]);
    }
    Process {
        id: swapper
        // when all moves are done: refresh now, and again once the layout animation has settled
        onExited: { root.refreshAll(); settle.restart(); }
    }
    // smooth swaps: cards hold a still picture of their old contents while windows move underneath,
    // then fade it away once the new previews have been captured
    signal freezeCards()
    signal thawCards()
    // optimistic update: change our copy of the window data now, bounce the touched cards
    function patchClients(fn) {
        let c = {}, w = root.info.w.slice();
        for (let k in root.info.c) {
            let ch = fn(k, root.info.c[k]);
            c[k] = ch ? Object.assign({}, root.info.c[k], ch) : root.info.c[k];
            if (ch && ch.workspace && w.indexOf(ch.workspace.id) === -1) w.push(ch.workspace.id);
        }
        w.sort((x, y) => x - y);
        root.info = { c: c, w: w };
        if (w.join(",") !== root.wsList.map(x => x.id).join(",")) {
            let keep = root.wsList[root.sel] ? root.wsList[root.sel].id : -1;
            root.wsList = w.map(id => ({ id: id }));
            root.sel = Math.max(0, w.indexOf(keep));
        }
        root.rev++;
        root.thawCards();   // triggers the bounce on the touched cards
    }
    property var popIds: []   // workspaces touched by the last swap/move: they bounce when revealed
    Timer { id: thaw; interval: 280; onTriggered: root.thawCards() }
    Timer { id: settle; interval: 450; onTriggered: root.refreshAll() }
    // the refresh calls answer asynchronously: redraw the previews a moment later, with the new positions
    function refreshAll() { Hyprland.refreshToplevels(); root.fetch(); }
    // drag one window: onto another card = move it there, onto "＋ new workspace" = its own workspace
    property var winDrag: null          // the window being dragged
    property int winDropOn: -1          // card index under the cursor, -2 = the new-workspace zone
    property point ghostPos: Qt.point(0, 0)
    property var winSwapWith: null      // window under the cursor on the same workspace: swap places with it
    property var winItems: []           // window preview items, for hit-testing while dragging
    function winUnder(p) {              // p in win.contentItem coordinates
        for (let it of root.winItems) {
            if (!it || !it.visible || it.modelData === root.winDrag) continue;
            let r = it.mapToItem(win.contentItem, 0, 0);
            if (p.x >= r.x && p.x <= r.x + it.width && p.y >= r.y && p.y <= r.y + it.height) return it.modelData;
        }
        return null;
    }
    function swapWins(a, b) {
        if (!a || !b || swapper.running) return;
        let ad = x => "address:0x" + String(x.address).replace(/^0x/, "");
        // the swap warps the mouse to the window: remember where it was and put it back
        swapper.command = ["sh", "-c",
            "p=$(hyprctl cursorpos); x=${p%%,*}; y=${p##*, }; "
            + "hyprctl dispatch 'hl.dsp.window.swap({ window = \"" + ad(a) + "\", target = \"" + ad(b) + "\" })' >/dev/null; "
            + "back() { hyprctl dispatch \"hl.dsp.cursor.move({ x = $x, y = $y })\" >/dev/null; }; back; sleep 0.05; back"];
        root.popIds = [root.wsOf(a)];
        let ka = String(a.address).replace(/^0x/, ""), kb = String(b.address).replace(/^0x/, "");
        let ca = root.info.c[ka], cb = root.info.c[kb];
        if (ca && cb) root.patchClients((k, c) => k === ka ? { at: cb.at, size: cb.size }
                                                : k === kb ? { at: ca.at, size: ca.size } : null);
        swapper.running = true;
        root.fetch();
        Quickshell.execDetached(["pw-play", "--volume=0.3",
            Quickshell.env("HOME") + "/.config/cute/sounds/kit/reusables/switch/sfx.wav"]);
    }
    property Item newZoneItem: null     // the "＋ new workspace" drop zone (set by it, so cards can reach it)
    function freeWorkspaceId() {
        let used = root.info.w;
        for (let i = 1; i < 100; i++) if (used.indexOf(i) === -1 && i !== 77) return i;
        return 99;
    }
    function moveWin(t, wsId) {
        if (!t || swapper.running) return;
        if (root.wsOf(t) === wsId) return;
        swapper.command = ["hyprctl", "dispatch", "hl.dsp.window.move({ window = \"address:0x"
            + String(t.address).replace(/^0x/, "") + "\", workspace = " + wsId + ", follow = false })"];
        root.popIds = [root.wsOf(t), wsId];
        let kt = String(t.address).replace(/^0x/, "");
        root.patchClients((k, c) => k === kt ? { workspace: { id: wsId, name: String(wsId) } } : null);
        swapper.running = true;
        Quickshell.execDetached(["pw-play", "--volume=0.3",
            Quickshell.env("HOME") + "/.config/cute/sounds/kit/reusables/toggle/sfx.wav"]);
    }
    function dropWin() {
        let t = root.winDrag, to = root.winDropOn, sw = root.winSwapWith;
        root.winDrag = null; root.winDropOn = -1; root.winSwapWith = null;
        if (!t) return;
        if (sw && root.wsOf(sw) === root.wsOf(t)) { root.swapWins(t, sw); return; }
        if (to === -2) root.moveWin(t, root.freeWorkspaceId());
        else if (to >= 0 && root.wsList[to]) root.moveWin(t, root.wsList[to].id);
    }

    function cardAt(p) {   // index of the card under a point in grid coordinates
        for (let i = 0; i < cards.count; i++) {
            let it = cards.itemAt(i);
            if (!it) continue;
            let r = it.mapToItem(grid, 0, 0);
            if (p.x >= r.x && p.x <= r.x + it.width && p.y >= r.y && p.y <= r.y + grid.cardH) return i;
        }
        return -1;
    }

    function windowsOf(ws) {
        root.rev;
        return Hyprland.toplevels.values.filter(t => {
            let c = root.clientOf(t);
            return c && c.workspace && c.workspace.id === ws.id && c.size && !c.hidden;
        });
    }

    // These are created when you open them and thrown away after they fade out, like the panels.
    DripLayer {}                 // closing windows drip like water (DripLayer.qml)

    LazyLoader {                 // Super + /: shortcut list (Cheatsheet.qml)
        id: keysBox
        Cheatsheet { theme: root; onShownChanged: if (!shown) Qt.callLater(root.unload, keysBox) }
    }
    LazyLoader {                 // Super + J: one line into the Notes panel
        id: noteBox
        QuickNote { theme: root; onVisibleChanged: if (!visible) Qt.callLater(root.unload, noteBox); onKeepChanged: if (!keep) Qt.callLater(root.unload, noteBox) }
    }
    LazyLoader {                 // Super + Shift + E, and once each evening: how was today? (MoodCheck.qml → Emotion Logbook)
        id: moodBox
        MoodCheck { theme: root; onVisibleChanged: if (!visible) Qt.callLater(root.unload, moodBox) }
    }
    IpcHandler {
        target: "mood"
        function toggle(): void { let p = root.load(moodBox); if (p.open) p.close(); else p.show(); }
    }
    // ask once in the evening (cute-mood due: from 20:30, not done or snoozed), never in focus mode or over a full-screen app
    Process {
        id: moodDue
        command: ["sh", "-c", "[ -e \"$HOME/.local/state/focus-mode\" ] && echo no || \"$HOME/.local/bin/cute-mood\" due"]
        stdout: StdioCollector { onStreamFinished: {
            let fs = Hyprland.focusedMonitor && Hyprland.focusedMonitor.activeWorkspace && Hyprland.focusedMonitor.activeWorkspace.hasFullscreen;
            if (text.trim() === "yes" && !fs && !(moodBox.item && moodBox.item.open)) root.load(moodBox).show();
        } }
    }
    Timer { interval: 5 * 60 * 1000; repeat: true; running: true; onTriggered: { let h = new Date().getHours() + new Date().getMinutes() / 60; if (h >= 20.5 && h < 23) moodDue.running = true; } }   // only asks 20:30–23:00 (cute-mood)

    LazyLoader {                 // Super + . : emoji and kaomoji
        id: emojiBox
        EmojiPicker { theme: root; onVisibleChanged: if (!visible) Qt.callLater(root.unload, emojiBox) }
    }
    readonly property int appsAwake: DesktopEntries.applications.values.length      // reads the list of apps at login, so the first open is instant
    LazyLoader {                 // Super + C: clipboard
        id: clipBox
        CuteClips { theme: root; onVisibleChanged: if (!visible) Qt.callLater(root.unload, clipBox) }
    }
    IpcHandler {
        target: "clips"
        function toggle(): void { let c = root.load(clipBox); if (c.open) c.close(); else c.show(); }
        function tab(d: int): void { if (clipBox.item) clipBox.item.turn(d); }                                  // for testing
        function move(dx: int, dy: int): void { if (clipBox.item) clipBox.item.step(dx, dy); }
        function where(): string { let c = clipBox.item; return c ? c.want + " " + c.at + "/" + c.hits.length : "closed"; }
    }
    LazyLoader {                 // Super + W: wallpapers
        id: wallBox
        CuteWalls { theme: root; onVisibleChanged: if (!visible) Qt.callLater(root.unload, wallBox) }
    }
    IpcHandler {
        target: "walls"
        function toggle(): void { let c = root.load(wallBox); if (c.open) c.close(); else c.show(); }
    }
    LazyLoader {                 // Super + D: launcher
        id: goBox
        Launcher { theme: root; onVisibleChanged: if (!visible && !later) Qt.callLater(root.unload, goBox); onLaterChanged: if (!visible && !later) Qt.callLater(root.unload, goBox) }
    }
    IpcHandler {
        target: "launcher"
        function toggle(): void { let l = root.load(goBox); if (l.open) l.close(); else l.show(); }
        function search(text: string): void { if (goBox.item) goBox.item.line.text = text; }         // for testing
        function pick(): void { if (goBox.item) goBox.item.pick(); }
        function list(): string { return goBox.item ? goBox.item.hits.map(h => h.kind + ": " + h.name + " | " + h.sub).join("\n") : "closed"; }
    }
    function unload(box) { let i = box.item; if (i && !i.open && !i.keep && !(i.visible ?? i.shown)) box.active = false; }
    function load(box) { box.active = true; return box.item; }
    IpcHandler {
        target: "keys"
        function toggle(): void { root.load(keysBox).toggle(); }
        function close(): void { if (keysBox.item) keysBox.item.close(); }
        function page(n: int): void { let c = keysBox.item; if (c) { c.query = ""; c.page = Math.max(0, Math.min(c.pages.length - 1, n)); } }
        function search(text: string): void { if (keysBox.item) keysBox.item.query = text; }
    }
    IpcHandler {
        target: "note"
        function toggle(): void { let n = root.load(noteBox); if (n.open) n.close(); else n.show(); }
        function type(text: string): void { if (noteBox.item) noteBox.item.line.text = text; }       // for testing
        function save(): void { if (noteBox.item) noteBox.item.save(); }
        function loaded(): string { return "keys " + !!keysBox.item + ", note " + !!noteBox.item + ", emoji " + !!emojiBox.item; }
    }
    IpcHandler {
        target: "emoji"
        function toggle(): void { let p = root.load(emojiBox); if (p.open) p.close(); else p.show(); }
        function search(text: string): void { if (emojiBox.item) emojiBox.item.line.text = text; }   // for testing
        function tab(): void { if (emojiBox.item) emojiBox.item.swap(); }
        function pick(): void { if (emojiBox.item) emojiBox.item.pick(); }
    }
    CuteGate { id: gate; theme: root }      // admin password pop-up (cute-polkit on|off, gate.json)
    KeyCast { gate: gate }        // showcase mode: the keys I press, at the bottom (cute-showcase, Super+R)
    Toolbox { theme: root }       // Super+Shift+J notes, Super+K calculator, Super+Shift+Z M D timer, system, draw
    LazyLoader {                  // the screenshot drawing desk (cute-cam "draw on it", through ~/.local/share/cute-paint/satty)
        id: paintBox
        PaintDesk { theme: root; onVisibleChanged: if (!visible) Qt.callLater(() => { if (paintBox.item && !paintBox.item.visible) paintBox.active = false; }) }
    }
    IpcHandler {
        target: "paint"
        function open(i: string, o: string, df: string): string { paintBox.active = true; paintBox.item.begin(i, o, df); return "ok"; }
        function busy(): string { return paintBox.item && paintBox.item.open ? "yes" : "no"; }
        function close(): string { if (paintBox.item) paintBox.item.finish("cancel"); return "ok"; }
    }
    LazyLoader {                  // Super + , : my settings workshop
        id: shopBox
        Workshop { theme: root; onVisibleChanged: if (!visible) Qt.callLater(root.unload, shopBox) }
    }
    IpcHandler {
        target: "workshop"
        function toggle(p: string): string {
            let w = shopBox.item;
            if (w && w.open && (!p || p === w.pages[w.page].id)) w.close();
            else { shopBox.active = true; shopBox.item.show(p); }
            return "ok";
        }
        function close(): string { if (shopBox.item) shopBox.item.close(); return "ok"; }
        function status(): string { return shopBox.item && shopBox.item.open ? shopBox.item.pages[shopBox.item.page].id : "closed"; }
    }
    LazyLoader {                 // Super + Shift + S: screenshots (CuteCam.qml, started by ~/.local/bin/cute-cam)
        id: camBox
        CuteCam { theme: root; onVisibleChanged: if (!visible) Qt.callLater(() => { if (camBox.item && !camBox.item.visible) camBox.active = false; }) }
    }
    LazyLoader {                 // Super + Shift + C: colour picker (CuteDrop.qml, started by ~/.local/bin/cute-cam color)
        id: dropBox
        CuteDrop { theme: root; onVisibleChanged: if (!visible) Qt.callLater(() => { if (dropBox.item && !dropBox.item.visible) dropBox.active = false; }) }
    }
    IpcHandler {
        target: "drop"
        function begin(img: string, mon: string): string { let c = root.load(dropBox), s = Quickshell.screens.find(x => x.name === mon); if (s) c.screen = s; c.begin(img); return "ok"; }
        function busy(): string { return dropBox.item && dropBox.item.open ? "yes" : "no"; }
        function close(): void { if (dropBox.item) dropBox.item.cancel(); }
    }
    LazyLoader {                 // right click on the desktop: the hedgehog's menu (DeskMenu.qml)
        id: deskBox
        DeskMenu { theme: root; onVisibleChanged: if (!visible) Qt.callLater(() => { if (deskBox.item && !deskBox.item.visible) deskBox.active = false; }) }
    }
    IpcHandler {
        target: "deskmenu"
        function at(mon: string, x: int, y: int): string { let c = root.load(deskBox), s = Quickshell.screens.find(q => q.name === mon); if (s) c.screen = s; c.at(x, y); return "ok"; }
        function close(): void { if (deskBox.item) deskBox.item.close(); }
    }
    function camOn(mon) { let c = load(camBox), s = Quickshell.screens.find(x => x.name === mon); if (s) c.screen = s; return c; }
    IpcHandler {
        target: "cam"
        function begin(img: string, mode: string, mon: string): string { root.camOn(mon).begin(img, mode); return "ok"; }
        function whole(img: string, mode: string, mon: string): string { root.camOn(mon).whole(img, mode); return "ok"; }
        function busy(): string { return camBox.item && camBox.item.open ? "yes" : "no"; }
        function close(): void { if (camBox.item) camBox.item.cancel(); }
    }
    readonly property bool screenTimeOn: ScreenTime.loaded   // starts the screen-time counter (ScreenTime.qml)
    PanelHost {}                 // Super + M V N S B: music, volume, network, calendar, system (Panels.qml)

    IpcHandler {
        target: "overview"
        function toggle(): void { root.toggle(); }
        function close(): void { root.close(); }
    }

    PanelWindow {
        id: win
        visible: root.shown
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "overview"
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand

        // monitor size in layout pixels (what window positions are measured in)
        readonly property var mon: Hyprland.focusedMonitor
        readonly property real monX: mon && mon.lastIpcObject ? mon.lastIpcObject.x : 0
        readonly property real monY: mon && mon.lastIpcObject ? mon.lastIpcObject.y : 0
        readonly property real monW: mon && mon.scale ? mon.width / mon.scale : width
        readonly property real monH: mon && mon.scale ? mon.height / mon.scale : height

        property real fade: root.open ? 1 : 0
        Behavior on fade { NumberAnimation { duration: root.open ? 220 : 150; easing.type: root.open ? Easing.OutCubic : Easing.InCubic } }
        onFadeChanged: if (fade === 0 && !root.open) root.shown = false

        Rectangle {   // dim backdrop with a soft pink glow from below, click to close
            anchors.fill: parent
            opacity: win.fade
            gradient: Gradient {
                GradientStop { position: 0.0; color: Cute.isLight ? Qt.alpha("#f2c3dd", 0.88) : Qt.alpha(Cute.crust, 0.9) }      // light: a soft candy veil, not a dark plum one
                GradientStop { position: 1.0; color: Cute.isLight ? Qt.alpha("#d6c3f4", 0.9) : Qt.alpha(Cute.base, 0.9) }
            }
            MouseArea { anchors.fill: parent; onClicked: root.close() }
        }

        Repeater {   // big soft colour blobs drifting slowly behind everything
            model: [[0.18, 0.28, "#ff8fb1", 0.3], [0.82, 0.72, "#a98bff", 0.28], [0.62, 0.18, "#ffc39e", 0.26], [0.25, 0.85, "#8fd8ff", 0.22]]
            delegate: PxRect {
                id: blob
                required property var modelData
                required property int index
                width: win.width * 0.42; height: width; radius: width / 2
                visible: Cute.isLight
                x: win.width * modelData[0] - width / 2 + dx
                y: win.height * modelData[1] - height / 2 + dy
                property real dx: 0
                property real dy: 0
                opacity: win.fade
                gradient: Gradient {
                    orientation: Gradient.Vertical
                    GradientStop { position: 0.0; color: Qt.alpha(blob.modelData[2], blob.modelData[3]) }
                    GradientStop { position: 1.0; color: Qt.alpha(blob.modelData[2], 0) }
                }
                layer.enabled: true
                layer.effect: MultiEffect { blurEnabled: true; blur: 1.0; blurMax: 64 }
                SequentialAnimation on dx {
                    running: root.open; loops: Animation.Infinite
                    NumberAnimation { to: 60 - blob.index * 25; duration: 7000 + blob.index * 1300; easing.type: Easing.InOutSine }
                    NumberAnimation { to: -50 + blob.index * 20; duration: 7000 + blob.index * 1300; easing.type: Easing.InOutSine }
                }
                SequentialAnimation on dy {
                    running: root.open; loops: Animation.Infinite
                    NumberAnimation { to: -40 + blob.index * 15; duration: 9000 + blob.index * 900; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 45 - blob.index * 10; duration: 9000 + blob.index * 900; easing.type: Easing.InOutSine }
                }
            }
        }

        Item {   // a little night town along the bottom: plum houses, candy windows that switch on and off
            id: town
            visible: !Cute.isLight
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: win.height * 0.1
            opacity: win.fade
            property int tick: 0
            Timer { running: root.shown && town.visible; repeat: true; interval: 1400; onTriggered: town.tick++ }
            Canvas {
                id: townArt
                anchors.fill: parent
                property int tick: town.tick
                onTickChanged: requestPaint()
                onWidthChanged: requestPaint()
                onPaint: {
                    let g = getContext("2d"), W = width, H = height, u = 6;
                    g.reset();
                    let rnd = s => { s = Math.sin(s * 127.1 + 311.7) * 43758.5453; return s - Math.floor(s); };
                    let lit = ["#ff8fb1", "#f5dfa8", "#c9a0ff", "#8fdccd", "#ffb38f", "#ff9fd0"];
                    let x = -u * 3, k = 0;                         // one low row: a quiet skyline, not a crowd
                    while (x < W) {
                        let bw = (10 + Math.floor(rnd(k) * 12)) * u, bh = Math.round(H * (0.45 + rnd(k + 9) * 0.55) / u) * u;
                        let top = H - bh;
                        g.fillStyle = String(Cute.mantle);
                        g.fillRect(x, top, bw, bh);
                        g.fillStyle = String(Cute.base);
                        g.fillRect(x, top, bw, u);                                     // roof edge
                        if (rnd(k + 3) > 0.75) { g.fillRect(x + bw / 2 - u, top - 3 * u, u * 2, 3 * u); }   // chimney / antenna
                        for (let wy = top + 3 * u; wy < H - 2 * u; wy += 5 * u)
                            for (let wx = x + 3 * u; wx < x + bw - 3 * u; wx += 5 * u) {
                                let on = rnd(wx * 0.37 + wy * 1.7 + Math.floor((townArt.tick + rnd(wx + wy) * 7) / 3) * 13.1) > 0.82;
                                if (!on) continue;
                                g.fillStyle = lit[Math.floor(rnd(wx + wy * 3) * lit.length)];
                                g.globalAlpha = 0.7;
                                g.fillRect(wx, wy, u * 2, u * 2);
                                g.globalAlpha = 1;
                            }
                        x += bw + (rnd(k + 5) > 0.5 ? 2 * u : 0); k++;
                    }
                }
            }
        }

        Item {   // the night sky's small surprises: a moon, a shooting star now and then, smoke from the chimneys
            id: sky
            anchors.fill: parent
            visible: !Cute.isLight
            opacity: win.fade
            // moon with a soft pixel halo
            Item {
                x: win.width - 190; y: 70
                Repeater { model: 3; Rectangle { required property int index; readonly property int r: 34 + index * 14
                    x: 24 - r; y: 24 - r; width: r * 2; height: r * 2; radius: r; color: "transparent"
                    border.width: 6; border.color: Qt.alpha("#f5dfa8", 0.09 - index * 0.025) } }
                PixSprite { art: "moon"; c: 6; accent: "#f5dfa8"; body: "#f5dfa8" }
            }
            // shooting star: every 6–11 s, a bright head with a fading pixel tail
            Item {
                id: shoot
                property real t: -1
                property real sx: 0
                property real sy: 0
                visible: t >= 0 && t <= 1
                x: Math.round((sx - t * win.width * 0.35) / 4) * 4
                y: Math.round((sy + t * win.height * 0.18) / 4) * 4
                opacity: t < 0.15 ? t / 0.15 : t > 0.8 ? (1 - t) / 0.2 : 1
                Repeater { model: 7; Rectangle { required property int index
                    x: index * 8; y: -index * 4; width: index ? 6 : 8; height: index ? 4 : 8
                    color: index ? "#ffc8e6" : "#fff3e2"; opacity: 1 - index * 0.13 } }
                SequentialAnimation {
                    running: root.shown && sky.visible; loops: Animation.Infinite
                    PauseAnimation { duration: 2500 }
                    ScriptAction { script: { shoot.sx = win.width * (0.45 + Math.random() * 0.5); shoot.sy = win.height * (0.04 + Math.random() * 0.18); } }
                    NumberAnimation { target: shoot; property: "t"; from: 0; to: 1; duration: 900; easing.type: Easing.InQuad }
                    PropertyAction { target: shoot; property: "t"; value: -1 }
                    PauseAnimation { duration: 3500 + Math.random() * 5000 }
                }
            }
            // chimney smoke: a few puffs rising from the town's roofs
            Repeater {
                model: 3
                Item {
                    id: puff
                    required property int index
                    property real t: 0
                    x: Math.round(win.width * (0.17 + index * 0.31) / 4) * 4
                    y: win.height - town.height - 20 - Math.round(t * 70 / 4) * 4
                    opacity: (1 - t) * 0.45
                    Rectangle { x: Math.round(Math.sin(puff.t * 6 + puff.index) * 3) * 4; width: 8 + Math.round(puff.t * 2) * 4; height: width; color: Cute.subtext0 }
                    NumberAnimation on t { running: root.shown && sky.visible; from: 0; to: 1; duration: 3200 + puff.index * 700; loops: Animation.Infinite }
                }
            }
        }

        Repeater {   // pixel hearts, flowers, bows and sparkles floating up, moving in whole pixels (only while open)
            model: Cute.isLight ? 26 : 12
            delegate: PixSprite {
                id: fl
                required property int index
                readonly property real seed: (index * 0.6180339) % 1
                readonly property real seed2: (index * 0.4142135) % 1
                art: ["love", "flower", "star", "sparkle", "dot", "bow", "love", "dot", "flower", "star"][index % 10]
                accent: ["#ff8fb1", "#ffc8e6", "#e6c6ff", "#ffd6b8", "#ffb3c7", "#fff2f6"][index % 6]
                c: seed > 0.6 ? 4 : seed > 0.25 ? 3 : 2
                property real t: seed                       // 0..1 loop, staggered start
                readonly property real rise: t % 1
                x: Math.round((seed2 * win.width + Math.sin(rise * Math.PI * 2 * (1 + seed * 2) + index) * (25 + seed2 * 45)) / c) * c
                y: Math.round((win.height + 30 - rise * (win.height + 80)) / c) * c
                opacity: win.fade * 0.7 * Math.round(Math.sin(Math.PI * rise) * 5) / 5
                NumberAnimation on t {
                    running: root.shown
                    from: fl.seed; to: fl.seed + 1
                    duration: 9000 + fl.seed2 * 6000
                    loops: Animation.Infinite
                }
            }
        }

        Repeater {   // little twinkles: dot, plus, sparkle and back, like an old game
            model: 14
            delegate: Item {
                id: tw
                required property int index
                readonly property real a: (index * 0.7548776) % 1
                readonly property real b: (index * 0.5698403) % 1
                property int frame: 0
                x: Math.round(a * win.width); y: Math.round(b * win.height)
                opacity: win.fade
                PixSprite {
                    anchors.centerIn: parent
                    visible: tw.frame > 0
                    art: ["dot", "dot", "star", "sparkle"][tw.frame]
                    accent: tw.index % 3 ? "#ffe3f0" : "#ffc8e6"
                    c: tw.a > 0.5 ? 3 : 2
                }
                SequentialAnimation on frame {
                    running: root.shown
                    loops: Animation.Infinite
                    PauseAnimation { duration: 300 + tw.index * 420 }
                    PropertyAction { value: 1 }
                    PauseAnimation { duration: 110 }
                    PropertyAction { value: 2 }
                    PauseAnimation { duration: 110 }
                    PropertyAction { value: 3 }
                    PauseAnimation { duration: 320 }
                    PropertyAction { value: 2 }
                    PauseAnimation { duration: 110 }
                    PropertyAction { value: 1 }
                    PauseAnimation { duration: 110 }
                    PropertyAction { value: 0 }
                    PauseAnimation { duration: 2600 + tw.b * 3000 }
                }
            }
        }

        Item {
            id: keys
            anchors.fill: parent
            focus: true
            Keys.onPressed: (e) => {
                let n = root.wsList.length;
                if (Vim.key(e, false) === Qt.Key_Q && (e.modifiers & Qt.ControlModifier)) root.closeWin(root.target);
                else if ((e.modifiers & Qt.ShiftModifier) && n > 1
                         && [Qt.Key_Left, Qt.Key_Right, Qt.Key_Up, Qt.Key_Down].indexOf(Vim.key(e, false)) !== -1) {
                    let step = Vim.key(e, false) === Qt.Key_Left ? -1 : Vim.key(e, false) === Qt.Key_Right ? 1
                             : Vim.key(e, false) === Qt.Key_Up ? -grid.columns : grid.columns;
                    let j = root.sel + step;
                    if (j >= 0 && j < n) root.swap(root.sel, j);
                }
                else if (Vim.key(e, false) === Qt.Key_Escape) root.close();
                else if (Vim.key(e, false) === Qt.Key_Right && n) root.sel = (root.sel + 1) % n;
                else if (Vim.key(e, false) === Qt.Key_Left && n) root.sel = (root.sel - 1 + n) % n;
                else if (Vim.key(e, false) === Qt.Key_Down && n) root.sel = Math.min(n - 1, root.sel + grid.columns);
                else if (Vim.key(e, false) === Qt.Key_Up && n) root.sel = Math.max(0, root.sel - grid.columns);
                else if (Vim.key(e, false) === Qt.Key_Return || Vim.key(e, false) === Qt.Key_Enter || Vim.key(e, false) === Qt.Key_Space) root.go(root.sel);
                else if (Vim.key(e, false) >= Qt.Key_1 && Vim.key(e, false) <= Qt.Key_9) {
                    let id = Vim.key(e, false) - Qt.Key_0;
                    let i = root.wsList.findIndex(w => w.id === id);
                    root.close();
                    Hyprland.dispatch('hl.dsp.focus({workspace="' + id + '"})');
                }
                else return;
                e.accepted = true;
            }
        }
        Connections { target: root; function onOpenChanged() { if (root.open) keys.forceActiveFocus(); } }

        Column {
            anchors.centerIn: parent
            spacing: 22
            opacity: win.fade
            scale: 0.94 + 0.06 * win.fade

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 16
                PixSprite { art: root.titleArt[root.mood]; c: 3; accent: root.cAccent; anchors.verticalCenter: parent.verticalCenter }
                Text {
                    text: root.titles[root.mood]
                    color: Cute.isLight ? "#bc237c" : root.cAccent2
                    font.family: root.font
                    font.pixelSize: 26
                    font.weight: Font.DemiBold
                    style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.35)
                }
                PixSprite { art: root.titleArt[root.mood]; c: 3; accent: root.cAccent; anchors.verticalCenter: parent.verticalCenter }
            }
            Text {   // tiny summary under the title
                anchors.horizontalCenter: parent.horizontalCenter
                topPadding: -14
                bottomPadding: 26            // room for the chick that perches on the picked card
                text: {
                    root.rev;
                    let n = root.wsList.length, a = Object.keys(root.info.c).filter(k => {
                        let c = root.info.c[k]; return c.workspace && c.workspace.id > 0 && c.workspace.id !== 77; }).length;
                    return n + (n === 1 ? " space" : " spaces") + " · " + a + (a === 1 ? " app" : " apps") + " · "
                         + Qt.formatTime(new Date(), "hh:mm");
                }
                color: Cute.isLight ? root.cText : Qt.alpha(root.cSub, 0.75)
                font.family: root.font
                font.pixelSize: 13
            }

            Grid {
                id: grid
                anchors.horizontalCenter: parent.horizontalCenter
                readonly property int n: root.wsList.length
                columns: n <= 2 ? Math.max(1, n) : (n <= 4 ? 2 : (n <= 9 ? 3 : 4))
                spacing: 22
                // card size: fit the grid on screen, keep the monitor's shape
                readonly property real cardW: Math.min(n <= 2 ? 520 : 400,
                    (win.width * 0.86 - (columns - 1) * spacing) / columns,
                    ((win.height * 0.78 - 60) / Math.ceil(Math.max(1, n) / columns) - spacing - 30) * win.monW / win.monH)
                readonly property real cardH: cardW * win.monH / win.monW

                Repeater {
                    id: cards
                    model: root.wsList
                    delegate: Column {
                        id: cell
                        required property var modelData
                        required property int index
                        readonly property bool picked: root.sel === index
                        readonly property color hue: root.wsHue(modelData.id)
                        readonly property bool current: Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === modelData.id
                        readonly property bool dragged: root.dragFrom === index
                        readonly property bool winOver: !!root.winDrag && root.winDropOn === index && !root.winSwapWith
                                                        && root.wsOf(root.winDrag) !== modelData.id
                        readonly property bool dropTarget: (root.dropOn === index && root.dragFrom !== index && root.dragFrom >= 0) || winOver
                        spacing: 8
                        z: dragged ? 10 : 0
                        transform: Translate { id: dragOffset }

                        // pop in one after another, with a little bounce
                        property real pop: 0
                        scale: 0.6 + 0.4 * pop
                        opacity: Math.min(1, pop * 1.4)
                        SequentialAnimation {
                            running: root.open
                            PauseAnimation { duration: 40 + cell.index * 55 }
                            NumberAnimation { target: cell; property: "pop"; from: 0; to: 1; duration: 420; easing.type: Easing.OutBack; easing.overshoot: 2.2 }
                        }
                        Connections { target: root; function onOpenChanged() { cell.pop = root.open ? 0 : 1; } }
                        // the same bouncy pop, replayed when a swap/move changes this card
                        NumberAnimation { id: bounce; target: cell; property: "pop"; from: 0.45; to: 1; duration: 380; easing.type: Easing.OutBack; easing.overshoot: 2.2 }

                        Item {
                        width: grid.cardW; height: grid.cardH

                        PxRect {   // soft pink glow behind the picked card
                            anchors.fill: parent
                            anchors.margins: -9
                            radius: 26
                            color: "transparent"
                            border.width: 9
                            border.color: Qt.alpha(cell.hue, 0.3)
                            opacity: cell.picked ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: 180 } }
                            SequentialAnimation on anchors.margins {
                                running: cell.picked && root.open
                                loops: Animation.Infinite
                                NumberAnimation { to: -13; duration: 900; easing.type: Easing.InOutSine }
                                NumberAnimation { to: -9; duration: 900; easing.type: Easing.InOutSine }
                            }
                        }

                        Repeater {   // little cat ears on every card
                            model: [0.13, 0.27]
                            delegate: PixSprite {
                                required property real modelData
                                art: "topcat"; c: 3
                                body: Cute.isLight ? (cell.picked ? root.cAccent : Qt.tint(root.cCard, Qt.alpha(root.cAccent, 0.35))) : cell.hue
                                accent: Cute.isLight ? (cell.picked ? root.cAccent2 : root.cAccent) : "#fff3e2"
                                x: Math.round(grid.cardW * modelData - width / 2)
                                y: 3 - height - (cell.picked ? 4 : 0)
                                Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                            }
                        }

                        PxRect {
                            id: card
                            anchors.fill: parent
                            radius: 18
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: Qt.lighter(root.cCard, 1.18) }
                                GradientStop { position: 1.0; color: root.cCard }
                            }
                            border.width: cell.picked ? 3 : 2
                            border.color: Cute.isLight ? (cell.picked ? root.cAccent : Qt.alpha(root.cAccent, 0.28)) : cell.hue
                            scale: cell.picked ? 1.035 : 1.0
                            Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                            Behavior on border.width { NumberAnimation { duration: 120 } }

                            Canvas {   // little pixel plusses on the card (painted once)
                                anchors.fill: parent
                                anchors.margins: 4
                                opacity: cell.picked ? 0.9 : 0.55
                                onWidthChanged: requestPaint()
                                onPaint: {
                                    let g = getContext("2d");
                                    g.reset();
                                    g.fillStyle = Qt.rgba(1, 0.78, 0.9, 0.10);
                                    for (let yy = 12, r = 0; yy < height; yy += 22, r++)
                                        for (let xx = (r % 2 ? 23 : 12); xx < width; xx += 22) {
                                            g.fillRect(xx - 3, yy - 1, 6, 2); g.fillRect(xx - 1, yy - 3, 2, 2); g.fillRect(xx - 1, yy + 1, 2, 2);
                                        }
                                }
                            }
                            layer.enabled: true
                            layer.effect: MultiEffect {
                                shadowEnabled: true
                                shadowColor: Qt.rgba(0, 0, 0, 0.45)
                                shadowBlur: 0
                                shadowVerticalOffset: 5
                            }

                            Item {   // windows, placed like on the real screen
                                id: mini
                                anchors.fill: parent
                                anchors.margins: 6
                                clip: true
                                z: 2   // above the card's click area, so windows get their own clicks
                                readonly property real k: width / win.monW

                                Repeater {
                                    model: root.windowsOf(cell.modelData)
                                    delegate: PxRect {
                                        id: w
                                        required property var modelData
                                        readonly property var ipc: root.clientOf(modelData) || ({ at: [0, 0], size: [8, 8] })
                                        Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                                        Behavior on y { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                                        Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                                        Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                                        x: (ipc.at[0] - win.monX) * mini.k
                                        y: (ipc.at[1] - win.monY) * mini.k
                                        width: Math.max(8, ipc.size[0] * mini.k)
                                        height: Math.max(8, ipc.size[1] * mini.k)
                                        radius: 7
                                        color: root.cWin
                                        clip: true
                                        z: ipc.floating ? 2 : 1
                                        readonly property bool isTarget: root.target === w.modelData
                                        border.width: isTarget ? 2.5 : 1
                                        border.color: isTarget ? root.cAccent : Qt.alpha(root.cAccent2, 0.35)

                                        // left click: go there · left drag: move this window · middle: close it
                                        opacity: root.winDrag === w.modelData ? 0.35 : 1
                                        Component.onCompleted: root.winItems = root.winItems.concat([w])
                                        Component.onDestruction: root.winItems = root.winItems.filter(x => x !== w)
                                        PxRect {   // "swap places" highlight when a window from this workspace hovers here
                                            anchors.fill: parent
                                            z: 6
                                            visible: root.winSwapWith === w.modelData
                                            radius: parent.radius
                                            color: Qt.alpha(root.cAccent, 0.3)
                                            border.width: 3; border.color: root.cAccent2
                                            Column {
                                                anchors.centerIn: parent; spacing: 4
                                                PixSprite { art: "rarr"; c: 3; accent: root.cText }
                                                PixSprite { art: "larr"; c: 3; accent: root.cText }
                                            }
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            z: 5
                                            hoverEnabled: true
                                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                            cursorShape: root.winDrag === w.modelData ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                                            property point start
                                            property bool wasDrag: false
                                            onEntered: { if (root.dragFrom < 0 && !root.winDrag) root.sel = cell.index; root.hoverWin = w.modelData; }
                                            onExited: if (root.hoverWin === w.modelData) root.hoverWin = null
                                            onPressed: (m) => {
                                                // plain left drag belongs to the card (swap whole workspaces);
                                                // Alt + drag picks up just this window
                                                if (m.button === Qt.LeftButton && !(m.modifiers & Qt.AltModifier)) { m.accepted = false; return; }
                                                start = Qt.point(m.x, m.y); wasDrag = false;
                                            }
                                            onPositionChanged: (m) => {
                                                if (!(pressedButtons & Qt.LeftButton)) return;
                                                if (!root.winDrag && Math.hypot(m.x - start.x, m.y - start.y) > 10) root.winDrag = w.modelData;
                                                if (root.winDrag !== w.modelData) return;
                                                root.ghostPos = mapToItem(win.contentItem, m.x, m.y);
                                                let g = mapToItem(grid, m.x, m.y);
                                                let nz = root.newZoneItem;
                                                let z = nz ? mapToItem(nz, m.x, m.y) : Qt.point(-1, -1);
                                                root.winDropOn = (nz && z.x >= 0 && z.y >= 0 && z.x <= nz.width && z.y <= nz.height)
                                                    ? -2 : root.cardAt(g);
                                                if (root.winDropOn === -1) root.winDropOn = -2;   // empty space = new workspace too
                                                let o = root.winUnder(root.ghostPos);
                                                root.winSwapWith = (o && root.wsOf(o) === root.wsOf(w.modelData)) ? o : null;
                                            }
                                            onReleased: (m) => {
                                                if (m.button !== Qt.LeftButton || root.winDrag !== w.modelData) return;
                                                wasDrag = true;
                                                root.dropWin();
                                            }
                                            onClicked: (m) => {
                                                if (m.button === Qt.MiddleButton) root.closeWin(w.modelData);
                                                else if (!wasDrag) root.go(cell.index);
                                            }
                                        }
                                        PxRect {   // little ✕ badge on the target window
                                            visible: w.isTarget && w.width > 40
                                            anchors.top: parent.top; anchors.right: parent.right
                                            anchors.margins: 4
                                            z: 6
                                            width: 18; height: 18; radius: 9
                                            color: root.cAccent
                                            PixSprite { anchors.centerIn: parent; art: "cross"; c: 2; accent: root.cBase }
                                        }

                                        ScreencopyView {
                                            id: shot
                                            anchors.fill: parent
                                            captureSource: root.open && w.modelData.wayland ? w.modelData.wayland : null
                                            // still snapshot normally; live video for a moment whenever the window's
                                            // size/position changes (swap, move, resize), so the preview follows instantly
                                            live: false
                                            paintCursor: false
                                            readonly property string geo: w.ipc.at + "|" + w.ipc.size
                                            // quick burst of snapshots while the window slides into place
                                            property int burst: 0
                                            onGeoChanged: { burst = 22; recap.restart(); }
                                            Timer {   // 10 quick shots, then slower ones for ~3 s (slow apps redraw late)
                                                id: recap; interval: shot.burst > 12 ? 80 : 220; repeat: true
                                                onTriggered: {
                                                    if (root.open && shot.captureSource) shot.captureFrame();
                                                    if (--shot.burst <= 0) stop();
                                                }
                                            }
                                        }
                                        Image {   // app icon while (or if) there's no preview
                                            id: fallbackIcon
                                            anchors.centerIn: parent
                                            // only if there's still no picture after a moment (no logo flash on new previews)
                                            property bool waited: false
                                            Timer { running: true; interval: 250; onTriggered: fallbackIcon.waited = true }
                                            visible: waited && !shot.hasContent
                                            width: Math.min(parent.width, parent.height) * 0.42
                                            height: width
                                            sourceSize: Qt.size(64, 64)
                                            source: {
                                                let cls = String(w.ipc.class || "");
                                                let e = DesktopEntries.heuristicLookup(cls);
                                                return Quickshell.iconPath(e && e.icon ? e.icon : cls.toLowerCase(), "application-x-executable");
                                            }
                                        }
                                    }
                                }

                                Column {   // empty workspace: an egg waiting to hatch
                                    anchors.centerIn: parent
                                    spacing: 10
                                    visible: root.windowsOf(cell.modelData).length === 0
                                    PixSprite { anchors.horizontalCenter: parent.horizontalCenter; art: "egg"; c: 4; body: "#fff0dc"; accent: root.cAccent }
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: "nothing here yet"
                                        color: root.cSub
                                        font.family: root.font
                                        font.pixelSize: 15
                                    }
                                }
                            }

                            ShaderEffectSource {   // frozen picture of the old contents during a swap
                                id: freeze
                                x: mini.x; y: mini.y; width: mini.width; height: mini.height
                                z: 3
                                sourceItem: mini
                                live: false
                                hideSource: false
                                opacity: 0
                                visible: opacity > 0
                                NumberAnimation { id: fadeOut; target: freeze; property: "opacity"; to: 0; duration: 110; easing.type: Easing.OutQuad }
                                Connections {
                                    target: root
                                    function onFreezeCards() { fadeOut.stop(); freeze.scheduleUpdate(); freeze.opacity = 1; }
                                    function onThawCards() {
                                        if (root.popIds.indexOf(cell.modelData.id) !== -1) bounce.restart();
                                    }
                                }
                            }

                            PxRect {   // workspace number bubble (above the window previews)
                                z: 10
                                x: 10; y: 10
                                width: 30; height: 30; radius: 15
                                color: Cute.isLight ? (cell.current ? root.cAccent : root.cAccent2) : cell.hue
                                border.width: 2
                                border.color: Cute.isLight ? Qt.rgba(1, 1, 1, 0.7) : "#3a1f2b"
                                Text {
                                    anchors.centerIn: parent
                                    visible: !cell.current
                                    text: cell.modelData.id
                                    color: root.cBase
                                    font.family: root.font
                                    font.pixelSize: 15
                                    font.weight: Font.Bold
                                }
                                PixSprite { anchors.centerIn: parent; visible: cell.current; art: "love"; c: 2; accent: root.cBase }
                            }

                            MouseArea {   // click: go there · drag onto another card: swap them
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: cell.dragged ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                                property point start
                                property bool wasDrag: false
                                onEntered: if (root.dragFrom < 0) root.sel = cell.index
                                onPressed: (m) => { start = Qt.point(m.x, m.y); wasDrag = false; }
                                onPositionChanged: (m) => {
                                    if (!pressed) return;
                                    let dx = m.x - start.x, dy = m.y - start.y;
                                    if (root.dragFrom < 0 && Math.hypot(dx, dy) > 12) root.dragFrom = cell.index;
                                    if (!cell.dragged) return;
                                    dragOffset.x = dx; dragOffset.y = dy;
                                    root.dropOn = root.cardAt(mapToItem(grid, m.x, m.y));
                                }
                                onReleased: {
                                    if (!cell.dragged) return;
                                    wasDrag = true;
                                    let to = root.dropOn;
                                    root.dragFrom = -1; root.dropOn = -1;
                                    dragOffset.x = 0; dragOffset.y = 0;
                                    if (to >= 0 && to !== cell.index) root.swap(cell.index, to);
                                }
                                onClicked: if (!wasDrag) root.go(cell.index)
                            }

                            PxRect {   // "swap" hint on the card you're dropping onto
                                anchors.fill: parent
                                radius: 18
                                z: 20
                                color: Qt.alpha(root.cAccent, 0.18)
                                border.width: 3
                                border.color: root.cAccent
                                visible: cell.dropTarget
                                Text {
                                    anchors.centerIn: parent
                                    text: cell.winOver ? "move here" : "swap"
                                    color: root.cText
                                    font.family: root.font
                                    font.pixelSize: 20
                                    font.weight: Font.Bold
                                    style: Text.Outline; styleColor: Qt.rgba(0.28, 0.12, 0.2, 0.9)
                                }
                            }
                        }

                        PixSprite {   // a chick sitting on the picked card
                            anchors.right: parent.right
                            anchors.rightMargin: 30
                            y: 2 - height + c - 4 - bob * c
                            property int bob: 0
                            art: "chick"; c: 3; body: "#fbe3a6"; accent: "#ff9f6b"
                            alive: cell.picked && root.open
                            opacity: cell.picked ? 1 : 0
                            scale: cell.picked ? 1 : 0.4
                            Behavior on opacity { NumberAnimation { duration: 160 } }
                            Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 2.5 } }
                            SequentialAnimation on bob {
                                running: cell.picked && root.open
                                loops: Animation.Infinite
                                PropertyAction { value: 0 }
                                PauseAnimation { duration: 520 }
                                PropertyAction { value: 1 }
                                PauseAnimation { duration: 260 }
                            }
                        }
                        }

                        Row {   // the apps on this workspace, as little icon chips
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 6
                            height: 28
                            Repeater {
                                model: {
                                    let ws = root.windowsOf(cell.modelData);
                                    let names = ws.map(t => String((root.clientOf(t) || {}).class || t.title || "")).filter(s => s);
                                    return [...new Set(names)].slice(0, 4);
                                }
                                delegate: PxRect {
                                    required property string modelData
                                    height: 26; radius: 13
                                    width: chipRow.implicitWidth + 18
                                    color: cell.picked ? Qt.alpha(root.cAccent, 0.28) : Qt.alpha(root.cCard, 0.9)
                                    border.width: 1
                                    border.color: Qt.alpha(root.cAccent, cell.picked ? 0.8 : 0.3)
                                    Row {
                                        id: chipRow
                                        anchors.centerIn: parent
                                        spacing: 5
                                        Image {
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 16; height: 16
                                            sourceSize: Qt.size(16, 16); smooth: false
                                            source: {
                                                let e = DesktopEntries.heuristicLookup(modelData);
                                                return Quickshell.iconPath(e && e.icon ? e.icon : modelData.toLowerCase(), "application-x-executable");
                                            }
                                        }
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: modelData
                                            color: cell.picked ? root.cText : root.cSub
                                            font.family: root.font
                                            font.pixelSize: 12
                                            font.weight: Font.DemiBold
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            PxRect {   // drop a dragged window here: it gets a workspace of its own
                id: newZone
                Component.onCompleted: root.newZoneItem = newZone
                anchors.horizontalCenter: parent.horizontalCenter
                width: 300; height: 46
                radius: 23
                readonly property bool hot: root.winDropOn === -2
                color: hot ? Qt.alpha(root.cAccent, 0.3) : Qt.alpha(root.cCard, 0.85)
                border.width: hot ? 3 : 2
                border.color: root.cAccent
                opacity: root.winDrag ? 1 : 0          // keeps its space, so the cards don't jump
                scale: hot ? 1.06 : 1
                Behavior on opacity { NumberAnimation { duration: 150 } }
                Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
                Text {
                    anchors.centerIn: parent
                    text: "new workspace " + root.freeWorkspaceId()
                    color: root.cText
                    font.family: root.font
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                }
            }

            Row {   // short hint, as little key chips
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 14
                Repeater {
                    model: [["@larr @rarr", "pick"], ["@enter", "go"], ["drag", "swap spaces"], ["Alt drag", "move window"], ["@shift @larr @rarr", "reorder"], ["Ctrl Q", "close"], ["Esc", "bye"]]
                    delegate: Row {
                        required property var modelData
                        spacing: 6
                        PxRect {
                            anchors.verticalCenter: parent.verticalCenter
                            height: 22; radius: 7
                            width: keyT.implicitWidth + 14
                            color: Qt.alpha(root.cAccent2, 0.16)
                            border.width: 1
                            border.color: Qt.alpha(root.cAccent2, 0.45)
                            Row {   // "@name" is a drawing, the rest is text
                                id: keyT
                                anchors.centerIn: parent
                                spacing: 6
                                Repeater {
                                    model: modelData[0].split(" ")
                                    delegate: Item {
                                        id: tok
                                        required property string modelData
                                        readonly property bool pic: modelData[0] === "@"
                                        width: pic ? tokP.width : tokT.implicitWidth; height: 14
                                        PixSprite { id: tokP; visible: tok.pic; anchors.verticalCenter: parent.verticalCenter; art: tok.pic ? tok.modelData.slice(1) : ""; c: 2; accent: root.cAccent2 }
                                        Text { id: tokT; visible: !tok.pic; anchors.verticalCenter: parent.verticalCenter; text: tok.pic ? "" : tok.modelData; color: root.cAccent2; font.family: root.font; font.pixelSize: 12; font.weight: Font.Bold }
                                    }
                                }
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData[1]
                            color: Qt.alpha(root.cSub, 0.85)
                            font.family: root.font
                            font.pixelSize: 12
                        }
                    }
                }
            }
        }

        PxRect {   // the window you're dragging, following the cursor
            visible: !!root.winDrag
            z: 100
            x: root.ghostPos.x - width / 2
            y: root.ghostPos.y - height / 2
            width: ghostRow.implicitWidth + 24; height: 40
            radius: 20
            color: root.cAccent
            border.width: 2
            border.color: root.cAccent2
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Qt.rgba(0, 0, 0, 0.45); shadowBlur: 0; shadowVerticalOffset: 4 }
            Row {
                id: ghostRow
                anchors.centerIn: parent
                spacing: 8
                Image {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 22; height: 22
                    sourceSize: Qt.size(44, 44)
                    source: {
                        if (!root.winDrag) return "";
                        let cls = String((root.clientOf(root.winDrag) || {}).class || "");
                        let e = DesktopEntries.heuristicLookup(cls);
                        return Quickshell.iconPath(e && e.icon ? e.icon : cls.toLowerCase(), "application-x-executable");
                    }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.winDrag ? String((root.clientOf(root.winDrag) || {}).class || root.winDrag.title || "window") : ""
                    color: root.cBase
                    font.family: root.font
                    font.pixelSize: 14
                    font.weight: Font.Bold
                }
            }
        }
    }
}
