import QtQuick
import qs.services

// Botón circular con un ícono; `primary` lo destaca como la acción principal
Rectangle {
    id: root

    property alias icon: label.text
    property bool primary: false

    signal clicked

    width: primary ? 36 : 28
    height: width
    radius: width / 2
    color: primary ? Theme.peach : area.containsMouse ? Theme.surface : "transparent"
    opacity: !enabled ? 0.35 : primary && area.containsMouse ? 0.85 : 1
    scale: area.pressed ? 0.9 : 1

    Behavior on color {
        ColorAnimation {
            duration: Theme.animFast
        }
    }

    Behavior on scale {
        NumberAnimation {
            duration: Theme.animFast
        }
    }

    BarText {
        id: label
        anchors.centerIn: parent
        color: root.primary ? Theme.base : Theme.text
        style: Text.Normal
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
}
