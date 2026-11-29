import QtQuick 2.15
import QtQuick.Effects

Item {
    id: gb
    property Item backdrop
    property real radius: 20
    property point origin: Qt.point(0, 0)

    function sync() {
        if (backdrop) origin = mapToItem(backdrop, 0, 0)
    }
    onWidthChanged: sync()
    onHeightChanged: sync()
    onBackdropChanged: sync()
    Component.onCompleted: sync()

    ShaderEffectSource {
        id: ses
        anchors.fill: parent
        visible: false
        live: true
        sourceItem: gb.backdrop
        sourceRect: Qt.rect(gb.origin.x, gb.origin.y, gb.width, gb.height)
    }
    Item {
        id: mask
        anchors.fill: parent
        visible: false
        layer.enabled: true
        Rectangle { anchors.fill: parent; radius: gb.radius; color: "black" }
    }
    MultiEffect {
        anchors.fill: parent
        source: ses
        blurEnabled: true
        blurMax: 48
        blur: 1.0
        saturation: 0.4
        brightness: 0.05
        maskEnabled: true
        maskSource: mask
    }
}
