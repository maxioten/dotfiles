import Quickshell

ShellRoot {
    id: root

    property bool menuOpen: String(Quickshell.env("QS_AERO_MENU") || "") === "1"

    AeroTaskbar {
        menuOpen: root.menuOpen
        onToggleStartMenu: root.menuOpen = !root.menuOpen
    }

    AeroStartMenu {
        open: root.menuOpen
        onRequestClose: root.menuOpen = false
    }
}
