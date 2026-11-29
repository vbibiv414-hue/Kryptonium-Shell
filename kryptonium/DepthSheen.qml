import QtQuick

Item {
    id: sh
    anchors.fill: parent
    readonly property real r: parent && parent.radius !== undefined ? parent.radius : 0
    readonly property real inset: Math.min(r * 0.7, width / 2)
    visible: Config.depthFx

    Rectangle {
        anchors.fill: parent
        radius: sh.r
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.055)
    }
    Rectangle {
        x: sh.inset
        y: 0
        width: Math.max(0, parent.width - sh.inset * 2)
        height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "#00ffffff" }
            GradientStop { position: 0.5; color: "#2effffff" }
            GradientStop { position: 1; color: "#00ffffff" }
        }
    }
    Rectangle {
        x: sh.inset
        y: parent.height - 1
        width: Math.max(0, parent.width - sh.inset * 2)
        height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "#00000000" }
            GradientStop { position: 0.5; color: "#40000000" }
            GradientStop { position: 1; color: "#00000000" }
        }
    }
}
