// My wallpaper (started by cute-wall at login). Its own small program, so nothing else can take it down.
//   cute-wall set FILE | next | random | sky auto|day|sunset|night | on | off        Super+W picks one
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    id: r
    property bool paused: false
    Variants { model: Quickshell.screens; Wall { stopped: r.paused } }
    IpcHandler {
        target: "wall"
        function pause(): void { r.paused = true; }
        function play(): void { r.paused = false; }
    }
}
