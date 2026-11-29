import QtQuick
import QtQuick.Effects

Item {
    id: sh
    property real level: 3
    anchors.fill: parent
    z: -1
    visible: Config.depthFx
    readonly property real r: parent && parent.radius !== undefined ? parent.radius : 0
    readonly property real blurPx: Math.round(10 + level * 6)
    readonly property real pad: blurPx + 8
    readonly property real drop: level * 2.5

    Item {
        id: holder
        x: -sh.pad
        y: -sh.pad + sh.drop
        width: sh.width + sh.pad * 2
        height: sh.height + sh.pad * 2
        visible: false
        layer.enabled: sh.visible && sh.width > 1
        Rectangle {
            x: sh.pad
            y: sh.pad
            width: sh.width
            height: sh.height
            radius: sh.r
            color: "black"
        }
    }
    MultiEffect {
        x: holder.x
        y: holder.y
        width: holder.width
        height: holder.height
        source: holder
        autoPaddingEnabled: false
        blurEnabled: true
        blur: 1.0
        blurMax: sh.blurPx
        opacity: Math.min(0.6, 0.16 + 0.08 * sh.level)
    }
}
