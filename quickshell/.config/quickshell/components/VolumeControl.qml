import QtQuick
import qs.services

// Silencio, deslizador de volumen y porcentaje
Row {
    id: root

    property real volume: 0
    property bool muted: false
    property bool available: true
    property bool mutable: true

    signal moved(real value)
    signal muteToggled

    height: 28
    spacing: 4

    RoundButton {
        id: muteButton
        enabled: root.mutable
        icon: root.muted ? "" : ""
        onClicked: root.muteToggled()
    }

    Slider {
        anchors.verticalCenter: parent.verticalCenter
        width: root.width - muteButton.width - percent.width - 2 * root.spacing
        enabled: root.available
        fill: root.muted ? Theme.subtext : Theme.blue
        wheelStep: 0.05
        value: root.volume
        onMoved: value => root.moved(value)
    }

    BarText {
        id: percent
        anchors.verticalCenter: parent.verticalCenter
        width: 36
        horizontalAlignment: Text.AlignRight
        text: root.available ? `${Math.round(root.volume * 100)}%` : ""
        font.pixelSize: 11
    }
}
