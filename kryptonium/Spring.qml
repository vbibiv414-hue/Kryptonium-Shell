import QtQuick

// Giá trị chạy theo lò xo (khối lượng 1): F = -k(x - target) - c·v, c = 2ζ√k. Dùng khi cần đọc value/velocity hoặc snap().
//   Spring { id: w; target: open ? 236 : 96; token: "spatialDefault" }   rồi dùng w.value
Item {
    id: sp
    visible: false
    property real target: 0
    property real value: 0
    property real velocity: 0
    property string token: "spatialDefault"
    property real eps: 0.001
    property bool ready: false
    readonly property bool moving: fa.running
    Component.onCompleted: { value = target; ready = true }
    onTargetChanged: if (ready) fa.running = true
    function snap(v) { fa.running = false; value = v; velocity = 0; target = v }
    FrameAnimation {
        id: fa
        onTriggered: {
            const dt = Math.min(frameTime, 0.05)
            const n = Math.max(1, Math.ceil(dt / 0.003))
            const h = dt / n
            const k = Config.springK(sp.token), c = 2 * Config.springZ(sp.token) * Math.sqrt(k)
            let x = sp.value, v = sp.velocity
            for (let i = 0; i < n; i++) { const a = -k * (x - sp.target) - c * v; v += a * h; x += v * h }
            if (Math.abs(x - sp.target) < sp.eps && Math.abs(v) < sp.eps * 10) { x = sp.target; v = 0; running = false }
            sp.velocity = v; sp.value = x
        }
    }
}
