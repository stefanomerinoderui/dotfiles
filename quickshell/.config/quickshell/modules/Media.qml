import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import qs.components
import qs.services

// En el borde inferior, el avance de la pista.
// Si lo único que suena es una pestaña sin reproductor, se muestra esa.
// Clic: pausa. Clic derecho: panel con todos los reproductores.
// Clic central: anterior. Rueda: siguiente/anterior
Pill {
    id: root

    // playerctld repite como propio otro reproductor
    readonly property var players: Mpris.players.values.filter(candidate => !candidate.dbusName.endsWith(".playerctld") && !MediaStreams.isDuplicate(candidate))
    // Tarjetas del panel: reproductores y audio sin reproductor propio
    readonly property var entries: byActivity([...players, ...MediaStreams.extras(players)])
    readonly property var activePlayers: players.filter(candidate => candidate.playbackState !== MprisPlaybackState.Stopped)
    readonly property MprisPlayer player: byActivity(activePlayers)[0] ?? null
    // Audio sonando que no se puede controlar, cuando ningún reproductor suena
    readonly property PwNode orphan: players.some(candidate => candidate.isPlaying) ? null : MediaStreams.extras(players).find(node => MediaStreams.isSounding(node)) ?? null
    readonly property bool paused: orphan === null && player !== null && !player.isPlaying
    readonly property var timing: orphan ? null : MediaTimeline.of(player)
    readonly property real progress: timing ? timing.position / timing.length : 0

    function isLive(entry) {
        return entry.dbusName !== undefined ? entry.isPlaying : MediaStreams.isSounding(entry);
    }

    // Primero lo que suena; dentro de cada grupo, lo último que tuvo un cambio
    function byActivity(list) {
        return [...list].sort((a, b) => isLive(b) - isLive(a) || MediaTimeline.changedAt(b) - MediaTimeline.changedAt(a));
    }

    function label() {
        if (!player)
            return "";
        const track = orphan ? orphan.properties["media.name"] ?? orphan.name : [player.trackTitle, player.trackArtist].filter(part => part).join(" - ") || player.identity;
        return track.length > Settings.mediaMaxLength ? track.slice(0, Settings.mediaMaxLength - 1) + "…" : track;
    }

    visible: player !== null || panel.visible
    spacing: 8
    padding: 6
    bottomRadius: 0
    backdrop: Item {
        Rectangle {
            id: timeline
            anchors.bottom: parent.bottom
            width: parent.width
            height: 3
            color: Theme.surface

            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, root.progress))
                height: parent.height
                color: Theme.peach
            }
        }
    }
    // Sin tooltip con el panel abierto: sería otro popup sobre el que toma el foco
    tooltip: {
        if (panel.visible || !player)
            return "";
        if (orphan)
            return `${label()}\nLa app no permite controlarlo`;
        return [player.trackTitle, player.trackArtist, player.trackAlbum, player.identity].filter(part => part).join("\n");
    }
    onClicked: mouse => {
        if (mouse.button === Qt.RightButton || orphan)
            panel.visible = !panel.visible;
        else if (mouse.button === Qt.MiddleButton && player?.canGoPrevious)
            player.previous();
        else if (mouse.button === Qt.LeftButton && player?.canTogglePlaying)
            player.togglePlaying();
    }
    onScrolled: direction => {
        if (orphan)
            return;
        if (direction > 0 && player?.canGoNext)
            player.next();
        else if (direction < 0 && player?.canGoPrevious)
            player.previous();
    }

    CoverArt {
        anchors.verticalCenter: parent.verticalCenter
        width: 18
        height: 18
        radius: 6
        source: root.orphan ? "" : root.player?.trackArtUrl ?? ""
        opacity: root.paused ? 0.5 : 1
    }

    BarText {
        height: parent.height
        rightPadding: 4
        text: (root.paused ? " " : "") + root.label()
        color: root.paused ? Theme.subtext : Theme.text
        font.pixelSize: 12
    }

    Popup {
        id: panel
        target: root
        grabFocus: true

        ListView {
            width: 340
            height: Math.min(contentHeight, 480)
            clip: true
            spacing: 8
            boundsBehavior: Flickable.StopAtBounds

            // ScriptModel reordena sin recrear las tarjetas
            model: ScriptModel {
                values: panel.visible ? root.entries : []
            }

            delegate: Loader {
                id: entry

                required property var modelData

                width: ListView.view.width
                sourceComponent: modelData.dbusName !== undefined ? playerCard : streamCard

                Component {
                    id: playerCard

                    MediaCard {
                        player: entry.modelData
                    }
                }

                Component {
                    id: streamCard

                    StreamCard {
                        node: entry.modelData
                    }
                }
            }
        }
    }
}
