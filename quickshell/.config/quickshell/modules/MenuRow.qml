import QtQuick
import Quickshell.Widgets
import qs.components
import qs.services

Rectangle {
    id: root

    property string label: ""
    property string icon: ""
    property bool separator: false

    signal activated

    width: 240
    height: separator ? 1 : 24
    radius: Theme.radius
    color: separator ? Theme.surface : mouseArea.containsMouse && enabled ? Theme.peachHover : "transparent"

    Row {
        visible: !root.separator
        anchors.fill: parent
        anchors.leftMargin: 12
        spacing: 8

        IconImage {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.icon !== ""
            implicitSize: 16
            source: root.icon
        }

        BarText {
            height: parent.height
            width: root.width - 40
            elide: Text.ElideRight
            text: root.label
            opacity: root.enabled ? 1 : 0.5
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        enabled: !root.separator
        hoverEnabled: true
        onClicked: root.activated()
    }
}
