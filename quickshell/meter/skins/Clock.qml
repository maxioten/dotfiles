import QtQuick
import Quickshell
import Quickshell.Io
import qs

// A paper calendar taped to the wall, between the wallpaper's own posters. (The time is on the clock on the desk.)
Art {
    id: r
    aw: 37; ah: 58; ax: 34; ay: 35
    property date now: new Date()
    Timer { interval: 20000; running: !Sys.covered; repeat: true; triggeredOnStart: true; onTriggered: { let d = new Date(); if (d.getDate() !== r.now.getDate()) { r.now = d; r.redraw(); } } }

    // days with something planned get a purple dash (events from the calendar panel, Super+B)
    property var events: []
    onEventsChanged: redraw()
    function planned(d) {
        let p = n => String(n).padStart(2, "0"), s = d.getFullYear() + "-" + p(d.getMonth() + 1) + "-" + p(d.getDate()), day = x => Date.UTC(+x.slice(0, 4), +x.slice(5, 7) - 1, +x.slice(8)) / 86400000;
        return events.some(e => e.date === s || (e.repeat && s > e.date && (e.repeat === "week" ? (day(s) - day(e.date)) % 7 === 0 : e.repeat === "month" ? s.slice(8) === e.date.slice(8) : s.slice(5) === e.date.slice(5))));
    }
    FileView {
        path: Quickshell.env("HOME") + "/.local/share/cute-calendar/events.json"
        watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: try { let j = JSON.parse(text()); if (Array.isArray(j)) r.events = j.filter(e => e && e.date); } catch (e) {}
    }

    readonly property var kanji: [
        ["#####", "#...#", "#...#", "#####", "#...#", "#...#", "#####"], [".####", ".#..#", ".####", ".#..#", ".####", ".#..#", "#..##"],
        ["...#...", "...#...", "#..#..#", ".#.#.#.", "..#.#..", ".#...#.", "#.....#"], ["...#...", "...#..#", "##.#.#.", ".#.##..", ".#.#.#.", "#..#..#", "..##..."],
        ["...#...", "...#...", "#######", "..###..", ".#.#.#.", "#..#..#", "...#..."], ["...#...", "..#.#..", ".#...#.", "#.###.#", "...#...", ".#.#.#.", "#######"],
        ["...#...", "...#...", ".#####.", "...#...", "...#...", "...#...", "#######"]]
    draw: g => {
        let d = now, paper = "#2b2d33", ink = "#0c080f", faint = "#1d1a21", red = "#4f1c25", tape = "#36343a";
        let X = 3, Y = 3, W = 30, H = 49;
        g.wall(X);
        g.box(X - 1, Y + 1, 1, H, "#0b090a"); g.box(X, Y + H, W, 1, "#120b10");      // the dark edge the other posters have too
        g.box(X, Y, W, H, paper); g.box(X, Y + H - 1, W, 1, "#25262c");
        g.box(X, Y, W, 9, red); g.box(X, Y + 8, W, 1, "#3a141b");
        let mon = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"][d.getMonth()];
        g.text(X + 3, Y + 2, mon, "#7d626b");
        for (let i = 0; i < 2; i++) g.map(X + 21 + i * 4, Y + 3, ["##", "##"], "#260c12");
        let n = String(d.getDate()).padStart(2, "0");
        g.map(X + 5, Y + 12, font[n[0]], ink, 3); g.map(X + 16, Y + 12, font[n[1]], ink, 3);
        let wd = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"][d.getDay()], k = kanji[d.getDay()], tw = wide(wd) + 3 + k[0].length, tx = X + Math.floor((W - tw) / 2);
        g.text(tx, Y + 30, wd, "#6a2631"); g.map(tx + tw - k[0].length, Y + 29, k, ink);
        let first = (new Date(d.getFullYear(), d.getMonth(), 1).getDay() + 6) % 7, days = new Date(d.getFullYear(), d.getMonth() + 1, 0).getDate();
        for (let i = 1; i <= days; i++) {                           // the month, one dash per day
            let c = (first + i - 1) % 7, row = Math.floor((first + i - 1) / 7);
            let dy = Math.round(g.at(X + 3 + c * 4, Y + 42) - Y - 42);          // whole columns move together
            g.dot(X + 2 + c * 4, Y + 37 + row * 2 + dy, 2, 1, i === d.getDate() ? "#93323f" : planned(new Date(d.getFullYear(), d.getMonth(), i)) ? (i < d.getDate() ? "#3a3157" : "#6f5cab") : i < d.getDate() ? faint : ink);
        }
        g.x0 = -1;
        g.map(0, 2, ["..###", ".###.", "##..."], tape); g.map(31, 6, ["...##", "..###", "###.."], tape);          // tape, like the others
        g.map(0, 51, ["##...", ".###.", "..##."], tape); g.map(31, 52, [".##..", ".###.", "...##"], tape);
    }
}
