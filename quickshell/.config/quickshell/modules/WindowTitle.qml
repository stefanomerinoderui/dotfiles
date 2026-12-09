import QtQuick
import Quickshell.Hyprland
import qs.components
import qs.services

// Última ventana activa de este monitor (equivale a "separate-outputs")
Pill {
    id: root

    required property HyprlandMonitor monitor
    property HyprlandToplevel toplevel: null
    // La enfocada puede estar en un workspace especial, que no es el activo del monitor
    readonly property string title: toplevel && (toplevel === focused || toplevel.workspace === monitor?.activeWorkspace) ? toplevel.title : ""

    // activeToplevel recién se llena con el primer cambio de foco
    readonly property HyprlandToplevel focused: Hyprland.activeToplevel ?? Hyprland.toplevels.values.find(candidate => candidate.wayland?.activated) ?? null

    // El monitor de la ventana puede llegar después que el foco
    readonly property HyprlandMonitor focusedMonitor: focused?.monitor ?? null

    function track() {
        if (focused && focusedMonitor === monitor)
            toplevel = focused;
    }

    visible: title !== ""
    onMonitorChanged: track()
    onFocusedChanged: track()
    onFocusedMonitorChanged: track()

    BarText {
        height: parent.height
        text: root.title.length > Settings.titleMaxLength ? root.title.slice(0, Settings.titleMaxLength - 1) + "…" : root.title
    }
}
