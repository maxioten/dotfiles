// Notification pop-ups, bottom right: little letters. Click = open, right click or the cross = away, pointing at one keeps it.
// Critical ones stay until you deal with them. Everything else about notifications is in Notes.qml.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Notifications

Scope {
    id: s
    property bool alive: false
    readonly property bool some: Notes.up.length > 0
    onSomeChanged: if (some) { alive = true; gone.stop(); } else gone.restart()
    Timer { id: gone; interval: 400; onTriggered: if (!s.some) s.alive = false }

    LazyLoader {
        active: s.alive
        PanelWindow {
            id: lettersWin
            screen: Quickshell.screens.find(x => x.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
            WlrLayershell.namespace: "cute-notes"
            WlrLayershell.layer: WlrLayer.Overlay
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            readonly property string corner: Cute.pref("notesCorner")      // chosen in the workshop
            anchors { right: corner.indexOf("right") >= 0; left: corner.indexOf("left") >= 0; bottom: corner.indexOf("bottom") >= 0; top: corner.indexOf("top") >= 0 }
            margins { right: 14; left: 14; bottom: 14; top: 46 }
            implicitWidth: 392; implicitHeight: 720
            mask: Region { item: pile }

            Column {                                            // newest at the bottom, always fully on screen
                id: pile
                y: lettersWin.corner.indexOf("top") >= 0 ? 0 : parent.height - height
                width: parent.width; spacing: 4
                Repeater {
                model: ScriptModel { values: Notes.up.slice().reverse() }
                delegate: Item {
                    id: c
                    required property int modelData
                    property var n: null                        // kept while it slides away
                    Component.onCompleted: n = Notes.get(modelData)?.n ?? null
                    readonly property bool urgent: !!n && n.urgency === NotificationUrgency.Critical
                    readonly property bool big: !!n && Notes.big(n)
                    readonly property string icon: n ? Notes.pic(n) : ""
                    readonly property var more: n ? n.actions.filter(a => a.identifier !== "default" && a.text) : []
                    width: pile.width; height: card.height + 6
                    property real slide: 400
                    property var then: null
                    NumberAnimation on slide { id: come; to: 0; duration: 220; easing.type: Easing.OutCubic }
                    NumberAnimation { id: go; target: c; property: "slide"; to: 400; duration: 170; easing.type: Easing.InCubic; onFinished: c.then() }
                    function leave(f) { if (go.running) return; come.stop(); then = f; go.start(); }
                    transform: Translate { x: c.slide }

                    HoverHandler { id: hv }
                    Timer {                                     // time the app asked for, or 6 seconds (longer texts a bit more)
                        running: !c.urgent && !hv.hovered
                        interval: { let t = c.n ? c.n.expireTimeout : 0; return t > 0 ? Math.max(1500, Math.min(20000, t)) : 6000 + (c.n ? Math.min(4000, c.n.body.length * 25) : 0); }
                        onTriggered: c.leave(() => Notes.hide(c.modelData))
                    }
                    PixBox { x: 4; y: 6; width: card.width; height: card.height; radius: 18; u: 3; color: Qt.alpha(Cute.drop, 0.6) }
                    PixBox {
                        id: card
                        width: 386; height: col.height + 24; radius: 18; u: 3
                        color: cm.containsMouse ? Qt.tint(Cute.base, Qt.alpha(Cute.wash, 0.05)) : Cute.base
                        line: c.urgent ? Cute.accent : Cute.surface1
                        MouseArea {
                            id: cm
                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            onClicked: e => { if (e.button === Qt.LeftButton) { Cute.click(); Notes.activate(c.modelData); } else { Cute.sfx("off"); c.leave(() => Notes.dismiss(c.modelData)); } }
                        }
                        Item {                                  // who it's from
                            x: 14; y: 14; width: 44; height: 44
                            Image {
                                id: pic
                                visible: status === Image.Ready && !c.big
                                anchors.fill: parent; source: c.big ? "" : c.icon; asynchronous: true; sourceSize: Qt.size(88, 88); fillMode: Image.PreserveAspectCrop
                                layer { enabled: true; smooth: false; textureSize: Qt.size(44, 44) }
                            }
                            PixSprite { visible: !pic.visible; anchors.centerIn: parent; art: c.big ? "camera" : "letter"; c: c.big ? 4 : 3; body: Cute.pink; accent: Cute.accent }
                        }
                        Column {
                            id: col
                            x: 70; y: 12; width: parent.width - 70 - 16; spacing: 3
                            Text { width: parent.width - 26; elide: Text.ElideRight; textFormat: Text.PlainText; text: c.n ? Notes.app(c.n).toLowerCase() : ""; color: c.urgent ? Cute.accent : Cute.mauve; font { family: Cute.font; pixelSize: 13 } }
                            Text { visible: text !== ""; width: parent.width; elide: Text.ElideRight; maximumLineCount: 2; wrapMode: Text.Wrap; textFormat: Text.PlainText; text: c.n ? c.n.summary : ""; color: Cute.text; font { family: Cute.soft; pixelSize: 16; weight: Font.DemiBold } }
                            Text { visible: text !== ""; width: parent.width; elide: Text.ElideRight; maximumLineCount: hv.hovered ? 8 : 3; wrapMode: Text.Wrap; textFormat: Text.PlainText; text: c.n ? Notes.plain(c.n.body) : ""; color: Cute.subtext; font { family: Cute.soft; pixelSize: 14 } }
                            Item {
                                visible: c.big; width: parent.width; height: 150
                                Image { anchors { fill: parent; topMargin: 6 } source: c.big ? c.icon : ""; asynchronous: true; cache: false; sourceSize.width: 620; fillMode: Image.PreserveAspectFit; horizontalAlignment: Image.AlignLeft }
                            }
                            Flow {
                                visible: c.more.length > 0; width: parent.width; spacing: 6; topPadding: 5
                                Repeater { model: c.more; CuteChip { required property var modelData; text: String(modelData.text).slice(0, 24); tint: Cute.accent; onTapped: Notes.act(c.modelData_, modelData) } }
                            }
                        }
                        CuteIcon { visible: hv.hovered || c.urgent; anchors { right: parent.right; rightMargin: 8 } y: 7; size: 26; icon: "󰅖"; onTapped: c.leave(() => Notes.dismiss(c.modelData)) }
                    }
                    readonly property int modelData_: modelData
                }
                }
            }
        }
    }
}
