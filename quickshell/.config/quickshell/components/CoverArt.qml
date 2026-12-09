import QtQuick
import Quickshell.Widgets
import qs.services

// Carátula redondeada; sin imagen muestra una nota musical
ClippingRectangle {
    id: root

    property alias source: image.source

    color: Theme.surface

    BarText {
        anchors.centerIn: parent
        visible: image.status !== Image.Ready
        text: ""
        font.pixelSize: root.height / 2.5
    }

    Image {
        id: image
        anchors.fill: parent
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(160, 160)
    }
}
