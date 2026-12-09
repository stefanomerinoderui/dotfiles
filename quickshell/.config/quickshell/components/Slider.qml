import QtQuick
import qs.services

// Deslizador de 0 a 1. `moved` se emite al arrastrar y `committed` al soltar
Item {
    id: root

    property real value: 0
    property color fill: Theme.peach
    // 0 deja pasar la rueda, para poder desplazar la lista que lo contiene
    property real wheelStep: 0
    // Valor al hacer doble clic; negativo desactiva
    property real resetValue: -1
    readonly property bool dragging: area.pressed
    // Mientras se arrastra manda el puntero, no el valor externo
    readonly property real shownValue: dragging ? area.dragValue : Math.max(0, Math.min(1, value))

    signal moved(real value)
    signal committed(real value)

    implicitHeight: 16
    opacity: enabled ? 1 : 0.4

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 6
        radius: 3
        color: Theme.surface

        Rectangle {
            width: parent.width * root.shownValue
            height: parent.height
            radius: parent.radius
            color: root.fill
        }
    }

    Rectangle {
        x: root.shownValue * (root.width - width)
        anchors.verticalCenter: parent.verticalCenter
        visible: root.enabled && (area.containsMouse || area.pressed)
        width: 12
        height: 12
        radius: 6
        color: Theme.text
    }

    MouseArea {
        id: area

        property real dragValue: 0
        // Evita que arrastrar tras el doble clic pise el valor restaurado
        property bool resetting: false

        function drag(x) {
            if (resetting)
                return;
            dragValue = Math.max(0, Math.min(1, x / width));
            root.moved(dragValue);
        }

        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        onPressed: mouse => {
            resetting = false;
            drag(mouse.x);
        }
        onPositionChanged: mouse => {
            if (pressed)
                drag(mouse.x);
        }
        onReleased: {
            if (!resetting)
                root.committed(dragValue);
        }
        onDoubleClicked: {
            if (root.resetValue < 0)
                return;
            resetting = true;
            dragValue = root.resetValue;
            root.moved(root.resetValue);
        }
        onWheel: wheel => {
            if (root.wheelStep === 0) {
                wheel.accepted = false;
                return;
            }
            const next = Math.max(0, Math.min(1, root.value + Math.sign(wheel.angleDelta.y) * root.wheelStep));
            root.moved(next);
            root.committed(next);
        }
    }
}
