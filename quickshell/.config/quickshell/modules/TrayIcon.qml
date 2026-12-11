import QtQuick
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.components
import qs.services

// Clic: activa. Clic derecho: menú de la app, con la opción de fijar el ícono.
// Dentro del desplegable el menú lo muestra el contenedor: un popup anidado en
// otro queda trabado al cerrarse con un clic afuera
Rectangle {
    id: root

    required property SystemTrayItem item
    property bool externalMenu: false
    // Se puede arrastrar horizontalmente para cambiar su lugar en la barra
    property bool draggable: false
    // Baja el tooltip esta cantidad de píxeles
    property int tooltipOffset: 0

    signal menuRequested
    signal dragFinished(real distance)

    width: 18
    height: 18
    radius: Theme.radius
    color: item.status === Status.NeedsAttention ? Theme.red : "transparent"

    z: dragHandler.active ? 1 : 0
    opacity: dragHandler.active ? 0.7 : 1
    transform: Translate {
        x: dragHandler.active ? dragHandler.translation.x : 0
    }

    IconImage {
        anchors.fill: parent
        source: root.item.icon
    }

    DragHandler {
        id: dragHandler

        // Al soltar, `translation` ya vuelve a 0: se guarda el último recorrido
        property real travel: 0

        enabled: root.draggable
        target: null
        yAxis.enabled: false
        onTranslationChanged: {
            if (active)
                travel = translation.x;
        }
        onActiveChanged: {
            if (active)
                travel = 0;
            else
                root.dragFinished(travel);
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton || (mouse.button === Qt.LeftButton && root.item.onlyMenu))
                root.externalMenu ? root.menuRequested() : menu.open();
            else if (mouse.button === Qt.MiddleButton)
                root.item.secondaryActivate();
            else
                root.item.activate();
        }
        onWheel: wheel => root.item.scroll(wheel.angleDelta.y, false)
    }

    Popup {
        target: root
        anchor.margins.bottom: -root.tooltipOffset
        visible: mouseArea.containsMouse && !menu.visible && tooltipText.text !== ""

        BarText {
            id: tooltipText
            text: [root.item.tooltipTitle || root.item.title, root.item.tooltipDescription].filter(part => part).join("\n")
        }
    }

    TrayMenu {
        id: menu
        target: root
        item: root.item
    }
}
