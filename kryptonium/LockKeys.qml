import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQml.Models

Scope {
    id: root
    property var leds: []
    property var last: ({})
    property string msg: ""
    property bool shown: false

    Process {
        running: true
        command: ["sh", "-c", "for k in capslock numlock; do ls -d /sys/class/leds/*::$k 2>/dev/null | head -1; done"]
        stdout: StdioCollector { onStreamFinished: root.leds = text.trim().split("\n").filter(x => x !== "") }
    }

    function seen(path, v) {
        const prev = root.last[path]
        root.last[path] = v
        if (prev === undefined || prev === v) return
        const n = path.indexOf("capslock") >= 0 ? "Caps Lock" : "Num Lock"
        root.msg = n + " " + (v !== "0" ? I18n.tr("on") : I18n.tr("off"))
        root.shown = true
        hide.restart()
    }

    Instantiator {
        model: root.leds
        delegate: Scope {
            required property string modelData
            FileView {
                id: fv
                path: modelData + "/brightness"
                blockLoading: true
                printErrors: false
                onLoaded: root.seen(modelData, text().trim())
            }
            Timer {
                interval: 500
                running: true
                repeat: true
                onTriggered: fv.reload()
            }
        }
    }

    Timer { id: hide; interval: 1400; onTriggered: root.shown = false }

    PanelWindow {
        screen: Config.primary
        visible: root.shown || box.opacity > 0
        anchors.bottom: true
        margins.bottom: Config.inset("bottom", screen ? screen.name : "") + 90
        implicitWidth: box.width
        implicitHeight: box.height
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        mask: Region {}
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "kryptonium-lockkeys"

        Rectangle {
            id: box
            width: txt.implicitWidth + 44
            height: 44
            radius: height / 2
            color: Qt.rgba(0.09, 0.09, 0.11, 0.92)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.12)
            opacity: root.shown ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Config.ms(180) } }
            Text {
                id: txt
                anchors.centerIn: parent
                text: root.msg
                color: "white"
                font.pixelSize: 14
                font.bold: true
                font.family: Config.fontFamily
            }
        }
    }
}
