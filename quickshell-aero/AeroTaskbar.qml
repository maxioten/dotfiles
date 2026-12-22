import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.SystemTray

PanelWindow {
    id: bar

    signal toggleStartMenu()

    property bool menuOpen: false
    property var now: new Date()

    anchors {
        bottom: true
        left: true
        right: true
    }
    implicitHeight: 46
    exclusiveZone: 46
    color: "transparent"

    WlrLayershell.namespace: "quickshell-aero"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Normal

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: bar.now = new Date()
    }

    // Fondo de cristal Aero
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.00; color: "#b04a6b95" }
            GradientStop { position: 0.10; color: "#801d3450" }
            GradientStop { position: 0.48; color: "#c00f1d31" }
            GradientStop { position: 1.00; color: "#e0081220" }
        }
    }
    Rectangle {
        anchors.top: parent.top
        width: parent.width
        height: 1
        color: "#b8c9e6ff"
    }
    Rectangle {
        anchors.top: parent.top
        anchors.topMargin: 1
        width: parent.width
        height: 20
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#3dffffff" }
            GradientStop { position: 1.0; color: "#00ffffff" }
        }
    }
    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: "#70000000"
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 5
        anchors.rightMargin: 5
        spacing: 3

        // Orbe de Inicio
        Item {
            id: startOrb
            Layout.preferredWidth: 40
            Layout.preferredHeight: 40
            Layout.alignment: Qt.AlignVCenter

            Image {
                anchors.fill: parent
                source: "icons/start-orb.svg"
                smooth: true
                fillMode: Image.PreserveAspectFit
            }
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: "#5ac8f4ff"
                opacity: orbMouse.containsMouse ? 0.55 : 0
                Behavior on opacity { NumberAnimation { duration: 120 } }
            }
            MouseArea {
                id: orbMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: bar.toggleStartMenu()
            }
        }

        Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: 30
            Layout.alignment: Qt.AlignVCenter
            color: "#4dffffff"
        }

        // Botones de ventanas
        Flickable {
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            Layout.alignment: Qt.AlignVCenter
            contentWidth: taskRow.width
            contentHeight: 40
            clip: true
            interactive: contentWidth > width
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.HorizontalFlick

            Row {
                id: taskRow
                height: 40
                spacing: 2

                Repeater {
                    model: Hyprland.toplevels

                    delegate: Rectangle {
                        id: task

                        required property var modelData
                        readonly property var wl: modelData.wayland
                        readonly property string appId: wl ? String(wl.appId || "") : ""
                        readonly property bool active: wl ? wl.activated : false
                        readonly property var entry: DesktopEntries.heuristicLookup(appId)

                        readonly property string iconSource: {
                            const map = {
                                "kitty": "/usr/share/icons/hicolor/256x256/apps/kitty.png",
                                "discord": "/usr/share/icons/hicolor/256x256/apps/discord.png",
                                "org.kde.dolphin": "/usr/share/icons/hicolor/scalable/apps/org.kde.dolphin.svg",
                                "ghidra-Ghidra": "/usr/share/icons/hicolor/256x256/apps/ghidra.png",
                                "steam": "/usr/share/icons/hicolor/256x256/apps/steam.png",
                                "steam_proton": "/usr/share/icons/hicolor/256x256/apps/steam.png",
                                "vic2-menu": "/usr/share/icons/hicolor/256x256/apps/steam.png",
                                "helium": Qt.resolvedUrl("icons/helium.png")
                            };
                            if (map[appId])
                                return map[appId];
                            if (entry && entry.icon) {
                                const p = Quickshell.iconPath(entry.icon, true);
                                if (p && p.length > 0)
                                    return p.startsWith("file://") ? p : "file://" + p;
                            }
                            return "";
                        }

                        width: 42
                        height: 38
                        radius: 3
                        color: active
                            ? "#66a8d8ff"
                            : (taskMouse.containsMouse ? "#33bcdcff" : "transparent")
                        border.width: active ? 1 : 0
                        border.color: "#a8d8f0ff"

                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            visible: task.active
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: "#44ffffff" }
                                GradientStop { position: 0.5; color: "#10ffffff" }
                                GradientStop { position: 1.0; color: "#22000000" }
                            }
                        }

                        Image {
                            anchors.centerIn: parent
                            source: task.iconSource
                            visible: status === Image.Ready
                            sourceSize.width: 26
                            sourceSize.height: 26
                            width: 26
                            height: 26
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            opacity: task.active ? 1.0 : 0.88
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: task.iconSource.length === 0
                            text: String(task.appId || "?").charAt(0).toUpperCase()
                            color: "#f2f8ff"
                            font.family: "Noto Sans"
                            font.pixelSize: 16
                            font.bold: true
                            style: Text.Outline
                            styleColor: "#66000000"
                        }

                        MouseArea {
                            id: taskMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            onClicked: (mouse) => {
                                if (!task.wl)
                                    return;
                                if (mouse.button === Qt.LeftButton)
                                    task.wl.activate();
                                else
                                    task.wl.close();
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: 30
            Layout.alignment: Qt.AlignVCenter
            color: "#3dffffff"
        }

        // Música (ancho fijo: los nombres largos se recortan)
        Rectangle {
            id: musicBox
            Layout.preferredWidth: 200
            Layout.preferredHeight: 36
            Layout.alignment: Qt.AlignVCenter
            radius: 3
            color: "#40101d31"
            border.width: 1
            border.color: "#2e8fb8dd"

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 7
                anchors.rightMargin: 7
                spacing: 5

                Text {
                    id: musicNote
                    text: "\uf001"
                    color: "#dcefff"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 12
                    property bool k: false
                    transform: Translate { y: musicNote.k ? 1 : -1 }
                    Timer { interval: 450; repeat: true; running: true; onTriggered: musicNote.k = !musicNote.k }
                }
                Text {
                    Layout.fillWidth: true
                    text: music.text
                    elide: Text.ElideRight
                    color: "#e8f4ff"
                    font.family: "Noto Sans"
                    font.pixelSize: 10
                    style: Text.Outline
                    styleColor: "#66000000"
                }
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                cursorShape: Qt.PointingHandCursor
                onClicked: (mouse) => {
                    if (mouse.button === Qt.LeftButton)
                        Quickshell.execDetached(["qs", "-c", "music", "ipc", "call", "music", "toggle"]);
                    else if (mouse.button === Qt.RightButton)
                        Quickshell.execDetached([Quickshell.env("HOME") + "/.config/hypr/scripts/music-pill.sh", "--toggle"]);
                    else
                        Quickshell.execDetached([Quickshell.env("HOME") + "/.config/hypr/scripts/music-pill.sh", "--next"]);
                }
            }

            ExecText {
                id: music
                command: "$HOME/.config/hypr/scripts/music-pill.sh --plain"
                interval: 1000
            }
        }

        // Bandeja del sistema
        RowLayout {
            Layout.alignment: Qt.AlignVCenter
            spacing: 4

            Repeater {
                model: SystemTray.items

                delegate: Image {
                    required property var modelData
                    source: modelData.icon || ""
                    sourceSize.width: 16
                    sourceSize.height: 16
                    width: 16
                    height: 16
                    fillMode: Image.PreserveAspectFit
                    visible: status === Image.Ready

                    QsMenuAnchor {
                        id: trayMenu
                        menu: modelData.menu
                        anchor.item: parent
                    }

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        onClicked: (mouse) => {
                            if (mouse.button === Qt.RightButton) {
                                if (modelData.hasMenu)
                                    trayMenu.open();
                                else
                                    modelData.secondaryActivate();
                            } else if (mouse.button === Qt.MiddleButton) {
                                modelData.secondaryActivate();
                            } else {
                                modelData.activate();
                            }
                        }
                    }
                }
            }

            Text {
                text: "\uf028"
                color: "#e8f4ff"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 13
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Quickshell.execDetached(["pavucontrol"])
                }
            }

            Text {
                text: "\uf1eb"
                color: "#e8f4ff"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 13
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Quickshell.execDetached(["networkmanager_dmenu"])
                }
            }

            Text {
                id: batteryIcon
                readonly property var parts: battery.text.split("|")
                readonly property int level: parts.length > 0 ? (parseInt(parts[0], 10) || 0) : 0
                readonly property bool charging: parts.length > 1 && String(parts[1]).toLowerCase() === "charging"
                text: charging
                    ? "\uf0e7"
                    : level >= 90
                        ? "\uf240"
                        : level >= 60
                            ? "\uf241"
                            : level >= 40
                                ? "\uf242"
                                : level >= 20
                                    ? "\uf243"
                                    : "\uf244"
                color: level <= 20 && !charging ? "#ff8080" : "#e8f4ff"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 13
            }

            ExecText {
                id: battery
                command: "cap=$(cat /sys/class/power_supply/BAT0/capacity 2>/dev/null); st=$(cat /sys/class/power_supply/BAT0/status 2>/dev/null); echo \"$cap|$st\""
                interval: 10000
            }
        }

        Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: 30
            Layout.alignment: Qt.AlignVCenter
            color: "#3dffffff"
        }

        // Reloj
        Column {
            Layout.alignment: Qt.AlignVCenter
            spacing: -2

            Text {
                anchors.right: parent.right
                text: Qt.formatDateTime(bar.now, "HH:mm")
                color: "#f2f8ff"
                font.family: "Noto Sans"
                font.pixelSize: 13
                font.bold: true
                style: Text.Outline
                styleColor: "#66000000"
            }
            Text {
                anchors.right: parent.right
                text: Qt.formatDateTime(bar.now, "dd/MM/yyyy")
                color: "#d5e6f7"
                font.family: "Noto Sans"
                font.pixelSize: 9
                style: Text.Outline
                styleColor: "#66000000"
            }
        }

        // Mostrar escritorio (decorativo, como en Windows 7)
        Rectangle {
            Layout.preferredWidth: 10
            Layout.preferredHeight: 42
            Layout.alignment: Qt.AlignVCenter
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#22ffffff" }
                GradientStop { position: 0.5; color: "#08ffffff" }
                GradientStop { position: 1.0; color: "#33000000" }
            }
            Rectangle {
                anchors.left: parent.left
                width: 1
                height: parent.height
                color: "#66ffffff"
            }
        }
    }
}
