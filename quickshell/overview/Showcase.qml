pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Showcase mode (~/.local/bin/cute-showcase, Super+R): while it's on, my notes, letters and calendar show
// make-believe from ~/.config/cute/showcase.json, so I can film or take screenshots without hiding anything.
// My real ones are only hidden, never changed. The clipboard does the same in cute-clip.
Singleton {
    id: s
    property bool on: false
    property var demo: ({})
    readonly property string dir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/cute/showcase"

    FileView {
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/cute/showcase.json"
        watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: { try { s.on = JSON.parse(text()).on === true; } catch (e) { s.on = false; } }
        onLoadFailed: s.on = false
    }
    FileView {
        path: Quickshell.env("HOME") + "/.config/cute/showcase.json"
        watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: { try { s.demo = JSON.parse(text()); } catch (e) {} }
    }

    function iso(n) { let d = new Date(); d.setDate(d.getDate() + n); return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0"); }
    readonly property var events: (demo.events || []).map((e, i) => ({ id: "demo" + i, date: iso(e.in || 0), time: e.time || "", title: e.title || "", repeat: "" }))
    readonly property var letters: (demo.letters || []).map((l, i) => ({ uid: -1 - i, app: l.app || "", title: l.title || "", body: l.body || "", icon: "", time: Date.now() - (i + 1) * 420000, urgent: false }))
}
