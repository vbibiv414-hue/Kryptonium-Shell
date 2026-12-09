import QtQuick

Item {
    id: root
    property date now: new Date()
    property color acc: "#ffd7bd"
    property string nf: "JetBrainsMono Nerd Font"
    readonly property real secTotal: Math.floor(now.getTime() / 1000)

    ShapeBadge {
        anchors.fill: parent
        shape: "cookie12"
        fill: Qt.alpha(Config.s2, 0.94)
        NumberAnimation on spin { from: 0; to: 360; duration: 180000; loops: Animation.Infinite; running: root.visible }
    }

    Item {
        anchors.fill: parent
        rotation: root.secTotal * 6 - 90
        Behavior on rotation { SpringAnim { token: "spatialFast" } }
        Rectangle {
            x: parent.width / 2 + parent.width * 0.04
            y: parent.height / 2 - height / 2
            width: parent.width * 0.26
            height: Math.max(8, parent.height * 0.045)
            radius: height / 2
            color: Qt.alpha(root.acc, 0.42)
        }
    }

    Rectangle {
        x: parent.width * 0.12
        y: parent.height * 0.52
        width: parent.width * 0.06
        height: width
        radius: width / 2
        color: Qt.alpha("white", 0.18)
    }

    Column {
        anchors.centerIn: parent
        spacing: -root.height * 0.04
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(root.now, Config.hourFmt)
            color: root.acc
            font.family: Config.fontFamily
            font.bold: true
            font.pixelSize: Math.round(root.height * 0.32)
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(root.now, "mm")
            color: "white"
            font.family: Config.fontFamily
            font.bold: true
            font.pixelSize: Math.round(root.height * 0.32)
        }
    }
}
