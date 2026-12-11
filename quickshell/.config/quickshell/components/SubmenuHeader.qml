import QtQuick
import qs.services

// Volver, título del submenú, recargar (opcional) e interruptor de encendido
Item {
    id: root

    property alias title: label.text
    property alias checked: toggle.checked
    property alias switchEnabled: toggle.enabled
    property bool reloadable: false
    property bool reloading: false

    signal back
    signal toggled
    signal reload

    height: 32

    Rectangle {
        id: backButton
        width: 32
        height: 32
        radius: 16
        color: backArea.containsMouse ? Theme.peachHover : Theme.surface

        BarText {
            anchors.centerIn: parent
            text: ""
            font.pixelSize: 11
        }

        MouseArea {
            id: backArea
            anchors.fill: parent
            hoverEnabled: true
            onClicked: root.back()
        }
    }

    BarText {
        id: label
        anchors.left: backButton.right
        anchors.leftMargin: 12
        height: parent.height
        color: Theme.peach
    }

    RoundButton {
        anchors.right: toggle.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        visible: root.reloadable
        onClicked: {
            if (!root.reloading)
                root.reload();
        }

        ReloadIcon {
            anchors.centerIn: parent
            spinning: root.reloading
        }
    }

    ToggleSwitch {
        id: toggle
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        onToggled: root.toggled()
    }
}
