import QtQuick

// NumberAnimation dùng chung (kiểu Anim của caelestia). Chọn kind thay vì tự gõ curve + duration:
//   spatial  vị trí/kích thước, nảy nhẹ      spring  nảy mạnh (hover, bấm)
//   fast     chuyển nhanh                    effects màu/opacity, không nảy
//   slow     panel lớn                       out / in  vào / ra không nảy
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
