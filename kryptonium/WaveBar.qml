import QtQuick

// Thanh tiến trình dạng sóng (phẳng dần khi gần 0% và 100%). wavy=false thì là đường thẳng.
Item {
    id: root
    property real value: 0.5
    property real thick: 4
    property color fill: "#ffffff"
    property color track: "#33ffffff"
    property bool wavy: true
    property bool run: true
    property real phase: 0
    implicitHeight: Math.max(Math.round(thick * 3), 14)

    NumberAnimation on phase {
        from: 0; to: Math.PI * 2; duration: 1300
        loops: Animation.Infinite
        running: root.wavy && root.run && root.visible && root.width > 0
    }
    onPhaseChanged: if (wavy) cv.requestPaint()
    onValueChanged: cv.requestPaint()
    onWavyChanged: cv.requestPaint()
    onThickChanged: cv.requestPaint()
    onFillChanged: cv.requestPaint()
    onTrackChanged: cv.requestPaint()
    onWidthChanged: cv.requestPaint()
    onHeightChanged: cv.requestPaint()

    Canvas {
        renderTarget: Canvas.FramebufferObject
        id: cv
        anchors.fill: parent
        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            const w = width, h = height, mid = h / 2, t = root.thick
            if (w < t * 2) return
            const v = Math.max(0, Math.min(1, root.value))
            const x0 = t / 2
            const x1 = w - t / 2
            const xe = x0 + v * (x1 - x0)
            ctx.lineCap = "round"
            ctx.lineJoin = "round"
            ctx.lineWidth = t
            if (xe + t * 1.2 < x1) {
                ctx.strokeStyle = root.track
                ctx.beginPath()
                ctx.moveTo(xe + t * 1.2, mid)
                ctx.lineTo(x1, mid)
                ctx.stroke()
            }
            ctx.strokeStyle = root.fill
            ctx.beginPath()
            const amp = root.wavy ? t * 0.85 * Math.min(1, v * 8, (1 - v) * 8) : 0
            const wl = Math.max(14, t * 5)
            for (let x = x0; x <= xe; x += 2) {
                const y = mid + amp * Math.sin((x / wl) * Math.PI * 2 - root.phase)
                if (x === x0) ctx.moveTo(x, y); else ctx.lineTo(x, y)
            }
            ctx.lineTo(xe, mid + amp * Math.sin((xe / wl) * Math.PI * 2 - root.phase))
            ctx.stroke()
        }
    }
}
