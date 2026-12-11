import QtQuick
import Quickshell.Widgets
import qs.services

// Módulo de la barra: contenido en fila, fondo opcional, clics, scroll y tooltip
Item {
    id: root

    default property alias content: row.data
    property bool framed: true
    property color background: Theme.baseGlass
    property int padding: 8
    property alias spacing: row.spacing
    property string tooltip: ""
    // Dibujo detrás del contenido, recortado a la forma del fondo
    property Component backdrop: null
    // Con 0 queda como una pestaña colgada del borde superior de la barra
    property int topRadius: Theme.radius
    // Aparece con un fundido cada vez que se vuelve visible
    property bool fadesIn: false
    readonly property alias hovered: mouseArea.containsMouse
    // A diferencia de `hovered`, sigue en true sobre hijos con su propio MouseArea
    readonly property alias containsPointer: pointer.hovered

    signal clicked(var mouse)
    signal scrolled(int direction)

    implicitWidth: row.implicitWidth + 2 * padding
    height: parent ? parent.height : Theme.barHeight
    onVisibleChanged: {
        if (visible && fadesIn)
            fade.restart();
    }

    NumberAnimation {
        id: fade
        target: root
        property: "opacity"
        from: 0
        to: 1
        duration: Theme.animNormal
    }

    ClippingRectangle {
        anchors.fill: parent
        anchors.topMargin: root.topRadius > 0 ? 2 : 0
        anchors.bottomMargin: 2
        visible: root.framed
        color: root.background
        radius: Theme.radius
        topLeftRadius: root.topRadius
        topRightRadius: root.topRadius
        border.width: 1
        border.color: Theme.borderGlass

        Loader {
            anchors.fill: parent
            sourceComponent: root.backdrop
        }
    }

    HoverHandler {
        id: pointer
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: mouse => root.clicked(mouse)
        onWheel: wheel => {
            if (wheel.angleDelta.y !== 0)
                root.scrolled(Math.sign(wheel.angleDelta.y));
        }
    }

    Row {
        id: row
        anchors.centerIn: parent
        height: parent.height
    }

    Popup {
        target: root
        visible: root.tooltip !== "" && mouseArea.containsMouse

        BarText {
            text: root.tooltip
        }
    }
}
