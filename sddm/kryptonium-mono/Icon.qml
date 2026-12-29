import QtQuick 2.15

Canvas {
    id: c
    property string name: ""
    property color color: "white"
    property real size: 24
    width: size
    height: size
    onNameChanged: requestPaint()
    onColorChanged: requestPaint()
    onSizeChanged: requestPaint()
    onPaint: {
        var ctx = getContext("2d")
        var s = size
        ctx.reset()
        ctx.lineWidth = s * 0.09
        ctx.lineCap = "round"
        ctx.lineJoin = "round"
        ctx.strokeStyle = color
        ctx.fillStyle = color
        ctx.beginPath()
        if (name === "lock") {
            ctx.rect(s * 0.24, s * 0.46, s * 0.52, s * 0.38)
            ctx.moveTo(s * 0.34, s * 0.46)
            ctx.lineTo(s * 0.34, s * 0.34)
            ctx.arc(s * 0.5, s * 0.34, s * 0.16, Math.PI, 0)
            ctx.lineTo(s * 0.66, s * 0.46)
            ctx.stroke()
        } else if (name === "arrow") {
            ctx.moveTo(s * 0.38, s * 0.24)
            ctx.lineTo(s * 0.66, s * 0.5)
            ctx.lineTo(s * 0.38, s * 0.76)
            ctx.stroke()
        } else if (name === "user") {
            ctx.arc(s * 0.5, s * 0.34, s * 0.16, 0, Math.PI * 2)
            ctx.moveTo(s * 0.2, s * 0.84)
            ctx.arc(s * 0.5, s * 0.84, s * 0.3, Math.PI, 0)
            ctx.stroke()
        } else if (name === "session") {
            ctx.rect(s * 0.16, s * 0.22, s * 0.68, s * 0.46)
            ctx.moveTo(s * 0.5, s * 0.68)
            ctx.lineTo(s * 0.5, s * 0.8)
            ctx.moveTo(s * 0.34, s * 0.8)
            ctx.lineTo(s * 0.66, s * 0.8)
            ctx.stroke()
        } else if (name === "power") {
            ctx.arc(s * 0.5, s * 0.52, s * 0.3, -Math.PI * 0.32, Math.PI * 1.32, false)
            ctx.moveTo(s * 0.5, s * 0.14)
            ctx.lineTo(s * 0.5, s * 0.46)
            ctx.stroke()
        } else if (name === "suspend") {
            ctx.arc(s * 0.5, s * 0.5, s * 0.32, Math.PI * 0.35, Math.PI * 1.65, false)
            ctx.arc(s * 0.62, s * 0.42, s * 0.28, Math.PI * 1.55, Math.PI * 0.4, true)
            ctx.stroke()
        } else if (name === "reboot") {
            ctx.arc(s * 0.5, s * 0.5, s * 0.3, -Math.PI * 0.25, Math.PI * 1.45, false)
            ctx.moveTo(s * 0.6, s * 0.14)
            ctx.lineTo(s * 0.74, s * 0.26)
            ctx.lineTo(s * 0.58, s * 0.34)
            ctx.stroke()
        } else if (name === "sun") {
            ctx.arc(s * 0.5, s * 0.5, s * 0.17, 0, Math.PI * 2)
            for (var i = 0; i < 8; i++) {
                var a = i * Math.PI / 4
                ctx.moveTo(s * 0.5 + Math.cos(a) * s * 0.28, s * 0.5 + Math.sin(a) * s * 0.28)
                ctx.lineTo(s * 0.5 + Math.cos(a) * s * 0.38, s * 0.5 + Math.sin(a) * s * 0.38)
            }
            ctx.stroke()
        } else if (name === "moon") {
            ctx.arc(s * 0.5, s * 0.5, s * 0.3, Math.PI * 0.2, Math.PI * 1.8, false)
            ctx.arc(s * 0.64, s * 0.4, s * 0.24, Math.PI * 1.65, Math.PI * 0.3, true)
            ctx.stroke()
        } else if (name === "contrast") {
            ctx.arc(s * 0.5, s * 0.5, s * 0.3, 0, Math.PI * 2)
            ctx.stroke()
            ctx.beginPath()
            ctx.arc(s * 0.5, s * 0.5, s * 0.3, -Math.PI / 2, Math.PI / 2, false)
            ctx.closePath()
            ctx.fill()
        } else if (name === "caps") {
            ctx.moveTo(s * 0.5, s * 0.16)
            ctx.lineTo(s * 0.82, s * 0.5)
            ctx.lineTo(s * 0.64, s * 0.5)
            ctx.lineTo(s * 0.64, s * 0.84)
            ctx.lineTo(s * 0.36, s * 0.84)
            ctx.lineTo(s * 0.36, s * 0.5)
            ctx.lineTo(s * 0.18, s * 0.5)
            ctx.closePath()
            ctx.stroke()
        }
    }
}
