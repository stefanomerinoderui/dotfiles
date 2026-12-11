import QtQuick
import Quickshell
import qs.components
import qs.services

Pill {
    framed: false
    onClicked: mouse => Quickshell.execDetached(["swaync-client", mouse.button === Qt.RightButton ? "-d" : "-t", "-sw"])

    BarText {
        height: parent.height
        text: SwayNc.status.startsWith("dnd") ? "" : ""
    }

    BarText {
        visible: SwayNc.status.endsWith("notification")
        text: ""
        color: "red"
        font.pixelSize: 9
        // Un latido al llegar la primera notificación
        onVisibleChanged: {
            if (visible)
                pulse.restart();
        }

        SequentialAnimation on scale {
            id: pulse
            running: false

            NumberAnimation {
                to: 1.8
                duration: Theme.animNormal
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                to: 1
                duration: Theme.animNormal
                easing.type: Easing.InCubic
            }
        }
    }
}
