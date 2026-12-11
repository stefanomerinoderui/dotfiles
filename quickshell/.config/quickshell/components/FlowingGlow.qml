import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets
import qs.services

// Manchas de color que se desplazan lentamente de fondo, como la notificación
// multimedia de One UI. Toma los colores de la carátula si hay una
ClippingRectangle {
    id: root

    property url art
    property bool active: false
    readonly property var colors: quantizer.colors.length >= 3 ? quantizer.colors.map(brighten) : [Theme.peach, Theme.red, Theme.blue]

    // Los colores oscuros no se verían sobre el fondo del panel
    function brighten(source: color): color {
        return Qt.hsla(Math.max(0, source.hslHue), source.hslSaturation, Math.max(0.6, source.hslLightness), 1);
    }

    color: "transparent"
    opacity: active ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        NumberAnimation {
            duration: 600
        }
    }

    ColorQuantizer {
        id: quantizer
        source: root.art
        depth: 2
        rescaleSize: 64
    }

    Repeater {
        // Recorrido del centro (fracción de la tarjeta) y duración por eje.
        // Los períodos distintos evitan que el dibujo se repita a la vista
        model: [
            {
                x: [0, 0.6],
                y: [0.1, 0.8],
                periodX: 5300,
                periodY: 7100
            },
            {
                x: [1, 0.35],
                y: [0.8, 0.2],
                periodX: 6700,
                periodY: 5900
            },
            {
                x: [0.4, 0.9],
                y: [1.1, 0.4],
                periodX: 8900,
                periodY: 6100
            }
        ]

        Shape {
            id: blob

            required property var modelData
            required property int index
            readonly property color tint: root.colors[index]
            property real centerX: modelData.x[0]
            property real centerY: modelData.y[0]

            width: root.width * 0.9
            height: width
            x: centerX * root.width - width / 2
            y: centerY * root.height - height / 2
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: -1
                fillGradient: RadialGradient {
                    centerX: blob.width / 2
                    centerY: blob.height / 2
                    focalX: centerX
                    focalY: centerY
                    centerRadius: blob.width / 2

                    GradientStop {
                        position: 0
                        color: Qt.alpha(blob.tint, 0.4)
                    }
                    GradientStop {
                        position: 1
                        color: Qt.alpha(blob.tint, 0)
                    }
                }

                PathAngleArc {
                    centerX: blob.width / 2
                    centerY: blob.height / 2
                    radiusX: blob.width / 2
                    radiusY: blob.height / 2
                    sweepAngle: 360
                }
            }

            SequentialAnimation on centerX {
                running: root.visible
                loops: Animation.Infinite

                NumberAnimation {
                    to: blob.modelData.x[1]
                    duration: blob.modelData.periodX
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    to: blob.modelData.x[0]
                    duration: blob.modelData.periodX
                    easing.type: Easing.InOutSine
                }
            }

            SequentialAnimation on centerY {
                running: root.visible
                loops: Animation.Infinite

                NumberAnimation {
                    to: blob.modelData.y[1]
                    duration: blob.modelData.periodY
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    to: blob.modelData.y[0]
                    duration: blob.modelData.periodY
                    easing.type: Easing.InOutSine
                }
            }
        }
    }
}
