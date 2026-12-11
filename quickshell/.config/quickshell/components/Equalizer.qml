import QtQuick
import qs.services

// Barras que suben y bajan mientras algo suena. Decorativas: no miden el audio
Row {
    id: root

    property bool active: false

    visible: active
    height: 10
    spacing: 2

    Repeater {
        // Una duración distinta por barra para que no se muevan a la par
        model: [420, 290, 510, 350]

        Rectangle {
            id: bar

            required property int modelData

            anchors.bottom: parent.bottom
            width: 3
            height: 3
            radius: width / 2
            color: Theme.peach

            SequentialAnimation on height {
                running: root.visible
                loops: Animation.Infinite

                NumberAnimation {
                    to: root.height
                    duration: bar.modelData
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    to: 4
                    duration: bar.modelData * 0.8
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    to: root.height * 0.7
                    duration: bar.modelData * 0.6
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    to: 3
                    duration: bar.modelData * 0.9
                    easing.type: Easing.InOutSine
                }
            }
        }
    }
}
