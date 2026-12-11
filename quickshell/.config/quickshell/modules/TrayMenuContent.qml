import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.components
import qs.services

// Entradas del menú de un ícono (el nativo de Qt no permite el estilo redondeado)
Column {
    id: root

    required property SystemTrayItem item
    // Submenús abiertos; se muestra el último
    property var stack: []

    // Botón para volver a la grilla de íconos ocultos
    property bool showBack: false

    signal done
    signal back

    spacing: 2

    Row {
        // Con el botón de volver, ambos se reparten el ancho del menú por igual
        readonly property real buttonWidth: root.showBack ? (240 - spacing) / 2 : 240

        visible: root.stack.length === 0
        spacing: 4

        MenuButton {
            visible: root.showBack
            width: parent.buttonWidth
            text: "\uf062"
            onClicked: root.back()
        }

        MenuButton {
            width: parent.buttonWidth
            text: TrayPins.isPinned(root.item) ? "Quitar de la barra" : "Fijar"
            onClicked: {
                // Cerrar antes: al cambiar de lugar, este ícono se destruye
                const item = root.item;
                root.done();
                TrayPins.toggle(item);
            }
        }
    }

    MenuRow {
        visible: root.stack.length === 0 && root.item.hasMenu
        separator: true
    }

    MenuRow {
        visible: root.stack.length > 0
        label: "‹ Volver"
        onActivated: root.stack = root.stack.slice(0, -1)
    }

    // Un nivel por menú abierto, aunque solo se ve el último: si se suelta el
    // menú padre, Quickshell destruye sus entradas y el submenú queda vacío
    Repeater {
        // ScriptModel conserva los niveles ya abiertos al entrar a un submenú
        model: ScriptModel {
            values: [root.item.menu, ...root.stack]
        }

        Column {
            id: level

            required property QsMenuHandle modelData
            required property int index

            visible: index === root.stack.length
            spacing: root.spacing

            QsMenuOpener {
                id: opener
                menu: level.modelData
            }

            Repeater {
                model: opener.children

                MenuRow {
                    required property QsMenuEntry modelData

                    separator: modelData.isSeparator
                    enabled: modelData.enabled
                    icon: modelData.icon
                    label: (modelData.checkState === Qt.Checked ? "✓ " : "") + modelData.text + (modelData.hasChildren ? " ›" : "")
                    onActivated: {
                        if (modelData.hasChildren) {
                            root.stack = root.stack.concat([modelData]);
                        } else {
                            modelData.triggered();
                            root.done();
                        }
                    }
                }
            }
        }
    }
}
