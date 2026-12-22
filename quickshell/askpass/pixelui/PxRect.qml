import QtQuick

// Stand-in for Rectangle with pixel-stepped corners (pixel-patch.py swaps it in wherever a Rectangle has a radius).
// (every helper name starts with pxz_, so it can't hide a name the file around it uses)
ShaderEffect {
    id: r
    property color color: "white"
    property real radius: 0
    property real topLeftRadius: radius
    property real topRightRadius: radius
    property real bottomLeftRadius: radius
    property real bottomRightRadius: radius
    property Gradient gradient: null
    readonly property PxBorder border: PxBorder {}

    readonly property size pxz_px: Qt.size(width, height)
    readonly property vector4d pxz_radii: Qt.vector4d(topLeftRadius, topRightRadius, bottomLeftRadius, bottomRightRadius)
    readonly property color pxz_line: border.color
    readonly property real pxz_lineW: border.color.a > 0 ? border.width : 0
    readonly property int pxz_count: gradient ? Math.min(5, gradient.stops.length) : 0
    readonly property real pxz_across: gradient && gradient.orientation === Gradient.Horizontal ? 1 : 0
    function pxz_col(i) { return pxz_count ? gradient.stops[Math.min(i, pxz_count - 1)].color : color; }
    function pxz_pos(i) { return pxz_count ? gradient.stops[Math.min(i, pxz_count - 1)].position : 1; }
    readonly property color pxz_c0: pxz_col(0)
    readonly property color pxz_c1: pxz_col(1)
    readonly property color pxz_c2: pxz_col(2)
    readonly property color pxz_c3: pxz_col(3)
    readonly property color pxz_c4: pxz_col(4)
    readonly property vector4d pxz_at: Qt.vector4d(pxz_pos(0), pxz_pos(1), pxz_pos(2), pxz_pos(3))
    readonly property real pxz_at4: pxz_pos(4)
    fragmentShader: Qt.resolvedUrl("pxrect.frag.qsb")
}
