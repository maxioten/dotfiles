import QtQuick
import qs

// A little router on the wall under the window, plugged into the outlet. Screen: ping, then download / upload in turns. Lights blink with traffic.
Art {
    id: r
    aw: 32; ah: 31; ax: 90; ay: 156
    property bool upload: false
    property bool blink: false
    readonly property color q: Sys.ping < 0 ? "#b8444f" : Sys.ping < 60 ? "#57a08f" : Sys.ping < 150 ? "#a98a58" : "#b8444f"
    function rate(b) { return b >= 1048576 ? (b / 1048576 >= 10 ? Math.round(b / 1048576) : (b / 1048576).toFixed(1)) + "M" : b >= 1024 ? Math.min(999, Math.round(b / 1024)) + "K" : Math.min(999, Math.round(b)) + "B"; }
    Timer { interval: 3000; running: !Sys.covered; repeat: true; onTriggered: { r.upload = !r.upload; r.redraw(); } }
    Timer { interval: 450; running: !Sys.covered; repeat: true; onTriggered: { r.blink = !r.blink; r.redraw(); } }
    readonly property int fy: 11         // front of the box; you see its left side and a bit of the top, like the other things on the desk
    draw: g => {
        let wire = "#08060a";
        g.box(12, 26, 1, 4, wire);                                                          // cable to the outlet
        for (let x of [6, 25]) { let y = x === 6 ? 2 : 1; g.box(x, y, 1, 8, "#2b2128"); }   // antennas
        g.wall(4);
        g.box(4, fy + 14, 27, 2, "#120a10");                                                // shadow on the wall
        g.box(4, fy - 2, 25, 1, "#3a2d35"); g.box(5, fy - 1, 25, 1, "#3a2d35");             // top
        g.box(4, fy, 27, 15, "#1f1719"); g.box(4, fy, 27, 1, "#2a2023");                    // front
        for (let i = 0; i < 3; i++) g.box(1 + i, fy - 2 + i, 1, 15, "#31262d");             // left side
        g.box(6, fy + 1, 21, 13, "#040305");
        for (let i = 0; i < 3; i++) g.map(28, fy + 3 + i * 4, ["##", "##"], "#120d10");
    }
    glow: g => {
        for (let x of [6, 25]) g.box(x, x === 6 ? 1 : 0, 1, 1, q);
        g.wall(4);
        g.text(7, fy + 2, Sys.ping < 0 ? "OFF" : String(Math.min(999, Sys.ping)), q);
        if (Sys.ping >= 0 && Sys.ping < 100) g.text(17, fy + 2, "MS", mix("#040305", q, 0.5));
        let v = upload ? Sys.up : Sys.down, col = upload ? "#7a69ab" : "#b2606f";
        g.text(7, fy + 8, upload ? "↑" : "↓", col); g.text(12, fy + 8, rate(v), col);
        [[Sys.ping >= 0, q], [Sys.down > 2048 && blink, "#b2606f"], [Sys.up > 2048 && !blink, "#7a69ab"]].forEach((l, i) => { if (l[0]) g.map(28, fy + 3 + i * 4, ["##", "##"], l[1]); });
    }
}
