import QtQuick
import Quickshell
import Quickshell.Io

// "meter" — Rainmeter-style desktop skins for quickshell.
// Run: qs -c meter      Drag skins to move them, right-click for the menu.
ShellRoot {
    Variants {
        model: Store.ready ? Store.enabledSkins : []
        delegate: Component {
            SkinWindow {
                required property var modelData
                skin: modelData
            }
        }
    }

    // qs -c meter ipc call meter toggle Clock | lock | unlock | reset
    IpcHandler {
        target: "meter"
        function toggle(name: string): void { Store.toggle(name); }
        function lock(): void { Store.setLocked(true); }
        function unlock(): void { Store.setLocked(false); }
        function reset(): void { Store.resetPositions(); }
        function toggleAll(): void { Store.setHidden(!Store.hidden); }
        function hide(): void { Store.setHidden(true); }
        function show(): void { Store.setHidden(false); }
        function isHidden(): bool { return Store.hidden; }
    }
}
