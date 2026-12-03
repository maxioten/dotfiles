import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: root

    anchors {
        top: true
        left: true
        right: true
    }
    margins {
        top: 6
        left: 10
        right: 10
    }
    implicitHeight: theme.barHeight
    exclusiveZone: theme.barHeight + 6
    color: "transparent"

    property var themes: ({
        orange: {
            barBg: "#00000000",
            barBorder: "#00000000",
            barBorderWidth: 0,
            barRadius: 0,
            barHeight: 28,
            moduleBg: "#d92e2020",
            moduleRadius: 8,
            modulePadH: 8,
            spacing: 6,
            fg: "#ffd3815b",
            activeBg: "#ffd3815b",
            activeFg: "#ff2e2020",
            clockBg: "#d92e2020",
            clockRadius: 12,
            clockFont: "JetBrainsMono Nerd Font",
            clockSize: 11,
            clockBold: false,
            clockSpacing: 0,
            font: "JetBrainsMono Nerd Font",
            fontSize: 11,
            showLogo: false,
            showExtended: false
        },
        cyan: {
            barBg: "#e6060b10",
            barBorder: "#c700aeff",
            barBorderWidth: 1,
            barRadius: 12,
            barHeight: 36,
            moduleBg: "#00000000",
            moduleRadius: 0,
            modulePadH: 6,
            spacing: 2,
            fg: "#ffb9edff",
            activeBg: "#337dd3fc",
            activeFg: "#fff0fdff",
            clockBg: "#00000000",
            clockRadius: 0,
            clockFont: "JetBrainsMono Nerd Font",
            clockSize: 12,
            clockBold: true,
            clockSpacing: 0,
            font: "JetBrainsMono Nerd Font",
            fontSize: 11,
            showLogo: true,
            showExtended: true
        },
        white: {
            barBg: "#f0f7f6f1",
            barBorder: "#e6101010",
            barBorderWidth: 1,
            barRadius: 6,
            barHeight: 36,
            moduleBg: "#00000000",
            moduleRadius: 0,
            modulePadH: 6,
            spacing: 2,
            fg: "#ff111111",
            activeBg: "#ffb3261e",
            activeFg: "#ffffffff",
            clockBg: "#00000000",
            clockRadius: 0,
            clockFont: "Noto Serif",
            clockSize: 15,
            clockBold: true,
            clockSpacing: 1,
            font: "JetBrainsMono Nerd Font",
            fontSize: 11,
            showLogo: true,
            showExtended: true
        },
        red: {
            barBg: "#e60a0000",
            barBorder: "#e6ff1a1a",
            barBorderWidth: 1,
            barRadius: 10,
            barHeight: 36,
            moduleBg: "#00000000",
            moduleRadius: 0,
            modulePadH: 6,
            spacing: 2,
            fg: "#ffffb3b3",
            activeBg: "#ffb30000",
            activeFg: "#ffffffff",
            clockBg: "#00000000",
            clockRadius: 0,
            clockFont: "Noto Serif",
            clockSize: 15,
            clockBold: true,
            clockSpacing: 1,
            font: "JetBrainsMono Nerd Font",
            fontSize: 11,
            showLogo: true,
            showExtended: true
        },
        sertraline: {
            barBg: "#7314141c",
            barBorder: "#b35f4c5f",
            barBorderWidth: 1,
            barRadius: 13,
            barHeight: 34,
            moduleBg: "#00000000",
            moduleRadius: 0,
            modulePadH: 6,
            spacing: 4,
            fg: "#ffe6e6e8",
            activeBg: "#335f4c5f",
            activeFg: "#ffffffff",
            clockBg: "#00000000",
            clockRadius: 0,
            clockFont: "CaskaydiaCove Nerd Font Propo",
            clockSize: 14,
            clockBold: true,
            clockSpacing: 0,
            font: "CaskaydiaCove Nerd Font Propo",
            fontSize: 12,
            showLogo: true,
            showExtended: true
        },
        madoka: {
            barBg: "#e62a0a24",
            barBorder: "#b3d88be2",
            barBorderWidth: 1,
            barRadius: 12,
            barHeight: 38,
            moduleBg: "#33140a1e",
            moduleRadius: 8,
            modulePadH: 8,
            spacing: 4,
            fg: "#fff0fb",
            activeBg: "#ffd94b9b",
            activeFg: "#ff2a061d",
            clockBg: "#00000000",
            clockRadius: 0,
            clockFont: "Noto Serif",
            clockSize: 15,
            clockBold: true,
            clockSpacing: 0,
            font: "CaskaydiaCove Nerd Font Propo",
            fontSize: 11,
            showLogo: true,
            showExtended: true
        },
        blacksouls: {
            barBg: "#e6090406",
            barBorder: "#d3b42236",
            barBorderWidth: 1,
            barRadius: 10,
            barHeight: 38,
            moduleBg: "#33140a0e",
            moduleRadius: 5,
            modulePadH: 8,
            spacing: 4,
            fg: "#ffe7d8d0",
            activeBg: "#ffb51d38",
            activeFg: "#fff3e3db",
            clockBg: "#00000000",
            clockRadius: 0,
            clockFont: "Noto Serif",
            clockSize: 16,
            clockBold: true,
            clockSpacing: 0,
            font: "CaskaydiaCove Nerd Font Propo",
            fontSize: 11,
            showLogo: true,
            showExtended: true
        },
        rezero: {
            barBg: "#e60c1625",
            barBorder: "#b38cbeff",
            barBorderWidth: 1,
            barRadius: 10,
            barHeight: 38,
            moduleBg: "#33101a28",
            moduleRadius: 5,
            modulePadH: 8,
            spacing: 4,
            fg: "#ffeaf4ff",
            activeBg: "#fff2a35c",
            activeFg: "#ff241006",
            clockBg: "#00000000",
            clockRadius: 0,
            clockFont: "Noto Serif",
            clockSize: 16,
            clockBold: true,
            clockSpacing: 0,
            font: "CaskaydiaCove Nerd Font Propo",
            fontSize: 11,
            showLogo: true,
            showExtended: true
        }
    })

    property string envTheme: String(Quickshell.env("QS_THEME") || "")
    property string themeName: (envTheme === "cyan" || envTheme === "white" || envTheme === "red" || envTheme === "sertraline" || envTheme === "madoka" || envTheme === "blacksouls" || envTheme === "rezero") ? envTheme : "orange"
    property var theme: themes[themeName]
    property string timeText: ""

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            const d = new Date();
            root.timeText = root.themeName === "orange"
                ? Qt.formatDateTime(d, "MMM dd  HH:mm")
                : Qt.formatDateTime(d, "HH:mm");
        }
    }

    Rectangle {
        id: barBackground
        anchors.fill: parent
        color: root.theme.barBg
        border.width: root.theme.barBorderWidth
        border.color: root.theme.barBorder
        radius: root.theme.barRadius

        Behavior on color { ColorAnimation { duration: 250 } }
        Behavior on radius { NumberAnimation { duration: 250 } }
    }

    RowLayout {
        id: leftRow
        anchors.left: parent.left
        anchors.leftMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.theme.spacing

        Item {
            visible: root.theme.showLogo
            width: 30
            height: root.theme.barHeight - 8

            Text {
                visible: root.themeName !== "red" && root.themeName !== "sertraline"
                anchors.centerIn: parent
                text: "\uf303"
                color: root.theme.fg
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 17
            }

            Text {
                visible: root.themeName === "sertraline"
                anchors.centerIn: parent
                text: "\uf31f"
                color: root.theme.fg
                font.family: "CaskaydiaCove Nerd Font Propo"
                font.pixelSize: 17
            }

            Image {
                visible: root.themeName === "madoka"
                anchors.centerIn: parent
                source: "file://" + Quickshell.env("HOME") + "/.config/waybar/themes/madoka/logo.png"
                width: 22
                height: 22
                fillMode: Image.PreserveAspectFit
            }

            Image {
                visible: root.themeName === "blacksouls"
                anchors.centerIn: parent
                source: "file://" + Quickshell.env("HOME") + "/.config/waybar/themes/blacksouls/logo.png"
                width: 24
                height: 24
                fillMode: Image.PreserveAspectFit
            }

            Image {
                visible: root.themeName === "rezero"
                anchors.centerIn: parent
                source: "file://" + Quickshell.env("HOME") + "/.config/waybar/themes/rezero/logo.png"
                width: 24
                height: 24
                fillMode: Image.PreserveAspectFit
            }

            Image {
                visible: root.themeName === "red"
                anchors.centerIn: parent
                source: "file://" + Quickshell.env("HOME") + "/.config/waybar/themes/red/brand.png"
                width: 17
                height: 28
                fillMode: Image.PreserveAspectFit
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Quickshell.execDetached(["wofi", "--show", "drun"])
            }
        }

        Rectangle {
            implicitWidth: wsRow.implicitWidth + 6
            implicitHeight: root.theme.barHeight - 8
            color: root.theme.moduleBg
            radius: root.theme.moduleRadius

            Row {
                id: wsRow
                anchors.centerIn: parent
                spacing: 1

                Repeater {
                    model: Hyprland.workspaces

                    Rectangle {
                        required property var modelData
                        width: 22
                        height: root.theme.barHeight - 14
                        radius: 4
                        color: modelData.focused ? root.theme.activeBg : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: modelData.name
                            color: modelData.focused ? root.theme.activeFg : root.theme.fg
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 10
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: modelData.activate()
                        }
                    }
                }
            }
        }

        BarModule {
            theme: root.theme
            icon: "\uf001"
            value: mpd.text
            valueMaxWidth: root.themeName === "orange" ? 280 : 220
            onActivated: Quickshell.execDetached(["mpc", "toggle"])

            ExecText {
                id: mpd
                command: "state=$(mpc status '%state%' 2>/dev/null); case \"$state\" in playing|paused) f=$(mpc current -f '%file%' 2>/dev/null); echo \"${f##*/}\";; *) echo 'sin música';; esac"
                interval: 1000
            }
        }

        Rectangle {
            visible: trayRow.implicitWidth > 0
            implicitWidth: trayRow.implicitWidth + 8
            implicitHeight: root.theme.barHeight - 8
            color: root.theme.moduleBg
            radius: root.theme.moduleRadius

            RowLayout {
                id: trayRow
                anchors.centerIn: parent
                spacing: 2

                Repeater {
                    model: SystemTray.items

                    Image {
                        id: trayIcon
                        required property var modelData
                        readonly property string iconSource: {
                            if (modelData.icon && modelData.icon.length > 0)
                                return modelData.icon;
                            const id = String(modelData.id || "").toLowerCase();
                            if (id.indexOf("discord") >= 0)
                                return Quickshell.iconPath("discord", true);
                            return "";
                        }
                        source: iconSource
                        visible: status === Image.Ready
                        sourceSize.width: 16
                        sourceSize.height: 16
                        width: 16
                        height: 16
                        fillMode: Image.PreserveAspectFit

                        QsMenuAnchor {
                            id: trayMenu
                            menu: modelData.menu
                            anchor.item: trayIcon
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
            }
        }
    }

    Rectangle {
        id: clockBox
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: clockLabel.implicitWidth + (root.themeName === "orange" ? 16 : 24)
        implicitHeight: root.theme.barHeight - (root.themeName === "orange" ? 6 : 4)
        color: root.theme.clockBg
        radius: root.theme.clockRadius

        Text {
            id: clockLabel
            anchors.centerIn: parent
            text: root.timeText
            color: root.theme.fg
            font.family: root.theme.clockFont
            font.pixelSize: root.theme.clockSize
            font.bold: root.theme.clockBold
            font.letterSpacing: root.theme.clockSpacing
        }
    }

    RowLayout {
        id: rightRow
        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.theme.spacing

        BarModule {
            visible: root.theme.showExtended
            theme: root.theme
            icon: "\uf2db"
            value: cpu.text + "%"

            ExecText {
                id: cpu
                command: "LC_ALL=C top -bn1 | awk '/^%Cpu/ {printf \"%d\", 100-$8}'"
                interval: 2000
            }
        }

        BarModule {
            visible: root.theme.showExtended
            theme: root.theme
            icon: "󰍛"
            value: memory.text + "%"

            ExecText {
                id: memory
                command: "free | awk '/Mem:/ {printf \"%d\", $3/$2*100}'"
                interval: 3000
            }
        }

        BarModule {
            theme: root.theme
            icon: "\uf028"
            value: volume.text + "%"
            onActivated: Quickshell.execDetached(["sh", "-c", "swayosd-client --output-volume mute-toggle"])

            ExecText {
                id: volume
                command: "wpctl get-volume @DEFAULT_AUDIO_SINK@ | awk '{printf \"%d\", $2*100}'"
                interval: 1500
            }
        }

        BarModule {
            theme: root.theme
            icon: "\uf1eb"
            value: network.text
            onActivated: Quickshell.execDetached(["networkmanager_dmenu"])

            ExecText {
                id: network
                command: "v=$(LC_ALL=C nmcli -t -f ACTIVE,SSID dev wifi | awk -F: '$1==\"yes\"{print $2; exit}'); if [ -n \"$v\" ]; then echo \"$v\"; else echo 'sin red'; fi"
                interval: 5000
            }
        }

        BarModule {
            theme: root.theme
            icon: "\uf293"
            value: bluetooth.text
            onActivated: Quickshell.execDetached(["blueman-manager"])

            ExecText {
                id: bluetooth
                command: "p=$(bluetoothctl show | awk '/Powered:/ {print $2; exit}'); [ \"$p\" = \"yes\" ] && echo on || echo off"
                interval: 5000
            }
        }

        BarModule {
            visible: root.theme.showExtended
            theme: root.theme
            icon: "\uf11c"
            value: language.text

            ExecText {
                id: language
                command: "m=$(hyprctl devices | awk '/active keymap:/ {print $3; exit}'); case \"$m\" in Spanish) echo es;; English*) echo us;; *) echo \"$m\";; esac"
                interval: 5000
            }
        }

        BarModule {
            visible: root.theme.showExtended
            theme: root.theme
            icon: "\uf185"
            value: backlight.text

            ExecText {
                id: backlight
                command: "brightnessctl -m | cut -d, -f4"
                interval: 3000
            }
        }

        BarModule {
            id: batteryModule
            theme: root.theme

            readonly property var parts: battery.text.split("|")
            readonly property int level: parts.length > 0 ? (parseInt(parts[0], 10) || 0) : 0
            readonly property string batteryState: parts.length > 1 ? parts[1].toLowerCase() : ""
            readonly property bool charging: batteryState === "charging"
            readonly property bool low: !charging && level <= 20

            icon: charging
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
            value: level + "%"
            customFg: charging
                ? "#26A65B"
                : low
                    ? "#f53c3c"
                    : root.theme.fg

            ExecText {
                id: battery
                command: "cap=$(cat /sys/class/power_supply/BAT0/capacity 2>/dev/null); st=$(cat /sys/class/power_supply/BAT0/status 2>/dev/null); echo \"$cap|$st\""
                interval: 10000
            }
        }

        Rectangle {
            visible: taskRow.implicitWidth > 0
            implicitWidth: taskRow.implicitWidth + 8
            implicitHeight: root.theme.barHeight - 8
            color: root.theme.moduleBg
            radius: root.theme.moduleRadius

            RowLayout {
                id: taskRow
                anchors.centerIn: parent
                spacing: 2

                Repeater {
                    model: Hyprland.toplevels

                    Image {
                        required property var modelData
                        property var entry: DesktopEntries.heuristicLookup(modelData.appId)
                        readonly property var iconMap: ({
                            "kitty": "/usr/share/icons/hicolor/256x256/apps/kitty.png",
                            "discord": "/usr/share/icons/hicolor/256x256/apps/discord.png",
                            "org.kde.dolphin": "/usr/share/icons/hicolor/scalable/apps/org.kde.dolphin.svg",
                            "ghidra-Ghidra": "/usr/share/icons/hicolor/256x256/apps/ghidra.png",
                            "steam": "/usr/share/icons/hicolor/256x256/apps/steam.png"
                        })
                        readonly property string iconSource: {
                            const mapped = iconMap[modelData.appId];
                            if (mapped)
                                return "file://" + mapped;
                            const entryIcon = entry && entry.icon
                                ? Quickshell.iconPath(entry.icon, true)
                                : "";
                            if (entryIcon.length > 0)
                                return entryIcon.startsWith("file://") ? entryIcon : "file://" + entryIcon;
                            return "";
                        }
                        source: iconSource
                        visible: status === Image.Ready
                        sourceSize.width: 16
                        sourceSize.height: 16
                        width: 18
                        height: 18
                        fillMode: Image.PreserveAspectFit
                        opacity: modelData.activated ? 1.0 : 0.65

                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            onClicked: (mouse) => {
                                if (mouse.button === Qt.RightButton) {
                                    modelData.close();
                                } else if (mouse.button === Qt.MiddleButton) {
                                    modelData.close();
                                } else {
                                    modelData.activate();
                                }
                            }
                        }
                    }
                }
            }
        }

        BarModule {
            theme: root.theme
            icon: "\uf011"
            iconSize: 13
            onActivated: Quickshell.execDetached(["wlogout"])
        }
    }
}
