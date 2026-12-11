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

    // Gota con la flecha, colgada del centro de la bandeja
    Popup {
        id: bubble

        readonly property bool needsAttention: root.hidden.some(item => item.status === Status.NeedsAttention)
        // El puntero cuenta tanto sobre la bandeja como sobre la gota
        readonly property bool wanted: root.containsPointer || (visible && bubbleHover.hovered) || needsAttention
        property bool open: false

        target: root
        padding: 0
        framed: false
        // Sube hasta tocar el borde de la bandeja, que está 2 px sobre el de la barra
        anchor.margins.bottom: 3
        visible: open && root.hidden.length > 0 && !overflow.visible
        onWantedChanged: {
            if (wanted) {
                closeDelay.stop();
                open = true;
            } else {
                closeDelay.restart();
            }
        }

        // Da tiempo a pasar el puntero de la bandeja a la gota
        Timer {
            id: closeDelay
            interval: 300
            onTriggered: bubble.open = false
        }

        Droplet {
            id: drop
            // Termina antes de las esquinas redondeadas de la bandeja
            width: Math.max(36, root.width - Theme.radius)
            fill: bubble.needsAttention ? Theme.red : bubbleArea.containsMouse ? Qt.tint(Theme.base, Theme.peachHover) : Theme.base
            HoverHandler {
                id: bubbleHover
            }

            BarText {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 6 - height / 2
                text: "\uf078"
                font.pixelSize: 8
            }

            MouseArea {
                id: bubbleArea
                anchors.fill: parent
                hoverEnabled: true
                onClicked: overflow.visible = true
            }
        }
    }

    Popup {
        id: overflow

        // Ícono cuyo menú se muestra en lugar de la grilla
        property SystemTrayItem menuItem: null

        target: root
        padding: 0
        framed: false
        anchor.margins.bottom: 3
        grabFocus: true
        onVisibleChanged: {
            if (!visible)
                menuItem = null;
        }

        LiquidPanel {
            // Termina antes de las esquinas redondeadas de la bandeja
            grip: root.width - Theme.radius

            Loader {
                sourceComponent: overflow.menuItem ? overflowMenu : overflowGrid
            }
        }

        Component {
            id: overflowGrid

            Grid {
                columns: 3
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

    Repeater {
        model: root.pinned

        TrayIcon {
            required property SystemTrayItem modelData

            anchors.verticalCenter: parent.verticalCenter
            item: modelData
            draggable: true
            // El tooltip va debajo de la gota para no taparse con ella
            tooltipOffset: bubble.visible ? bubble.height : 0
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
