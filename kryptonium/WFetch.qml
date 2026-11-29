import QtQuick
import Quickshell.Io

Item {
    id: w
    property string out: ""
    Process {
        id: proc
        command: ["sh", "-c", "fastfetch --pipe true -l none 2>/dev/null | head -14"]
        running: true
        stdout: StdioCollector { onStreamFinished: w.out = text.replace(/\s+$/, "") }
    }
    Timer { interval: 120000; running: w.visible; repeat: true; onTriggered: proc.running = true }

    Rectangle {
        anchors.fill: parent
        radius: 22
        DepthSheen {}
        DepthShadow { level: 2 }
        color: Qt.alpha(Config.s1, 0.94)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.06)
        clip: true
        Text {
            x: 18
            y: 14
            width: parent.width - 36
            text: w.out !== "" ? w.out : "fastfetch not found"
            color: Qt.rgba(1, 1, 1, 0.82)
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: Math.max(9, Math.min(12, Math.round(w.height / 17)))
            lineHeight: 1.12
            wrapMode: Text.NoWrap
            elide: Text.ElideRight
        }
    }
}
