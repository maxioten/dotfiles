// Burrow: my file manager (a mole's underground archive). Its own program, so it can't take the rest of my desktop down.
// It quits when its last window closes and nothing is being copied (Super+E or an app's picker starts it again). It is also the "choose a file" / "save as" window for other
// apps (bus.py answers them and asks for a picker window here).
//   ~/.local/bin/burrow [PATH]                  open a window there (starts this program if needed)
//   qs -c burrow ipc call burrow open PATH       show the window, go there (in a new tab if it's already open elsewhere)
//   qs -c burrow ipc call burrow window PATH     always a new window
//   qs -c burrow ipc call burrow pick JSON       a picker window (see bus.py); unpick ID closes it
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    id: r
    ListModel { id: wins }
    property int seq: 0
    function make(path, pick) { wins.append({ wid: ++seq, start: path || Quickshell.env("HOME"), pickJson: pick ? JSON.stringify(pick) : "" }); }
    function top() { for (let i = wins.count - 1; i >= 0; i--) { let w = inst.objectAt(i); if (w && !w.view.picking) return w; } return null; }
    function byPick(id) { for (let i = 0; i < inst.count; i++) { let w = inst.objectAt(i); if (w && w.view.picking && w.view.pick.id === id) return w; } return null; }
    readonly property bool anyOpen: { let n = 0; for (let i = 0; i < inst.count; i++) { let w = inst.objectAt(i); if (w && w.visible) n++; } return n > 0; }
    Binding { target: Store; property: "watching"; value: r.anyOpen }
    readonly property bool idle: !anyOpen && !Store.jobs.some(j => j.state === "run" || j.state === "wait")
    Timer { running: r.idle; interval: 2500; onTriggered: Qt.quit() }      // the grace also covers starting up before the first window
    Instantiator {
        id: inst
        model: wins
        delegate: FloatingWindow {
            id: win
            required property int index
            required property int wid
            required property string start
            required property string pickJson
            visible: true
            readonly property var spec: pickJson ? JSON.parse(pickJson) : null
            title: spec ? "Burrow · " + (spec.title || (spec.mode === "save" ? "save as" : spec.mode === "open" ? "choose a file" : "choose a folder"))
                             : "Burrow — " + (b.virt ? (b.virt === "recent://" ? "Recent" : "tag " + b.virt.slice(6)) : b.here === b.home ? "Home" : b.here.split("/").pop() || "/")
            implicitWidth: spec ? 1000 : 1180; implicitHeight: spec ? 680 : 760
            color: Cute.crust
            Burrow {
                id: b
                Component.onCompleted: {
                    if (win.spec) pick = win.spec;
                    else if (win.start !== b.home) go(win.start, true);
                }
                onCloseMe: win.shut()
                onNewWindow: p => r.make(p, null)
                onAnswer: res => {
                    Quickshell.execDetached(["sh", "-c", 'printf "%s" "$1" > "$2.tmp" && mv "$2.tmp" "$2"', "sh", JSON.stringify(res), b.pick.out]);
                    win.remove();
                }
            }
            function remove() { for (let i = 0; i < wins.count; i++) if (wins.get(i).wid === win.wid) { wins.remove(i); return; } }
            function shut() {
                if (b.picking) { b.pickCancel(); return; }          // answering removes the window
                let normal = 0;
                for (let i = 0; i < inst.count; i++) { let w = inst.objectAt(i); if (w && !w.view.picking) normal++; }
                if (normal > 1) remove(); else visible = false;
            }
            onVisibleChanged: if (visible) b.grabKeys()
            onClosed: shut()
            property alias view: b
        }
    }
    function raise(w) { Quickshell.execDetached(["hyprctl", "dispatch", "focuswindow", "title:^" + w.title.replace(/[\^$.*+?()[\]{}|\\]/g, "\\$&") + "$"]); }
    IpcHandler {
        target: "burrow"
        function open(path: string): string {
            let p = path || Quickshell.env("HOME"), w = r.top();
            if (!w) { r.make(p, null); return "ok"; }
            if (!w.visible) { w.view.go(p); w.visible = true; }
            else if (w.view.here !== p) w.view.newTab(p, false);
            r.raise(w);
            return "ok";
        }
        function window(path: string): string { r.make(path, null); return "ok"; }
        function reveal(file: string): string {           // open its folder with the file picked
            let d = file.split("/").slice(0, -1).join("/") || "/";
            open(d);
            let w = r.top(); if (w) w.view.pendingSel = [file];
            return "ok";
        }
        function props(path: string): string { open(path.split("/").slice(0, -1).join("/") || "/"); let w = r.top(); if (w) w.view.showProps([path]); return "ok"; }
        function pick(spec: string): string { r.make("", JSON.parse(spec)); return "ok"; }
        function unpick(id: string): string { let w = r.byPick(id); if (w) { w.view.answered = true; w.remove(); } return "ok"; }
        function close(): string { for (let i = 0; i < inst.count; i++) { let w = inst.objectAt(i); if (w && !w.view.picking) w.visible = false; } return "ok"; }
        function status(): string { let w = r.top(); return JSON.stringify({ windows: wins.count, open: !!w && w.visible, here: w ? w.view.here : "", count: w ? w.view.count : 0, said: w ? w.view.said : "" }); }
        function grab(file: string): string { let w = r.top(); if (w) w.view.grabToImage(g => g.saveToFile(file)); return "ok"; }
        function grabPick(file: string): string { for (let i = inst.count - 1; i >= 0; i--) { let w = inst.objectAt(i); if (w && w.view.picking) { w.view.grabToImage(g => g.saveToFile(file)); return "ok"; } } return "none"; }
        function testPick(k: string): string {               // for checking: "first" = choose the first file, "save NAME", "cancel"
            for (let i = inst.count - 1; i >= 0; i--) { let w = inst.objectAt(i); if (!w || !w.view.picking) continue; let v = w.view;
                if (k === "first") { for (let j = 0; j < v.listItems.count; j++) if (!v.listItems.get(j).dir) { v.pickOnly(j); break; } v.pickAccept(); }
                else if (k.startsWith("save ")) { v.test("savename " + k.slice(5)); v.pickAccept(); }
                else if (k === "cancel") w.shut();
                else return JSON.stringify({ count: v.listItems.count, names: Array.from({ length: Math.min(v.listItems.count, 30) }, (_, j) => v.listItems.get(j).name), said: v.said });
                return "ok"; }
            return "none";
        }
        function test(k: string): string { let w = r.top(); if (w) w.view.test(k); return "ok"; }
    }
}
