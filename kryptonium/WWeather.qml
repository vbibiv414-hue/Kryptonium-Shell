import QtQuick

Item {
    id: w
    function icon(c) {
        if (c < 0) return "\ue33d"
        if (c === 0) return "\ue30d"
        if (c <= 3) return "\ue302"
        if (c <= 48) return "\ue312"
        if (c <= 67 || (c >= 80 && c <= 82)) return "\ue318"
        if (c <= 77) return "\ue31a"
        return "\ue31d"
    }
    readonly property real s: Math.min(width, height)
    readonly property bool ov: Config.widgetShape("weather") !== "default"
    Rectangle {
        anchors.centerIn: parent
        width: w.s * 1.12; height: w.s * 0.62; radius: height / 2
        rotation: -45
        color: WTheme.surface
        visible: !w.ov
    }
    WShape { slot: "weather"; anchors.centerIn: parent; width: w.s; height: w.s; visible: w.ov; kind: "pill"; color: WTheme.surface }
    Text { x: w.ov ? (w.width - width) / 2 : w.width * 0.5; y: w.ov ? w.height * 0.52 : w.height * 0.14; font.family: Config.fontFamily; text: Weather.tempText.replace("C", ""); color: WTheme.text; font.pixelSize: w.s * 0.2; font.bold: true }
    Text { x: w.ov ? (w.width - width) / 2 : w.width * 0.14; y: w.ov ? w.height * 0.2 : w.height * 0.5; font.family: WTheme.iconFont; text: w.icon(Weather.code); color: WTheme.fill; font.pixelSize: w.s * 0.3 }
}
