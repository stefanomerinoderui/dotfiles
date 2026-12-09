import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.components
import qs.services

// Clic: tiempo restante. Clic derecho: carga completa con TLP
Pill {
    id: root

    property bool showTime: false
    readonly property UPowerDevice battery: UPower.displayDevice
    readonly property int capacity: Math.round(battery.percentage * 100)
    readonly property bool plugged: !UPower.onBattery

    function icon() {
        if (plugged)
            return "";
        const levels = ["", "", "", "", ""];
        return levels[Math.min(levels.length - 1, Math.floor(capacity / (100 / levels.length)))];
    }

    function remaining() {
        const seconds = battery.timeToEmpty || battery.timeToFull;
        return `${Math.floor(seconds / 3600)} h ${Math.floor(seconds % 3600 / 60)} min`;
    }

    function textColor() {
        if (plugged)
            return Theme.green;
        if (capacity <= 15)
            return Theme.red;
        return capacity <= 30 ? Theme.peach : Theme.text;
    }

    visible: battery.isLaptopBattery
    tooltip: `${capacity}% · ${remaining()}`
    onClicked: mouse => {
        if (mouse.button === Qt.RightButton)
            Quickshell.execDetached(["pkexec", "tlp", "fullcharge"]);
        else
            showTime = !showTime;
    }

    BarText {
        height: parent.height
        color: root.textColor()
        text: root.showTime ? `${root.remaining()} ${root.icon()}` : `${root.icon()} ${root.capacity}%`

        SequentialAnimation on opacity {
            running: !root.plugged && root.capacity <= 15
            loops: Animation.Infinite
            alwaysRunToEnd: true

            NumberAnimation {
                to: 0.2
                duration: 500
            }
            NumberAnimation {
                to: 1
                duration: 500
            }
        }
    }
}
