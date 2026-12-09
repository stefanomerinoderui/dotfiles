import QtQuick
import Quickshell.Services.SystemTray
import qs.components
import qs.services

// Los íconos fijados se ven en la barra; el resto queda en un menú desplegable
Pill {
    id: root

    // Igual que waybar, los ítems pasivos no se muestran
    readonly property var items: SystemTray.items.values.filter(item => item.status !== Status.Passive)
    readonly property var pinned: items.filter(item => TrayPins.isPinned(item)).sort((a, b) => TrayPins.indexOf(a) - TrayPins.indexOf(b))
    readonly property var hidden: items.filter(item => !TrayPins.isPinned(item))

    visible: items.length > 0
    background: Theme.mantleGlass
    spacing: 8
    onHiddenChanged: {
        if (hidden.length === 0)
            overflow.visible = false;
    }

    Rectangle {
        id: toggle

        readonly property bool needsAttention: root.hidden.some(item => item.status === Status.NeedsAttention)

        anchors.verticalCenter: parent.verticalCenter
        // Solo ocupa lugar con el mouse sobre la bandeja
        visible: root.hidden.length > 0 && (root.containsPointer || overflow.visible || needsAttention)
        width: 18
        height: 18
        radius: Theme.radius
        color: needsAttention ? Theme.red : toggleArea.containsMouse ? Theme.peachSoft : "transparent"

        BarText {
            anchors.centerIn: parent
            text: overflow.visible ? "" : ""
            font.pixelSize: 11
        }

        MouseArea {
            id: toggleArea
            anchors.fill: parent
            hoverEnabled: true
            onClicked: overflow.visible = !overflow.visible
        }

        Popup {
            id: overflow

            // Ícono cuyo menú se muestra en lugar de la grilla
            property SystemTrayItem menuItem: null

            target: toggle
            grabFocus: true
            onVisibleChanged: {
                if (!visible)
                    menuItem = null;
            }

            Loader {
                sourceComponent: overflow.menuItem ? overflowMenu : overflowGrid
            }

            Component {
                id: overflowGrid

                Grid {
                    columns: 4
                    spacing: 8

                    Repeater {
                        model: root.hidden

                        TrayIcon {
                            required property SystemTrayItem modelData

                            item: modelData
                            externalMenu: true
                            onMenuRequested: overflow.menuItem = modelData
                        }
                    }
                }
            }

            Component {
                id: overflowMenu

                TrayMenuContent {
                    item: overflow.menuItem
                    showBack: true
                    onBack: overflow.menuItem = null
                    onDone: overflow.visible = false
                }
            }
        }
    }

    Repeater {
        model: root.pinned

        TrayIcon {
            required property SystemTrayItem modelData

            anchors.verticalCenter: parent.verticalCenter
            item: modelData
            draggable: true
            // Arrastrar mueve el ícono tantos lugares como anchos de ícono recorrió
            onDragFinished: distance => {
                const slot = width + root.spacing;
                const index = Math.max(0, Math.min(root.pinned.length - 1, root.pinned.indexOf(modelData) + Math.round(distance / slot)));
                if (root.pinned[index] !== modelData)
                    TrayPins.move(modelData, root.pinned[index]);
            }
        }
    }
}
