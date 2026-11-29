import QtQuick

Item {
    id: rp
    property color tone: "#ffffff"
    property real radius: 12
    property real cx: 0
    property real cy: 0
    property real r: 0
    readonly property real maxR: Math.sqrt(width * width + height * height)

    anchors.fill: parent
    enabled: false

    function burst(x, y) {
        if (!Config.fxCfg.ripple) return
        cx = x
        cy = y
        anim.restart()
    }

    NumberAnimation { id: anim; target: rp; property: "r"; from: 0; to: rp.maxR; duration: Config.ms(560); easing.type: Easing.OutCubic }

    RoundClip {
        anchors.fill: parent
        radius: rp.radius
        active: visible
        visible: anim.running

        Rectangle {
            x: rp.cx - rp.r
            y: rp.cy - rp.r
            width: rp.r * 2
            height: rp.r * 2
            radius: rp.r
            color: rp.tone
            opacity: 0.26 * (1 - rp.r / rp.maxR)
        }
    }
}
