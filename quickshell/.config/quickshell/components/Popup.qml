import QtQuick
import Quickshell
import qs.services

// Ventana flotante debajo de un módulo, con el estilo de los menús de waybar
PopupWindow {
    id: root

    required property Item target
    default property alias content: holder.data
    property int padding: 8
    // Sin marco, el contenido dibuja su propia forma y en vez de deslizarse se
    // estira desde arriba
    property bool framed: true

    anchor.item: target
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    color: "transparent"
    implicitWidth: Math.max(1, holder.childrenRect.width + 2 * padding)
    // Sin marco sobra un 10% para que el rebote no se recorte
    implicitHeight: Math.max(1, (holder.childrenRect.height + 2 * padding) * (framed ? 1 : 1.1))

    onVisibleChanged: {
        if (!visible)
            return;
        appear.restart();
        if (!framed)
            drip.restart();
    }

    // Al abrirse aparece bajando desde la barra
    Item {
        id: body
        width: parent.width
        height: holder.height + 2 * root.padding
        transform: Scale {
            id: stretch
        }

        // Como una gota al formarse
        NumberAnimation {
            id: drip
            target: stretch
            property: "yScale"
            from: 0.2
            to: 1
            duration: 2 * Theme.animNormal
            easing.type: Easing.OutBack
        }

        ParallelAnimation {
            id: appear

            NumberAnimation {
                target: body
                property: "opacity"
                from: 0
                to: 1
                duration: Theme.animNormal
            }
            NumberAnimation {
                target: body
                property: "y"
                from: root.framed ? -8 : 0
                to: 0
                duration: Theme.animNormal
                easing.type: Easing.OutCubic
            }
        }

        Rectangle {
            anchors.fill: parent
            visible: root.framed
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
}
