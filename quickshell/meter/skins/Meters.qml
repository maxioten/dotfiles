import QtQuick
import qs

// The black screen under the desk shows how the laptop is doing. CPU and GPU take turns between load and temperature.
Art {
    id: r
    aw: 51; ah: 27; ax: 143; ay: 183
    property bool temps: false
    Timer { interval: 4000; running: !Sys.covered; repeat: true; onTriggered: { r.temps = !r.temps; r.redraw(); } }
    Connections { target: Sys; function onCpuChanged() { r.redraw(); } function onMemChanged() { r.redraw(); } }
    function pc(v) { return String(Math.round(v * 100)).padStart(2, "0") + "%"; }
    glow: g => {
        let hot = t => t >= 85;
        let rows = [["CPU", Sys.cpu, temps ? Math.round(Sys.cpuTemp) + "°" : pc(Sys.cpu), hot(Sys.cpuTemp) ? "#d8484e" : "#b2606f"],
                    ["GPU", Sys.gpu, temps ? Math.round(Sys.gpuTemp) + "°" : pc(Sys.gpu), hot(Sys.gpuTemp) ? "#d8484e" : "#4f9391"],
                    ["RAM", Sys.mem, Sys.memUsedGb.toFixed(1) + "G", "#7a69ab"], ["SSD", Sys.disk, Math.round(Sys.diskUsedGb) + "G", "#a3875c"]];
        rows.forEach((q, i) => {
            let y = i * 7, n = Math.max(q[1] > 0.01 ? 1 : 0, Math.round(q[1] * 6));
            g.text(0, y, q[0], mix("#000000", q[3], 0.62));
            for (let k = 0; k < 6; k++) g.box(15 + k * 3, y + 1, 2, 3, k < n ? q[3] : "#141317");
            g.text(51 - wide(q[2]), y, q[2], q[3]);
        });
    }
}
