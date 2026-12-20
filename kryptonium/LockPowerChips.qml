import QtQuick

Row {
    id: root
    property color acc: "#ffd7bd"
    property string nf: "JetBrainsMono Nerd Font"
    property string tempText: ""
    signal run(var cmd)
    spacing: 6

    Rectangle {
        height: 36
        width: chips.width + 12
        radius: 18
        color: Qt.alpha(Config.s2, 0.94)
        Row {
            id: chips
            anchors.centerIn: parent
            spacing: 4
            Repeater {
                model: [
                    { l: "Sleep", i: "", c: Compositor.powerCmd("suspend"), r: false },
                    { l: "Reboot", i: "", c: Compositor.powerCmd("reboot"), r: true },
                    { l: "Shutdown", i: "", c: Compositor.powerCmd("poweroff"), r: true }
                ]
                Rectangle {
                    id: chip
                    required property var modelData
                    height: 26
                    width: cr.width + 22
                    radius: 13
                    color: ma.containsMouse ? (modelData.r ? "#5a2a30" : Config.s5) : (modelData.r ? "#3d1f24" : Config.s4)
                    scale: ma.pressed ? 0.92 : 1
                    Behavior on scale { SpringAnim { token: "spatialFast" } }
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Row {
                        id: cr
                        anchors.centerIn: parent
                        spacing: 6
                        Text { anchors.verticalCenter: parent.verticalCenter; text: chip.modelData.i; font.family: root.nf; font.pixelSize: 11; color: chip.modelData.r ? "#ff8f98" : "white" }
                        Text { anchors.verticalCenter: parent.verticalCenter; text: chip.modelData.l; font.family: Config.fontFamily; font.pixelSize: 11; color: chip.modelData.r ? "#ff8f98" : "white" }
                    }
                    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: root.run(chip.modelData.c) }
                }
            }
        }
    }

    Rectangle {
        height: 36
        width: tr.width + 24
        radius: 18
        color: Qt.alpha(Config.s2, 0.94)
        visible: root.tempText !== ""
        Row {
            id: tr
            anchors.centerIn: parent
            spacing: 6
            Text { anchors.verticalCenter: parent.verticalCenter; text: ""; font.family: root.nf; font.pixelSize: 12; color: root.acc }
            Text { anchors.verticalCenter: parent.verticalCenter; text: root.tempText; font.family: Config.fontFamily; font.pixelSize: 11; color: "white" }
        }
    }
}
