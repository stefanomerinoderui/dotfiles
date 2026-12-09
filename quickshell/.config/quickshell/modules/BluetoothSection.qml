import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs.components

// Submenú de Bluetooth: conectar o desconectar, olvidar y emparejar dispositivos
Column {
    id: root

    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter

    signal back
    signal editRequested

    function describe(device) {
        let state = device.connected ? "Conectado" : "Emparejado";
        if (device.state === BluetoothDeviceState.Connecting)
            state = "Conectando…";
        else if (device.state === BluetoothDeviceState.Disconnecting)
            state = "Desconectando…";
        return device.batteryAvailable ? `${state} · ${Math.round(device.battery * 100)}%` : state;
    }

    spacing: 4

    SubmenuHeader {
        width: parent.width
        title: root.adapter?.state === BluetoothAdapterState.Blocked ? "Bluetooth (bloqueado)" : "Bluetooth"
        checked: root.adapter?.enabled ?? false
        switchEnabled: root.adapter?.state !== BluetoothAdapterState.Blocked
        onBack: root.back()
        onToggled: root.adapter.enabled = !root.adapter.enabled
    }

    ListView {
        width: parent.width
        height: Math.min(contentHeight, 284)
        visible: root.adapter?.enabled ?? false
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds

        model: ScriptModel {
            values: (root.adapter?.devices.values ?? []).filter(device => device.paired || device.connected).sort((a, b) => b.connected - a.connected || a.name.localeCompare(b.name))
        }

        delegate: ConnectionRow {
            required property BluetoothDevice modelData

            width: ListView.view.width
            title: modelData.name
            subtitle: root.describe(modelData)
            connected: modelData.connected
            forgettable: true
            onActivated: modelData.connected ? modelData.disconnect() : modelData.connect()
            onForgotten: modelData.forget()
        }
    }

    MenuRow {
        width: parent.width
        label: "Emparejar y editar dispositivos…"
        onActivated: root.editRequested()
    }
}
