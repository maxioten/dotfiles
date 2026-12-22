// Super+Shift+J notes, Super+K calculator, Super+Shift+Z/M/D timer, system, draw. Each is its own little place; Tab walks to the next one.
// Opened with:  qs -c overview ipc call tools toggle notes
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: t
    required property var theme
    readonly property var tools: [
        { id: "notes", art: "penguin", body: "#6f7fc4", accent: "#ffb05f", tint: "#a9dcec" },
        { id: "calculator", art: "piggy", body: "#ffb3cf", accent: "#ff6f9c", tint: "#fbe3a6" },
        { id: "timer", art: "baker", body: "#c99066", accent: "#ff6f9c", tint: "#ffc39f" },
        { id: "system", art: "axo", body: "#ffc8e6", accent: "#ff6f9c", tint: "#9fd0f5" },
        { id: "draw", art: "foxy", body: "#ff9f5f", accent: "#ff6f9c", tint: "#dcbdff" }
    ]
    property string now: ""             // the one on screen
    property string last: "notes"
    readonly property var boxes: ({ notes: fridge, calculator: till, timer: oven, system: tank, draw: studio })
    readonly property bool ticking: Kitchen.running        // wakes the kitchen at login, so a timer goes on after a restart
    function go(id) {
        if (!boxes[id]) id = last;
        if (now && now !== id && boxes[now].item) boxes[now].item.close();
        let b = boxes[id]; b.active = true; now = last = id; b.item.show(); Cute.sfx("open");
    }
    function step(d) { let i = tools.findIndex(x => x.id === (now || last)); go(tools[(i + d + tools.length) % tools.length].id); }
    function close() { if (now && boxes[now].item) boxes[now].item.close(); }
    function shut(id) { if (now === id) now = ""; }
    function unload(b) { let i = b.item; if (i && !i.open && !i.visible) b.active = false; }

    LazyLoader { id: fridge; Fridge { theme: t.theme; box: t; onOpenChanged: if (!open) t.shut(tool); onVisibleChanged: if (!visible) Qt.callLater(t.unload, fridge) } }
    LazyLoader { id: till; Till { theme: t.theme; box: t; onOpenChanged: if (!open) t.shut(tool); onVisibleChanged: if (!visible) Qt.callLater(t.unload, till) } }
    LazyLoader { id: oven; Oven { theme: t.theme; box: t; onOpenChanged: if (!open) t.shut(tool); onVisibleChanged: if (!visible) Qt.callLater(t.unload, oven) } }
    LazyLoader { id: tank; Tank { theme: t.theme; box: t; onOpenChanged: if (!open) t.shut(tool); onVisibleChanged: if (!visible) Qt.callLater(t.unload, tank) } }
    LazyLoader { id: studio; Studio { theme: t.theme; box: t; onOpenChanged: if (!open) t.shut(tool); onVisibleChanged: if (!visible) Qt.callLater(t.unload, studio) } }

    IpcHandler {
        target: "tools"
        function toggle(id: string): string { if (t.now === id || !id && t.now) t.close(); else t.go(id); return "ok"; }
        function close(): void { t.close(); }
        function status(): string { return (t.now || "closed") + " | timer " + Kitchen.status(); }
    }
}
