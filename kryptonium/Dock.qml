import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

Scope {
    id: root

    readonly property string edge: Config.dockPosition
    readonly property bool dockVertical: edge === "left" || edge === "right"
    readonly property bool pill: Config.dockCfg.style === "pill"
    readonly property bool expandMode: Config.dockCfg.reveal !== "slide"
    readonly property bool magOn: pill && Config.dockCfg.magnify
    readonly property real magAmt: Config.dockCfg.strength / 100
    readonly property color tint: Qt.alpha(Config.s2, Config.barOpacity / 100)

    Variants {
        model: Config.dockEnabled ? Quickshell.screens : []

        PanelWindow {
            required property var modelData
            screen: modelData
            readonly property real zone: Config.dockReserve[modelData.name] || 0
            visible: zone > 0
            color: "transparent"
            exclusionMode: ExclusionMode.Normal
            exclusiveZone: zone
            WlrLayershell.namespace: "kryptonium-dock-zone"
            mask: Region {}
            anchors.top: root.edge === "top" || root.dockVertical
            anchors.bottom: root.edge === "bottom" || root.dockVertical
            anchors.left: root.edge === "left" || !root.dockVertical
            anchors.right: root.edge === "right" || !root.dockVertical
            implicitWidth: root.dockVertical ? zone : 0
            implicitHeight: root.dockVertical ? 0 : zone
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            visible: anyAppRunning
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"

            readonly property string screenName: modelData.name
            readonly property real screenLen: root.dockVertical ? modelData.height : modelData.width
            readonly property int iconCount: Config.pinnedApps.length + dockLogic.extraRunning.length
            readonly property int manualIcon: Math.round(Config.dockIconSize * Config.dockScale(screenName) / 100)
            readonly property int fitIcon: iconCount > 0
                ? Math.floor((screenLen - 96 - (iconCount - 1) * 10) / iconCount) : manualIcon
            readonly property int iconSize: Math.max(20,
                Config.autoFit(screenName) ? Math.min(manualIcon, fitIcon) : manualIcon)

            readonly property bool anyAppRunning: ToplevelManager.toplevels.values.length > 0
            property bool hoverHeld: false
            property string menuApp: ""
            property var menuList: []
            property Item menuAnchor: null
            property string tipText: ""
            property Item tipAnchor: null
            readonly property bool expanded: anyAppRunning && (!Config.dockAutoHide || hoverHeld || menuApp !== "")

            readonly property real edgeGap: (10 + Config.edgeInset(root.edge, screenName))
            readonly property real padLong: root.pill ? 14 : 12
            readonly property real bodyT: iconSize + (root.pill ? 16 : 8)
            readonly property real fullLen: Math.min(
                (root.dockVertical ? dockGrid.implicitHeight : dockGrid.implicitWidth) + padLong * 2,
                screenLen - 2 * (edgeGap + 40))
            readonly property real handleLen: 64
            readonly property real handleT: 5
            readonly property int thick: Math.ceil(edgeGap + bodyT + (root.magOn ? 150 : 60) + (menuApp !== "" ? 150 : 0))

            exclusionMode: ExclusionMode.Ignore

            readonly property real reserve: anyAppRunning && !Config.dockAutoHide ? Math.round(bodyT + 10) : 0
            onReserveChanged: Config.setDockReserve(screenName, reserve)
            Component.onCompleted: Config.setDockReserve(screenName, reserve)
            Component.onDestruction: Config.setDockReserve(screenName, 0)

            Timer {
                id: hideDelay
                interval: 380
                onTriggered: win.hoverHeld = false
            }

            mask: Region { item: win.menuApp !== "" ? zone : hoverZone }

            Item {
                id: zone
                anchors.fill: parent

                HoverHandler {
                    onHoveredChanged: {
                        if (hovered) {
                            hideDelay.stop()
                            win.hoverHeld = true
                        } else {
                            hideDelay.restart()
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    visible: win.menuApp !== ""
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onPressed: win.menuApp = ""
                }

                Item {
                    id: hoverZone
                    readonly property real band: win.expanded || !root.expandMode
                        ? (win.expanded ? win.edgeGap + win.bodyT + (root.magOn ? 90 : 24) : 6)
                        : win.edgeGap + win.handleT + 8
                    readonly property real along: win.expanded
                        ? Math.min(win.screenLen, dock.length + 200)
                        : (root.expandMode ? Math.min(win.screenLen, win.handleLen + 220) : win.screenLen)
                    width: root.dockVertical ? band : along
                    height: root.dockVertical ? along : band
                    x: root.dockVertical
                        ? (root.edge === "right" ? zone.width - width : 0)
                        : (zone.width - width) / 2
                    y: root.dockVertical
                        ? (zone.height - height) / 2
                        : (root.edge === "bottom" ? zone.height - height : 0)
                }

                Rectangle {
                    id: dock
                    property real focusPos: -100000
                    property real prog: (win.expanded || !root.expandMode) ? 1 : 0
                    Behavior on prog {
                        enabled: root.expandMode
                        SpringAnim { token: "spatialDefault" }
                    }
                    readonly property real thickNow: win.handleT + (win.bodyT - win.handleT) * prog
                    readonly property real length: win.handleLen + (win.fullLen - win.handleLen) * prog
                    width: Math.round(root.dockVertical ? thickNow : length)
                    height: Math.round(root.dockVertical ? length : thickNow)
                    x: Math.round(root.dockVertical
                        ? (root.edge === "left" ? win.edgeGap : win.width - width - win.edgeGap)
                        : (win.width - width) / 2)
                    y: Math.round(root.dockVertical
                        ? (win.height - height) / 2
                        : (root.edge === "top" ? win.edgeGap : win.height - height - win.edgeGap))

                    opacity: root.expandMode || win.expanded ? 1 : 0
                    enabled: root.expandMode || win.expanded
                    Behavior on opacity {
                        enabled: !root.expandMode
                        SpringAnim { token: "effectsDefault" }
                    }
                    clip: root.expandMode && prog < 0.999

                    transform: Translate {
                        property real off: (root.expandMode || win.expanded) ? 0 : 20
                        Behavior on off {
                            enabled: !root.expandMode
                            SpringAnim { token: "spatialFast" }
                        }
                        x: root.dockVertical ? (root.edge === "left" ? -off : off) : 0
                        y: root.dockVertical ? 0 : (root.edge === "top" ? -off : off)
                    }

                    radius: root.pill ? Math.min(Config.radius + 12, Math.min(width, height) / 2) : Config.radius
                    color: root.tint
                    border.width: 1
                    border.color: root.pill ? "#30ffffff" : "#26ffffff"

                    HoverHandler {
                        onPointChanged: dock.focusPos = root.dockVertical ? point.position.y : point.position.x
                        onHoveredChanged: if (!hovered) dock.focusPos = -100000
                    }

                    GridLayout {
                        id: dockGrid
                        anchors.centerIn: parent
                        enabled: dock.prog > 0.6
                        opacity: Math.max(0, Math.min(1, (dock.prog - 0.3) / 0.7))
                        columns: root.dockVertical ? 1 : 100
                        rowSpacing: 10
                        columnSpacing: 10

                        Repeater {
                            model: Config.pinnedApps
                            DockIcon {
                                id: pinIcon
                                required property string modelData
                                Layout.alignment: Qt.AlignCenter
                                appId: modelData
                                iconSize: win.iconSize
                                edge: root.edge
                                vertical: root.dockVertical
                                pill: root.pill
                                magOn: root.magOn
                                magAmt: root.magAmt
                                focusPos: dock.focusPos
                                dockItem: dock
                                showDots: Config.dockCfg.dots
                                running: dockLogic.isRunning(modelData)
                                active: dockLogic.isActive(modelData)
                                onClicked: {
                                    win.menuApp = ""
                                    dockLogic.launchOrFocus(modelData)
                                }
                                onRightClicked: dockLogic.openMenu(win, pinIcon)
                                onHoverChanged: on => {
                                    if (on) { win.tipAnchor = pinIcon; win.tipText = pinIcon.label }
                                    else if (win.tipAnchor === pinIcon) win.tipAnchor = null
                                }
                            }
                        }

                        Rectangle {
                            visible: dockLogic.extraRunning.length > 0
                            Layout.alignment: Qt.AlignCenter
                            Layout.preferredWidth: root.dockVertical ? 32 : 1
                            Layout.preferredHeight: root.dockVertical ? 1 : 32
                            color: Config.s4
                        }

                        Repeater {
                            model: dockLogic.extraRunning
                            DockIcon {
                                id: extraIcon
                                required property string modelData
                                Layout.alignment: Qt.AlignCenter
                                appId: modelData
                                iconSize: win.iconSize
                                edge: root.edge
                                vertical: root.dockVertical
                                pill: root.pill
                                magOn: root.magOn
                                magAmt: root.magAmt
                                focusPos: dock.focusPos
                                dockItem: dock
                                showDots: Config.dockCfg.dots
                                running: true
                                active: dockLogic.isActive(modelData)
                                onClicked: {
                                    win.menuApp = ""
                                    dockLogic.launchOrFocus(modelData)
                                }
                                onRightClicked: dockLogic.openMenu(win, extraIcon)
                                onHoverChanged: on => {
                                    if (on) { win.tipAnchor = extraIcon; win.tipText = extraIcon.label }
                                    else if (win.tipAnchor === extraIcon) win.tipAnchor = null
                                }
                            }
                        }
                    }
                }


                Rectangle {
                    DepthSheen {}
                    readonly property bool want: root.pill && win.tipAnchor !== null && win.menuApp === "" && win.expanded && dock.prog > 0.9
                    readonly property point c: win.tipAnchor
                        ? win.tipAnchor.mapToItem(zone, win.tipAnchor.width / 2, win.tipAnchor.height / 2)
                        : Qt.point(0, 0)
                    readonly property real gap: 8 + (root.magOn ? win.iconSize * root.magAmt : 0)
                    visible: opacity > 0.01
                    opacity: want ? 1 : 0
                    Behavior on opacity { SpringAnim { token: "effectsFast" } }
                    width: tipLabel.implicitWidth + 20
                    height: 26
                    radius: 13
                    color: Qt.alpha(Config.s2, Config.glassOn ? 0.5 : 0.902)
                    border.width: 1
                    border.color: "#26ffffff"
                    x: root.dockVertical
                        ? (root.edge === "right" ? dock.x - width - gap : dock.x + dock.width + gap)
                        : Math.max(4, Math.min(zone.width - width - 4, c.x - width / 2))
                    y: root.dockVertical
                        ? Math.max(4, Math.min(zone.height - height - 4, c.y - height / 2))
                        : (root.edge === "bottom" ? dock.y - height - gap : dock.y + dock.height + gap)
                    Text {
                        id: tipLabel
                        anchors.centerIn: parent
                        text: win.tipText
                        color: "white"
                        font.family: Config.fontFamily
                        font.pixelSize: 12
                    }
                }

                Rectangle {
                    DepthSheen {}
                    DepthShadow { level: 3 }
                    readonly property point c: win.menuAnchor
                        ? win.menuAnchor.mapToItem(zone, win.menuAnchor.width / 2, win.menuAnchor.height / 2)
                        : Qt.point(0, 0)
                    readonly property real gap: 10 + (root.magOn ? win.iconSize * 0.2 : 0)
                    property bool open: win.menuApp !== ""
                    visible: opacity > 0.01
                    opacity: open ? 1 : 0
                    scale: open ? 1 : 0.92
                    Behavior on opacity { SpringAnim { token: "effectsFast" } }
                    Behavior on scale { SpringAnim { token: "spatialDefault" } }
                    width: 176
                    height: menuCol.implicitHeight + 12
                    radius: Config.rLg
                    color: Qt.alpha(Config.s2, Config.glassOn ? 0.5 : 0.941)
                    border.width: 1
                    border.color: "#30ffffff"
                    transformOrigin: root.edge === "bottom" ? Item.Bottom
                        : root.edge === "top" ? Item.Top
                        : root.edge === "left" ? Item.Left : Item.Right
                    x: root.dockVertical
                        ? (root.edge === "right" ? dock.x - width - gap : dock.x + dock.width + gap)
                        : Math.max(4, Math.min(zone.width - width - 4, c.x - width / 2))
                    y: root.dockVertical
                        ? Math.max(4, Math.min(zone.height - height - 4, c.y - height / 2))
                        : (root.edge === "bottom" ? dock.y - height - gap : dock.y + dock.height + gap)

                    MouseArea { anchors.fill: parent }

                    Column {
                        id: menuCol
                        anchors.fill: parent
                        anchors.margins: 6
                        spacing: 2

                        Repeater {
                            model: win.menuList
                            Rectangle {
                                id: mi
                                required property var modelData
                                width: menuCol.width
                                height: 30
                                radius: Config.rMd - 2
                                color: mia.containsMouse
                                    ? (modelData.act === "close" ? "#40ff5a5a" : "#22ffffff")
                                    : "transparent"
                                Behavior on color { ColorAnimation { duration: Config.ms(90); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects } }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.left: parent.left
                                    anchors.leftMargin: 12
                                    text: mi.modelData.label
                                    color: mi.modelData.act === "close" && mia.containsMouse ? "#ff8a8a" : "white"
                                    font.family: Config.fontFamily
                                    font.pixelSize: 13
                                }
                                MouseArea {
                                    id: mia
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: {
                                        const app = win.menuApp
                                        win.menuApp = ""
                                        dockLogic.menuAction(mi.modelData.act, app)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Item {
        id: dockLogic

        function runningAppIds() {
            const ids = []
            for (const t of ToplevelManager.toplevels.values) {
                const id = t.appId
                if (id && !ids.includes(id)) ids.push(id)
            }
            return ids
        }
        function same(a, b) { return a.toLowerCase() === b.toLowerCase() }

        property var runningIds: runningAppIds()
        property var extraRunning: runningIds.filter(id => !Config.pinnedApps.some(p => same(p, id)))
        readonly property string activeId: ToplevelManager.activeToplevel && ToplevelManager.activeToplevel.appId
            ? ToplevelManager.activeToplevel.appId : ""

        function isRunning(appId) { return runningIds.some(id => same(id, appId)) }
        function isActive(appId) { return activeId !== "" && same(activeId, appId) }
        function isPinned(appId) { return Config.pinnedApps.some(p => same(p, appId)) }

        function findToplevel(appId) {
            return ToplevelManager.toplevels.values.find(t => t.appId && same(t.appId, appId))
        }

        function runNew(appId) {
            const entry = DesktopEntries.heuristicLookup(appId) ?? DesktopEntries.byId(appId)
            if (entry) entry.execute()
            else Quickshell.execDetached([appId])
        }

        function launchOrFocus(appId) {
            const toplevel = findToplevel(appId)
            if (toplevel) {
                toplevel.activate()
                return
            }
            runNew(appId)
        }

        function openMenu(win, icon) {
            const run = isRunning(icon.appId)
            const list = [{ label: run ? I18n.tr("New window") : I18n.tr("Open"), act: "open" },
                          { label: isPinned(icon.appId) ? I18n.tr("Unpin from dock") : I18n.tr("Pin to dock"), act: "pin" }]
            if (run) list.push({ label: I18n.tr("Close"), act: "close" })
            win.menuList = list
            win.menuAnchor = icon
            win.tipAnchor = null
            win.menuApp = icon.appId
        }

        function menuAction(act, appId) {
            if (act === "open") {
                runNew(appId)
            } else if (act === "pin") {
                const cur = Config.pinnedApps.slice()
                const i = cur.findIndex(p => same(p, appId))
                if (i >= 0) cur.splice(i, 1)
                else cur.push(appId)
                Config.pinnedApps = cur
            } else if (act === "close") {
                for (const t of ToplevelManager.toplevels.values)
                    if (t.appId && same(t.appId, appId)) t.close()
            }
        }

        Timer {
            id: refreshTimer
            interval: 120
            onTriggered: dockLogic.runningIds = dockLogic.runningAppIds()
        }
        Connections {
            target: ToplevelManager.toplevels
            function onValuesChanged() { refreshTimer.restart() }
        }
    }
}
