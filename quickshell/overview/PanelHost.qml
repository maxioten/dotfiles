// Creates the panels on demand and listens for the keys:  qs -c overview ipc call panel toggle|open <name>, close, status
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Networking

Scope {
    id: host
    // one short Wi-Fi scan at start, or the first open of the network panel has no planets yet
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) || null
    onWifiChanged: if (wifi) { wifi.scannerEnabled = true; scanned.start(); }
    Timer {                       // fresh weather for the bar and calendar (cute-weather skips if it is still young)
        interval: 30 * 60000; repeat: true; running: true; triggeredOnStart: true
        onTriggered: Quickshell.execDetached(["sh", "-c", "$HOME/.local/bin/cute-weather >/dev/null 2>&1"])
    }
    Timer {                       // a new wallpaper every few minutes, if chosen in the workshop (0 = never)
        interval: Math.max(1, Cute.pref("wallEvery")) * 60000; repeat: true; running: Cute.pref("wallEvery") > 0
        onTriggered: Quickshell.execDetached(["sh", "-c", "$HOME/.local/bin/cute-wall random >/dev/null 2>&1"])
    }
    Timer { id: scanned; interval: 9000; onTriggered: if (Panels.current !== "network" && host.wifi) host.wifi.scannerEnabled = false }
    readonly property bool eventsAwake: Events.ready        // wakes Events at login, so reminders work before the calendar was ever opened
    IpcHandler {                        // qs -c overview ipc call calendar add 2026-12-16 "dentist 14:00"
        target: "calendar"
        function add(date: string, text: string): string { return Events.add(date, text, "", "") ? "added" : "not added"; }
        function list(date: string): string { return Events.on(date).map(e => (e.time || "--:--") + " " + e.title + (e.repeat ? " (every " + e.repeat + ")" : "")).join("\n") || "nothing"; }
    }
    IpcHandler {
        target: "panel"
        function toggle(name: string): void { Panels.toggle(name); }
        function open(name: string): void { Panels.open(name); }
        function equalizer(): void { music.eqOpen = true; Panels.open("music"); }
        function next(): void { Panels.step(1); }
        function previous(): void { Panels.step(-1); }
        function systemPage(p: string): void { if (sysL.item) sysL.item.page = p; }       // for testing: home, notes, power, time
        function netPick(d: int): string { let n = netL.item; if (!n) return "closed"; n.choose(d); return n.pick + " " + n.tip; }   // for testing: like ↓ / ↑ in the Wi-Fi panel
        function close(): void { Panels.current = ""; }
        function status(): string { return (Panels.current || "none") + " " + (Panels.current ? Panels.info : "") + (Panels.fading.length ? " fading=" + Panels.fading : ""); }
    }
    Connections {       // something else opened (launcher, clipboard, password question...): step aside
        target: Hyprland
        enabled: Panels.current !== ""
        function onRawEvent(e) { if (e.name === "openlayer" && /^(qs-master|qs-dashboard|qs-applauncher|qs-clipboard|cute-tools|cute-pop|overview)$/.test(e.data)) Panels.current = ""; }
    }
    MusicPanel { id: music }
    // remembers what you copy, while my clipboard is the one in use (cute-clip on | off)
    property bool clips: false
    FileView { path: Quickshell.shellPath("clip.json"); watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: try { host.clips = JSON.parse(text()).on === true; } catch (e) {} }
    component Watch: Process {
        id: wa
        property string kind
        running: host.clips
        command: ["wl-paste", "--type", kind, "--watch", Quickshell.env("HOME") + "/.local/bin/cute-clip", "store", kind]
        onExited: if (host.clips) again.start()
        property Timer again: Timer { interval: 3000; onTriggered: wa.running = Qt.binding(() => host.clips) }
    }
    Watch { kind: "text" }
    Watch { kind: "image" }
    CuteNotes {}                              // notification pop-ups
    CuteOsd {}                                // sound / brightness / caps lock pop-up
    CuteBar { player: music.player }        // my own top bar
    LazyLoader { active: Panels.alive("volume"); VolumePanel { onGone: Panels.gone(panel) } }
    LazyLoader { id: netL; active: Panels.alive("network"); NetworkPanel { onGone: Panels.gone(panel) } }
    LazyLoader { active: Panels.alive("calendar"); CalendarPanel { onGone: Panels.gone(panel) } }
    LazyLoader { id: sysL; active: Panels.alive("system"); SystemPanel { onGone: Panels.gone(panel) } }
}
