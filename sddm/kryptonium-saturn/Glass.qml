import QtQuick 2.15

Item {
    id: g
    property Item backdrop
    property real radius: 20
    property color tint: "#14ffffff"
    property color edge: "#40ffffff"
    property real hi: 0.16

    Loader {
        anchors.fill: parent
        source: "GlassBlur.qml"
        onLoaded: {
            item.backdrop = Qt.binding(function () { return g.backdrop })
            item.radius = Qt.binding(function () { return g.radius })
        }
    }
    Rectangle { anchors.fill: parent; radius: g.radius; color: g.tint }
    Rectangle {
        x: 1
        y: 1
        width: parent.width - 2
        height: parent.height * 0.55
        radius: Math.max(0, g.radius - 1)
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, g.hi) }
            GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0) }
        }
    }
    Rectangle { anchors.fill: parent; radius: g.radius; color: "transparent"; border.width: 1; border.color: g.edge }
}
