import QtQuick
import Quickshell.Hyprland
import qs.components

Pill {
    id: root

    property string submap: ""

    visible: submap !== ""

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "submap")
                root.submap = event.data;
        }
    }

    BarText {
        height: parent.height
        text: root.submap
        font.italic: true
    }
}
