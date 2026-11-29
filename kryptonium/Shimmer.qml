import QtQuick

Item {
    id: sh
    property bool open: false
    property color tone: "#ffffff"
    property real radius: 16
    property real t: 0

    anchors.fill: parent
    enabled: false
    z: 50

    onOpenChanged: if (open && Config.fxCfg.shimmer) sweep.restart()

    NumberAnimation { id: sweep; target: sh; property: "t"; from: 0; to: 1; duration: Config.ms(1100); easing.type: Easing.InOutCubic }

    RoundClip {
        anchors.fill: parent
        radius: sh.radius
        active: visible
        visible: sh.t > 0 && sh.t < 1

        Rectangle {
            anchors.fill: parent
            radius: sh.radius
            color: "transparent"
            border.width: 2
            border.color: Qt.rgba(sh.tone.r, sh.tone.g, sh.tone.b, 0.6 * Math.sin(sh.t * Math.PI))
        }

        Rectangle {
            width: sh.width * 0.24
            height: sh.height * 2.4
            y: -sh.height * 0.7
            x: -width + (sh.width + width * 2) * sh.t
            rotation: 18
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Qt.rgba(sh.tone.r, sh.tone.g, sh.tone.b, 0.0) }
                GradientStop { position: 0.5; color: Qt.rgba(sh.tone.r, sh.tone.g, sh.tone.b, 0.2) }
                GradientStop { position: 1.0; color: Qt.rgba(sh.tone.r, sh.tone.g, sh.tone.b, 0.0) }
            }
        }
    }
}
