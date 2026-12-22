// Ventana de música (estilo pinxie, tematizada) para todos los temas.
// La lanza start-bar.sh con `qs -c music -d` en los temas 1-9 (el tema 0 la trae dentro de overview).
// Abrir/cerrar:  qs -c music ipc call music toggle
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    id: root
    MusicPanel { id: music }
    IpcHandler {
        target: "music"
        function toggle(): void { Panels.toggle("music"); }
        function open(): void { Panels.open("music"); }
        function close(): void { Panels.current = ""; }
        function equalizer(): void { music.eqOpen = true; Panels.open("music"); }
        function status(): string { return Panels.current || "closed"; }
    }
}
