import QtQuick

Item {
    id: w
    readonly property int n: Math.max(12, Math.min(72, Math.round(width / 22)))
    readonly property real bw: (width - (n - 1) * 3) / n
    readonly property color col: Qt.rgba(WTheme.fill.r, WTheme.fill.g, WTheme.fill.b, 0.5)
    readonly property var vals: {
        const src = Cava.values, out = []
        if (!src || src.length === 0) return out
        for (let i = 0; i < n; i++) {
            const f = i / (n - 1) * (src.length - 1), i0 = Math.floor(f), i1 = Math.min(src.length - 1, i0 + 1), t = f - i0
            out.push(src[i0] * (1 - t) + src[i1] * t)
        }
        return out
    }
    Repeater {
        model: w.n
        delegate: Rectangle {
            required property int index
            x: index * (w.bw + 3)
            width: w.bw
            height: Math.max(4, (w.vals[index] || 0) / 100 * w.height)
            y: w.height - height
            radius: Math.min(width / 2, 6)
            color: w.col
            Behavior on height { SpringAnim { token: "spatialFast" } }
        }
    }
}
