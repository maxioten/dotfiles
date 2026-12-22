.pragma library
// Light mode for my pixel shells (same file in overview, burrow, cutelock, meter, focus: keep them alike).
// The apps' light palette uses deep inks; my pixel art instead wants a DARK outline colour (crust)
// and bright candy fills, like in dark mode. So when the palette is light: crust becomes a plum ink,
// and the six accents keep their hue but turn into candy tones (about 3:1 on the pink base and under the ink).
var T = { red: [0.72, 0.49], pink: [0.62, 0.55], mauve: [0.62, 0.55], peach: [0.80, 0.45],
          yellow: [0.85, 0.43], teal: [0.62, 0.31], maroon: [0.70, 0.45] };
function light(hex) {
    var v = String(hex).replace("#", "").slice(-6);
    var r = parseInt(v.slice(0, 2), 16) / 255, g = parseInt(v.slice(2, 4), 16) / 255, b = parseInt(v.slice(4, 6), 16) / 255;
    return 0.2126 * r + 0.7152 * g + 0.0722 * b > 0.5;
}
function hue(hex) {
    var v = String(hex).replace("#", "").slice(-6);
    var r = parseInt(v.slice(0, 2), 16) / 255, g = parseInt(v.slice(2, 4), 16) / 255, b = parseInt(v.slice(4, 6), 16) / 255;
    var mx = Math.max(r, g, b), mn = Math.min(r, g, b), d = mx - mn;
    if (d === 0) return 0;
    var h = mx === r ? ((g - b) / d) % 6 : mx === g ? (b - r) / d + 2 : (r - g) / d + 4;
    return ((h * 60) + 360) % 360;
}
function hsl(h, s, l) {
    var c = (1 - Math.abs(2 * l - 1)) * s, x = c * (1 - Math.abs((h / 60) % 2 - 1)), m = l - c / 2, r = 0, g = 0, b = 0;
    if (h < 60) { r = c; g = x; } else if (h < 120) { r = x; g = c; } else if (h < 180) { g = c; b = x; }
    else if (h < 240) { g = x; b = c; } else if (h < 300) { r = x; b = c; } else { r = c; b = x; }
    function p(n) { var s = Math.round((n + m) * 255).toString(16); return s.length < 2 ? "0" + s : s; }
    return "#" + p(r) + p(g) + p(b);
}
function mix(a, b, t) {
    var A = String(a).replace("#", ""), B = String(b).replace("#", ""), out = "#";
    for (var i = 0; i < 6; i += 2) {
        var n = Math.round(parseInt(A.slice(i, i + 2), 16) * (1 - t) + parseInt(B.slice(i, i + 2), 16) * t).toString(16);
        out += n.length < 2 ? "0" + n : n;
    }
    return out;
}
function shell(j) {
    if (!j || !j.base) return j;
    var o = {};
    for (var k in j) o[k] = j[k];
    o.paper = j.text; o.shade = j.crust; o.light = false;      // paper: text boxes and bubbles; shade: plain backgrounds
    o.drop = j.crust; o.dim = j.crust;                         // drop: hard shadow under cards · dim: the veil behind a pop-up
    if (!light(j.base)) return o;
    o.paper = "#fffafc"; o.shade = "#fff4f8";
    o.drop = "#efb2cd"; o.dim = "#4a1638";                 // light: a rose shadow (white shadows vanish) and a plum veil (a white one washes everything out)               // near-white: tints toward it stay clean pastel (pink shade + teal = mud)
    // the apps' light accents are deep inks for text; my pixel art uses the palette's pastel fills (modes/light/colors.json "pastel")
    if (j.pastel) for (var p in j.pastel) if (p in o) o[p] = j.pastel[p];
    delete o.pastel;
    o.crust = mix(j.text || "#3c1a2d", o.red, 0.2);       // the outline / icon ink: a deep rose, not black
    o.light = true;
    return o;
}
