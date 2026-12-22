pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// System stats, polled every 2 s. Stops while windows cover the desktop
// (the skins are hidden then anyway, and it keeps the iGPU idle).
Singleton {
    id: s

    readonly property int historyLen: 40
    readonly property bool covered: !!Hyprland.focusedWorkspace && !!Hyprland.focusedWorkspace.toplevels
        && Hyprland.focusedWorkspace.toplevels.values.length > 0
    property bool forceRun: false

    property real cpu: 0
    property real mem: 0
    property real memUsedGb: 0
    property real memTotalGb: 0
    property real gpu: 0
    property real cpuTemp: 0
    property real gpuTemp: 0
    property real disk: 0
    property real diskUsedGb: 0
    property real diskTotalGb: 0
    property real down: 0     // bytes/s
    property real up: 0
    property int ping: -1     // ms, -1 = unreachable / unknown
    property var pingHist: []
    property var cpuHist: []
    property var memHist: []
    property var gpuHist: []
    property var downHist: []
    property var upHist: []

    property string gpuPath: ""
    property string cpuTempPath: ""
    property string gpuTempPath: ""

    property var _cpuPrev: null
    property var _netPrev: null
    property real _netPrevT: 0

    function push(arr, v) {
        let a = arr.slice(arr.length >= s.historyLen ? 1 : 0);
        a.push(v);
        return a;
    }

    function fmtRate(b) {
        if (b >= 1048576) return (b / 1048576).toFixed(1) + " MB/s";
        if (b >= 1024) return Math.round(b / 1024) + " KB/s";
        return Math.round(b) + " B/s";
    }

    function readNum(fv) {
        fv.reload();
        let v = parseFloat(fv.text());
        return isNaN(v) ? 0 : v;
    }

    function tick() {
        // cpu
        statFile.reload();
        let f = statFile.text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
        let idle = f[3] + (f[4] || 0), total = f.reduce((a, b) => a + b, 0);
        if (s._cpuPrev) {
            let dt = total - s._cpuPrev.t, di = idle - s._cpuPrev.i;
            s.cpu = dt > 0 ? Math.max(0, Math.min(1, 1 - di / dt)) : 0;
        }
        s._cpuPrev = { t: total, i: idle };

        // memory
        memFile.reload();
        let m = {};
        memFile.text().split("\n").forEach(l => { let p = l.split(/:\s+/); if (p.length > 1) m[p[0]] = parseInt(p[1]); });
        if (m.MemTotal) {
            s.memTotalGb = m.MemTotal / 1048576;
            s.memUsedGb = (m.MemTotal - m.MemAvailable) / 1048576;
            s.mem = (m.MemTotal - m.MemAvailable) / m.MemTotal;
        }

        // gpu + temps
        if (s.gpuPath !== "") s.gpu = readNum(gpuFile) / 100;
        if (s.cpuTempPath !== "") s.cpuTemp = readNum(cpuTempFile) / 1000;
        if (s.gpuTempPath !== "") s.gpuTemp = readNum(gpuTempFile) / 1000;

        // network (all real interfaces except loopback / tailscale)
        netFile.reload();
        let rx = 0, tx = 0;
        netFile.text().split("\n").slice(2).forEach(l => {
            let p = l.trim().split(/[:\s]+/);
            if (p.length < 10 || p[0] === "lo" || p[0].startsWith("tailscale")) return;
            rx += Number(p[1]); tx += Number(p[9]);
        });
        let now = Date.now();
        if (s._netPrev) {
            let dt = (now - s._netPrevT) / 1000;
            s.down = Math.max(0, (rx - s._netPrev.rx) / dt);
            s.up = Math.max(0, (tx - s._netPrev.tx) / dt);
        }
        s._netPrev = { rx: rx, tx: tx };
        s._netPrevT = now;

        s.cpuHist = s.push(s.cpuHist, s.cpu);
        s.memHist = s.push(s.memHist, s.mem);
        s.gpuHist = s.push(s.gpuHist, s.gpu);
        s.downHist = s.push(s.downHist, s.down);
        s.upHist = s.push(s.upHist, s.up);
    }

    FileView { id: statFile; path: "/proc/stat"; blockLoading: true }
    FileView { id: memFile; path: "/proc/meminfo"; blockLoading: true }
    FileView { id: netFile; path: "/proc/net/dev"; blockLoading: true }
    FileView { id: gpuFile; path: s.gpuPath; blockLoading: true }
    FileView { id: cpuTempFile; path: s.cpuTempPath; blockLoading: true }
    FileView { id: gpuTempFile; path: s.gpuTempPath; blockLoading: true }

    Timer {
        interval: 2000
        repeat: true
        triggeredOnStart: true
        running: !s.covered || s.forceRun
        onTriggered: s.tick()
    }

    // find sensor paths once
    Process {
        running: true
        command: ["sh", "-c",
            "for f in /sys/class/drm/card*/device/gpu_busy_percent; do [ -r \"$f\" ] && echo gpu=$f && break; done;" +
            "for h in /sys/class/hwmon/hwmon*; do n=$(cat $h/name); " +
            "case $n in k10temp|coretemp|zenpower) echo cpu=$h/temp1_input;; amdgpu) echo gputemp=$h/temp1_input;; esac; done"]
        stdout: SplitParser {
            onRead: line => {
                let [k, v] = line.split("=");
                if (k === "gpu" && s.gpuPath === "") s.gpuPath = v;
                if (k === "cpu" && s.cpuTempPath === "") s.cpuTempPath = v;
                if (k === "gputemp" && s.gpuTempPath === "") s.gpuTempPath = v;
            }
        }
    }

    // latency to 1.1.1.1 every 5 s (same helper as Serpantinum's ping tile)
    Process {
        id: pingProc
        command: ["sh", "-c", "$HOME/.local/bin/ping-ms"]
        stdout: StdioCollector {
            onStreamFinished: {
                let v = parseInt(text.trim());
                s.ping = isNaN(v) ? -1 : v;
                s.pingHist = s.push(s.pingHist, Math.max(0, s.ping));
            }
        }
    }
    Timer {
        interval: 5000
        repeat: true
        triggeredOnStart: true
        running: !s.covered || s.forceRun
        onTriggered: if (!pingProc.running) pingProc.running = true
    }

    // disk usage of / every minute
    Process {
        id: dfProc
        command: ["df", "-B1", "--output=size,used", "/"]
        stdout: StdioCollector {
            onStreamFinished: {
                let p = text.trim().split("\n").pop().trim().split(/\s+/).map(Number);
                if (p.length === 2 && p[0] > 0) {
                    s.diskTotalGb = p[0] / 1e9;
                    s.diskUsedGb = p[1] / 1e9;
                    s.disk = p[1] / p[0];
                }
            }
        }
    }
    Timer { interval: 60000; repeat: true; running: true; triggeredOnStart: true; onTriggered: dfProc.running = true }
}
