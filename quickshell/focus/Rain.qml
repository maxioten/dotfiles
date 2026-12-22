import QtQuick
import Quickshell
import QtMultimedia

// The rain loop, in its own file so the sound engine (FFmpeg, ~0.35 s) loads after the pill is already on screen.
MediaPlayer {
    id: rain
    property real volume: 0
    source: Quickshell.shellPath("sounds/rain.wav")
    loops: MediaPlayer.Infinite
    audioOutput: AudioOutput {
        id: rainOut
        volume: rain.volume
        Behavior on volume { NumberAnimation { duration: 1800 } }
        onVolumeChanged: if (rainOut.volume <= 0) rain.pause(); else if (rain.playbackState !== MediaPlayer.PlayingState) rain.play()   // silent = not playing at all
    }
}
