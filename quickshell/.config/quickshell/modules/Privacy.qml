import QtQuick
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.components
import qs.services

// Indicadores de micrófono, captura de pantalla y ubicación en uso
Pill {
    id: root

    readonly property var captureStreams: Pipewire.nodes.values.filter(node => node.isStream)
    readonly property var micApps: appsUsing("Stream/Input/Audio", Settings.ignoredMicApps)
    readonly property var screenApps: appsUsing("Stream/Input/Video", Settings.ignoredScreenshareApps)

    property bool locationInUse: false

    function appsUsing(mediaClass, ignored) {
        return captureStreams.filter(node => {
            const properties = node.properties;
            // stream.monitor: medidores de nivel, no graban el micrófono
            if (properties["media.class"] !== mediaClass || properties["stream.monitor"] === "true")
                return false;
            return !ignored.includes(node.name) && !ignored.includes(properties["application.name"]);
        }).map(node => node.properties["application.name"] || node.name);
    }

    visible: micApps.length > 0 || screenApps.length > 0 || locationInUse
    framed: false
    fadesIn: true
    spacing: 4
    tooltip: [...micApps.map(app => `Micrófono: ${app}`), ...screenApps.map(app => `Pantalla: ${app}`), ...(locationInUse ? ["Ubicación en uso"] : [])].join("\n")

    // --auto-start=no: consultar no debe arrancar GeoClue
    Process {
        id: locationQuery
        command: ["busctl", "--system", "--auto-start=no", "get-property", "org.freedesktop.GeoClue2", "/org/freedesktop/GeoClue2/Manager", "org.freedesktop.GeoClue2.Manager", "InUse"]
        stdout: StdioCollector {
            onStreamFinished: root.locationInUse = text.trim() === "b true"
        }
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: locationQuery.running = true
    }

    PwObjectTracker {
        objects: root.captureStreams
    }

    BarText {
        height: parent.height
        visible: root.micApps.length > 0
        text: ""
        color: Theme.red
        font.pixelSize: 18
    }

    BarText {
        height: parent.height
        visible: root.screenApps.length > 0
        text: ""
        color: Theme.peach
        font.pixelSize: 18
    }

    BarText {
        height: parent.height
        visible: root.locationInUse
        text: "\uf124"
        color: Theme.blue
        font.pixelSize: 18
    }
}
