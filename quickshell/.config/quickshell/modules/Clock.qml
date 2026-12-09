import QtQuick
import Quickshell
import qs.components
import qs.services

// Clic: formato largo. Al pasar el mouse: calendario (clic derecho: mes/año, rueda: desplaza)
Pill {
    id: root

    property bool longFormat: false
    property bool yearMode: true
    // Meses o años desplazados respecto de hoy, según el modo
    property int shift: 0
    readonly property date shownMonth: new Date(clock.date.getFullYear() + (yearMode ? shift : 0), clock.date.getMonth() + (yearMode ? 0 : shift), 1)
    readonly property var locale: Qt.locale(Settings.locale)

    function format(pattern) {
        return locale.toString(clock.date, pattern);
    }

    onClicked: mouse => {
        if (mouse.button === Qt.RightButton) {
            yearMode = !yearMode;
            shift = 0;
        } else {
            longFormat = !longFormat;
        }
    }
    onScrolled: direction => shift += direction
    onHoveredChanged: {
        if (!hovered)
            shift = 0;
    }

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }

    BarText {
        height: parent.height
        color: Theme.yellow
        font.pixelSize: 12
        text: root.longFormat ? " " + root.format("dddd, MMMM dd, yyyy (HH:mm)") : " " + root.format("HH:mm:ss ddd dd/MM MMM")
    }

    Popup {
        target: root
        visible: root.hovered

        Column {
            spacing: 8

            BarText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.shownMonth.getFullYear()
                color: "#ffead3"
            }

            Grid {
                columns: root.yearMode ? 3 : 1
                spacing: 12

                Repeater {
                    model: root.yearMode ? 12 : 1

                    CalendarMonth {
                        required property int index

                        month: root.yearMode ? index : root.shownMonth.getMonth()
                        year: root.shownMonth.getFullYear()
                        locale: root.locale
                        today: clock.date
                    }
                }
            }
        }
    }
}
