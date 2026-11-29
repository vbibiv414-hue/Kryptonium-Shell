import QtQuick

Item {
    id: r
    property real value: 0
    property string label: ""
    property string caption: ""
    property color ringColor: Config.accent
    property real lineWidth: 8
    implicitWidth: 80; implicitHeight: 80

    Canvas {
        renderTarget: Canvas.FramebufferObject
        id: cv
        anchors.fill: parent
        antialiasing: true
        property real v: r.value
        Behavior on v { SpringAnim { token: "spatialSlow" } }
        onVChanged: requestPaint()
        onWidthChanged: requestPaint()
        Connections { target: r; function onRingColorChanged() { cv.requestPaint() } }
        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            const s = Math.min(width, height), c = s / 2, rad = c - r.lineWidth / 2 - 1
            ctx.lineWidth = r.lineWidth
            ctx.lineCap = "round"
            ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.09)
            ctx.beginPath(); ctx.arc(width / 2, height / 2, rad, 0, Math.PI * 2); ctx.stroke()
            ctx.strokeStyle = r.ringColor
            ctx.beginPath()
            const a0 = -Math.PI / 2
            ctx.arc(width / 2, height / 2, rad, a0, a0 + Math.PI * 2 * Math.max(0.001, Math.min(1, v / 100)))
            ctx.stroke()
        }
    }
    Column {
        anchors.centerIn: parent
        spacing: 0
        Text { anchors.horizontalCenter: parent.horizontalCenter; font.family: Config.fontFamily; text: r.label; color: "white"; font.pixelSize: Math.max(11, r.width * 0.2); font.bold: true }
        Text { anchors.horizontalCenter: parent.horizontalCenter; visible: r.caption !== ""; font.family: Config.fontFamily; text: r.caption; color: "#9a9aa5"; font.pixelSize: Math.max(9, r.width * 0.13) }
    }
}
