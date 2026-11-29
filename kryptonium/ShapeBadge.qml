import QtQuick
import "ShapeLib.js" as Lib

// Hình huy hiệu: đổi shape thì biến dạng mượt (morph) sang hình mới. shape = "default" thì vẽ hình tròn.
Item {
    id: root
    property string shape: "circle"
    property color fill: "#ffffff"
    property real spin: 0
    property real mt: 1
    property var rFrom: []
    property var rTo: []
    implicitWidth: 40
    implicitHeight: 40
    rotation: spin

    function cur() { return mt >= 1 ? rTo : Lib.lerp(rFrom, rTo, mt) }
    function setTarget() {
        const n = Lib.radial(shape === "default" ? "circle" : shape)
        if (rTo.length === 0) { rFrom = n; rTo = n; mt = 1 }
        else { rFrom = cur(); rTo = n; morph.restart() }
        cv.requestPaint()
    }
    onShapeChanged: setTarget()
    Component.onCompleted: if (rTo.length === 0) setTarget()
    onFillChanged: cv.requestPaint()
    onWidthChanged: cv.requestPaint()
    onHeightChanged: cv.requestPaint()
    onMtChanged: cv.requestPaint()

    NumberAnimation {
        id: morph
        target: root
        property: "mt"
        from: 0
        to: 1
        duration: Config.ms(520)
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Config.curSpring
    }

    Canvas {
        renderTarget: Canvas.FramebufferObject
        id: cv
        anchors.fill: parent
        antialiasing: true
        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            const R = root.cur()
            if (!R || R.length === 0 || width < 2 || height < 2) return
            const rx = width / 2 * 0.98, ry = height / 2 * 0.98
            const cx = width / 2, cy = height / 2
            ctx.beginPath()
            for (let i = 0; i < R.length; i++) {
                const th = 2 * Math.PI * i / R.length
                const x = cx + rx * R[i] * Math.cos(th)
                const y = cy + ry * R[i] * Math.sin(th)
                if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y)
            }
            ctx.closePath()
            ctx.fillStyle = root.fill
            ctx.fill()
        }
    }
}
