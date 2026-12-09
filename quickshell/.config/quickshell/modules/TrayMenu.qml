import QtQuick
import Quickshell.Services.SystemTray
import qs.components

// Menú desplegable de un ícono fijado en la barra
Popup {
    id: root

    required property SystemTrayItem item

    function open() {
        content.stack = [];
        visible = true;
    }

    padding: 6
    grabFocus: true

    TrayMenuContent {
        id: content
        item: root.item
        onDone: root.visible = false
    }
}
