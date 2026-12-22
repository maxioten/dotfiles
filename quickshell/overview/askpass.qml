// sudo's password pop-up (SUDO_ASKPASS), started by ~/.local/bin/sudo-askpass as `qs -p` on this file, so it borrows
// my dragon card (CuteGate.qml) without touching polkit. The password goes into the FIFO named by $ASKPASS_FIFO through
// a `cat` child's stdin, never to disk. Esc / click outside / "no thanks" = cancel (nothing written).
// sudo starts a new pop-up after a wrong password: ASKPASS_RETRY=1, ASKPASS_TRIES = wrong ones so far.
// After Enter this window stays (sudo-askpass leaves it running) and watches sudo ($ASKPASS_SUDO): a new askpass child =
// wrong password, step aside for the new pop-up; any other child, or sudo already done (not the 3rd try) = the door opens.
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    id: root
    readonly property string font: "Pixelon UI"
    readonly property string fifo: Quickshell.env("ASKPASS_FIFO") || ""
    readonly property string cmd: Quickshell.env("ASKPASS_CMD") || ""
    readonly property string sudo: Quickshell.env("ASKPASS_SUDO") || ""
    property bool sentIt: false
    property string typed: ""
    property bool done: false

    QtObject {
        id: flow
        readonly property string message: root.cmd ? "sudo " + root.cmd : "sudo wants your password"
        readonly property bool isResponseRequired: true
        readonly property bool responseVisible: false
        readonly property string inputPrompt: ""
        readonly property string supplementaryMessage: ""
        readonly property bool supplementaryIsError: false
        signal authenticationFailed()
        signal authenticationSucceeded()
        function submit(t) { if (root.done || !t || !root.fifo) return; root.typed = t; writer.running = true; }
        function cancelAuthenticationRequest() { root.finish(); }
    }
    QtObject { id: agent; property bool isActive: false; readonly property var flow: flow; readonly property bool isRegistered: true }

    CuteGate {
        id: gate
        theme: root
        polkit: false
        hold: !root.done
        stand: agent
        askerName: (root.cmd.split(/\s+/)[0] || "sudo").split("/").pop()
        who: Quickshell.env("USER") || ""
        Component.onCompleted: if (Quickshell.env("ASKPASS_RETRY") === "1") { wrong = true; tries = parseInt(Quickshell.env("ASKPASS_TRIES") || "1"); err = "that wasn't it, try again"; }
    }
    // let go of the keyboard first (isActive false), then quit, or Hyprland drags the last app's special workspace open
    function finish() { if (done) return; done = true; agent.isActive = false; bye.start(); }
    Timer { id: bye; interval: 480; onTriggered: Qt.quit() }
    Process {
        id: writer
        command: ["sh", "-c", 'cat > "$1"', "sh", root.fifo]
        stdinEnabled: true
        onStarted: { write(root.typed + "\n"); stdinEnabled = false; root.typed = ""; }
        onExited: { root.sentIt = true; if (!root.sudo) root.finish(); else watch.running = true; }
    }
    Timer { interval: 160; running: true; onTriggered: agent.isActive = true }      // so it fades in
    // what does sudo do with the password?
    Timer {
        id: watch; interval: 120; repeat: true
        property int n: 0
        onTriggered: { if (++n > 50) root.finish(); else if (!peek.running) peek.running = true; }
    }
    Process {
        id: peek
        command: ["sh", "-c", '[ -d /proc/$1 ] || { echo gone; exit; }; for c in $(pgrep -P $1); do tr "\\0" " " < /proc/$c/cmdline; echo; done', "sh", root.sudo]
        stdout: StdioCollector {
            onStreamFinished: {
                let lines = text.split("\n").filter(l => l.trim());
                if (lines.indexOf("gone") >= 0) { watch.stop(); if (gate.tries < 2) root.open(); else root.finish(); }   // quick command: done before we looked
                else if (lines.some(l => l.indexOf("sudo-askpass") >= 0)) { watch.stop(); root.finish(); }
                else if (lines.length) { watch.stop(); root.open(); }
            }
        }
    }
    function open() { gate.busy = false; gate.opened = true; Cute.sfx("ok"); later.start(); }
    Timer { id: later; interval: 1500; onTriggered: root.finish() }
}
