pragma Singleton
import QtQuick
import Quickshell

// Paleta Peach, igual que waybar/rofi. Los colores con alfa van en formato #AARRGGBB.
Singleton {
    readonly property color base: "#1e1e2e"
    readonly property color baseGlass: "#4f1e1e2e"
    readonly property color mantleGlass: "#1affffff"
    readonly property color borderGlass: "#61fab387"
    readonly property color peach: "#fab387"
    readonly property color peachSoft: "#21fab387"
    readonly property color peachHover: "#80fab387"
    readonly property color text: "#cdd6f4"
    readonly property color subtext: "#a6adc8"
    readonly property color surface: "#45475a"
    readonly property color blue: "#89b4fa"
    readonly property color green: "#a6e3a1"
    readonly property color yellow: "#f9e2af"
    readonly property color red: "#f38ba8"
    readonly property color outline: "#80000000"

    readonly property string fontFamily: "JetBrainsMono Nerd Font"
    readonly property int fontSize: 14
    readonly property int barHeight: 28
    readonly property int spacing: 2
    readonly property int radius: 8
    readonly property int popupRadius: 16
    // Duración en ms: cambios de color y presión; aparecer, moverse y redimensionar
    readonly property int animFast: 120
    readonly property int animNormal: 200
}
