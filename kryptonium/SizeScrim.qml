import QtQuick

Rectangle {
    id: sc
    property real k: 1
    property string key: ""
    property bool open: false
    signal closed()
    function setK(v) { Config.setStyle(key, Math.round(Math.max(50, Math.min(200, v)))) }
    color: Qt.alpha(Config.s0, 0.9)
    opacity: open ? 1 : 0
    visible: opacity > 0.02
    Behavior on opacity { SpringAnim { token: "effectsFast" } }
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton
        onWheel: wheel => sc.setK(sc.k * 100 + (wheel.angleDelta.y > 0 ? 5 : -5))
    }
    Row {
        anchors.centerIn: parent
        spacing: 8
        Rectangle {
            width: 28
            height: 28
            radius: 14
            color: m1.containsMouse ? Config.s4 : Config.s3
            Text { anchors.centerIn: parent; text: "−"; color: "white"; font.pixelSize: 15 }
            MouseArea { id: m1; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: sc.setK(sc.k * 100 - 5) }
        }
        Text {
            height: 28
            width: 44
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: Math.round(sc.k * 100) + "%"
            color: "white"
            font.family: Config.fontFamily
            font.pixelSize: 13
            font.bold: true
        }
        Rectangle {
            width: 28
            height: 28
            radius: 14
            color: m2.containsMouse ? Config.s4 : Config.s3
            Text { anchors.centerIn: parent; text: "+"; color: "white"; font.pixelSize: 15 }
            MouseArea { id: m2; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: sc.setK(sc.k * 100 + 5) }
        }
        Rectangle {
            height: 28
            width: rt.implicitWidth + 20
            radius: 14
            color: m3.containsMouse ? Config.s4 : Config.s3
            Text { id: rt; anchors.centerIn: parent; text: "Reset"; color: "#c8c8d0"; font.family: Config.fontFamily; font.pixelSize: 12 }
            MouseArea { id: m3; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: sc.setK(100) }
        }
        Rectangle {
            height: 28
            width: dt.implicitWidth + 20
            radius: 14
            color: m4.containsMouse ? Qt.lighter(Config.accent, 1.15) : Config.accent
            Text { id: dt; anchors.centerIn: parent; text: "Done"; color: Config.s0; font.family: Config.fontFamily; font.pixelSize: 12; font.bold: true }
            MouseArea { id: m4; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: sc.closed() }
        }
    }
}
