import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.modules
import qs.services

PanelWindow {
    id: bar

    required property var modelData
    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(screen)

    screen: modelData
    color: "transparent"
    implicitHeight: Theme.barHeight

    anchors {
        top: true
        left: true
        right: true
    }

    Row {
        anchors.left: parent.left
        height: parent.height
        spacing: Theme.spacing

        SystemUsage {}
        Workspaces {}
        Submap {}
        WindowTitle {
            monitor: bar.monitor
        }
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        height: parent.height

        Clock {}
    }

    Row {
        anchors.right: parent.right
        height: parent.height
        spacing: Theme.spacing

        Media {}
        Tray {}
        AudioSinks {}
        Connectivity {}
        Battery {}
        NotificationButton {}
        Privacy {}
    }
}
