.pragma library
.import "NotesFormat.js" as Fmt
// Checklists in my notes: "- [ ] thing" and "- [x] done" (plain markdown, so Obsidian reads them too).
// toHtml draws them as pixel tick boxes (img/check-on.png, img/check-off.png) that link to "check:<line>",
// and hands every other line to NotesFormat.js (kept as it is).

var PREFIX = /^(\s*)[-*+]\s+\[( |x|X)\]\s?/;                // "  - [ ] " (indent, tick)
var CHECK = new RegExp(PREFIX.source + "(.*)$");              // ... plus the words
function boxAt(line) { return line.indexOf("[") + 1; }          // where the space or x sits

function esc(t) { return t.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;"); }

function toHtml(md, imgDir) {
    if (!md) return "";
    var lines = md.split("\n"), out = [], rest = [], fence = false;
    function flush() { if (rest.length) { out.push(Fmt.markdownToHtml(rest.join("\n"))); rest = []; } }
    for (var i = 0; i < lines.length; i++) {
        var line = lines[i];
        if (line.trim().indexOf("```") === 0) fence = !fence;
        var c = fence ? null : line.match(CHECK);
        if (!c) { rest.push(line); continue; }
        flush();
        var done = c[2] !== " ";
        var pad = c[1].replace(/\t/g, "    ").length;
        var indent = new Array(Math.floor(pad / 2) + 1).join("&nbsp;&nbsp;&nbsp;");
        var box = "<img src=\"file://" + imgDir + (done ? "check-on.png" : "check-off.png") + "\" width=\"18\" height=\"18\" align=\"middle\">";
        var words = Fmt.formatInlineMarkdown(esc(c[3])) || "&nbsp;";
        if (done) words = "<font color=\"#9a7f8c\"><s>" + words + "</s></font>";
        out.push(indent + "<a href=\"check:" + i + "\" style=\"text-decoration:none;color:#3a1f2b\">" + box + "&nbsp;" + words + "</a>");
    }
    flush();
    return out.join("<br/>");
}

// [done, all] checklist items in a note
function count(content) {
    var done = 0, all = 0, l = String(content || "").split("\n"), fence = false;
    for (var i = 0; i < l.length; i++) {
        if (l[i].trim().indexOf("```") === 0) fence = !fence;
        var m = fence ? null : l[i].match(CHECK); if (m) { all++; if (m[2] !== " ") done++; }
    }
    return [done, all];
}

// the text with the box on line i ticked or unticked
function toggle(text, i) {
    var l = text.split("\n"), m = l[i] !== undefined ? l[i].match(CHECK) : null;
    if (!m) return text;
    var at = boxAt(l[i]);
    l[i] = l[i].slice(0, at) + (m[2] === " " ? "x" : " ") + l[i].slice(at + 1);
    return l.join("\n");
}

// for a card's little preview: boxes as [ ] and [x]
function preview(content) { return String(content || "").replace(new RegExp(PREFIX.source, "gm"), function (a, sp, x) { return sp + (x === " " ? "[ ] " : "[x] "); }); }
