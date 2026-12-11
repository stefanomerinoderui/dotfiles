import QtQuick
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import qs.components
import qs.services

// Un reproductor: carátula, controles, línea de tiempo y volumen
Rectangle {
    id: root

    required property MprisPlayer player
    readonly property var timing: MediaTimeline.of(player)
    readonly property bool hasTimeline: timing !== null
    // El volumen se aplica al audio de la app: muchos navegadores ignoran el de MPRIS
    readonly property PwNode stream: MediaStreams.find(player)
    readonly property bool muted: stream?.audio?.muted ?? false
    readonly property real volume: stream ? stream.audio?.volume ?? 0 : player.volume
    readonly property bool hasVolume: stream !== null || (player.volumeSupported && player.canControl)

    function setVolume(value) {
        if (stream?.audio)
            stream.audio.volume = value;
        else if (hasVolume)
            player.volume = value;
    }

    function formatTime(seconds) {
        const total = Math.max(0, Math.floor(seconds));
        const hours = Math.floor(total / 3600);
        const minutes = Math.floor(total % 3600 / 60);
        const rest = String(total % 60).padStart(2, "0");
        return hours > 0 ? `${hours}:${String(minutes).padStart(2, "0")}:${rest}` : `${minutes}:${rest}`;
    }

    height: content.height + 24
    radius: Theme.popupRadius
    color: player.isPlaying ? Theme.peachSoft : Theme.mantleGlass

    FlowingGlow {
        anchors.fill: parent
        radius: root.radius
        art: root.player.trackArtUrl
        active: root.player.isPlaying
    }

    Column {
        id: content
        x: 12
        y: 12
        width: parent.width - 24
        spacing: 8

        Row {
            width: parent.width
            spacing: 12

            CoverArt {
                id: art
                width: 64
                height: 64
                radius: 12
                source: root.player.trackArtUrl
            }

            Column {
                width: parent.width - art.width - parent.spacing
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                BarText {
                    width: parent.width
                    text: root.player.trackTitle || "Sin título"
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    font.pixelSize: 13
                }

                BarText {
                    width: parent.width
                    visible: text !== ""
                    text: root.player.trackArtist
                    elide: Text.ElideRight
                    color: Theme.subtext
                    font.pixelSize: 11
                    font.bold: false
                }

                Row {
                    width: parent.width
                    spacing: 6

                    Equalizer {
                        anchors.verticalCenter: parent.verticalCenter
                        active: root.player.isPlaying
                    }

                    BarText {
                        width: parent.width - x
                        text: MediaStreams.identityOf(root.player)
                        elide: Text.ElideRight
                        color: Theme.peach
                        font.pixelSize: 10
                    }
                }
            }
        }

        Column {
            width: parent.width
            visible: root.hasTimeline

            Slider {
                id: timeline
                width: parent.width
                enabled: root.player.canSeek
                value: root.timing ? root.timing.position / root.timing.length : 0
                onCommitted: value => MediaTimeline.seek(root.player, value * root.timing.length)
            }

            Item {
                width: parent.width
                height: 14

                BarText {
                    // Al arrastrar se ve a qué momento se va a saltar
                    text: root.formatTime(timeline.dragging ? timeline.shownValue * (root.timing?.length ?? 0) : root.timing?.position ?? 0)
                    color: Theme.subtext
                    font.pixelSize: 10
                }

                BarText {
                    anchors.right: parent.right
                    text: root.formatTime(root.timing?.length ?? 0)
                    color: Theme.subtext
                    font.pixelSize: 10
                }
            }
        }

        BarText {
            visible: !root.hasTimeline
            text: "La app no informa la duración"
            color: Theme.subtext
            font.pixelSize: 10
        }

        Row {
            width: parent.width
            height: 36
            spacing: 4

            RoundButton {
                anchors.verticalCenter: parent.verticalCenter
                enabled: root.player.canGoPrevious
                icon: ""
                onClicked: root.player.previous()
            }

            RoundButton {
                primary: true
                enabled: root.player.canTogglePlaying
                icon: root.player.isPlaying ? "" : ""
                onClicked: root.player.togglePlaying()
            }

            RoundButton {
                anchors.verticalCenter: parent.verticalCenter
                enabled: root.player.canGoNext
                icon: ""
                onClicked: root.player.next()
            }

            VolumeControl {
                anchors.verticalCenter: parent.verticalCenter
                width: content.width - x
                volume: root.volume
                muted: root.muted
                available: root.hasVolume
                mutable: root.stream !== null
                onMoved: value => root.setVolume(value)
                onMuteToggled: root.stream.audio.muted = !root.muted
            }
        }
    }
}
