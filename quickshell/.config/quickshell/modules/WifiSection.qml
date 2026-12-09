import QtQuick
import Quickshell
import Quickshell.Networking
import qs.components
import qs.services

// Submenú de Wi-Fi: elegir red (clic en la conectada: desconectar), olvidar y editar
Column {
    id: root

    readonly property WifiDevice device: Networking.devices.values.find(candidate => candidate.type === DeviceType.Wifi) ?? null
    // Red que espera contraseña y última a la que se intentó conectar
    property WifiNetwork pending: null
    property WifiNetwork attempted: null

    signal back
    signal editRequested

    function needsPassword(network) {
        return [WifiSecurityType.WpaPsk, WifiSecurityType.Wpa2Psk, WifiSecurityType.Sae].includes(network.security);
    }

    function isOpen(network) {
        return [WifiSecurityType.Open, WifiSecurityType.Owe].includes(network.security);
    }

    function select(network) {
        pending = null;
        if (network.connected) {
            network.disconnect();
        } else if (network.known || isOpen(network)) {
            attempted = network;
            network.connect();
        } else if (needsPassword(network)) {
            pending = network;
        } else {
            // Redes empresariales (802.1X): requieren más datos que una contraseña
            Quickshell.execDetached(["nm-connection-editor"]);
        }
    }

    function describe(network) {
        let state = network.connected ? "Conectada" : network.known ? "Guardada" : isOpen(network) ? "Abierta" : "Protegida";
        if (network.stateChanging)
            state = "Cambiando…";
        return `${state} · ${Math.round(network.signalStrength * 100)}%`;
    }

    spacing: 4

    // La búsqueda de redes solo corre mientras el submenú está abierto
    Binding {
        when: root.device !== null && Networking.wifiEnabled
        target: root.device
        property: "scannerEnabled"
        value: true
    }

    Component.onDestruction: {
        if (device)
            device.scannerEnabled = false;
    }

    Connections {
        target: root.attempted

        function onConnectionFailed(reason) {
            console.warn("Wi-Fi: no se pudo conectar a", root.attempted.name, ConnectionFailReason.toString(reason));
            if (reason === ConnectionFailReason.NoSecrets && root.needsPassword(root.attempted))
                root.pending = root.attempted;
        }
    }

    SubmenuHeader {
        width: parent.width
        title: "Wi-Fi"
        checked: Networking.wifiEnabled
        switchEnabled: Networking.wifiHardwareEnabled
        onBack: root.back()
        onToggled: Networking.wifiEnabled = !Networking.wifiEnabled
    }

    ListView {
        width: parent.width
        height: Math.min(contentHeight, 284)
        visible: Networking.wifiEnabled
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds

        model: ScriptModel {
            values: [...(root.device?.networks.values ?? [])].sort((a, b) => b.connected - a.connected || b.known - a.known || b.signalStrength - a.signalStrength)
        }

        delegate: ConnectionRow {
            required property WifiNetwork modelData

            width: ListView.view.width
            title: modelData.name
            subtitle: root.describe(modelData)
            connected: modelData.connected
            forgettable: modelData.known
            onActivated: root.select(modelData)
            onForgotten: modelData.forget()
        }
    }

    Rectangle {
        width: parent.width
        height: 28
        visible: root.pending !== null
        radius: Theme.radius
        color: Theme.surface
        onVisibleChanged: {
            password.clear();
            if (visible)
                password.forceActiveFocus();
        }

        BarText {
            anchors.fill: parent
            anchors.leftMargin: 12
            visible: password.text === ""
            text: `Contraseña de ${root.pending?.name ?? ""}`
            color: Theme.subtext
            elide: Text.ElideRight
        }

        TextInput {
            id: password
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            clip: true
            echoMode: TextInput.Password
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            verticalAlignment: TextInput.AlignVCenter
            onAccepted: {
                root.attempted = root.pending;
                root.pending.connectWithPsk(text);
                root.pending = null;
            }
        }
    }

    MenuRow {
        width: parent.width
        label: "Editar conexiones…"
        onActivated: root.editRequested()
    }
}
