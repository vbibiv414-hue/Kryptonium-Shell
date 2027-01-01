import QtQuick

Item {
    id: s
    property real value: 0
    property string glyph: ""
    signal moved(real v)
    implicitHeight: 36

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: "#26262c"
        Rectangle {
            width: Math.max(parent.height, parent.width * Math.max(0, Math.min(1, s.value)))
            height: parent.height
            radius: height / 2
            color: Config.accent
            Behavior on width { enabled: !ma.pressed; NumberAnimation { duration: Config.ms(120) } }
        }
        Ico {
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            name: s.glyph
            color: "white"
            
            size: 14
        }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        function set(x) { s.moved(Math.max(0, Math.min(1, x / width))) }
        onPressed: mouse => set(mouse.x)
        onPositionChanged: mouse => { if (pressed) set(mouse.x) }
    }
}
