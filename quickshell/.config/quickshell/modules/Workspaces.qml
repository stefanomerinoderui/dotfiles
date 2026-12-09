import QtQuick
import Quickshell.Hyprland
import qs.components
import qs.services

Pill {
    padding: 4
    spacing: 2

    Repeater {
        // Los ids negativos son workspaces especiales
        model: Hyprland.workspaces.values.filter(workspace => workspace.id > 0)

        Rectangle {
            id: button

            required property HyprlandWorkspace modelData

            anchors.verticalCenter: parent.verticalCenter
            width: label.implicitWidth + 12
            height: parent.height - 6
            radius: Theme.radius
            color: modelData.urgent ? Theme.red : modelData.focused || mouseArea.containsMouse ? Theme.peachSoft : "transparent"
            border.width: 1
            border.color: modelData.focused ? Theme.peach : "transparent"

            BarText {
                id: label
                anchors.centerIn: parent
                text: button.modelData.name
                color: button.modelData.urgent ? Theme.base : button.modelData.focused ? Theme.peach : Theme.subtext
            }

            MouseArea {
                id: mouseArea
                anchors.fill: parent
                hoverEnabled: true
                // activate() usa la sintaxis clásica de dispatch, que la config en Lua rechaza
                onClicked: Hyprland.dispatch(`hl.dsp.focus({ workspace = ${button.modelData.id} })`)
            }
        }
    }
}
