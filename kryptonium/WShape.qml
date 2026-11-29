import QtQuick
import "ShapeLib.js" as Lib

// Hình nền của widget desktop. Mặc định giữ kiểu cũ (cookie / penta / cloud / arch / pill).
// Khi Settings > Shapes chọn một hình và bật "Apply to desktop widgets" thì mọi widget dùng hình đó, và đổi hình sẽ biến dạng mượt.
// Có thể đổ đầy theo level (0..1) từ đáy.
Canvas {
    id: c
    property string kind: "cookie"        // cookie | penta | cloud | arch | pill
    property color color: WTheme.surface
    property color fillColor: WTheme.fill
    property real level: -1               // < 0: không đổ đầy
    property int lobes: 12
    property real amp: 0.07
    property real rot: 0
    property real shown: level
    Behavior on shown { SpringAnim { token: "spatialSlow" } }
    antialiasing: true

    property string slot: ""              // clock | cpu | ram | disk | media | weather — chọn riêng trong Settings > Shapes
    readonly property string chosen: slot !== "" ? Config.widgetShape(slot) : "default"
    readonly property bool over: chosen !== "default"
    readonly property var spec: over ? chosen : (kind === "arch" ? "arch" : (kind === "pill" ? "pill" : ({ t: "cookie", n: lobes, a: amp, rot: rot })))

    property real mt: 1
    property var rFrom: []
    property var rTo: []
    function cur() { return mt >= 1 ? rTo : Lib.lerp(rFrom, rTo, mt) }
    function setTarget() {
        const n = Lib.radial(spec)
        if (rTo.length === 0) { rFrom = n; rTo = n; mt = 1 }
        else { rFrom = cur(); rTo = n; morph.restart() }
        requestPaint()
    }
    onSpecChanged: setTarget()
    Component.onCompleted: if (rTo.length === 0) setTarget()
    NumberAnimation {
        id: morph
        target: c
        property: "mt"
        from: 0
        to: 1
        duration: Config.ms(520)
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Config.curSpring
    }

    onMtChanged: requestPaint()
    onShownChanged: requestPaint()
    onColorChanged: requestPaint()
    onFillColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    function tracePath(ctx) {
        const R = cur()
        ctx.beginPath()
        if (!R || R.length === 0) return
        const rx = width / 2, ry = height / 2
        for (let i = 0; i < R.length; i++) {
            const th = 2 * Math.PI * i / R.length
            const x = rx + rx * R[i] * Math.cos(th)
            const y = ry + ry * R[i] * Math.sin(th)
            if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y)
        }
        ctx.closePath()
    }
    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        tracePath(ctx)
        ctx.fillStyle = color
        ctx.fill()
        if (shown >= 0) {
            ctx.save()
            tracePath(ctx)
            ctx.clip()
            ctx.fillStyle = fillColor
            ctx.fillRect(0, height * (1 - Math.min(1, shown)), width, height)
            ctx.restore()
        }
    }
}
