import QtQuick

Transition {
    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Config.ms(200); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects }
    NumberAnimation { property: "scale"; from: 0.9; to: 1; duration: Config.ms(340); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curSpring }
}
