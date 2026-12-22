// My lock screen (instead of Serpantinum's): the Kirby room title screen with the bunny, and the normal password
// check (PAM: pam/cute-lock → system-auth, so faillock's 3 tries = 10 min wait still applies).
// Started by ~/.local/bin/cute-lock (Super+L, idle, before sleep). Locks at once; quits when you're back.
// Test without locking: CUTE_LOCK_TEST=1 shows it in a normal window, CUTE_LOCK_PAM_DIR picks a test PAM folder.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import Quickshell.Services.UPower

ShellRoot {
    id: r
    readonly property bool test: Quickshell.env("CUTE_LOCK_TEST") === "1"
    property var testBody: null
    readonly property var testFace: testBody ? testBody.face : null
    readonly property string shots: Quickshell.env("CUTE_LOCK_SHOTS") || ""      // cute-lock's screenshots, for the melt
    readonly property string bg: {
        let p = lockPic.text().trim();
        return p || (Quickshell.env("HOME") + "/Pictures/Wallpapers/kirby-1-wallsflow-com.mp4");
    }
    FileView { id: lockPic; path: Quickshell.env("HOME") + "/.config/cute/lock-picture"; printErrors: false; blockLoading: true }

    QtObject {
        id: ui
        property bool inputActive: false
        property bool authenticating: false
        property bool failed: false
        property bool lockedOut: false
        property bool unlocking: false
        property string fpState: ""
        property string pending: ""
        function submit(text) {
            if (authenticating || unlocking || text === "") return;
            failed = false; pending = text; authenticating = true;
            if (!pam.start()) { authenticating = false; failed = true; }
        }
        function done() {
            if (r.test) { console.log("CUTELOCK unlocked"); Qt.quit(); return; }
            lock.locked = false;
            Qt.callLater(Qt.quit);
        }
    }
    QtObject {
        id: facts
        readonly property var bat: UPower.displayDevice
        readonly property int batCap: bat && bat.isLaptopBattery ? Math.round(bat.percentage * 100) : 0
        readonly property string batPercent: batCap + "%"
        readonly property bool isCharging: !bat || !bat.isLaptopBattery || UPower.onBattery === false
        readonly property bool fingerprintAvailable: false
    }

    PamContext {
        id: pam
        config: "cute-lock"
        configDirectory: Quickshell.env("CUTE_LOCK_PAM_DIR") || Quickshell.shellPath("pam")
        onPamMessage: {
            if (/lock|denied|wait/i.test(message) && messageIsError) ui.lockedOut = true;
            if (responseRequired) { respond(ui.pending); ui.pending = ""; }
        }
        onCompleted: result => {
            ui.authenticating = false; ui.pending = "";
            if (result === PamResult.Success) { ui.lockedOut = false; ui.unlocking = true; if (r.test) console.log("CUTELOCK yes"); }
            else { ui.failed = false; ui.failed = true; if (r.test) console.log("CUTELOCK no " + PamResult.toString(result)); }
        }
        onError: err => { ui.authenticating = false; ui.pending = ""; ui.failed = false; ui.failed = true; if (r.test) console.log("CUTELOCK error " + PamError.toString(err)); }
    }
    Timer { running: ui.lockedOut; interval: 60000; repeat: true; onTriggered: ui.lockedOut = false }   // try again later

    WlSessionLock {
        id: lock
        locked: !r.test
        WlSessionLockSurface {
            id: surf
            color: "black"
            LockBody { lockUI: ui; root: facts; backgroundPath: r.bg; shotPath: r.shots && surf.screen ? r.shots + "/cute-lock-" + surf.screen.name + ".ppm" : "" }
        }
    }

    // test window (CUTE_LOCK_TEST=1): the same face in an ordinary window, nothing gets locked
    LazyLoader {
        active: r.test
        PanelWindow {                            // hidden behind everything; pictures come from grab()
            implicitWidth: 1280; implicitHeight: 720
            anchors { top: true; left: true }
            color: "black"
            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.namespace: "cute-lock-test"
            exclusionMode: ExclusionMode.Ignore
            mask: Region {}
            LockBody { lockUI: ui; root: facts; backgroundPath: r.bg; shotPath: Quickshell.env("CUTE_LOCK_TEST_SHOT") || ""; keepShot: true; Component.onCompleted: r.testBody = this }
        }
    }
    IpcHandler {
        target: "cutelock"
        function type(text: string): string { if (!r.test) return "only in test"; ui.inputActive = true; r.testFace.field.text = text; return "ok"; }
        function enter(): string { if (!r.test) return "only in test"; ui.submit(r.testFace.field.text); return "ok"; }
        function grab(file: string): string { if (!r.test) return "only in test"; r.testBody.grabToImage(g => g.saveToFile(file)); return "ok"; }
        function melt(t: real): string { if (!r.test) return "only in test"; r.testBody.melt.t = t; return "ok"; }   // freeze the melt at t
        function wake(): string { if (!r.test) return "only in test"; ui.inputActive = true; return "ok"; }
    }
}
