import QtQuick

Item {
    id: b
    property string glyph: ""
    property string label: ""
    property real size: 40
    property real glyphSize: 14
    property color tint: "white"
    property bool fill: false
    signal clicked()

    width: label !== "" ? size + lab.implicitWidth + 2 : size
    height: size

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: ma.pressed ? Qt.alpha(Config.accent, 0.4) : ma.containsMouse ? Qt.alpha(Config.accent, 0.28) : b.fill ? "#1c1c1f" : "transparent"
        scale: ma.pressed ? 0.9 : ma.containsMouse ? 1.12 : 1
        Behavior on color { ColorAnimation { duration: Config.ms(140) } }
        Behavior on scale { SpringAnim { token: "spatialFast" } }

        Row {
            anchors.centerIn: parent
            spacing: 6
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: b.glyph
                color: ma.containsMouse ? Config.accent : b.tint
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: b.glyphSize
            }
            Text {
                id: lab
                visible: b.label !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: b.label
                color: "white"
                font.family: Config.fontFamily
                font.pixelSize: 12
                font.bold: true
            }
        }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: b.clicked()
    }
}
