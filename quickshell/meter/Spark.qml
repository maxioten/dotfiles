import QtQuick
import qs

// Smooth filled history graph. Values are 0..1 unless `maxValue` is 0 (auto-scale).
Canvas {
    id: g
    property var values: []
    property var values2: []          // optional second line (drawn dashed-ish, thinner)
    property color lineColor: Theme.accent
    property color line2Color: Theme.mint
    property real maxValue: 1
    property int capacity: 40
    renderStrategy: Canvas.Cooperative

    onValuesChanged: requestPaint()
    onValues2Changed: requestPaint()
    onLineColorChanged: requestPaint()

    function peak() {
        if (g.maxValue > 0) return g.maxValue;
        let m = 1;
        for (let v of g.values) m = Math.max(m, v);
        for (let v of g.values2) m = Math.max(m, v);
        return m * 1.15;
    }

    function curve(ctx, vals, mx) {
        let n = vals.length;
        let step = g.width / (g.capacity - 1);
        let x0 = g.width - (n - 1) * step;
        let pts = vals.map((v, i) => [x0 + i * step, g.height - 2 - (v / mx) * (g.height - 6)]);
        ctx.beginPath();
        ctx.moveTo(pts[0][0], pts[0][1]);
        for (let i = 1; i < pts.length; i++) {
            let mxp = (pts[i - 1][0] + pts[i][0]) / 2;
            ctx.bezierCurveTo(mxp, pts[i - 1][1], mxp, pts[i][1], pts[i][0], pts[i][1]);
        }
        return pts;
    }

    onPaint: {
        let ctx = getContext("2d");
        ctx.reset();
        if (g.values.length < 2) return;
        let mx = g.peak();
        ctx.lineJoin = "round";
        ctx.lineCap = "round";

        let pts = curve(ctx, g.values, mx);
        ctx.lineTo(pts[pts.length - 1][0], g.height);
        ctx.lineTo(pts[0][0], g.height);
        ctx.closePath();
        let grad = ctx.createLinearGradient(0, 0, 0, g.height);
        grad.addColorStop(0, Qt.alpha(g.lineColor, 0.45));
        grad.addColorStop(1, Qt.alpha(g.lineColor, 0.02));
        ctx.fillStyle = grad;
        ctx.fill();

        curve(ctx, g.values, mx);
        ctx.strokeStyle = g.lineColor;
        ctx.lineWidth = 2.2;
        ctx.stroke();

        if (g.values2.length > 1) {
            curve(ctx, g.values2, mx);
            ctx.strokeStyle = g.line2Color;
            ctx.lineWidth = 1.8;
            ctx.stroke();
        }
    }
}
