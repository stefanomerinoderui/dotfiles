import QtQuick
import qs.components
import qs.services

Pill {
    id: root

    readonly property bool critical: SystemStats.temperature >= Settings.criticalTemperature

    framed: false
    tooltip: `RAM: ${SystemStats.memoryDetail}`
    spacing: 12

    BarText {
        height: parent.height
        text: `CPU:${SystemStats.cpu}%`
    }

    BarText {
        height: parent.height
        text: `${SystemStats.temperature}°C` + (root.critical ? " " : "")
    }

    BarText {
        height: parent.height
        text: `RAM:${SystemStats.memory}%`
    }
}
