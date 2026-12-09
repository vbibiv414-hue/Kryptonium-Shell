import QtQuick
import Quickshell

Item {
    id: w
    SystemClock { id: clk; precision: SystemClock.Minutes }
    WShape { slot: "clock"; anchors.fill: parent; kind: "cookie"; lobes: 12; amp: 0.06; color: WTheme.surface }
    readonly property real s: Math.min(width, height)
    Column {
        anchors.centerIn: parent
        spacing: -w.s * 0.06
        Text { anchors.horizontalCenter: parent.horizontalCenter; font.family: Config.fontFamily; text: Qt.formatTime(clk.date, Config.hourFmt); color: WTheme.text; font.pixelSize: w.s * 0.34; font.bold: true }
        Text { anchors.horizontalCenter: parent.horizontalCenter; font.family: Config.fontFamily; text: Qt.formatTime(clk.date, "mm"); color: WTheme.fill; font.pixelSize: w.s * 0.34; font.bold: true }
    }
    Rectangle {
        readonly property real a: (clk.date.getMinutes() / 60) * Math.PI * 2 - Math.PI / 2
        width: w.s * 0.07; height: width; radius: width / 2; color: WTheme.fill
        x: w.width / 2 + Math.cos(a) * w.width * 0.37 - width / 2
        y: w.height / 2 + Math.sin(a) * w.height * 0.37 - height / 2
    }
}
