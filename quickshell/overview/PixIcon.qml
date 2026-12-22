import QtQuick
import QtQuick.Shapes
import "Pix.js" as Pix

// A Nerd Font glyph as 13x13 pixels (Pix.js). New glyph used somewhere? Run pixel/make.py again.
Item {
    id: i
    property string icon
    property color color: Cute.text
    property real size: 24
    readonly property real c: Math.max(1, Math.round(size / 6.5) / 2)
    width: 13 * c; height: 13 * c
    Shape {
        ShapePath {
            strokeWidth: -1; strokeColor: "transparent"; fillColor: i.color; fillRule: ShapePath.WindingFill
            PathMultiline {
                paths: {
                    let l = [], a = Pix.icons[i.icon] || [], c = i.c;
                    for (let y = 0; y < a.length; y++)
                        for (let x = 0; x < 13; x++)
                            if (a[y][x] === "#") { let e = x; while (a[y][e + 1] === "#") e++; l.push([Qt.point(x * c, y * c), Qt.point((e + 1) * c, y * c), Qt.point((e + 1) * c, (y + 1) * c), Qt.point(x * c, (y + 1) * c), Qt.point(x * c, y * c)]); x = e; }
                    return l;
                }
            }
        }
    }
    Text { visible: !Pix.icons[i.icon]; anchors.centerIn: parent; text: i.icon; color: i.color; font { family: Cute.icons; pixelSize: i.size } }
}
