import Quickshell
import Quickshell.Wayland
import Qt5Compat.GraphicalEffects
import QtQuick

Variants {
    model: (Compositor.name === "niri" && Config.backdropCfg.on && Config.backdropRuleOk) ? Quickshell.screens : []

    PanelWindow {
        id: win
        required property var modelData
        screen: modelData

        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "kryptonium-backdrop"
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: Config.backdropCfg.color

        readonly property var cfg: Config.backdropCfg

        Item {
            visible: win.cfg.mode === "wallpaper"
            width: parent.width / 4
            height: parent.height / 4
            scale: 4
            transformOrigin: Item.TopLeft

            Image {
                id: src
                anchors.fill: parent
                visible: false
                source: (win.cfg.mode === "wallpaper" && Wallpaper.path !== "") ? "file://" + Wallpaper.path : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 480
                sourceSize.height: 270
            }
            FastBlur {
                anchors.fill: parent
                source: src
                radius: Math.max(0, win.cfg.blur / 4)
            }
        }
        Rectangle {
            anchors.fill: parent
            visible: win.cfg.mode === "wallpaper"
            color: win.cfg.tint
            opacity: win.cfg.dim / 100
        }
    }
}
