import QtQuick
import Quickshell
import Quickshell.Io
import qs

// A small tablet stuck on the wall: today's Study quests (Obsidian, Study/Quests/*.md). Each line is the next part of
// one quest, with a box to tick (ticks the same line in the vault, ~/.local/bin/quest-card) and a bar of how far along.
// Hover a line to read the part's whole name; click the name side to open the quest in Obsidian.
Art {
    id: r
    aw: 50; ah: 40; ax: 50; ay: 97
    property var list: []
    property var doneToday: []
    property int hot: -1
    onListChanged: redraw()
    onHotChanged: redraw()
    readonly property var tints: ({ Linux: "#b2606f", Arch: "#4f86a8", Neovim: "#4f9391" })

    Process {
        id: lister; command: [Quickshell.env("HOME") + "/.local/bin/quest-card", "list"]
        property string last: ""
        stdout: StdioCollector { onStreamFinished: { if (text === lister.last) return; lister.last = text; try { let j = JSON.parse(text); r.list = j.quests.slice(0, 3); r.doneToday = j.today; } catch (e) {} } }
    }
    Process { id: ticker; onExited: lister.running = true }
    function tick(q) { if (ticker.running || !q.next) return; ticker.command = [Quickshell.env("HOME") + "/.local/bin/quest-card", "tick", q.file, String(q.next.line)]; ticker.running = true; }
    Timer { interval: 120000; repeat: true; running: !Sys.covered; triggeredOnStart: true; onTriggered: if (!lister.running) lister.running = true }

    readonly property int bx: 2
    readonly property int by: 1
    draw: g => {                                        // the tablet's case
        g.box(bx - 1, by + 1, 1, 36, "#0b090a"); g.box(bx, by + 36, 46, 1, "#120b10");
        g.box(bx, by, 46, 36, "#1f1719"); g.box(bx, by, 46, 1, "#2a2023");
    }
    glow: g => {                                        // its screen
        g.box(bx + 2, by + 2, 42, 32, "#07060a");
        g.text(bx + 4, by + 4, "QUESTS", "#7a69ab");
        let n = doneToday.length; if (n) g.text(bx + 42 - wide("+" + n), by + 4, "+" + n, "#b2606f");
        list.forEach((q, i) => {
            let y = by + 11 + i * 8, col = tints[q.quest] || "#a3875c", lit = i === hot;
            let name = fit(q.next ? q.next.name : "ALL DONE", 32);
            g.box(bx + 4, y, 5, 5, lit ? col : mix("#07060a", col, 0.55)); g.box(bx + 5, y + 1, 3, 3, lit ? "#e8c7d2" : "#07060a");   // the tick box
            g.text(bx + 11, y, name, lit ? col : mix("#07060a", col, 0.85));
            let w = Math.round(31 * q.done / Math.max(1, q.total));
            g.box(bx + 11, y + 6, 31, 1, "#16131b"); if (w) g.box(bx + 11, y + 6, w, 1, col);                                   // how far along
        });
    }
    Repeater {
        model: r.list
        Item {
            id: row
            required property var modelData
            required property int index
            x: (r.bx + 3) * r.c; y: (r.by + 10 + index * 8) * r.c; width: 41 * r.c; height: 8 * r.c
            MouseArea {                                 // the box: tick it
                width: 8 * r.c; height: parent.height; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onEntered: { r.hot = row.index; tip.text = row.modelData.next ? "done with “" + row.modelData.next.name + "”? tick!" : ""; }
                onExited: { r.hot = -1; tip.text = ""; }
                onClicked: r.tick(row.modelData)
            }
            MouseArea {                                 // the words: read it, open the quest
                x: 8 * r.c; width: parent.width - x; height: parent.height; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onEntered: tip.text = row.modelData.quest + ": " + (row.modelData.next ? row.modelData.next.name : "all done!") + "  (" + row.modelData.done + "/" + row.modelData.total + ")"
                onExited: tip.text = ""
                onClicked: Qt.openUrlExternally("obsidian://open?vault=" + encodeURIComponent("Obsidian Vault") + "&file=" + encodeURIComponent("Study/Quests/" + row.modelData.file.replace(/\.md$/, "")))
            }
        }
    }
    Rectangle { visible: tip.visible; x: tip.x - 4; y: tip.y - 2; width: tip.width + 8; height: tip.height + 4; color: "#120b10" }
    Text {
        id: tip; visible: text !== ""; x: 8; y: 6
        color: "#e9dbe2"; font { family: "Pixelon UI"; pixelSize: 13 }
    }
}
