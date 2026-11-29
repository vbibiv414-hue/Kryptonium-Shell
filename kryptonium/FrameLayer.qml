import Quickshell
import Quickshell.Wayland
import QtQuick

Scope {

    Variants {
        model: Config.barVariant === "frame" ? Quickshell.screens : []

        Scope {
            id: sc
            required property var modelData
            readonly property string side: Config.barPosition
            readonly property int fw: Config.snapPx(Config.frameCfg.thick, modelData)
            readonly property real bt: Config.barThick[modelData.name] !== undefined ? Config.barThick[modelData.name] : Config.barHeight
            readonly property real wt: Config.barThick[modelData.name + "#w"] !== undefined ? Config.barThick[modelData.name + "#w"] : Config.barHeight + 4
            function extra(side) {
                return Config.dockCfg.attach && Config.dockPosition === side ? (Config.dockReserve[modelData.name] || 0) : 0
            }
            readonly property color tint: Qt.alpha(Config.s2, Config.barOpacity / 100)
            readonly property real sw: modelData.width
            readonly property real sh: modelData.height
            readonly property real il: (side === "left" ? wt : fw)
            readonly property real ir: (side === "right" ? wt : fw)
            readonly property real it: (side === "top" ? wt : fw)
            readonly property real ib: (side === "bottom" ? wt : fw)
            readonly property real rad: Math.max(0, Math.min(Config.frameCfg.round, (sw - il - ir) / 2, (sh - it - ib) / 2))

            PanelWindow {
                id: band
                screen: sc.modelData
                anchors { top: true; bottom: true; left: true; right: true }
                margins.top: sc.side === "top" ? sc.bt : 0
                margins.bottom: sc.side === "bottom" ? sc.bt : 0
                margins.left: sc.side === "left" ? sc.bt : 0
                margins.right: sc.side === "right" ? sc.bt : 0
                color: "transparent"
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Top
                WlrLayershell.namespace: "kryptonium-frame"
                mask: Region {}

                readonly property real bw: 6000
                readonly property real ml: sc.side === "left" ? sc.bt : 0
                readonly property real mr: sc.side === "right" ? sc.bt : 0
                readonly property real mt: sc.side === "top" ? sc.bt : 0
                readonly property real mb: sc.side === "bottom" ? sc.bt : 0

                Rectangle {
                    x: sc.il - band.ml - band.bw
                    y: sc.it - band.mt - band.bw
                    width: band.width - (sc.il - band.ml) - (sc.ir - band.mr) + band.bw * 2
                    height: band.height - (sc.it - band.mt) - (sc.ib - band.mb) + band.bw * 2
                    color: "transparent"
                    border.width: band.bw
                    border.color: sc.tint
                    topLeftRadius: band.bw
                    topRightRadius: band.bw
                    bottomLeftRadius: band.bw
                    bottomRightRadius: band.bw
                }
            }

            PanelWindow {
                screen: sc.modelData
                visible: sc.side !== "left"
                anchors { left: true; top: true; bottom: true }
                implicitWidth: sc.fw + sc.extra("left")
                color: "transparent"
                mask: Region {}
            }
            PanelWindow {
                screen: sc.modelData
                visible: sc.side !== "right"
                anchors { right: true; top: true; bottom: true }
                implicitWidth: sc.fw + sc.extra("right")
                color: "transparent"
                mask: Region {}
            }
            PanelWindow {
                screen: sc.modelData
                visible: sc.side !== "top"
                anchors { top: true; left: true; right: true }
                implicitHeight: sc.fw + sc.extra("top")
                color: "transparent"
                mask: Region {}
            }
            PanelWindow {
                screen: sc.modelData
                visible: sc.side !== "bottom"
                anchors { bottom: true; left: true; right: true }
                implicitHeight: sc.fw + sc.extra("bottom")
                color: "transparent"
                mask: Region {}
            }

            PanelWindow {
                screen: sc.modelData
                visible: sc.rad > 0.5
                anchors.top: true
                anchors.left: true
                margins.top: sc.it
                margins.left: sc.il
                implicitWidth: Config.snapPx(Math.ceil(sc.rad), sc.modelData)
                implicitHeight: Config.snapPx(Math.ceil(sc.rad), sc.modelData)
                color: "transparent"
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Top
                WlrLayershell.namespace: "kryptonium-frame-corner"
                mask: Region {}

                Item {
                    anchors.fill: parent
                    clip: true
                    Rectangle {
                        readonly property real s: sc.rad
                        x: s - s * 2
                        y: s - s * 2
                        width: s * 4
                        height: s * 4
                        radius: s * 2
                        color: "transparent"
                        antialiasing: true
                        border.width: s
                        border.color: sc.tint
                    }
                }
            }

            PanelWindow {
                screen: sc.modelData
                visible: sc.rad > 0.5
                anchors.top: true
                anchors.right: true
                margins.top: sc.it
                margins.right: sc.ir
                implicitWidth: Config.snapPx(Math.ceil(sc.rad), sc.modelData)
                implicitHeight: Config.snapPx(Math.ceil(sc.rad), sc.modelData)
                color: "transparent"
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Top
                WlrLayershell.namespace: "kryptonium-frame-corner"
                mask: Region {}

                Item {
                    anchors.fill: parent
                    clip: true
                    Rectangle {
                        readonly property real s: sc.rad
                        x: 0 - s * 2
                        y: s - s * 2
                        width: s * 4
                        height: s * 4
                        radius: s * 2
                        color: "transparent"
                        antialiasing: true
                        border.width: s
                        border.color: sc.tint
                    }
                }
            }

            PanelWindow {
                screen: sc.modelData
                visible: sc.rad > 0.5
                anchors.bottom: true
                anchors.left: true
                margins.bottom: sc.ib
                margins.left: sc.il
                implicitWidth: Config.snapPx(Math.ceil(sc.rad), sc.modelData)
                implicitHeight: Config.snapPx(Math.ceil(sc.rad), sc.modelData)
                color: "transparent"
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Top
                WlrLayershell.namespace: "kryptonium-frame-corner"
                mask: Region {}

                Item {
                    anchors.fill: parent
                    clip: true
                    Rectangle {
                        readonly property real s: sc.rad
                        x: s - s * 2
                        y: 0 - s * 2
                        width: s * 4
                        height: s * 4
                        radius: s * 2
                        color: "transparent"
                        antialiasing: true
                        border.width: s
                        border.color: sc.tint
                    }
                }
            }

            PanelWindow {
                screen: sc.modelData
                visible: sc.rad > 0.5
                anchors.bottom: true
                anchors.right: true
                margins.bottom: sc.ib
                margins.right: sc.ir
                implicitWidth: Config.snapPx(Math.ceil(sc.rad), sc.modelData)
                implicitHeight: Config.snapPx(Math.ceil(sc.rad), sc.modelData)
                color: "transparent"
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Top
                WlrLayershell.namespace: "kryptonium-frame-corner"
                mask: Region {}

                Item {
                    anchors.fill: parent
                    clip: true
                    Rectangle {
                        readonly property real s: sc.rad
                        x: 0 - s * 2
                        y: 0 - s * 2
                        width: s * 4
                        height: s * 4
                        radius: s * 2
                        color: "transparent"
                        antialiasing: true
                        border.width: s
                        border.color: sc.tint
                    }
                }
            }
        }
    }
}
