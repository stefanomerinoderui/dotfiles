pragma Singleton
import Quickshell

// Equivalente a las opciones de waybar/config.jsonc
Singleton {
    readonly property var outputs: ["virtual-fallback-display", "DP-2", "eDP-1"]
    readonly property string locale: "es_AR"
    readonly property int titleMaxLength: 50
    readonly property int mediaMaxLength: 45
    readonly property int criticalTemperature: 80
    // Nombre del sensor en /sys/class/hwmon (el índice hwmonN cambia entre arranques)
    readonly property string temperatureSensor: "coretemp"

    readonly property string barSink: "Auricular"
    readonly property int visibleSinks: 3
    readonly property var sinks: [
        {
            label: "Escritorio",
            name: "sink_escritorio"
        },
        {
            label: "Llamadas",
            name: "sink_llamadas"
        },
        {
            label: "Juegos",
            name: "sink_juegos"
        },
        {
            label: "Auricular",
            name: "alsa_output.usb-Sony_Interactive_Entertainment_Wireless_Stereo_Headset-00.analog-stereo"
        },
        {
            label: "Monitor",
            name: "alsa_output.pci-0000_01_00.1.hdmi-stereo"
        }
    ]

    readonly property var ignoredMicApps: ["OBS", "source_mic_escritorio_input", "source_mic_obs_input"]
    readonly property var ignoredScreenshareApps: ["obs"]
}
