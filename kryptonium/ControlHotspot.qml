import QtQuick
import Quickshell
import Quickshell.Wayland

Scope {
    id: root
    required property var panel

    readonly property string lay: Config.controlLayout
    readonly property string pos: Config.controlPos
    readonly property string h: Config.hAlign(pos)
    readonly property string v: Config.vAlign(pos)
    readonly property bool wantHotspot: false

    Variants {
        model: root.wantHotspot && Config.primary ? [Config.primary] : []

        PanelWindow {
            required property var modelData
            screen: modelData

            readonly property bool full: root.lay === "sidebar" || root.lay === "dash" || root.lay === "drawer"
            readonly property bool topEdge: root.lay === "tabs" || (!full && root.v === "top")
            readonly property bool bottomEdge: !full && root.lay !== "tabs" && root.v === "bottom"
            readonly property bool sideStrip: full || (!topEdge && !bottomEdge)
            readonly property bool leftEdge: sideStrip && (root.lay === "drawer" || root.h === "left")
            readonly property bool rightEdge: sideStrip && !leftEdge
            readonly property bool alignLeft: !sideStrip && root.lay !== "tabs" && root.h === "left"
            readonly property bool alignRight: !sideStrip && root.lay !== "tabs" && root.h === "right"

            anchors.top: topEdge || (sideStrip && full)
            anchors.bottom: bottomEdge || (sideStrip && full)
            anchors.left: leftEdge || alignLeft
            anchors.right: rightEdge || alignRight
            margins.left: alignLeft ? 20 : 0
            margins.right: alignRight ? 20 : 0

            implicitWidth: sideStrip ? 6 : (root.lay === "tabs" ? 360 : 340)
            implicitHeight: sideStrip ? (full ? 0 : 340) : 6
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "kryptonium-controlhotspot"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            Timer {
                id: delay
                interval: 50
                onTriggered: if (!root.panel.panelOpen) root.panel.hoverOpen()
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
                onEntered: if (!root.panel.panelOpen) delay.restart()
                onPositionChanged: if (!root.panel.panelOpen && !delay.running) delay.restart()
                onExited: delay.stop()
            }
        }
    }
}
