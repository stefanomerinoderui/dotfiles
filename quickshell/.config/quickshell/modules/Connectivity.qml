import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Networking
import qs.components
import qs.services

// Estado de red y Bluetooth. Clic: panel de control
Pill {
    id: root

    property string address: ""
    property string gateway: ""
    readonly property NetworkDevice device: Networking.devices.values.find(candidate => candidate.connected) ?? null
    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter

    function networkLabel() {
        if (!device) {
            const linked = Networking.devices.values.find(candidate => candidate.type === DeviceType.Wired && candidate.hasLink);
            return linked ? `${linked.name} (No IP) \u{f0200}` : " Disconnected";
        }
        if (device.type !== DeviceType.Wifi)
            return "\u{f0200} Wired";
        const network = device.networks.values.find(candidate => candidate.connected);
        return `\u{f05a9} ${Math.round((network?.signalStrength ?? 0) * 100)}%`;
    }

    function bluetoothIcon() {
        if (!adapter?.enabled)
            return "\u{f00b2}";
        return adapter.devices.values.some(candidate => candidate.connected) ? "\u{f00b1}" : "\u{f00af}";
    }

    function wifiSummary() {
        if (!Networking.wifiEnabled)
            return "Apagado";
        const wifi = Networking.devices.values.find(candidate => candidate.type === DeviceType.Wifi);
        return wifi?.networks.values.find(candidate => candidate.connected)?.name ?? "Sin conexión";
    }

    function bluetoothSummary() {
        if (!adapter?.enabled)
            return "Apagado";
        const connected = adapter.devices.values.filter(candidate => candidate.connected);
        if (connected.length > 1)
            return `${connected.length} dispositivos`;
        return connected[0]?.name ?? "Sin conexión";
    }

    function openEditor(command) {
        Quickshell.execDetached([command]);
        panel.visible = false;
    }

    function details() {
        return device ? `${device.name}: ${address || "No IP"} · via ${gateway || "?"}` : "Sin conexión";
    }

    function refresh() {
        if (device)
            addressQuery.running = true;
    }

    spacing: 8
    // Sin tooltip con el panel abierto: sería otro popup sobre el que toma el foco
    tooltip: panel.visible ? "" : details()
    onDeviceChanged: {
        address = "";
        gateway = "";
        // Diferido: el comando de la consulta todavía apunta a la interfaz anterior
        Qt.callLater(refresh);
    }
    onHoveredChanged: {
        if (hovered)
            refresh();
    }
    onClicked: mouse => {
        if (mouse.button === Qt.LeftButton) {
            refresh();
            panel.visible = !panel.visible;
        }
    }

    Process {
        id: addressQuery
        command: ["sh", "-c", 'ip -4 -o addr show dev "$1" | awk "{print \\$4; exit}"; ip -4 route show default dev "$1" | awk "{print \\$3; exit}"', "sh", root.device?.name ?? ""]
        stdout: StdioCollector {
            onStreamFinished: {
                const [address, gateway] = text.split("\n");
                root.address = address ?? "";
                root.gateway = gateway ?? "";
            }
        }
    }

    BarText {
        height: parent.height
        color: root.device ? Theme.green : Theme.red
        text: root.networkLabel()
    }

    BarText {
        height: parent.height
        visible: root.adapter !== null
        color: root.adapter?.enabled ? Theme.blue : Theme.surface
        text: root.bluetoothIcon()
    }

    Popup {
        id: panel

        // Submenú abierto: "" (botones), "wifi" o "bluetooth"
        property string page: ""

        target: root
        padding: 12
        grabFocus: true
        onVisibleChanged: {
            if (!visible)
                page = "";
        }

        // Un solo popup que cambia de contenido: los popups anidados se traban
        Loader {
            sourceComponent: panel.page === "wifi" ? wifiPage : panel.page === "bluetooth" ? bluetoothPage : mainPage
        }

        Component {
            id: mainPage

            Column {
                width: 320
                spacing: 8

                Row {
                    spacing: 8

                    QuickTile {
                        visible: Networking.devices.values.some(candidate => candidate.type === DeviceType.Wifi)
                        width: 156
                        icon: Networking.wifiEnabled ? "\u{f05a9}" : "\u{f05aa}"
                        title: "Wi-Fi"
                        subtitle: root.wifiSummary()
                        checked: Networking.wifiEnabled
                        onToggled: Networking.wifiEnabled = !Networking.wifiEnabled
                        onOpened: panel.page = "wifi"
                    }

                    QuickTile {
                        visible: root.adapter !== null
                        width: 156
                        icon: root.bluetoothIcon()
                        title: "Bluetooth"
                        subtitle: root.bluetoothSummary()
                        checked: root.adapter?.enabled ?? false
                        onToggled: root.adapter.enabled = !root.adapter.enabled
                        onOpened: panel.page = "bluetooth"
                    }
                }

                BarText {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: root.details()
                    color: Theme.subtext
                    font.pixelSize: 11
                    elide: Text.ElideRight
                }
            }
        }

        Component {
            id: wifiPage

            WifiSection {
                width: 320
                onBack: panel.page = ""
                onEditRequested: root.openEditor("nm-connection-editor")
            }
        }

        Component {
            id: bluetoothPage

            BluetoothSection {
                width: 320
                onBack: panel.page = ""
                onEditRequested: root.openEditor("blueman-manager")
            }
        }
    }
}
