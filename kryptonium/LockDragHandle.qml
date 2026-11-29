import QtQuick

Item {
    id: h
    required property var host
    property string key: ""
    property Item item: null
    property bool centered: false
    visible: host.editing
    z: 1000

    Rectangle {
        anchors.fill: parent
        radius: 14
        color: host.liveId === h.key ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.05)
        border.width: 2
        border.color: host.acc
        Rectangle {
            x: parent.width / 2 - 1; y: -34
            width: 2; height: 34
            color: host.acc
        }
        Rectangle {
            x: parent.width / 2 - 14; y: -48
            width: 28; height: 28; radius: 14
            color: host.liveRotId === h.key ? "white" : host.acc
            Text { anchors.centerIn: parent; text: "\uf01e"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13; color: Config.s2 }
        }
        Rectangle {
            x: 8; y: -10
            width: tag.implicitWidth + 12; height: 20; radius: 10
            color: host.acc
            Text { id: tag; anchors.centerIn: parent; text: h.key; color: Config.s2; font.pixelSize: 11; font.bold: true }
        }
    }
}
