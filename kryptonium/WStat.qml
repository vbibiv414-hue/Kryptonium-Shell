import QtQuick

Item {
    id: w
    property string label: I18n.tr("CPU")
    property string kind: "penta"
    property int value: 0
    property bool fillLevel: false
    property string slot: ""
    Component.onCompleted: SysStats.users += 1
    Component.onDestruction: SysStats.users -= 1
    readonly property real s: Math.min(width, height)
    WShape { slot: w.slot !== "" ? w.slot : (w.kind === "penta" ? "cpu" : (w.kind === "arch" ? "ram" : "disk"));
        anchors.fill: parent
        kind: w.kind
        lobes: w.kind === "penta" ? 5 : (w.kind === "cookie" ? 12 : 7)
        amp: w.kind === "cookie" ? 0.06 : 0.1
        rot: w.kind === "penta" ? Math.PI / 10 : 0
        color: WTheme.surface
        level: w.fillLevel ? w.value / 100 : -1
    }
    Column {
        anchors.centerIn: parent
        spacing: 0
        Text { anchors.horizontalCenter: parent.horizontalCenter; font.family: Config.fontFamily; text: w.label; color: w.fillLevel && w.value > 55 ? WTheme.ink : WTheme.sub; font.pixelSize: w.s * 0.13 }
        Text { anchors.horizontalCenter: parent.horizontalCenter; font.family: Config.fontFamily; text: w.value + "%"; color: w.fillLevel && w.value > 45 ? WTheme.ink : WTheme.text; font.pixelSize: w.s * 0.2; font.bold: true }
    }
}
