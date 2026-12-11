import QtQuick
import qs.services

// Interruptor: no cambia solo, quien lo usa actualiza `checked` al recibir `toggled`
Rectangle {
    id: root

    property bool checked: false

    signal toggled

    width: 36
    height: 18
    radius: height / 2
    color: checked ? Theme.peach : Theme.surface
    opacity: enabled ? 1 : 0.5

    Behavior on color {
        ColorAnimation {
            duration: Theme.animFast
        }
    }

    Rectangle {
        x: root.checked ? parent.width - width - 2 : 2
        anchors.verticalCenter: parent.verticalCenter
        width: 14
        height: 14
        radius: 7
        color: Theme.text

        Behavior on x {
            NumberAnimation {
                duration: Theme.animFast
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.toggled()
    }
}
