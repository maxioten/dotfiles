import QtQuick
import QtQuick.Shapes

// Rectangle with pixel-stepped corners. `u` = size of one pixel, `line` = outline colour.
Item {
    id: b
    property real radius: 16
    property int u: 4
    property color color: Cute.surface0
    property color line: "transparent"
    function ring(i) {                  // outline moved inwards by i
        let r = Math.max(0, Math.min(radius, width / 2, height / 2) - i), n = Math.round(r / u), W = width - i, H = height - i, k = [], p = [];
        if (n < 1) return [Qt.point(i, i), Qt.point(W, i), Qt.point(W, H), Qt.point(i, H), Qt.point(i, i)];
        for (let j = 0; j < n; j++) k.push(Math.round(n - Math.sqrt(n * n - (n - j - 0.5) * (n - j - 0.5))) * u);
        for (let j = 0; j < n; j++) { p.push(Qt.point(i + k[j], i + j * u)); p.push(Qt.point(i + k[j], i + (j + 1) * u)); }
        for (let j = n - 1; j >= 0; j--) { p.push(Qt.point(i + k[j], H - (j + 1) * u)); p.push(Qt.point(i + k[j], H - j * u)); }
        for (let j = 0; j < n; j++) { p.push(Qt.point(W - k[j], H - j * u)); p.push(Qt.point(W - k[j], H - (j + 1) * u)); }
        for (let j = n - 1; j >= 0; j--) { p.push(Qt.point(W - k[j], i + (j + 1) * u)); p.push(Qt.point(W - k[j], i + j * u)); }
        p.push(p[0]);
        return p;
    }
    Shape {
        ShapePath { strokeWidth: -1; strokeColor: "transparent"; fillColor: b.color; PathPolyline { path: b.ring(0) } }
        ShapePath { strokeWidth: -1; strokeColor: "transparent"; fillColor: b.line; fillRule: ShapePath.OddEvenFill; PathMultiline { paths: b.line.a > 0 ? [b.ring(0), b.ring(Math.min(b.u, 3))] : [] } }
    }
}
