import QtQuick
import qs.services

// Botón redondeado estilo ajustes rápidos de Android.
// Clic: encender/apagar. Flecha o clic derecho: abrir el submenú
Rectangle {
    id: root

    property string icon: ""
    property alias title: titleText.text
    property alias subtitle: subtitleText.text
    property bool checked: false
    readonly property color foreground: checked ? Theme.base : Theme.text

    signal toggled
    signal opened

    height: 56
    radius: height / 2
    color: checked ? Theme.peach : Theme.surface
    scale: tileArea.pressed || arrowArea.pressed ? 0.96 : 1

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
        id: iconText
        x: 16
        anchors.verticalCenter: parent.verticalCenter
        text: root.icon
        color: root.foreground
        style: Text.Normal
        font.pixelSize: 20
    }

    Column {
        anchors.left: iconText.right
        anchors.leftMargin: 8
        anchors.right: arrow.left
        anchors.verticalCenter: parent.verticalCenter

        BarText {
            id: titleText
            width: parent.width
            color: root.foreground
            style: Text.Normal
            font.pixelSize: 12
            elide: Text.ElideRight
        }

        BarText {
            id: subtitleText
            width: parent.width
            color: root.foreground
            style: Text.Normal
            font.pixelSize: 10
            elide: Text.ElideRight
        }
    }

    MouseArea {
        id: tileArea
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => mouse.button === Qt.RightButton ? root.opened() : root.toggled()
    }

    Rectangle {
        id: arrow
        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        width: 28
        height: 44
        radius: width / 2
        color: arrowArea.containsMouse ? Theme.outline : "transparent"

        BarText {
            anchors.centerIn: parent
            text: ""
            color: root.foreground
            style: Text.Normal
            font.pixelSize: 11
        }

        MouseArea {
            id: arrowArea
            anchors.fill: parent
            hoverEnabled: true
            onClicked: root.opened()
        }
    }
}
