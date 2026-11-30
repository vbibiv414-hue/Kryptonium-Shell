import QtQuick

NumberAnimation {
    property string kind: "spatial"
    readonly property var cfg: ({
        spatial: [380, Config.curSpatial], spring: [320, Config.curSpring], fast: [160, Config.curSpatial],
        effects: [200, Config.curEffects], slow: [560, Config.curSpatial], out: [260, Config.curOut], "in": [180, Config.curIn]
    })[kind] || [300, Config.curSpatial]
    duration: Config.ms(cfg[0])
    easing.type: Easing.BezierSpline
    easing.bezierCurve: cfg[1]
}
