import QtQuick

// Lớp trạng thái kiểu M3 (caelestia StateLayer): hover sáng nhẹ, bấm sáng hơn + gợn lan từ điểm bấm.
// Đặt làm con của một Rectangle có radius; không dùng layer/shader nên không tốn GPU.
MouseArea {
    id: sl
    property real radius: parent && parent.radius !== undefined ? parent.radius : 0
    property color tint: "white"
    property bool disabled: false
    property real pressX: width / 2
    property real pressY: height / 2
    anchors.fill: parent
    hoverEnabled: true
    preventStealing: true
    clip: true
    enabled: !disabled
    cursorShape: disabled ? Qt.ArrowCursor : Qt.PointingHandCursor

    onPressed: mouse => { pressX = mouse.x; pressY = mouse.y; ripple.restart() }

    Rectangle {
        anchors.fill: parent
        radius: sl.radius
        color: sl.tint
        opacity: sl.pressed ? 0.14 : (sl.containsMouse ? 0.07 : 0)
        Behavior on opacity { SpringAnim { token: "effectsFast" } }
    }
    Rectangle {
        id: dot
        x: sl.pressX - width / 2
        y: sl.pressY - height / 2
        width: 0
        height: width
        radius: width / 2
        color: sl.tint
        opacity: 0
        visible: opacity > 0
    }
    ParallelAnimation {
        id: ripple
        NumberAnimation { target: dot; property: "width"; from: 0; to: Math.min(sl.width, sl.height) * 1.4; duration: Config.ms(420); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curOut }
        SequentialAnimation {
            NumberAnimation { target: dot; property: "opacity"; from: 0.16; to: 0.16; duration: 1 }
            NumberAnimation { target: dot; property: "opacity"; to: 0; duration: Config.ms(420); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects }
        }
    }
}
