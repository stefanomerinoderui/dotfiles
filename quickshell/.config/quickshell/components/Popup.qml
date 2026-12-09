import QtQuick
import Quickshell
import qs.services

// Ventana flotante debajo de un módulo, con el estilo de los menús de waybar
PopupWindow {
    id: root

    required property Item target
    default property alias content: holder.data
    property int padding: 8

    anchor.item: target
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    color: "transparent"
    implicitWidth: Math.max(1, holder.childrenRect.width + 2 * padding)
    implicitHeight: Math.max(1, holder.childrenRect.height + 2 * padding)

    Rectangle {
        anchors.fill: parent
        color: Theme.base
        radius: Theme.popupRadius
        border.width: 1
        border.color: Theme.peach
    }

    Item {
        id: holder
        x: root.padding
        y: root.padding
        width: childrenRect.width
        height: childrenRect.height
    }
}
