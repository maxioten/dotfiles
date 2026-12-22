// The little pop-up for sound, microphone, brightness and caps lock (replaces Serpantinum's). Switch:  cute-osd on | off
// Sound and microphone show by themselves when they change; the keys call  qs -c overview ipc call osd sound|light|caps
// Clicks go through it, and it only exists while you see it.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire

Scope {
    id: o
    property bool on: true
    property string kind: ""                // volume | mic | light | caps | showcase
    property bool showing: false            // showcase mode went on (cute-showcase)
    property bool open: false
    property bool alive: false
    property real light: 0
    property bool caps: false
    property bool ready: false

    FileView { path: Quickshell.shellPath("osd.json"); watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: try { o.on = JSON.parse(text()).on !== false; } catch (e) {} }

    readonly property PwNode out: Pipewire.defaultAudioSink
    readonly property PwNode mic: Pipewire.defaultAudioSource
    PwObjectTracker { objects: [o.out, o.mic].filter(x => x) }
    readonly property bool mute: !!out && !!out.audio && out.audio.muted
    readonly property bool hush: !!mic && !!mic.audio && mic.audio.muted
    readonly property int vol: out && out.audio ? Math.round(out.audio.volume * 100) : 0
    readonly property int gain: mic && mic.audio ? Math.round(mic.audio.volume * 100) : 0
    // another speaker or microphone (headphones, equalizer): its volume isn't a change you made
    onOutChanged: settle()
    onMicChanged: settle()
    function settle() { ready = false; calm.restart(); }
    Timer { id: calm; interval: 900; running: true; onTriggered: o.ready = true }
    onVolChanged: if (ready) show("volume")
    onMuteChanged: if (ready) show("volume")
    onGainChanged: if (ready) show("mic")
    onHushChanged: if (ready) show("mic")

    function show(k) {
        if (!on || Panels.current === "volume" && (k === "volume" || k === "mic") || Panels.current === "system" && k === "volume") return;      // the panel shows it already
        kind = k; alive = true; open = true; bye.restart();
    }
    Timer { id: bye; interval: 1500; onTriggered: { o.open = false; gone.restart(); } }
    Timer { id: gone; interval: 260; onTriggered: if (!o.open) o.alive = false }

    Process {
        id: locks
        command: ["hyprctl", "-j", "devices"]
        stdout: StdioCollector { onStreamFinished: try { o.caps = JSON.parse(text).keyboards.some(k => k.capsLock); o.show("caps"); } catch (e) {} }
    }
    IpcHandler {
        target: "osd"
        function sound(kind: string): void { o.show(kind); }            // volume | mic  ("show" is a word qs keeps for itself)
        function light(percent: int): void { o.light = percent; o.show("light"); }
        function caps(): void { locks.running = true; }
        function showcase(state: string): void { o.showing = state === "on"; o.show("showcase"); }
        function status(): string { return (o.open ? "open " : o.alive ? "fading " : "gone ") + o.kind; }
    }

    LazyLoader {
        active: o.alive
        PanelWindow {
            id: win
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
            WlrLayershell.namespace: "cute-osd"
            WlrLayershell.layer: WlrLayer.Overlay
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            mask: Region {}
            anchors.bottom: Cute.pref("osdSpot") === "bottom"            // chosen in the workshop: bottom, top or middle
            anchors.top: Cute.pref("osdSpot") === "top"
            margins.bottom: 56; margins.top: 56
            implicitWidth: 360; implicitHeight: 92

            Item {
                id: card
                readonly property bool bar: o.kind !== "caps" && o.kind !== "showcase"
                readonly property string words: o.kind === "showcase" ? (o.showing ? "showcase mode on! ✿" : "showcase mode off") : o.caps ? "CAPS LOCK ON" : "caps lock off"
                readonly property bool off: o.kind === "volume" ? o.mute : o.kind === "mic" ? o.hush : false
                readonly property int value: o.kind === "volume" ? o.vol : o.kind === "mic" ? o.gain : o.light
                readonly property color tint: off ? Cute.overlay0 : ({ volume: Cute.accent, mic: Cute.mint, light: Cute.butter })[o.kind] ?? Cute.mauve
                anchors.horizontalCenter: parent.horizontalCenter
                width: row.width + 40; height: 54
                property real f: 0
                Component.onCompleted: f = Qt.binding(() => o.open ? 1 : 0)
                Behavior on f { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
                y: 26 + (1 - f) * 12
                opacity: f

                Repeater {                          // ears, like the panels have
                    model: 2
                    PixSprite {
                        required property int index
                        art: ({ volume: "topbunny", mic: "topcat", light: "topfrog", caps: "topghost" })[o.kind] ?? "topbunny"
                        c: 3; body: ({ volume: Cute.pink, mic: Cute.butter, light: Cute.frog, caps: Cute.mauve })[o.kind] ?? Cute.pink; accent: Cute.accent
                        visible: o.kind !== "caps" || index === 0
                        x: o.kind === "caps" ? 24 : index ? card.width - 26 - width : 26
                        y: 4 - height
                        transform: Scale { origin.x: width / 2; xScale: index ? -1 : 1 }
                    }
                }
                PixBox { anchors.fill: parent; anchors.topMargin: 5; anchors.bottomMargin: -5; radius: 22; u: 4; color: Qt.alpha(Cute.drop, 0.7) }
                PixBox { anchors.fill: parent; radius: 22; u: 4; color: Cute.base }
                Row {
                    id: row
                    anchors.centerIn: parent
                    spacing: 12
                    PixIcon {
                        visible: o.kind === "volume" || o.kind === "mic"
                        anchors.verticalCenter: parent.verticalCenter
                        icon: o.kind === "mic" ? (card.off ? "󰍭" : "󰍬") : card.off || o.vol === 0 ? "󰝟" : "󰕾"
                        size: 26; color: card.off ? Cute.overlay0 : Cute.text
                    }
                    PixSprite { visible: !(o.kind === "volume" || o.kind === "mic"); anchors.verticalCenter: parent.verticalCenter; art: o.kind === "light" ? "sun" : o.kind === "showcase" ? "star" : "shift"; c: o.kind === "light" ? 2 : 3; accent: o.kind === "light" || o.kind === "showcase" && o.showing ? Cute.butter : o.caps ? Cute.accent : Cute.overlay0 }
                    Item {
                        visible: card.bar
                        width: 20 * 10 - 2; height: 24; anchors.verticalCenter: parent.verticalCenter
                        Repeater {
                            model: 20
                            Rectangle {
                                required property int index
                                readonly property int lit: Math.ceil(Math.min(100, card.value) / 5 - 0.1)
                                readonly property bool tip: index === lit - 1
                                x: index * 10; width: 8; height: tip ? 24 : 14; y: (24 - height) / 2
                                color: index >= lit ? Cute.surface0 : tip && !card.off ? Cute.text : card.tint
                            }
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        TextMetrics { id: wide; font { family: Cute.font; pixelSize: 18 } text: card.words }
                        width: card.bar ? 44 : wide.advanceWidth; horizontalAlignment: card.bar ? Text.AlignRight : Text.AlignLeft
                        text: !card.bar ? card.words : card.off ? "off" : card.value + "%"
                        color: Cute.text; font { family: Cute.font; pixelSize: 18 }
                    }
                }
            }
        }
    }
}
