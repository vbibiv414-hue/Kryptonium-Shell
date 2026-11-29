import QtQuick
import Quickshell
import Quickshell.Wayland

Scope {
    id: root
    readonly property int secs: Number(Config.styleCfg.idleLock !== undefined ? Config.styleCfg.idleLock : 30)
    readonly property int grace: 8
    property int left: 0

    IdleMonitor {
        enabled: root.secs > root.grace + 2 && !Tools.keepAwake && !Lock.locked
        timeout: Math.max(root.secs - root.grace, 1)
        onIsIdleChanged: {
            if (isIdle) {
                root.left = root.grace
                tick.start()
            } else {
                tick.stop()
                root.left = 0
            }
        }
    }

    Timer {
        id: tick
        interval: 1000
        repeat: true
        onTriggered: root.left = Math.max(0, root.left - 1)
    }

    PanelWindow {
        screen: Config.primary
        visible: root.left > 0
        anchors.bottom: true
        margins.bottom: Config.inset("bottom", screen ? screen.name : "") + 90
        implicitWidth: label.implicitWidth + 40
        implicitHeight: 40
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        mask: Region {}
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "kryptonium-lockwarn"

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: Qt.rgba(0.09, 0.09, 0.11, 0.92)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.12)
            Text {
                id: label
                anchors.centerIn: parent
                text: I18n.tr("Locking in") + " " + root.left + " s"
                color: "white"
                font.pixelSize: 13
                font.family: Config.fontFamily
            }
        }
    }
}
