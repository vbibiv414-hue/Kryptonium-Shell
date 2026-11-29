import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick

Scope {
    id: root
    property bool mic: false
    property bool cam: false
    property bool scr: false
    readonly property bool on: Config.styleCfg.privacy !== false
    readonly property bool any: on && (mic || cam || scr)

    Process {
        id: poll
        command: ["python3", Quickshell.env("HOME") + "/.config/quickshell/kryptonium/privacy.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split(" ")
                root.mic = f.indexOf("mic") >= 0
                root.cam = f.indexOf("cam") >= 0
                root.scr = f.indexOf("scr") >= 0
            }
        }
    }
    Timer {
        interval: 4000
        running: root.on
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!poll.running) poll.running = true
    }

    PanelWindow {
        screen: Config.primary
        visible: root.any
        anchors.top: true
        anchors.right: true
        margins.top: Config.inset("top", screen ? screen.name : "") + 8
        margins.right: Config.inset("right", screen ? screen.name : "") + 8
        implicitWidth: row.implicitWidth + 20
        implicitHeight: 30
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        mask: Region {}
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "kryptonium-privacy"

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: Config.s2
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.1)
            Row {
                id: row
                anchors.centerIn: parent
                spacing: 8
                Text { visible: root.mic; text: "\uf130"; color: "#ff9f43"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 14 }
                Text { visible: root.cam; text: "\uf030"; color: "#2ed573"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 14 }
                Text { visible: root.scr; text: "\uf108"; color: "#54a0ff"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 14 }
            }
        }
    }
}
