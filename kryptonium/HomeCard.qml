import QtQuick
import QtQuick.Layouts

// Thẻ tóm tắt ở trang Home của Settings
Rectangle {
    DepthSheen {}
    id: hc
    property string title
    property string sub
    signal activated()
    default property alias content: hcExtra.data
    Layout.fillWidth: true
    Layout.preferredWidth: 10
    Layout.preferredHeight: 98
    radius: Config.rLg
    color: hcMa.containsMouse ? Config.s3 : Config.s2
    border.width: 1
    border.color: Config.s3
    Behavior on color { ColorAnimation { duration: Config.ms(150); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects } }
    scale: hcMa.pressed ? 0.97 : 1
    Behavior on scale { SpringAnim { token: "spatialFast" } }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 3
        Text { font.family: Config.fontFamily; text: hc.title; color: "white"; font.pixelSize: 15; font.bold: true }
        Text { font.family: Config.fontFamily; text: hc.sub; color: "#8a8a95"; font.pixelSize: 12; elide: Text.ElideRight; Layout.fillWidth: true }
        Item { id: hcExtra; Layout.fillWidth: true; Layout.fillHeight: true }
    }
    MouseArea { id: hcMa; anchors.fill: parent; hoverEnabled: true; onClicked: hc.activated() }
}
