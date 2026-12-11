import QtQuick
import QtQuick.Shapes
import qs.services

// Flecha circular que gira mientras `spinning` y frena suave al terminar. Dibujada y no un glifo de la
// fuente: esos no quedan centrados y al girar se bambolean
Shape {
    id: root

    property bool spinning: false
    readonly property int turnDuration: 900
    readonly property color tint: spinning ? Theme.peach : Theme.text

    width: 14
    height: 14
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        fillColor: "transparent"
        strokeColor: root.tint
        strokeWidth: 2
        capStyle: ShapePath.RoundCap

        PathAngleArc {
            centerX: root.width / 2
            centerY: root.height / 2
            radiusX: 5.5
            radiusY: 5.5
            startAngle: 30
            sweepAngle: 290
        }
    }

    // Punta de la flecha, en el extremo del arco
    ShapePath {
        fillColor: root.tint
        strokeWidth: -1
        startX: 13.5
        startY: 1.5

        PathLine {
            x: 13.1
            y: 6.2
        }
        PathLine {
            x: 8.6
            y: 5.4
        }
    }

    onSpinningChanged: spinning ? spin() : brake()
    Component.onCompleted: {
        if (spinning)
            spin();
    }

    // Sigue desde el ángulo en que esté, por si todavía estaba frenando
    function spin() {
        braking.stop();
        turning.from = rotation % 360;
        turning.to = turning.from + 360;
        turning.start();
    }

    // Frena de a poco hasta quedar derecho, con al menos un cuarto de vuelta de recorrido
    function brake() {
        turning.stop();
        const current = rotation % 360;
        rotation = current;
        braking.to = current > 270 ? 720 : 360;
        braking.duration = (braking.to - current) * turnDuration / 360;
        braking.start();
    }

    NumberAnimation {
        id: turning
        target: root
        property: "rotation"
        loops: Animation.Infinite
        duration: root.turnDuration
    }

    NumberAnimation {
        id: braking
        target: root
        property: "rotation"
        easing.type: Easing.OutQuad
    }
}
