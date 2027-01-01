import QtQuick
import QtQuick.Layouts

Rectangle {
    id: t
    property string icon
    property string label
    property bool on: false
    signal toggled(bool value)

    Layout.fillWidth: true
    Layout.preferredWidth: 1
    implicitHeight: 64
    radius: 12
    color: on ? Qt.alpha(Config.accent, 0.92) : (ma.containsMouse ? Config.cardS4 : Config.cardS3)
    border.width: 1
    border.color: "transparent"
    Behavior on color { ColorAnimation { duration: Config.ms(120) } }

    Column {
        anchors.centerIn: parent
        spacing: 5
        Ico {
            anchors.horizontalCenter: parent.horizontalCenter
            name: t.icon
            color: t.on ? Config.s2 : (Config.glassOn ? "#d4d4dc" : "#8f8f98")
            
            size: 18
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: t.label
            width: t.width - 10
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            color: t.on ? Config.s2 : (Config.glassOn ? "#e4e4ea" : "#a8a8b2")
            font.family: Config.fontFamily
            font.pixelSize: 12
            font.bold: t.on
        }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: t.toggled(!t.on)
    }
}
