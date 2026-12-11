import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.components
import qs.services

// Los botones aparecen y desaparecen con una animación: Hyprland destruye un
// workspace vacío al salir de él y el título de la ventana saltaría de golpe
Pill {
    padding: 4

    ListView {
        id: list

        width: contentWidth
        height: parent.height
        orientation: ListView.Horizontal
        interactive: false
        spacing: 2
        // Mantiene creados todos los botones aunque el ancho todavía no los abarque
        cacheBuffer: 1000

        // Por id, para que un botón siga existiendo mientras se anima su salida.
        // Los ids negativos son workspaces especiales
        model: ScriptModel {
            values: Hyprland.workspaces.values.filter(workspace => workspace.id > 0).map(workspace => workspace.id)
        }

        Behavior on width {
            NumberAnimation {
                duration: Theme.animNormal
                easing.type: Easing.OutCubic
            }
        }

        add: Transition {
            NumberAnimation {
                properties: "opacity,scale"
                from: 0
                to: 1
                duration: Theme.animNormal
            }
        }

        remove: Transition {
            NumberAnimation {
                properties: "opacity,scale"
                to: 0
                duration: Theme.animNormal
            }
        }

        displaced: Transition {
            NumberAnimation {
                property: "x"
                duration: Theme.animNormal
                easing.type: Easing.OutCubic
            }
            // Completa la entrada si otro cambio la interrumpe
            NumberAnimation {
                properties: "opacity,scale"
                to: 1
                duration: Theme.animNormal
            }
        }

        // ListView ignora `y` en los delegados: el botón se centra dentro de un Item
        delegate: Item {
            id: button

            required property int modelData
            readonly property HyprlandWorkspace workspace: Hyprland.workspaces.values.find(candidate => candidate.id === modelData) ?? null
            readonly property bool focused: workspace?.focused ?? false
            readonly property bool urgent: workspace?.urgent ?? false
            property string name

            // Al destruirse el workspace se conserva el último nombre
            Binding on name {
                when: button.workspace !== null
                value: button.workspace?.name ?? ""
                restoreMode: Binding.RestoreNone
            }

            width: label.implicitWidth + 12
            height: list.height

            Rectangle {
                anchors.centerIn: parent
                width: parent.width
                height: parent.height - 6
                radius: Theme.radius
                color: button.urgent ? Theme.red : button.focused || mouseArea.containsMouse ? Theme.peachSoft : "transparent"
                border.width: 1
                border.color: button.focused ? Theme.peach : "transparent"

                Behavior on color {
                    ColorAnimation {
                        duration: Theme.animFast
                    }
                }

                Behavior on border.color {
                    ColorAnimation {
                        duration: Theme.animFast
                    }
                }

                BarText {
                    id: label
                    anchors.centerIn: parent
                    text: button.name
                    color: button.urgent ? Theme.base : button.focused ? Theme.peach : Theme.subtext

                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.animFast
                        }
                    }
                }
            }

            MouseArea {
                id: mouseArea
                anchors.fill: parent
                hoverEnabled: true
                // activate() usa la sintaxis clásica de dispatch, que la config en Lua rechaza
                onClicked: Hyprland.dispatch(`hl.dsp.focus({ workspace = ${button.modelData} })`)
            }
        }
    }
}
