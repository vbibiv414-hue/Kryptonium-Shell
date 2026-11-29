import QtQuick

// Dùng cho cả displaced: và move: — các mục còn lại trượt vào chỗ trống
Transition {
    NumberAnimation { properties: "opacity,scale"; to: 1; duration: Config.ms(160); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects }
    NumberAnimation { properties: "x,y"; duration: Config.ms(340); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curSpatial }
}
