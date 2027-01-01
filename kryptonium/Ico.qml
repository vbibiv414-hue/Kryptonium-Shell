import QtQuick
import "Icons.js" as Icons

Item {
    id: ico
    property string name: ""
    property real size: 18
    property color color: "white"
    property real weight: 2

    readonly property bool glyph: name.length > 0 && name.codePointAt(0) > 127
    readonly property string mapped: glyph ? (Icons.nf[name.codePointAt(0).toString(16)] || "") : name

    implicitWidth: size
    implicitHeight: size

    Image {
        visible: ico.mapped !== ""
        anchors.fill: parent
        smooth: true
        mipmap: true
        sourceSize: Qt.size(Math.ceil(ico.size * 3), Math.ceil(ico.size * 3))
        source: ico.mapped === "" ? "" : Icons.svg(ico.mapped, "rgb(" + Math.round(ico.color.r * 255) + "," + Math.round(ico.color.g * 255) + "," + Math.round(ico.color.b * 255) + ")", ico.color.a, ico.weight)
    }
    Text {
        visible: ico.glyph && ico.mapped === ""
        anchors.centerIn: parent
        text: ico.name
        color: ico.color
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: ico.size
    }
}
