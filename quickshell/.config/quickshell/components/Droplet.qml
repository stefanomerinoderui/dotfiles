import QtQuick
import QtQuick.Shapes
import qs.services

// Líquido que cuelga de un borde: nace plano en los extremos y se acumula en el
// centro. Se adapta al ancho que se le dé
Shape {
    id: root

    property color fill: Theme.base

    height: 14
    preferredRendererType: Shape.CurveRenderer

    // El trazo queda abierto arriba para que se funda con lo que tiene encima
    ShapePath {
        fillColor: root.fill
        strokeColor: Theme.peach
        strokeWidth: 1
        startX: 0
        startY: 0.5

        PathCubic {
            control1X: root.width * 0.25
            control1Y: 0.5
            control2X: root.width * 0.25
            control2Y: root.height - 0.5
            x: root.width / 2
            y: root.height - 0.5
        }
        PathCubic {
            control1X: root.width * 0.75
            control1Y: root.height - 0.5
            control2X: root.width * 0.75
            control2Y: 0.5
            x: root.width
            y: 0.5
        }
    }

    // Reflejo de la luz sobre el líquido
    Rectangle {
        x: root.width * 0.32
        y: 5
        width: 6
        height: 2
        radius: height / 2
        rotation: 25
        color: "#40ffffff"
    }
}
