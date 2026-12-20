import QtQuick

Flow {
    id: sp
    property var options: []
    property string value: ""
    signal edited(string v)
    spacing: 10
    Repeater {
        model: sp.options
        Item {
            id: sc2
            required property var modelData
            implicitWidth: 112
            implicitHeight: 70 + 22
            scale: scMa.pressed ? 0.95 : 1
            Behavior on scale { SpringAnim { token: "spatialFast" } }
            readonly property string kind: modelData.kind
            readonly property bool selected: sp.value === modelData.value
            readonly property color ink: selected ? Config.accent : "#8a8a95"
            readonly property color soft: selected ? Qt.alpha(Config.accent, 0.55) : "#4a4a55"
            Rectangle {
                width: 112; height: 70
                radius: 8
                color: Config.s1
                border.width: sc2.selected ? 2 : 1
                border.color: sc2.selected ? Config.accent : Config.s3
                clip: true

                Rectangle { visible: sc2.kind === "bar-island"; x: 6; y: 6; width: 30; height: 8; radius: 4; color: sc2.ink }
                Rectangle { visible: sc2.kind === "bar-island"; x: parent.width - 36; y: 6; width: 30; height: 8; radius: 4; color: sc2.ink }

                Rectangle { visible: sc2.kind === "bar-dynamic"; x: (parent.width - 44) / 2; y: 6; width: 44; height: 11; radius: 5.5; color: sc2.ink }
                Rectangle { visible: sc2.kind === "bar-dynamic"; x: (parent.width - 76) / 2; y: 22; width: 76; height: 26; radius: 10; color: sc2.ink; opacity: 0.35 }
                Repeater {
                    model: sc2.kind === "bar-dynamic" ? 4 : 0
                    Rectangle { required property int index; x: (parent.width - 76) / 2 + 12 + index * 17; y: 31; width: 8; height: 8; radius: 4; color: sc2.soft }
                }

                Rectangle { visible: sc2.kind === "bar-joined"; x: 6; y: 6; width: parent.width - 12; height: 8; radius: 4; color: sc2.ink }

                Rectangle { visible: sc2.kind === "bar-flat"; x: 0; y: 0; width: parent.width; height: 9; color: sc2.ink }

                Rectangle { visible: sc2.kind === "bar-floating"; x: 14; y: 12; width: parent.width - 28; height: 9; radius: 5; color: sc2.ink }

                Rectangle { visible: sc2.kind === "bar-solid"; x: 0; y: parent.height - 9; width: parent.width; height: 9; topLeftRadius: 4; topRightRadius: 4; color: sc2.ink }

                Rectangle { visible: sc2.kind === "bar-noctalia"; x: 22; y: 9; width: parent.width - 44; height: 11; radius: 6; color: sc2.ink }
                Item {
                    visible: sc2.kind === "bar-frame"
                    anchors.fill: parent
                    Rectangle { x: 0; y: 0; width: parent.width; height: 9; color: sc2.ink }
                    Rectangle { x: 0; y: 9; width: 4; height: parent.height - 9; color: sc2.ink }
                    Rectangle { x: parent.width - 4; y: 9; width: 4; height: parent.height - 9; color: sc2.ink }
                    Rectangle { x: 4; y: parent.height - 4; width: parent.width - 8; height: 4; color: sc2.ink }
                }

                Rectangle { visible: sc2.kind === "bar-rail"; x: 6; y: 6; width: 9; height: parent.height - 12; radius: 5; color: sc2.ink }

                Rectangle { visible: sc2.kind === "ctl-island"; x: parent.width - 38; y: 7; width: 32; height: 44; radius: 6; color: sc2.ink }
                Rectangle { visible: sc2.kind === "ctl-sidebar"; x: parent.width - 36; y: 4; width: 32; height: parent.height - 8; radius: 6; color: sc2.ink }
                Item {
                    visible: sc2.kind === "ctl-dash"
                    x: parent.width - 38; y: 4; width: 32; height: parent.height - 8
                    Rectangle { anchors.fill: parent; radius: 6; color: sc2.ink }
                    Rectangle { x: 3; y: 3; width: 12; height: 6; radius: 3; color: sc2.soft }
                    Rectangle { x: 17; y: 3; width: 12; height: 6; radius: 3; color: sc2.soft }
                    Rectangle { x: 3; y: 12; width: 26; height: 14; radius: 3; color: sc2.soft }
                    Rectangle { x: 3; y: 29; width: 26; height: 14; radius: 3; color: sc2.soft }
                }
                Item {
                    visible: sc2.kind === "ctl-cards"
                    x: parent.width - 44; y: 4; width: 38; height: parent.height - 8
                    Rectangle { x: 0; y: 0; width: 38; height: 9; radius: 4; color: sc2.ink }
                    Rectangle { x: 0; y: 12; width: 25; height: 14; radius: 4; color: sc2.soft }
                    Rectangle { x: 28; y: 12; width: 10; height: 14; radius: 4; color: sc2.ink }
                    Rectangle { x: 0; y: 29; width: 38; height: 9; radius: 4; color: sc2.soft }
                    Rectangle { x: 0; y: 41; width: 38; height: 17; radius: 4; color: sc2.ink }
                }
                Item {
                    visible: sc2.kind === "ctl-drawer"
                    x: 4; y: 4; width: 52; height: parent.height - 8
                    Rectangle { anchors.fill: parent; radius: 6; color: sc2.ink }
                    Rectangle { x: 3; y: 4; width: 9; height: parent.height - 8; radius: 4; color: sc2.soft }
                    Rectangle { x: 15; y: 6; width: 32; height: 32; radius: 16; color: sc2.soft }
                    Rectangle { x: 15; y: 42; width: 32; height: 6; radius: 3; color: sc2.soft }
                }
                Item {
                    visible: sc2.kind === "ctl-tabs"
                    x: (parent.width - 66) / 2; y: 4; width: 66; height: 40
                    Rectangle { anchors.fill: parent; radius: 7; color: sc2.ink }
                    Repeater { model: 4
                        Rectangle { required property int index; x: 5 + index * 15; y: 4; width: 12; height: 4; radius: 2; color: index === 0 ? "#ffffff" : sc2.soft } }
                    Rectangle { x: 5; y: 12; width: 24; height: 22; radius: 3; color: sc2.soft }
                    Rectangle { x: 32; y: 12; width: 29; height: 22; radius: 3; color: sc2.soft }
                }
                Rectangle { visible: sc2.kind === "ctl-center"; anchors.centerIn: parent; width: 44; height: 46; radius: 7; color: sc2.ink }
                Rectangle { visible: sc2.kind === "ctl-center"; anchors.fill: parent; color: "#000000"; opacity: 0.35; z: -1 }

                Row {
                    visible: sc2.kind === "wp-carousel"
                    anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 34
                    spacing: -4
                    Repeater { model: 5
                        Rectangle { required property int index; width: 18; height: 26 - Math.abs(index - 2) * 4; y: Math.abs(index - 2) * 2; radius: 4; color: index === 2 ? sc2.ink : sc2.soft } }
                }
                Row {
                    visible: sc2.kind === "wp-strip"
                    x: 4; y: parent.height - 30; spacing: 3
                    Repeater { model: 6
                        Rectangle { required property int index; width: 14; height: 24; radius: 3; color: index === 2 ? sc2.ink : sc2.soft } }
                }
                Column {
                    visible: sc2.kind === "wp-skew"
                    x: parent.width - 40; y: 4; spacing: 3
                    Repeater { model: 4
                        Rectangle {
                            required property int index
                            width: 32; height: 12; radius: 2; color: index === 1 ? sc2.ink : sc2.soft
                            transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.25, 0, 1.5, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                        } }
                }
                Item {
                    visible: sc2.kind === "wp-focus"
                    anchors.fill: parent
                    Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.3 }
                    Rectangle { x: 4; y: 14; width: 20; height: 26; radius: 3; color: sc2.soft }
                    Rectangle { x: parent.width - 24; y: 14; width: 20; height: 26; radius: 3; color: sc2.soft }
                    Rectangle { anchors.centerIn: parent; width: 36; height: 30; radius: 4; color: sc2.ink }
                }
                Grid {
                    visible: sc2.kind === "wp-grid"
                    anchors.centerIn: parent; columns: 3; spacing: 3
                    Repeater { model: 6
                        Rectangle { required property int index; width: 20; height: 14; radius: 3; color: index === 1 ? sc2.ink : sc2.soft } }
                }
            }
            Text {
                y: 74; width: parent.width
                horizontalAlignment: Text.AlignHCenter
                font.family: Config.fontFamily
                text: sc2.modelData.label
                color: sp.value === sc2.modelData.value ? "white" : "#a4a4b0"
                font.pixelSize: 12
            }
            MouseArea { id: scMa; anchors.fill: parent; onClicked: sp.edited(sc2.modelData.value) }
        }
    }

}
