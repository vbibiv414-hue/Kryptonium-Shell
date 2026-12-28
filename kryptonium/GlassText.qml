import QtQuick
import QtQuick.Effects

Item {
    id: gt
    required property Item host
    property string text: ""
    property string family: ""
    property real pixelSize: 40
    property int weight: Font.Bold
    readonly property bool on: Config.lockCfg.glass && !!host.bgTex
    implicitWidth: probe.implicitWidth
    implicitHeight: probe.implicitHeight

    Text {
        id: probe
        anchors.fill: parent
        text: gt.text
        font.family: gt.family
        font.pixelSize: gt.pixelSize
        font.weight: gt.weight
        color: gt.on ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.92)
        style: gt.on ? Text.Outline : Text.Normal
        styleColor: Qt.rgba(1, 1, 1, 0.55)
    }

    Item {
        id: mask
        anchors.fill: parent
        layer.enabled: true
        visible: false
        Text {
            anchors.fill: parent
            text: gt.text
            font.family: gt.family
            font.pixelSize: gt.pixelSize
            font.weight: gt.weight
            color: "white"
        }
    }

    Item {
        id: src
        anchors.fill: parent
        opacity: 0.001
        LockGlass { anchors.fill: parent; host: gt.host; radius: 0 }
        Rectangle { anchors.fill: parent; color: Qt.rgba(1, 1, 1, 0.26) }
    }

    MultiEffect {
        anchors.fill: parent
        visible: gt.on
        source: src
        maskEnabled: true
        maskSource: mask
    }
}
