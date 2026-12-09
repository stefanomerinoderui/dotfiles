import QtQuick
import QtQuick.Controls
import qs.components

Column {
    id: root

    required property int month
    required property int year
    required property var locale
    required property date today

    BarText {
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.locale.standaloneMonthName(root.month)
        color: "#ffead3"
        font.pixelSize: 11
    }

    Row {
        Column {
            DayOfWeekRow {
                width: grid.width
                locale: root.locale
                delegate: BarText {
                    required property string shortName

                    text: shortName.slice(0, 2)
                    color: "#ffcc66"
                    font.pixelSize: 11
                    horizontalAlignment: Text.AlignHCenter
                }
            }

            MonthGrid {
                id: grid
                width: 154
                month: root.month
                year: root.year
                locale: root.locale
                delegate: BarText {
                    required property var model
                    readonly property bool isToday: model.date.toISOString().slice(0, 10) === Qt.formatDate(root.today, "yyyy-MM-dd")

                    text: model.day
                    opacity: model.month === grid.month ? 1 : 0
                    color: isToday ? "#ff6699" : "#ecc6d9"
                    font.pixelSize: 11
                    font.underline: isToday
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }

        Column {
            // Alinea las semanas con las filas de días
            topPadding: grid.y

            WeekNumberColumn {
                height: grid.height
                month: root.month
                year: root.year
                locale: root.locale
                delegate: BarText {
                    required property int weekNumber

                    text: "W" + weekNumber
                    color: "#99ffdd"
                    font.pixelSize: 11
                }
            }
        }
    }
}
