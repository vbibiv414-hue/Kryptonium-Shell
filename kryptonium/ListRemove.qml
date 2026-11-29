import QtQuick

Transition {
    NumberAnimation { property: "opacity"; to: 0; duration: Config.ms(160); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curIn }
    NumberAnimation { property: "scale"; to: 0.85; duration: Config.ms(200); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curIn }
}
