import QtQuick
import Qt5Compat.GraphicalEffects

Item {
    id: bl
    property bool open: false
    property real ox: width / 2
    property real oy: height / 2
    property color glow: "#ffffff"
    property real dim: 0.8
    property real p: open ? 1 : 0

    Behavior on p { SpringAnim { token: "spatialSlow" } }

    anchors.fill: parent
    visible: p > 0.001 && Config.fxCfg.bloom && !Config.sysBlur

    readonly property real far: Math.sqrt(width * width + height * height)
    readonly property real size: Math.max(40, far * 2.1 * p)

    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: bl.dim * Math.min(1, bl.p * 1.6)
    }

    RadialGradient {
        x: bl.ox - width / 2
        y: bl.oy - height / 2
        width: bl.size
        height: bl.size
        horizontalRadius: bl.size / 2
        verticalRadius: bl.size / 2
        opacity: Math.sin(bl.p * Math.PI) * 0.7 + 0.12 * bl.p
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(bl.glow.r, bl.glow.g, bl.glow.b, 0.34) }
            GradientStop { position: 0.45; color: Qt.rgba(bl.glow.r, bl.glow.g, bl.glow.b, 0.12) }
            GradientStop { position: 1.0; color: Qt.rgba(bl.glow.r, bl.glow.g, bl.glow.b, 0.0) }
        }
    }
}
