import QtQuick
import QtQuick.Shapes
import qs.services

// Panel que cuelga como líquido: se agarra arriba a lo ancho de `grip`, se abre
// o se angosta hasta el ancho de su contenido y abajo se comba hacia el centro
Item {
    id: root

    default property alias content: holder.data
    // Ancho del borde superior, el que toca lo que lo sostiene
    required property real grip
    // Alto de la curva superior, aire alrededor del contenido y alto de la comba
    readonly property int shoulder: 16
    readonly property int padding: 8
    readonly property int belly: 12
    // Cuánto se mete el contorno bajo el agarre antes de abrirse, como un cuello
    readonly property int pinch: 4
    readonly property real bodyWidth: Math.max(holder.width + 2 * padding, grip - 2 * padding)
    // Bordes izquierdos del agarre y del cuerpo
    readonly property real gripLeft: (width - grip) / 2 + 0.5
    readonly property real side: (width - bodyWidth) / 2 + 0.5
    readonly property real corner: Math.min(24, height - shoulder)

    width: Math.max(grip, bodyWidth)
    height: holder.height + shoulder + belly

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        // El trazo queda abierto arriba para que se funda con lo que tiene encima
        ShapePath {
            fillColor: Theme.base
            strokeColor: Theme.peach
            strokeWidth: 1
            startX: root.gripLeft
            startY: 0.5

            PathCubic {
                control1X: root.gripLeft + root.pinch
                control1Y: root.shoulder * 0.6
                control2X: root.side
                control2Y: root.shoulder * 0.2
                x: root.side
                y: root.shoulder
            }
            PathLine {
                x: root.side
                y: root.height - root.corner
            }
            PathCubic {
                control1X: root.side
                control1Y: root.height - 6
                control2X: root.width * 0.25
                control2Y: root.height - 0.5
                x: root.width / 2
                y: root.height - 0.5
            }
            PathCubic {
                control1X: root.width * 0.75
                control1Y: root.height - 0.5
                control2X: root.width - root.side
                control2Y: root.height - 6
                x: root.width - root.side
                y: root.height - root.corner
            }
            PathLine {
                x: root.width - root.side
                y: root.shoulder
            }
            PathCubic {
                control1X: root.width - root.side
                control1Y: root.shoulder * 0.2
                control2X: root.width - root.gripLeft - root.pinch
                control2Y: root.shoulder * 0.6
                x: root.width - root.gripLeft
                y: 0.5
            }
        }
    }

    Item {
        id: holder
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.shoulder
        width: childrenRect.width
        height: childrenRect.height
    }
}
