import QtQuick
import QtQuick.Shapes

Item {
    id: fx
    property string mode: "curtain"
    property real p: 0
    property color accent: "#818181"

    readonly property var cols: [accent, Qt.darker(accent, 1.7), Config.s4, Config.s2, Config.s1]
    readonly property var amps: [42, 36, 30, 24, 16]
    readonly property int steps: 56

    visible: p > 0 && p < 1 && mode !== "none" && mode !== "fade"
    opacity: p > 0.82 ? Math.max(0, (1 - p) / 0.18) : 1
    clip: true

    function clamp(v) { return Math.max(0, Math.min(1, v)) }

    function curtain(i) {
        const q = clamp((p - i * 0.05) / 0.55)
        const pts = []
        const w = width
        const h = height
        const edge = h * Math.pow(q, 1.4)
        const amp = amps[i] * Math.sin(q * Math.PI)
        const ph = p * 15.7 + i * 0.9
        for (let s = steps; s >= 0; s--) {
            const t = s / steps
            pts.push(Qt.point(t * w, edge + amp * Math.sin(ph + t * 7.5) * (0.6 + 0.4 * Math.sin(t * 3.1 + i))))
        }
        pts.unshift(Qt.point(w + 4, -4))
        pts.push(Qt.point(-4, -4))
        return pts
    }

    Repeater {
        model: fx.mode === "curtain" ? 5 : 0
        delegate: Shape {
            required property int index
            anchors.fill: fx
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: -1
                fillColor: fx.cols[index]
                PathPolyline { path: fx.curtain(index) }
            }
        }
    }

    Rectangle {
        visible: fx.mode === "iris"
        readonly property real big: Math.sqrt(fx.width * fx.width + fx.height * fx.height)
        readonly property real hole: Math.pow(fx.clamp(fx.p / 0.85), 1.6) * big / 2
        width: big * 2
        height: big * 2
        radius: big
        x: (fx.width - width) / 2
        y: (fx.height - height) / 2
        color: "transparent"
        border.width: Math.max(0, big - hole)
        border.color: Config.s1
    }

    Repeater {
        model: fx.mode === "blinds" ? 9 : 0
        delegate: Rectangle {
            required property int index
            width: fx.width
            height: fx.height / 9 + 1
            y: index * fx.height / 9
            color: index % 2 === 0 ? Config.s1 : Config.s2
            transform: Scale {
                origin.x: fx.width / 2
                origin.y: height / 2
                yScale: 1 - fx.clamp((fx.p - index * 0.05) / 0.5)
            }
        }
    }
}
