import QtQuick
import Quickshell

Item {
    id: w
    SystemClock { id: clk; precision: SystemClock.Seconds }
    readonly property real s: Math.min(width, height)

    Rectangle {
        anchors.fill: parent
        radius: Math.min(26, w.s * 0.24)
        DepthSheen {}
        DepthShadow { level: 2 }
        color: Qt.alpha(Config.s1, Config.glassOn ? 0.5 : 0.94)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.06)
    }
    Column {
        anchors.centerIn: parent
        spacing: w.s * 0.02
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 0
            Text { text: Qt.formatTime(clk.date, Config.hourFmt); color: "white"; font.family: Config.fontFamily; font.bold: true; font.pixelSize: Math.round(w.height * 0.52) }
            Text {
                text: ":"
                color: Config.accent
                font.family: Config.fontFamily
                font.bold: true
                font.pixelSize: Math.round(w.height * 0.52)
                opacity: clk.date.getSeconds() % 2 === 0 ? 1 : 0.25
                Behavior on opacity { NumberAnimation { duration: 260 } }
            }
            Text { text: Qt.formatTime(clk.date, "mm"); color: "white"; font.family: Config.fontFamily; font.bold: true; font.pixelSize: Math.round(w.height * 0.52) }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(clk.date, "ddd, d MMM")
            color: Qt.rgba(1, 1, 1, 0.5)
            font.family: Config.fontFamily
            font.pixelSize: Math.max(10, Math.round(w.height * 0.13))
        }
    }
}
