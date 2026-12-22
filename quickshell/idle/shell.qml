// My sleep timers (instead of Serpantinum's): dim, lock, screen off, sleep — times and on/off from
// ~/.config/cute/settings.json (cute-set nap ..., the workshop's naps page). Nothing happens while "stay awake"
// is on or music is playing; apps that ask to stay awake (videos, calls) are respected too.
// Also: sleep after 15 idle minutes on battery, and lock the screen before the laptop goes to sleep
// (lid, power menu, anything) or when something asks the session to lock (loginctl lock-session).
// Run: qs -c idle -d     Check: qs -c idle ipc call idle status
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris
import Quickshell.Services.UPower

ShellRoot {
    id: r
    readonly property string home: Quickshell.env("HOME")
    property var s: ({})
    readonly property var naps: s.naps || {}
    readonly property bool music: Mpris.players.values.some(p => p && p.isPlaying)
    readonly property bool hold: s.awake === true || music          // stay awake
    function on(k) { return !r.hold && !!(naps[k] && naps[k].on) && naps[k].secs > 0; }
    function secs(k) { return Math.max(10, naps[k] ? naps[k].secs : 600); }
    function sh(c) { Quickshell.execDetached(["sh", "-c", c]); }
    function lock() { sh(r.home + "/.local/bin/cute-lock"); }

    FileView {
        path: r.home + "/.config/cute/settings.json"
        watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: try { r.s = JSON.parse(text()); } catch (e) {}
    }

    IdleMonitor { id: dim; enabled: r.on("dim"); timeout: r.secs("dim"); respectInhibitors: true }
    IdleMonitor {
        id: locker; enabled: r.on("lock"); timeout: r.secs("lock"); respectInhibitors: true
        onIsIdleChanged: if (isIdle) r.lock()
    }
    IdleMonitor {
        id: dark; enabled: r.on("dpms"); timeout: r.secs("dpms"); respectInhibitors: true
        onIsIdleChanged: r.sh(isIdle ? "hyprctl dispatch 'hl.dsp.dpms({ action = \"off\" })'" : "hyprctl dispatch 'hl.dsp.dpms({ action = \"on\" })'")
    }
    IdleMonitor {
        id: nap; enabled: r.on("suspend"); timeout: r.secs("suspend"); respectInhibitors: true
        onIsIdleChanged: if (isIdle) r.sh("systemctl suspend")
    }
    IdleMonitor {                           // on battery only (the script waits while the charger is in)
        enabled: !r.hold && r.s.batterySleep !== false; timeout: 900; respectInhibitors: true
        onIsIdleChanged: r.sh(r.home + "/.local/bin/sleep-on-battery" + (isIdle ? "" : " stop"))
    }
    onHoldChanged: if (hold) sh("hyprctl dispatch 'hl.dsp.dpms({ action = \"on\" })'")

    Variants {                              // the dim: a soft dark veil that fades in, gone at the first touch
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            visible: veil.opacity > 0
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "cute-dim"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region {}
            Rectangle {
                id: veil
                anchors.fill: parent; color: "black"
                opacity: dim.isIdle && dim.enabled ? 0.5 : 0
                Behavior on opacity { NumberAnimation { duration: dim.isIdle ? 1500 : 200 } }
            }
        }
    }

    // lock before sleeping, and when the session is asked to lock
    Process {
        running: true
        command: ["gdbus", "monitor", "--system", "--dest", "org.freedesktop.login1"]
        stdout: SplitParser {
            onRead: l => {
                if (/PrepareForSleep \(true/.test(l)) r.lock();
                else if (/\.Lock \(\)/.test(l) && l.indexOf(r.session) >= 0) r.lock();
            }
        }
    }
    property string session: ""
    Process {
        running: true
        command: ["sh", "-c", "busctl --system get-property org.freedesktop.login1 /org/freedesktop/login1/session/auto org.freedesktop.login1.Session Id | cut -d'\"' -f2"]
        stdout: StdioCollector { onStreamFinished: r.session = "/org/freedesktop/login1/session/_3" + text.trim().split("").map(c => c).join("") }
    }

    // battery notes (Serpantinum used to send these): low at 20 %, very low at 5 %, full when charged
    QtObject {
        id: bat
        readonly property var d: UPower.displayDevice
        readonly property bool has: !!d && d.ready && d.isLaptopBattery && d.isPresent
        readonly property int pct: has ? Math.round(d.percentage * 100) : -1
        readonly property bool charging: has && (d.state === UPowerDeviceState.Charging || d.state === UPowerDeviceState.FullyCharged)
        property string said: ""                 // "low" | "critical" | "full": once each, until things change
        function note(urg, title, body) { Quickshell.execDetached(["notify-send", "-a", "Battery", "-u", urg, "-i", "battery", title, body]); }
        property bool settled: false          // wait for real numbers after start (they read 0 for a moment)
        function check() {
            if (!has || !settled || pct <= 0) return;
            if (charging) {
                if (pct > 20 && (said === "low" || said === "critical")) said = "";
                if (pct >= 100 && said !== "full") { said = "full"; note("normal", "All charged up ♡", "You can unplug me now."); }
            } else {
                if (said === "full" && pct < 100) said = "";
                if (pct <= 5 && said !== "critical") { said = "critical"; note("critical", "Battery almost empty!", pct + "% left. Please plug me in right now."); }
                else if (pct <= 20 && pct > 5 && said === "") { said = "low"; note("normal", "Battery low", pct + "% left. Time for the charger soon?"); }
            }
        }
        onPctChanged: check()
        onChargingChanged: check()
        onHasChanged: check()
        property Timer wait: Timer { running: true; interval: 8000; onTriggered: { bat.settled = true; bat.check(); } }
    }

    IpcHandler {
        target: "idle"
        function status(): string {
            return JSON.stringify({ hold: r.hold, music: r.music, dim: [dim.enabled, dim.timeout, dim.isIdle], lock: [locker.enabled, locker.timeout],
                                    dpms: [dark.enabled, dark.timeout], suspend: [nap.enabled, nap.timeout], session: r.session, battery: [bat.pct, bat.charging, bat.said] });
        }
    }
}
