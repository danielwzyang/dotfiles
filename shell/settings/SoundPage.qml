import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import ".."
import "../ui"
import "../svc"

Column {
    spacing: 20
    Group {
        title: "Output"
        Slide { icon: Sys.soundIcon; value: Sys.muted ? 0 : Sys.volume; onMoved: to => Sys.setVolume(to); onIconPressed: Sys.toggleMute() }
        Option {
            title: "Louder"
            note: "Goes half as far again, for quiet videos. Can crackle"
            Button { text: "Try it"; onPressed: Quickshell.execDetached(["sh", "-c", "for side in left right; do pw-play /usr/share/sounds/freedesktop/stereo/audio-channel-front-$side.oga; done"]) }
            Toggle { anchors.verticalCenter: parent.verticalCenter; on: Prefs.loud; onPressed: Prefs.loud = !on }
        }
        Repeater {
            model: Sys.outputs
            Row36 {
                required property var modelData
                on: modelData === Pipewire.defaultAudioSink
                icon: on ? "check" : ""
                title: Sys.soundName(modelData)
                onPressed: Pipewire.preferredDefaultAudioSink = modelData
            }
        }
    }
    Group {
        visible: Sys.playing.length > 0
        title: "Apps"
        Repeater {
            model: Sys.playing
            Column {
                id: app
                required property var modelData
                width: parent.width
                Label { leftPadding: 10; height: 28; text: app.modelData.properties["application.name"] || app.modelData.description || app.modelData.name; color: Theme.muted }
                Slide {
                    readonly property var audio: app.modelData.audio
                    icon: audio?.muted ? "volume-x" : "volume-2"
                    value: audio?.muted ? 0 : Math.min(1, audio?.volume ?? 0)
                    onMoved: to => { audio.muted = false; audio.volume = to; }
                    onIconPressed: audio.muted = !audio.muted
                }
            }
        }
    }
    Group {
        title: "Microphone"
        Slide {
            icon: Sys.mic?.muted ? "mic-off" : "mic"
            value: Sys.mic?.muted ? 0 : Math.min(1, Sys.mic?.volume ?? 0)
            onMoved: to => { if (Sys.mic) { Sys.mic.muted = false; Sys.mic.volume = to; } }
            onIconPressed: if (Sys.mic) Sys.mic.muted = !Sys.mic.muted
        }
        Repeater {
            model: Sys.inputs
            Row36 {
                required property var modelData
                on: modelData === Pipewire.defaultAudioSource
                icon: on ? "check" : ""
                title: Sys.soundName(modelData)
                onPressed: Pipewire.preferredDefaultAudioSource = modelData
            }
        }
    }
}
