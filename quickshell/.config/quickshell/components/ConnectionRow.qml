import QtQuick
import qs.services

// Red o dispositivo de un submenú. "Olvidar" pide un segundo clic para confirmar
Rectangle {
    id: root

    property alias title: titleText.text
    property alias subtitle: subtitleText.text
    property bool connected: false
    property bool forgettable: false
    property bool confirming: false

    signal activated
    signal forgotten

    height: 44
    radius: height / 2
    color: connected ? Theme.peachSoft : rowArea.containsMouse ? Theme.surface : "transparent"
    border.width: 1
    border.color: connected ? Theme.peach : "transparent"

    Behavior on color {
        ColorAnimation {
            duration: Theme.animFast
        }
    }

    MouseArea {
        id: rowArea
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.activated()
    }

    Column {
        anchors.left: parent.left
        anchors.leftMargin: 16
        anchors.right: forgetButton.left
        anchors.verticalCenter: parent.verticalCenter

        BarText {
            id: titleText
            width: parent.width
            font.pixelSize: 12
            elide: Text.ElideRight
        }

        BarText {
            id: subtitleText
            width: parent.width
            color: Theme.subtext
            font.pixelSize: 10
            elide: Text.ElideRight
        }
    }

    Rectangle {
        id: forgetButton
        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        visible: root.forgettable
        width: !root.forgettable ? 0 : root.confirming ? 76 : 32
        height: 32
        radius: height / 2
        color: root.confirming ? Theme.red : forgetArea.containsMouse ? Theme.peachHover : "transparent"

        Behavior on width {
            NumberAnimation {
                duration: Theme.animNormal
            }
        }

        Behavior on color {
            ColorAnimation {
                duration: Theme.animFast
            }
        }

        BarText {
            anchors.centerIn: parent
            text: root.confirming ? "¿Olvidar?" : ""
            color: root.confirming ? Theme.base : Theme.subtext
            style: Text.Normal
            font.pixelSize: 11
        }

        MouseArea {
            id: forgetArea
            anchors.fill: parent
            hoverEnabled: true
            onClicked: {
                if (root.confirming)
                    root.forgotten();
                root.confirming = !root.confirming;
            }
            onExited: root.confirming = false
        }
    }
}
