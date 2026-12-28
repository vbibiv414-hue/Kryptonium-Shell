import QtQuick

Rectangle {
    id: il
    property string kind: ""
    readonly property color hi: Config.accent
    readonly property color dim: Qt.rgba(1, 1, 1, 0.16)
    implicitWidth: 112
    implicitHeight: 68
    radius: 10
    color: Config.s1
    border.width: 1
    border.color: Config.s3
    clip: true

    Item {
        anchors.fill: parent
        anchors.margins: 8
        visible: il.kind === "barpos" || il.kind === "dockpos"
        Rectangle { anchors.fill: parent; radius: 5; color: Qt.rgba(1, 1, 1, 0.05); border.width: 1; border.color: il.dim }
        Rectangle {
            readonly property string p: Config.barPosition
            x: p === "right" ? parent.width - width : 0
            y: p === "bottom" ? parent.height - height : 0
            width: p === "left" || p === "right" ? 7 : parent.width
            height: p === "left" || p === "right" ? parent.height : 7
            radius: 3
            color: il.kind === "barpos" ? il.hi : il.dim
            Behavior on x { SpringAnim { token: "spatialFast" } }
            Behavior on y { SpringAnim { token: "spatialFast" } }
        }
        Rectangle {
            visible: il.kind === "dockpos"
            readonly property string p: Config.dockPosition
            readonly property bool vert: p === "left" || p === "right"
            width: vert ? 8 : 34
            height: vert ? 34 : 8
            radius: 4
            color: il.hi
            x: p === "left" ? 2 : (p === "right" ? parent.width - width - 2 : (parent.width - width) / 2)
            y: p === "top" ? 2 : (p === "bottom" ? parent.height - height - 2 : (parent.height - height) / 2)
            Behavior on x { SpringAnim { token: "spatialFast" } }
            Behavior on y { SpringAnim { token: "spatialFast" } }
        }
    }

    Item {
        anchors.fill: parent
        visible: il.kind === "radius"
        Rectangle {
            x: 22; y: 14
            width: parent.width; height: parent.height
            radius: Config.radius * 2
            color: Qt.rgba(1, 1, 1, 0.07)
            border.width: 2
            border.color: il.hi
            Behavior on radius { SpringAnim { token: "spatialFast" } }
        }
    }

    Item {
        anchors.fill: parent
        visible: il.kind === "glass"
        Rectangle { x: 14; y: 12; width: 44; height: 44; radius: 22; color: Qt.rgba(1, 0.4, 0.45, 0.9) }
        Rectangle { x: 52; y: 22; width: 46; height: 34; radius: 8; color: Qt.rgba(0.35, 0.6, 1, 0.9) }
        Rectangle {
            x: 30; y: 20; width: 56; height: 30; radius: 15
            color: Qt.rgba(1, 1, 1, 0.1 + Config.lockCfg.glassTint / 100 * 0.8)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.55)
        }
    }

    Item {
        anchors.fill: parent
        visible: il.kind === "clock"
        Column {
            anchors.centerIn: parent
            spacing: -4
            readonly property bool stk: Config.lockCfg.clockStyle === "stack"
            Text { visible: parent.stk; anchors.horizontalCenter: parent.horizontalCenter; text: "10"; color: il.hi; font.family: Config.fontFamily; font.pixelSize: 26; font.bold: true }
            Text { visible: parent.stk; anchors.horizontalCenter: parent.horizontalCenter; text: "24"; color: "white"; font.family: Config.fontFamily; font.pixelSize: 26; font.bold: true }
            Text { visible: !parent.stk; text: "10:24"; color: "white"; font.family: Config.fontFamily; font.pixelSize: 30; font.bold: true }
        }
    }
}
