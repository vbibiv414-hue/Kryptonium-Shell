import QtQuick
import Quickshell
import Quickshell.Wayland
import QtQml.Models

Scope {
    id: root
    readonly property var targets: ({
        launcher: ["launcher", "toggle"],
        controlpanel: ["controlpanel", "toggle"],
        settings: ["settings", "toggle"],
        lock: ["lock", "lock"],
        wallpaper: ["wallpaper", "toggle"],
        switcher: ["switcher", "next"]
    })

    function run(k) {
        const a = (Config.styleCfg.corners || {})[k]
        const t = root.targets[a]
        if (t) Quickshell.execDetached(["qs", "-c", "kryptonium", "ipc", "call", t[0], t[1]])
    }

    Instantiator {
        model: [
            { k: "tl", top: true, left: true },
            { k: "tr", top: true, left: false },
            { k: "bl", top: false, left: true },
            { k: "br", top: false, left: false }
        ]
        delegate: PanelWindow {
            required property var modelData
            screen: Config.primary
            visible: !!root.targets[(Config.styleCfg.corners || {})[modelData.k]]
            anchors.top: modelData.top
            anchors.bottom: !modelData.top
            anchors.left: modelData.left
            anchors.right: !modelData.left
            implicitWidth: 4
            implicitHeight: 4
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "kryptonium-corner"

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onEntered: dwell.restart()
                onExited: dwell.stop()
            }
            Timer {
                id: dwell
                interval: 250
                onTriggered: root.run(modelData.k)
            }
        }
    }
}
