import QtQuick

// A file or folder as a little pixel drawing: folders are pink, files are paper with a coloured sign for their kind.
Canvas {
    id: f
    property string kind: "file"        // folder | image | audio | video | text | code | archive | pdf | app | file
    property int c: 3                    // one art pixel
    property bool dim: false
    property color tint: Cute.pink                 // a folder's own colour
    width: 16 * c; height: 16 * c
    renderStrategy: Canvas.Immediate
    opacity: dim ? 0.55 : 1

    readonly property var folder: [
        "ooooooo.........",
        "olllllo.........",
        "ollllllooooooooo",
        "oddddddddddddddo",
        "obbbbbbbbbbbbbbo",
        "oblbbbbbbbbbbbbo",
        "obbbbbbbbbbbbbbo",
        "obbbbbbbbbbbbbbo",
        "obbbbbbbbbbbbbbo",
        "obbbbbbbbbbbbbbo",
        "obbbbbbbbbbbbbbo",
        "oddddddddddddddo",
        "oooooooooooooooo"]
    readonly property var page: [
        "..oooooooo......",
        "..owwwwwwoo.....",
        "..owwwwwwolo....",
        "..owwwwwwollo...",
        "..owwwwwwooooo..",
        "..owwwwwwwwwwo..",
        "..owwwwwwwwwwo..",
        "..owwwwwwwwwwo..",
        "..owwwwwwwwwwo..",
        "..owwwwwwwwwwo..",
        "..owwwwwwwwwwo..",
        "..owwwwwwwwwwo..",
        "..owwwwwwwwwwo..",
        "..owwwwwwwwwwo..",
        "..owwwwwwwwwwo..",
        "..oooooooooooo.."]
    readonly property var signs: ({
        image: ["....##", "....##", "......", ".#....", "###.#.", "######"],
        audio: ["..####", "..#..#", "..#..#", "###.##", "###.##", "......"],
        video: [".#....", ".##...", ".###..", ".####.", ".###..", ".##..."],
        text: ["######", "......", "####..", "......", "######", "......"],
        code: ["..#.#.", ".#...#", "#....#", ".#...#", "..#.#.", "......"],
        archive: ["..#...", "...#..", "..#...", "...#..", "..##..", "..##.."],
        pdf: ["######", "#....#", "######", "#.....", "#.....", "......"],
        app: [".####.", "#....#", "#.##.#", "#.##.#", "#....#", ".####."],
        file: ["......", "######", "......", "######", "......", "......"]
    })
    readonly property var tints: ({ image: Cute.mint, audio: Cute.mauve, video: Cute.peach, text: Cute.surface2, code: Cute.butter,
                                    archive: Cute.peach, pdf: Cute.accent, app: Cute.mint, file: Cute.overlay0 })
    readonly property string key: [kind, c, tint, Cute.crust, Cute.mint].join()
    onKeyChanged: requestPaint()
    onPaint: {
        let g = getContext("2d"); g.clearRect(0, 0, width, height);
        let ink = String(Qt.darker(Cute.crust, 1.25));
        let px = (x, y, col) => { g.fillStyle = String(col); g.fillRect(x * c, y * c, c, c); };
        if (kind === "folder") {
            let pal = { o: ink, b: tint, d: Qt.darker(tint, 1.22), l: Qt.lighter(tint, 1.12) };
            for (let y = 0; y < folder.length; y++) for (let x = 0; x < 16; x++) { let k = folder[y][x]; if (k !== ".") px(x, y + 2, pal[k]); }
            return;
        }
        let pal = { o: ink, w: "#fff6fa", l: "#e8cdd8" };
        for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) { let k = page[y][x]; if (k !== ".") px(x, y, pal[k]); }
        let s = signs[kind] || signs.file, t = tints[kind] || Cute.overlay0;
        for (let y = 0; y < 6; y++) for (let x = 0; x < 6; x++) if (s[y][x] === "#") px(x + 5, y + 7, Qt.darker(t, 1.15));
    }
}
