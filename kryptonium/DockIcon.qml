import QtQuick
import Quickshell
import Quickshell.Widgets

Rectangle {
    id: root
    required property string appId
    property bool running: false
    property bool active: false
    property bool pill: false
    property bool magOn: false
    property real magAmt: 0.7
    property real focusPos: -100000
    property Item dockItem: null
    property bool vertical: false
    property bool showDots: true
    property int iconSize: Config.dockIconSize
    property string edge: "bottom"
    signal clicked()
    signal rightClicked()
    signal hoverChanged(bool on)

    readonly property var desktopEntry: {
        DesktopEntries.applications.values
        return DesktopEntries.heuristicLookup(appId) ?? DesktopEntries.byId(appId)
    }
    readonly property string label: desktopEntry ? desktopEntry.name : appId

    implicitWidth: iconSize
    implicitHeight: iconSize
    radius: Config.rMd - 2
    color: !pill && ma.containsMouse ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(1, 1, 1, 0)
    Behavior on color { ColorAnimation { duration: Config.ms(120); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects } }

    property real bScale: 1.0
    property real bounce: 0
    readonly property int dirSign: (edge === "bottom" || edge === "right") ? -1 : 1

    readonly property real magScale: {
        if (!pill || !magOn || !dockItem || focusPos < -50000) return 1
        const p = root.mapToItem(dockItem, width / 2, height / 2)
        const c = vertical ? p.y : p.x
        const d = c - focusPos
        const sg = iconSize * 0.9
        return 1 + magAmt * Math.exp(-(d * d) / (2 * sg * sg))
    }

    scale: pill ? magScale : bScale
    z: scale
    transformOrigin: edge === "bottom" ? Item.Bottom : edge === "top" ? Item.Top : edge === "left" ? Item.Left : Item.Right
    Behavior on scale {
        SpringAnim { token: "spatialFast" }
    }

    transform: Translate {
        x: root.vertical ? root.dirSign * root.bounce : 0
        y: root.vertical ? 0 : root.dirSign * root.bounce
    }

    SequentialAnimation {
        id: bounceAnim
        NumberAnimation { target: root; property: "bounce"; to: root.iconSize * 0.4; duration: Config.ms(170); easing.type: Easing.OutQuad }
        NumberAnimation { target: root; property: "bounce"; to: 0; duration: Config.ms(220); easing.type: Easing.OutBounce }
    }

    property bool iconFailed: false
    readonly property bool showRealIcon: Config.isSelf(appId) || (desktopEntry !== null && desktopEntry.icon.length > 0 && !iconFailed)

    readonly property string iconSource: Config.isSelf(appId) ? Qt.resolvedUrl("logo-icon.svg") : desktopEntry && desktopEntry.icon.length > 0
        ? Quickshell.iconPath(desktopEntry.icon)
        : ""

    IconImage {
        visible: root.showRealIcon
        anchors.centerIn: parent
        implicitSize: Math.round(root.iconSize * (root.pill ? 0.82 : 0.625))
        source: root.iconSource
        onStatusChanged: {
            if (status === Image.Error) root.iconFailed = true
        }
    }

    Text {
        font.family: Config.fontFamily
        visible: !root.showRealIcon
        anchors.centerIn: parent
        text: root.appId.length > 0 ? root.appId[0].toUpperCase() : "?"
        color: "white"
        font.pixelSize: Math.round(root.iconSize * 0.42)
        font.bold: true
    }

    Rectangle {
        visible: root.running && root.showDots
        readonly property bool horiz: root.edge === "bottom" || root.edge === "top"
        readonly property real len: root.active ? 12 : 4
        width: horiz ? len : 4
        height: horiz ? 4 : len
        radius: 2
        color: Config.accent
        scale: 1 / root.scale
        Behavior on width { SpringAnim { token: "spatialDefault" } }
        Behavior on height { SpringAnim { token: "spatialDefault" } }
        x: root.edge === "left" ? (root.pill ? -7 : 2)
            : root.edge === "right" ? (root.pill ? root.width + 3 : root.width - width - 2)
            : (root.width - width) / 2
        y: root.edge === "top" ? (root.pill ? -7 : 2)
            : root.edge === "bottom" ? (root.pill ? root.height + 3 : root.height - height - 2)
            : (root.height - height) / 2
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onEntered: {
            if (!root.pill) root.bScale = 1.15
            root.hoverChanged(true)
        }
        onExited: {
            if (!root.pill) root.bScale = 1.0
            root.hoverChanged(false)
        }
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                root.rightClicked()
                return
            }
            if (root.pill) {
                if (!root.running) bounceAnim.restart()
            } else {
                root.bScale = 0.9
                bounceReset.restart()
            }
            root.clicked()
        }
    }
    Timer {
        id: bounceReset
        interval: 100
        onTriggered: root.bScale = ma.containsMouse ? 1.15 : 1.0
    }
}
