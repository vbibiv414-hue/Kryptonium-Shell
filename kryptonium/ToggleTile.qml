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
    color: on ? Qt.alpha(Config.accent, 0.18) : (ma.containsMouse ? Config.s4 : Config.s3)
    border.width: 1
    border.color: on ? Qt.alpha(Config.accent, 0.7) : "transparent"
    Behavior on color { ColorAnimation { duration: Config.ms(120) } }

    Column {
        anchors.centerIn: parent
        spacing: 5
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: t.icon
            color: t.on ? Config.accent : "#8f8f98"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 18
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: t.label
            width: t.width - 10
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            color: t.on ? "white" : "#a8a8b2"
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
