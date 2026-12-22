// Closing a window makes it drip like water: Hyprland fades the real window out fast (windowsOut in
// hypr/config/settings.lua) and this click-through layer draws it as candy-pink liquid in chunky pixels.
// It melts down and gathers at the bottom, a drop hangs, stretches and breaks off, falls (stretching
// as it speeds up) and splashes at the bottom of the screen with droplets and a ripple.
// Window boxes come from `hyprctl -j clients`, kept fresh on Hyprland events, so we still know where
// a window was when it closes. Test without closing anything: qs -c overview ipc call drip test X Y W H
// Opening is the other way round: a droplet lands where the window will be and swells into it (rise; ipc drip rise X Y W H).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
    id: d
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "cute-drip"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}                         // never takes a click
    visible: clock.running                  // only mapped while something drips, so it costs nothing the rest of the time

    readonly property int px: 4             // one liquid pixel = 4 logical px
    property var boxes: ({})                // address (no 0x) -> { x, y, w, h, ws }
    property var drips: []
    property var colors: ({})               // address -> main colour of that window (cute-wincolors), so its water matches it
    property var classColors: ({})          // app class -> its last colour, for windows that are just opening
    property var opening: []                // addresses that just opened, waiting for their box
    property real now: 0                    // seconds

    // ---- where windows are -------------------------------------------------------------------
    Process {
        id: lister
        command: ["hyprctl", "-j", "clients"]
        stdout: StdioCollector { onStreamFinished: {
            let l; try { l = JSON.parse(text); } catch (e) { return; }
            d.watch(l);
            let b = {};
            for (let c of l) if (c.mapped && !c.hidden && c.workspace)
                b[String(c.address).replace(/^0x/, "")] = { x: c.at[0], y: c.at[1], w: c.size[0], h: c.size[1], ws: c.workspace.id, cls: c.class };
            d.boxes = b;
            let wait = d.opening, later = []; d.opening = [];
            for (let a of wait) {
                if (b[a]) d.spawn(a, d.classColors[b[a].cls], "rise");
                else if (++d.tries < 6) later.push(a);           // not listed yet: look again in a moment
            }
            if (later.length) { d.opening = later; relist.restart(); } else d.tries = 0;
        } }
    }
    Process {
        id: painter
        command: [Quickshell.env("HOME") + "/.local/bin/cute-wincolors"]
        stdout: StdioCollector { onStreamFinished: { try {
            let c = JSON.parse(text); if (!Object.keys(c).length) return;
            d.colors = c;
            let k = Object.assign({}, d.classColors); for (let a in c) if (d.boxes[a] && d.boxes[a].cls) k[d.boxes[a].cls] = c[a]; d.classColors = k;
        } catch (e) {} } }
    }
    Timer { id: recolor; interval: 700; onTriggered: if (!painter.running && !clock.running) painter.running = true; else restart() }
    Component.onCompleted: recolor.restart()
    property int tries: 0
    // Watchdog: if Hyprland drops our event connection (it does when the shell falls behind), quickshell never
    // reconnects and every window event is lost. Windows changing with no events heard between two lookups
    // means that happened: restart the whole shell, which connects again.
    property int heard: 0
    property string lastSig: ""
    property bool restarting: false
    function watch(l) {
        let sig = l.map(c => [c.address, c.workspace && c.workspace.id, c.title, c.focusHistoryID].join()).sort().join("|");
        if (lastSig && sig !== lastSig && heard === 0 && !restarting) {
            restarting = true;
            Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/overview-restart", "Hyprland events stopped arriving"]);
        }
        lastSig = sig; heard = 0;
    }
    Timer { id: settle; interval: 600; onTriggered: relist.restart() }     // after the other windows have slid into place
    Timer { id: relist; interval: 140; onTriggered: if (!lister.running) lister.running = true; else restart() }
    Timer { interval: 30000; repeat: true; running: true; triggeredOnStart: true; onTriggered: relist.restart() }      // just in case an event was missed
    Connections {
        target: Hyprland
        function onRawEvent(ev) {
            d.heard++;
            if (ev.name === "closewindow") { let a = String(ev.data).replace(/^0x/, ""); d.spawn(a, d.colors[a]); }
            if (ev.name === "openwindow") { d.opening = d.opening.concat([String(ev.data).split(",")[0].replace(/^0x/, "")]); if (!lister.running) lister.running = true; else relist.restart(); }
            if (/^(openwindow|closewindow|movewindow|resizewindow|changefloatingmode|fullscreen|moveworkspace|activewindowv2|workspace)/.test(ev.name)) relist.restart();   // what can move a window (or show new ones)
            if (/^(openwindow|closewindow|changefloatingmode|fullscreen)/.test(ev.name)) settle.restart();
            if (/^(openwindow|activewindowv2|workspace)/.test(ev.name)) recolor.restart();                                                       // what can change what's on screen
        }
    }
    function spawn(addr, colour, kind) {    // a drip (closed) or a rise (opened) for a window we can see
        let b = boxes[addr];
        let mon = Hyprland.focusedMonitor;
        let ws = mon && mon.activeWorkspace ? mon.activeWorkspace.id : null;
        if (!b || b.ws !== ws || b.w < 24 || b.h < 24) return;
        drip(b.x - (mon.x ?? 0), b.y - (mon.y ?? 0), b.w, b.h, colour, kind);
    }

    // ---- the drips -----------------------------------------------------------------------------
    function drip(x, y, w, h, c, kind) {
        let r = Math.max(10, Math.min(22, Math.min(w, h) * 0.05));  // the droplet's radius (logical px)
        let base = c ? Qt.color(c) : Cute.accent;                  // this window's own colour
        let pal = { water: Qt.alpha(base, 0.9), edge: Qt.alpha(Qt.tint(base, Qt.alpha("#ffffff", 0.3)), 0.85),
                    shine: Qt.alpha(Qt.tint(base, Qt.alpha("#ffffff", 0.7)), 0.95), deep: Qt.alpha(Qt.darker(base, 1.2), 0.95) };
        drips = drips.concat([{ x: x, y: y, w: w, h: h, r: r, s: Math.random() * 1000, t0: now, pal: pal, kind: kind || "drip" }]);
        clock.running = true;
    }
    readonly property real gatherT: 0.22     // the window squeezes into a droplet
    readonly property real grav: 7000        // px/s² for the falling droplet
    readonly property real splashT: 0.38
    function fallTime(p) { let floorY = d.height - 2; return Math.sqrt(2 * Math.max(0, floorY - p.r - (p.y + p.h / 2)) / grav); }
    function endOf(p) { return p.kind === "rise" ? dropT + swellT : gatherT + fallTime(p) + splashT; }
    readonly property real dropT: 0.05      // opening: the droplet pops in where the window will be
    readonly property real swellT: 0.3     // and swells into the window's shape, melting away as the window shows
    function rnd(n) { let v = Math.sin(n * 12.9898) * 43758.5453; return v - Math.floor(v); }
    function easeInOut(t) { return t < 0.5 ? 2 * t * t : 1 - Math.pow(-2 * t + 2, 2) / 2; }
    function clamp01(t) { return Math.max(0, Math.min(1, t)); }


    FrameAnimation {
        id: clock
        running: false
        onTriggered: {
            d.now += frameTime;
            d.drips = d.drips.filter(p => d.now - p.t0 < d.endOf(p));
            if (!d.drips.length) running = false;
            canvas.requestPaint();
        }
    }

    Canvas {
        id: canvas
        property var cv: ({})                // the palette of the drip being painted
        width: Math.ceil(d.width / d.px); height: Math.ceil(d.height / d.px)
        scale: d.px; transformOrigin: Item.TopLeft
        smooth: false; antialiasing: false
        renderStrategy: Canvas.Cooperative
        onPaint: {
            let g = getContext("2d");
            g.clearRect(0, 0, width, height);
            for (let p of d.drips) { cv = p.pal; paintDrip(g, p); }
        }
        function cell(v) { return Math.round(v / d.px); }
        function col(g, c, x, y0, y1) {                              // one pixel column from y0 to y1 (logical)
            let a = cell(y0), b = cell(y1);
            if (b <= a) return;
            g.fillStyle = c; g.fillRect(x, a, 1, b - a);
        }
        function disc(g, cx, cy, r, tail) {                          // a drop: round bottom, pointed tail above
            let X0 = cell(cx - r), X1 = cell(cx + r);
            for (let X = X0; X <= X1; X++) {
                let u = (X * d.px + d.px / 2 - cx) / r;
                if (Math.abs(u) > 1) continue;
                let half = r * Math.sqrt(1 - u * u);
                let top = cy - half - tail * Math.pow(1 - Math.abs(u), 2.2);
                col(g, cv.water, X, top, cy + half);
                col(g, cv.deep, X, cy + half - d.px, cy + half);           // a darker-pink rim underneath
            }
            g.fillStyle = cv.shine;                                           // the little shine
            g.fillRect(cell(cx - r * 0.45), cell(cy - r * 0.45), 1, 1);
        }
        function splash(g, p, cx, floorY, ts, r, n) {                   // droplets thrown up and out, a ripple
            for (let i = 0; i < n; i++) {
                let a = Math.PI * (0.18 + 0.64 * rnd(p.s + i * 1.7)), sp = 220 + 260 * rnd(p.s + i * 2.9);
                let vx = Math.cos(a) * sp * (i % 2 ? 1 : -1), vy = -Math.sin(a) * sp;
                let x = cx + vx * ts, y = floorY + vy * ts + 0.5 * 1800 * ts * ts;
                if (y > floorY) continue;
                g.fillStyle = i % 3 === 0 ? cv.edge : cv.water;
                g.fillRect(cell(x), cell(y), i % 4 === 0 ? 2 : 1, i % 4 === 0 ? 2 : 1);
            }
            let rw = r * (1 + 7 * ts / d.splashT);
            g.fillStyle = cv.water; g.fillRect(cell(cx - rw * 0.6), cell(floorY) - 1, Math.max(1, cell(rw * 1.2)), 1);
            g.fillStyle = cv.edge;
            g.fillRect(cell(cx - rw), cell(floorY) - 1, 1, 1); g.fillRect(cell(cx + rw), cell(floorY) - 1, 1, 1);
        }
        function blob(g, cx, cy, a, b, n, shiny) {                       // a rounded box (superellipse, n 2 = circle) of water
            let X0 = cell(cx - a), X1 = cell(cx + a);
            for (let X = X0; X <= X1; X++) {
                let u = Math.abs((X * d.px + d.px / 2 - cx) / a);
                if (u > 1) continue;
                let half = b * Math.pow(1 - Math.pow(u, n), 1 / n);
                col(g, cv.water, X, cy - half, cy + half);
                col(g, cv.edge, X, cy - half, cy - half + d.px);
                col(g, cv.deep, X, cy + half - d.px, cy + half);
            }
            if (shiny) { g.fillStyle = cv.shine; g.fillRect(cell(cx - a * 0.45), cell(cy - b * 0.45), 1, 1); }
        }
        function paintRise(g, p) {
            let t = d.now - p.t0, r = p.r, cx = p.x + p.w / 2, cy = p.y + p.h / 2;
            if (t < d.dropT) {                                                // a droplet plops down, a little squashed
                let k = t / d.dropT;
                disc(g, cx, cy - (1 - k) * 60, r * (0.5 + 0.6 * k), (1 - k) * r * 1.6);
                return;
            }
            let k = d.easeInOut(d.clamp01((t - d.dropT) / d.swellT));          // the droplet swells into the window
            g.globalAlpha = 1 - Math.pow(k, 1.6);
            blob(g, cx, cy, r + (p.w / 2 - r) * k, r + (p.h / 2 - r) * k, 2 + 12 * k, k < 0.5);
            g.globalAlpha = 1;
        }
        function paintDrip(g, p) {
            if (p.kind === "rise") return paintRise(g, p);
            let t = d.now - p.t0, r = p.r, floorY = d.height - 2;
            let cx = p.x + p.w / 2, cy = p.y + p.h / 2;
            if (t < d.gatherT) {                                            // 1. the window squeezes into a round droplet
                let k = easeInOut(t / d.gatherT);
                blob(g, cx, cy, p.w / 2 + (r - p.w / 2) * k, p.h / 2 + (r - p.h / 2) * k, 14 - 12 * k, k > 0.6);   // square-ish corners round off
                return;
            }
            let tt = t - d.gatherT, tf = d.fallTime(p);
            if (tt < tf) {                                                   // 2. it falls, stretching as it speeds up
                let v = d.grav * tt;
                disc(g, cx, cy + 0.5 * d.grav * tt * tt, r * (1 - Math.min(0.2, v / 12000)), Math.min(r * 2.6, v * 0.018));
                return;
            }
            g.globalAlpha = 1 - clamp01((tt - tf) / d.splashT);             // 3. splash
            splash(g, p, cx, floorY, tt - tf, r, 9);
            g.globalAlpha = 1;
        }
    }

    IpcHandler {
        target: "drip"
        function test(x: int, y: int, w: int, h: int): void { d.drip(x, y, w, h); }
        function testc(x: int, y: int, w: int, h: int, c: string): void { d.drip(x, y, w, h, c); }
        function rise(x: int, y: int, w: int, h: int): void { d.drip(x, y, w, h, "", "rise"); }
        function colours(): string { return JSON.stringify(d.colors); }
        function count(): string { return d.drips.length + " drips, " + Object.keys(d.boxes).length + " windows known"; }
    }
}
