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
    }
}
