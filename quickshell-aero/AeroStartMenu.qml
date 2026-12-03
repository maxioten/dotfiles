import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: menu

    property bool open: false
    signal requestClose()

    property var allApps: [
        {
            name: "Helium",
            icon: Qt.resolvedUrl("icons/helium.png"),
            cmd: ["gtk-launch", "helium"]
        },
        {
            name: "Dolphin",
            icon: "file:///usr/share/icons/hicolor/scalable/apps/org.kde.dolphin.svg",
            cmd: ["dolphin"]
        },
        {
            name: "Kitty",
            icon: "file:///usr/share/icons/hicolor/256x256/apps/kitty.png",
            cmd: ["kitty"]
        },
        {
            name: "Discord",
            icon: "file:///usr/share/icons/hicolor/256x256/apps/discord.png",
            cmd: ["discord"]
        },
        {
            name: "Steam",
            icon: "file:///usr/share/icons/hicolor/256x256/apps/steam.png",
            cmd: ["steam"]
        },
        {
            name: "Ghidra",
            icon: "file:///usr/share/icons/hicolor/256x256/apps/ghidra.png",
            cmd: ["gtk-launch", "ghidra"]
        },
        {
            name: "GIMP",
            icon: "file:///usr/share/icons/hicolor/256x256/apps/gimp.png",
            cmd: ["gimp"]
        },
        {
            name: "Firefox",
            icon: "file:///usr/share/icons/hicolor/128x128/apps/firefox.png",
            cmd: ["firefox"]
        },
        {
            name: "Configuración",
            icon: "file:///usr/share/icons/breeze/apps/48/systemsettings.svg",
            cmd: ["systemsettings"]
        }
    ]

    property string homeDir: String(Quickshell.env("HOME") || "/home/maxioten")
    property string userName: String(Quickshell.env("USER") || "maxioten")

    property var places: [
        { name: "Inicio", path: homeDir },
        { name: "Documentos", path: homeDir + "/Documents" },
        { name: "Imágenes", path: homeDir + "/Pictures" },
        { name: "Música", path: homeDir + "/Music" },
        { name: "Descargas", path: homeDir + "/Downloads" }
    ]

    property string query: search.text.toLowerCase()
    property var filteredApps: allApps.filter(function(a) {
        return a.name.toLowerCase().indexOf(menu.query) >= 0;
    })

    function launch(app) {
        if (!app)
            return;
        Quickshell.execDetached(app.cmd);
        menu.requestClose();
    }

    anchors {
        bottom: true
        left: true
    }
    margins {
        bottom: 52
        left: 6
    }
    implicitWidth: 386
    implicitHeight: 500
    color: "transparent"
    visible: open

    WlrLayershell.namespace: "quickshell-aero-menu"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0

    onOpenChanged: {
        if (open)
            focusTimer.restart();
    }

    Timer {
        id: focusTimer
        interval: 120
        repeat: false
        onTriggered: search.forceActiveFocus()
    }

    Rectangle {
        id: background
        anchors.fill: parent
        radius: 8
        color: "#fc0a1526"
        border.width: 1
        border.color: "#b08db8dc"

        gradient: Gradient {
            GradientStop { position: 0.00; color: "#fc1a2d47" }
            GradientStop { position: 0.10; color: "#fc0d1a2c" }
            GradientStop { position: 0.72; color: "#fc081322" }
            GradientStop { position: 1.00; color: "#fc060f1c" }
        }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: 7
        color: "transparent"
        border.width: 1
        border.color: "#30ffffff"
    }

    Rectangle {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: 1
        height: 30
        radius: 7
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#30ffffff" }
            GradientStop { position: 1.0; color: "#00ffffff" }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 6

        // Cabecera
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 38
            spacing: 8

            Rectangle {
                Layout.preferredWidth: 34
                Layout.preferredHeight: 34
                radius: 17
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#d9f3ff" }
                    GradientStop { position: 0.45; color: "#59b5e8" }
                    GradientStop { position: 1.0; color: "#12558a" }
                }
                border.width: 1
                border.color: "#a8d9f5"
                Text {
                    anchors.centerIn: parent
                    text: "M"
                    color: "#ffffff"
                    font.family: "Noto Sans"
                    font.pixelSize: 17
                    font.bold: true
                    style: Text.Outline
                    styleColor: "#55000000"
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Text {
                    text: menu.userName
                    color: "#f4faff"
                    font.family: "Noto Sans"
                    font.pixelSize: 13
                    font.bold: true
                    style: Text.Outline
                    styleColor: "#66000000"
                }
                Text {
                    text: "Administrador"
                    color: "#a9c3da"
                    font.family: "Noto Sans"
                    font.pixelSize: 9
                }
            }

            Text {
                text: "×"
                color: "#b9d2e8"
                font.family: "Noto Sans"
                font.pixelSize: 18
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: menu.requestClose()
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: "#33ffffff"
        }

        // Programas + lugares
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 7

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 3

                Text {
                    text: "Programas"
                    color: "#b9d4e9"
                    font.family: "Noto Sans"
                    font.pixelSize: 9
                    font.bold: true
                }

                ListView {
                    id: appList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    model: menu.filteredApps
                    spacing: 1

                    delegate: Rectangle {
                        width: appList.width
                        height: 28
                        radius: 3
                        color: appMouse.containsMouse ? "#40a8d8ff" : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 5
                            anchors.rightMargin: 5
                            spacing: 7

                            Image {
                                Layout.preferredWidth: 20
                                Layout.preferredHeight: 20
                                source: modelData.icon
                                sourceSize.width: 20
                                sourceSize.height: 20
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                                visible: status === Image.Ready
                            }

                            Text {
                                Layout.fillWidth: true
                                text: modelData.name
                                color: "#eef8ff"
                                font.family: "Noto Sans"
                                font.pixelSize: 10
                                elide: Text.ElideRight
                                style: Text.Outline
                                styleColor: "#66000000"
                            }
                        }

                        MouseArea {
                            id: appMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: menu.launch(modelData)
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: appList.count === 0
                        text: "Sin resultados"
                        color: "#8ea9c1"
                        font.family: "Noto Sans"
                        font.pixelSize: 10
                    }
                }
            }

            Rectangle {
                Layout.preferredWidth: 1
                Layout.fillHeight: true
                color: "#33ffffff"
            }

            ColumnLayout {
                Layout.preferredWidth: 104
                Layout.fillHeight: true
                spacing: 3

                Text {
                    text: "Lugares"
                    color: "#b9d4e9"
                    font.family: "Noto Sans"
                    font.pixelSize: 9
                    font.bold: true
                }

                Repeater {
                    model: menu.places

                    delegate: Rectangle {
                        Layout.fillWidth: true
                        height: 26
                        radius: 3
                        color: placeMouse.containsMouse ? "#40a8d8ff" : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 4
                            anchors.rightMargin: 4
                            spacing: 5

                            Text {
                                text: "\uf07b"
                                color: "#f2c94c"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                            }
                            Text {
                                text: modelData.name
                                color: "#e5f2ff"
                                font.family: "Noto Sans"
                                font.pixelSize: 9
                                elide: Text.ElideRight
                            }
                        }

                        MouseArea {
                            id: placeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                Quickshell.execDetached(["dolphin", modelData.path]);
                                menu.requestClose();
                            }
                        }
                    }
                }

                Item { Layout.fillHeight: true }
            }
        }

        // Buscador
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 32
            radius: 3
            color: "#70081424"
            border.width: 1
            border.color: "#5985a8cc"

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: "\uf002"
                color: "#9fbcd4"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 11
            }

            TextInput {
                id: search
                anchors.fill: parent
                anchors.leftMargin: 27
                anchors.rightMargin: 8
                verticalAlignment: TextInput.AlignVCenter
                color: "#f2f8ff"
                selectionColor: "#338fceff"
                selectedTextColor: "#ffffff"
                font.family: "Noto Sans"
                font.pixelSize: 10
                selectByMouse: true
                focus: true

                Keys.onEscapePressed: menu.requestClose()
                Keys.onReturnPressed: {
                    if (menu.filteredApps.length > 0)
                        menu.launch(menu.filteredApps[0]);
                }
            }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 27
                anchors.verticalCenter: parent.verticalCenter
                text: "Buscar programas y archivos"
                color: "#8fa9bf"
                font.family: "Noto Sans"
                font.pixelSize: 10
                visible: search.text.length === 0
            }
        }

        // Pie
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 26
            spacing: 6

            Text {
                text: "Todos los programas"
                color: "#cfe4f5"
                font.family: "Noto Sans"
                font.pixelSize: 9
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Quickshell.execDetached(["wofi", "--show", "drun"]);
                        menu.requestClose();
                    }
                }
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                Layout.preferredWidth: 82
                Layout.preferredHeight: 24
                radius: 3
                color: powerMouse.containsMouse ? "#405fa8d8" : "#3314263d"
                border.width: 1
                border.color: "#4d8db2d0"

                RowLayout {
                    anchors.centerIn: parent
                    spacing: 5

                    Text {
                        text: "\uf011"
                        color: "#eaf6ff"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 10
                    }
                    Text {
                        text: "Apagar"
                        color: "#eaf6ff"
                        font.family: "Noto Sans"
                        font.pixelSize: 9
                    }
                }

                MouseArea {
                    id: powerMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Quickshell.execDetached(["wlogout"]);
                        menu.requestClose();
                    }
                }
            }
        }
    }
}
