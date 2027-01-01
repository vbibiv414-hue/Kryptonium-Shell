import QtQuick

Item {
    id: g
    required property Item host
    property real radius: 24
    property point off: Qt.point(0, 0)
    property bool force: false
    property real strengthO: -1
    property real blurO: -1
    property real tintO: -1
    readonly property bool on: (force || Config.lockCfg.glass) && !!host.bgTex

    FrameAnimation {
        running: g.visible && g.on
        onTriggered: g.off = g.mapToItem(g.host, 0, 0)
    }

    ShaderEffect {
        id: fx
        anchors.fill: parent
        visible: g.on
        property var src: g.host.bgTex
        property size sz: Qt.size(width, height)
        property point off: g.off
        property size srcSz: Qt.size(g.host.width, g.host.height)
        property real radius: g.radius
        property real strength: g.strengthO >= 0 ? g.strengthO : Config.lockCfg.glassRefract / 100 * 22
        property real blur: g.blurO >= 0 ? g.blurO : Config.lockCfg.glassBlur / 100 * 5
        property vector4d tint: Qt.vector4d(1, 1, 1, g.tintO >= 0 ? g.tintO : Config.lockCfg.glassTint / 100)
        vertexShader: Qt.resolvedUrl("shaders/glass.vert.qsb")
        fragmentShader: Qt.resolvedUrl("shaders/glass.frag.qsb")
        onStatusChanged: if (status === ShaderEffect.Error) console.warn("kryptonium glass shader:", log)
    }

    Rectangle {
        anchors.fill: parent
        radius: g.radius
        visible: !g.on || fx.status === ShaderEffect.Error
        color: Qt.rgba(0, 0, 0, 0.32)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)
    }
}
