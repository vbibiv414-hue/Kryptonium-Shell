import QtQuick

ColorAnimation {
    duration: Config.ms(180)
    easing.type: Easing.BezierSpline
    easing.bezierCurve: Config.curEffects
}
