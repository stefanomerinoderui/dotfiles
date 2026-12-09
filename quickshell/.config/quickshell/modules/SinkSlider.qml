import QtQuick
import Quickshell.Services.Pipewire
import qs.components
import qs.services

// Volumen de un sink (hasta 150%) con medidor de nivel, botón de silencio y
// porcentaje editable. Doble clic en el deslizador: volver a 100%
Column {
    id: root

    required property string label
    required property PwNode node
    readonly property real maxVolume: 1.5
    readonly property int percent: Math.round((node.audio?.volume ?? 0) * 100)
    readonly property bool muted: node.audio?.muted ?? false

    function setVolume(volume) {
        if (node.audio)
            node.audio.volume = Math.max(0, Math.min(maxVolume, volume));
    }

    height: 56
    spacing: 4

    PwNodePeakMonitor {
        id: monitor
        node: root.node
        enabled: true
    }

    Item {
        width: parent.width
        height: 20

        BarText {
            height: parent.height
            text: root.label
            color: root.muted ? Theme.surface : Theme.text
        }

        Row {
            anchors.right: parent.right
            height: parent.height
            spacing: 8

            TextInput {
                id: entry

                // Mientras se escribe no se pisa el texto con el volumen actual
                function sync() {
                    text = root.percent;
                }

                width: 32
                height: parent.height
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                horizontalAlignment: TextInput.AlignRight
                verticalAlignment: TextInput.AlignVCenter
                selectByMouse: true
                validator: IntValidator {
                    bottom: 0
                    top: 999
                }
                Component.onCompleted: sync()
                onActiveFocusChanged: {
                    if (activeFocus)
                        selectAll();
                    else
                        sync();
                }
                onAccepted: {
                    root.setVolume(Number(text) / 100);
                    focus = false;
                }

                Connections {
                    target: root

                    function onPercentChanged() {
                        if (!entry.activeFocus)
                            entry.sync();
                    }
                }
            }

            BarText {
                height: parent.height
                text: "%"
            }

            Rectangle {
                width: 24
                height: parent.height
                radius: Theme.radius
                color: muteArea.containsMouse ? Theme.peachHover : Theme.peachSoft

                BarText {
                    anchors.centerIn: parent
                    text: root.muted ? "\u{1f507}" : "\u{1f50a}"
                }

                MouseArea {
                    id: muteArea
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        if (root.node.audio)
                            root.node.audio.muted = !root.node.audio.muted;
                    }
                }
            }
        }
    }

    Slider {
        width: parent.width
        value: (root.node.audio?.volume ?? 0) / root.maxVolume
        wheelStep: 0.05 / root.maxVolume
        resetValue: 1 / root.maxVolume
        onMoved: value => root.setVolume(value * root.maxVolume)
    }

    Rectangle {
        width: parent.width * Math.min(1, monitor.peak)
        height: 3
        color: Theme.green
    }
}
