import QtQuick
import qs.services

// Botón de la cabecera de un menú, con el texto centrado
Rectangle {
    id: root

    property alias text: label.text

    signal clicked

    height: 24
    radius: Theme.radius
    color: area.containsMouse ? Theme.peachHover : Theme.peachSoft

    Behavior on color {
        ColorAnimation {
            duration: Theme.animFast
        }
    }

    BarText {
        id: label
        anchors.centerIn: parent
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
}
