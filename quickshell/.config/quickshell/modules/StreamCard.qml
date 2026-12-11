import QtQuick
import Quickshell.Services.Pipewire
import qs.components
import qs.services

// Audio de una app que no tiene reproductor propio: solo se controla el volumen.
// Un navegador publica un único reproductor aunque suenen varias pestañas
Rectangle {
    id: root

    required property PwNode node
    readonly property bool sounding: MediaStreams.isSounding(node)

    height: content.height + 24
    radius: Theme.popupRadius
    color: sounding ? Theme.peachSoft : Theme.mantleGlass

    FlowingGlow {
        anchors.fill: parent
        radius: root.radius
        active: root.sounding
    }

    Column {
        id: content
        x: 12
        y: 12
        width: parent.width - 24
        spacing: 4

        BarText {
            width: parent.width
            text: root.node.properties["media.name"] ?? "Sin título"
            elide: Text.ElideRight
            font.pixelSize: 13
        }

        Row {
            width: parent.width
            spacing: 6

            Equalizer {
                anchors.verticalCenter: parent.verticalCenter
                active: root.sounding
            }

            BarText {
                width: parent.width - x
                text: root.node.properties["application.name"] ?? root.node.name
                elide: Text.ElideRight
                color: Theme.peach
                font.pixelSize: 10
            }
        }

        VolumeControl {
            width: parent.width
            volume: root.node.audio?.volume ?? 0
            muted: root.node.audio?.muted ?? false
            available: root.node.audio !== null
            mutable: root.node.audio !== null
            onMoved: value => root.node.audio.volume = value
            onMuteToggled: root.node.audio.muted = !root.node.audio.muted
        }
    }
}
