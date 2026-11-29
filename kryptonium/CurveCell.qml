import QtQuick
import QtQuick.Layouts

// Thẻ xem đường cong chuyển động (trang Motion trong Settings): bấm để chạy thử
Rectangle {
    DepthSheen {}
    id: cc
    property string name
    property var curve: [0.25, 0.1, 0.25, 1, 1, 1]
    property int dur: 600
    property real pos: 0
    Layout.fillWidth: true
    Layout.preferredWidth: 10
    Layout.preferredHeight: 120
    radius: Config.rLg
    color: ccMa.containsMouse ? Config.s3 : Config.s2
    border.width: 1
    border.color: Config.s3
    onCurveChanged: ccv.requestPaint()
    NumberAnimation { id: ccPlay; target: cc; property: "pos"; from: 0; to: 1; duration: Config.ms(cc.dur); easing.type: Easing.BezierSpline; easing.bezierCurve: cc.curve }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 4
        RowLayout {
            Layout.fillWidth: true
            Text { font.family: Config.fontFamily; text: cc.name; color: "white"; font.pixelSize: 13; font.bold: true; Layout.fillWidth: true }
            Text { font.family: Config.fontFamily; text: cc.dur + " ms"; color: "#8a8a95"; font.pixelSize: 11 }
        }
        Canvas {
            renderTarget: Canvas.FramebufferObject
            id: ccv
            Layout.fillWidth: true
            Layout.fillHeight: true
            onWidthChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d")
                ctx.reset()
                const w = width, h = height
                if (w < 4 || h < 4) return
                const c = cc.curve
                const top = 1.7
                const X = u => 4 + u * (w - 8)
                const Y = v => h - 4 - (v / top) * (h - 8)
                ctx.strokeStyle = "#33ffffff"
                ctx.lineWidth = 1
                ctx.beginPath(); ctx.moveTo(X(0), Y(1)); ctx.lineTo(X(1), Y(1)); ctx.stroke()
                ctx.strokeStyle = Config.accent
                ctx.lineWidth = 2
                ctx.lineCap = "round"
                ctx.beginPath()
                ctx.moveTo(X(0), Y(0))
                ctx.bezierCurveTo(X(c[0]), Y(c[1]), X(c[2]), Y(c[3]), X(1), Y(1))
                ctx.stroke()
            }
        }
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 12
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 4; radius: 2; color: Config.s3 }
            Rectangle {
                width: 12; height: 12; radius: 6
                anchors.verticalCenter: parent.verticalCenter
                x: cc.pos * (parent.width - width)
                color: Config.accent
            }
        }
    }
    MouseArea { id: ccMa; anchors.fill: parent; hoverEnabled: true; onClicked: ccPlay.restart() }
}
