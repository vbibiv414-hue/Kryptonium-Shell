import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects

PanelWindow {
    id: bar
    required property var modelData
    screen: modelData

    signal wallpaperRequested()
    signal settingsToggled()
    signal powerRequested()

    readonly property bool vertical: Config.barPosition === "left" || Config.barPosition === "right"
    readonly property int pillRadius: Config.rMd
    readonly property bool joined: (Config.barStyle === "joined" && Config.barVariant !== "solid" && Config.barVariant !== "noctalia" && Config.barLayout !== "triple") || Config.barFlat
    readonly property bool solid: Config.barSolid
    readonly property real pillA: Config.pillCfg.widget >= 0 ? Config.pillCfg.widget / 100 : (solid ? 0 : 1)
    readonly property real wsA: Config.pillCfg.ws >= 0 ? Config.pillCfg.ws / 100 : (solid ? 0 : 1)
    function pillBg(a) { return a <= 0.005 ? "transparent" : Qt.alpha(Qt.lighter(Config.s3, 1.55), a) }
    function pillHv(a) { return a < 0.08 ? "#26ffffff" : Qt.alpha(Config.s4, Math.min(1, a + 0.15)) }
    readonly property bool triple: Config.barLayout === "triple" && !joined
    readonly property bool noc: Config.barVariant === "noctalia"
    readonly property int edge: (Config.barFlat || solid) ? 0 : 16
    readonly property real islRadius: Config.barFlat ? 0 : (Config.barPill ? Math.round(Config.barHeight / 2) : Config.radius)
    readonly property int gapPx: Config.barGap

    readonly property string screenName: modelData.name
    readonly property real screenLen: vertical ? modelData.height : modelData.width
    readonly property real needLen: (vertical ? startIsland.height + endIsland.height + (triple ? centerIsland.height : 0)
                                              : startIsland.width + endIsland.width + (triple ? centerIsland.width : 0)) + edge * 2 + 12
    readonly property real fitScale: (screenLen > 0 && needLen > 44) ? Math.min(1, screenLen / needLen) : 1
    readonly property real userScale: Config.barScale(screenName) / 100
    readonly property real s: Math.max(0.4, Math.min(1.6,
        Config.autoFit(screenName) ? Math.min(userScale, fitScale) : userScale))

    anchors.top: !vertical ? Config.barPosition === "top" : true
    anchors.bottom: !vertical ? Config.barPosition === "bottom" : true
    anchors.left: vertical ? Config.barPosition === "left" : true
    anchors.right: vertical ? Config.barPosition === "right" : true
    margins.top: Config.barPosition === "top" ? gapPx : 0
    margins.bottom: Config.barPosition === "bottom" ? gapPx : 0
    margins.left: Config.barPosition === "left" ? gapPx : 0
    margins.right: Config.barPosition === "right" ? gapPx : 0
    implicitHeight: Config.snapPx(Math.round((Config.barHeight + 4) * s), modelData)
    implicitWidth: Config.snapPx(Math.round((Config.barHeight + 4) * s), modelData)
    color: "transparent"
    mask: Region { item: bar.solid ? solidBg : zoom }

    SystemClock { id: sysClock; precision: SystemClock.Minutes }

    function miniActive(m) {
        return Config.barWidgets[m.k] && !(m.k === "battery" && SysStats.battery < 0 && SysStats.polled)
    }
    readonly property var miniStart: Config.barMini.filter(m => m.s === "start" && miniActive(m))
    readonly property var miniEnd: Config.barMini.filter(m => m.s === "end" && miniActive(m))
    readonly property var miniMid: Config.barMini.filter(m => m.s === "mid" && miniActive(m))
    readonly property var mixSink: Pipewire.defaultAudioSink

    property string popKey: ""
    property Item popItem: null
    property rect popRect: Qt.rect(0, 0, 1, 1)
    function popHover(it, on) {
        if (on) {
            if (!Config.barPopouts || Config.barEdit || it.k === "script") return
            popClose.stop()
            const a = it.mapToItem(null, 0, 0)
            const b = it.mapToItem(null, it.width, it.height)
            popRect = Qt.rect(Math.min(a.x, b.x), Math.min(a.y, b.y), Math.abs(b.x - a.x), Math.abs(b.y - a.y))
            popItem = it
            popKey = it.k
        } else {
            popClose.restart()
        }
    }
    function popKeep() { popClose.stop() }
    function popLeave() { popClose.restart() }
    Timer {
        id: popClose
        interval: 320
        onTriggered: { bar.popKey = ""; bar.popItem = null }
    }
    BarPopout { bar: bar }
    PwObjectTracker { objects: Config.barWidgets.volume ? [Pipewire.defaultAudioSink] : [] }

    Component {
        id: miniDelegate

        Rectangle {
            id: mw
            required property var modelData
            readonly property string k: modelData.k
            readonly property bool isMini: true
            readonly property real sz: modelData.z ? modelData.z : 1
            property real dragOff: 0
            property bool dragging: false
            readonly property real vol: bar.mixSink && bar.mixSink.audio ? bar.mixSink.audio.volume : 0
            readonly property bool muted: bar.mixSink && bar.mixSink.audio ? bar.mixSink.audio.muted : false
            readonly property bool hasFill: k === "cpu" || k === "ram" || k === "battery" || k === "volume"
            readonly property real level: k === "cpu" ? SysStats.cpu / 100 : (k === "ram" ? SysStats.ram / 100 : (k === "battery" ? Math.max(0, SysStats.battery) / 100 : (muted ? 0 : Math.min(1, vol))))
            readonly property bool low: k === "battery" && SysStats.battery >= 0 && SysStats.battery <= 20 && !SysStats.charging
            readonly property string iconName: k === "script" ? "terminal" : k === "net" ? "wifi" : k === "cpu" ? "cpu" : k === "ram" ? "memory-stick" : k === "calendar" ? "calendar" : (k === "temp" ? "thermometer" : (k === "battery" ? (SysStats.charging ? "battery-charging" : (low ? "battery-low" : "battery")) : (k === "volume" ? (muted ? "volume-x" : "volume-2") : "")))
            readonly property string labelText: k === "cpu" ? "CPU" : (k === "ram" ? "RAM" : (k === "calendar" ? Qt.formatDate(sysClock.date, "ddd") : ""))
            readonly property string valueText: {
                if (k === "cpu") return SysStats.cpu + "%"
                if (k === "ram") return SysStats.ram + "%"
                if (k === "temp") return SysStats.temp + "\u00B0"
                if (k === "battery") return SysStats.battery + "%"
                if (k === "volume") return muted ? "mute" : Math.round(vol * 100) + "%"
                if (k === "script") return ScriptWidget.text
                if (k === "calendar") return Qt.formatDate(sysClock.date, "d")
                const r = SysStats.rxKbps
                return r >= 1024 ? (r / 1024).toFixed(1) + "M" : Math.round(r) + "K"
            }
            readonly property bool lit: k === "net" || (k === "volume" && !muted)
            readonly property color inkColor: lit ? Config.s2 : "#e4e4e8"

            Layout.alignment: Qt.AlignCenter
            implicitWidth: (vertical ? Math.max(28, mwCol.implicitWidth + 10) : mwRow.implicitWidth + 20) * sz
            implicitHeight: (vertical ? mwCol.implicitHeight + 14 : 26) * sz
            radius: Math.min(width, height) / 2
            color: lit ? Qt.alpha(Config.accent, 0.92) : bar.pillBg(bar.pillA)
            Behavior on color { ColorAnimation { duration: Config.ms(160) } }
            z: dragging ? 10 : 0
            opacity: dragging ? 0.85 : 1
            transform: Translate { x: vertical ? 0 : mw.dragOff; y: vertical ? mw.dragOff : 0 }
            HoverHandler { id: mwHover; onHoveredChanged: bar.popHover(mw, hovered) }
            scale: mwHover.hovered && !Config.barEdit && Config.fxCfg.lift ? 1.09 : 1
            Behavior on scale { SpringAnim { token: "spatialDefault" } }
            Component.onCompleted: SysStats.users += 1
            Component.onDestruction: SysStats.users -= 1

            Rectangle {
                visible: mw.hasFill && !vertical
                x: 14
                y: parent.height - height - 3
                height: 2.5
                radius: height / 2
                width: Math.max(4, (parent.width - 28) * mw.level)
                color: mw.low ? "#ff6b6b" : (mw.lit ? mw.inkColor : Config.accent)
                Behavior on width { SpringAnim { token: "spatialDefault" } }
            }

            MouseArea {
                anchors.fill: parent
                enabled: mw.k === "script" && !Config.barEdit && ScriptWidget.click !== ""
                cursorShape: Qt.PointingHandCursor
                onClicked: ScriptWidget.runClick()
            }

            Row {
                id: mwRow
                visible: !vertical
                scale: mw.sz
                anchors.centerIn: parent
                anchors.verticalCenterOffset: mw.hasFill ? -1 : 0
                spacing: 6
                Ico { visible: mw.iconName !== ""; anchors.verticalCenter: parent.verticalCenter; name: mw.iconName; size: 15; color: mw.low ? "#ff6b6b" : (mw.k === "calendar" ? Config.accent : mw.inkColor) }
                Text { visible: mw.k === "calendar"; anchors.verticalCenter: parent.verticalCenter; text: mw.labelText; color: Config.accent; font.family: Config.fontFamily; font.pixelSize: Config.fontSize; font.bold: true }
                Text { anchors.verticalCenter: parent.verticalCenter; text: mw.valueText; color: mw.inkColor; font.family: Config.fontFamily; font.pixelSize: Config.fontSize; font.bold: true }
            }
            Column {
                id: mwCol
                visible: vertical
                scale: mw.sz
                anchors.centerIn: parent
                spacing: 2
                Ico { visible: mw.iconName !== ""; anchors.horizontalCenter: parent.horizontalCenter; name: mw.iconName; size: 15; color: mw.low ? "#ff6b6b" : mw.inkColor }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: mw.valueText; color: mw.inkColor; font.family: Config.fontFamily; font.pixelSize: Math.max(9, Config.fontSize - 2); font.bold: true }
            }

            MouseArea {
                anchors.fill: parent
                enabled: Config.barEdit
                z: 1
                cursorShape: Qt.SizeAllCursor
                property real startPos: 0
                function axisPos(mouse) {
                    const pt = mapToItem(mw.parent, mouse.x, mouse.y)
                    return vertical ? pt.y : pt.x
                }
                onWheel: wheel => Config.sizeBarMini(mw.k, wheel.angleDelta.y > 0 ? 0.1 : -0.1)
                onPressed: mouse => { mw.dragging = true; startPos = axisPos(mouse) }
                onPositionChanged: mouse => { if (pressed) mw.dragOff = axisPos(mouse) - startPos }
                onReleased: {
                    const center = (vertical ? mw.y + mw.height / 2 : mw.x + mw.width / 2) + mw.dragOff
                    const sibs = mw.parent.children.filter(c => c.isMini === true && c.visible && c !== mw)
                    let idx = 0
                    for (const c of sibs) {
                        const cc = vertical ? c.y + c.height / 2 : c.x + c.width / 2
                        if (cc < center) idx++
                    }
                    mw.dragging = false
                    mw.dragOff = 0
                    Config.moveBarMini(mw.k, idx)
                }
            }

            Row {
                visible: Config.barEdit
                z: 2
                x: parent.width - width * 0.8
                y: -5
                spacing: 2
                Repeater {
                    model: [{ t: "\u2212", a: 0 }, { t: "+", a: 1 }, { t: "\u21C4", a: 2 }]
                    delegate: Rectangle {
                        required property var modelData
                        width: 14
                        height: 14
                        radius: 7
                        color: bma.containsMouse ? Config.accent : Config.s2
                        border.width: 1
                        border.color: Config.accent
                        Text { anchors.centerIn: parent; text: parent.modelData.t; color: bma.containsMouse ? Config.s2 : Config.accent; font.pixelSize: 10 }
                        MouseArea {
                            id: bma
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                if (parent.modelData.a === 0) Config.sizeBarMini(mw.k, -0.1)
                                else if (parent.modelData.a === 1) Config.sizeBarMini(mw.k, 0.1)
                                else Config.flipBarMini(mw.k)
                            }
                        }
                    }
                }
            }
        }
    }

    property real growP: 1
    NumberAnimation { id: growAnim; target: bar; property: "growP"; from: 0; to: 1; duration: Config.ms(650); easing.type: Easing.OutBack; easing.overshoot: 1.1 }
    readonly property int thick: Config.snapPx(Math.round(Config.barHeight * s), modelData)
    readonly property int winThick: vertical ? implicitWidth : implicitHeight
    onThickChanged: Config.setBarThick(screenName, thick)
    onWinThickChanged: Config.setBarThick(screenName + "#w", winThick)
    Component.onCompleted: {
        if (Config.introCfg.bar === "grow") growAnim.start()
        Config.setBarThick(screenName, thick)
        Config.setBarThick(screenName + "#w", winThick)
    }

    property bool pvOpen: false
    property int pvNum: 0
    property Item pvItem: null
    readonly property string pvSide: Config.barPosition
    readonly property var pvWins: Compositor.wsWindows(screenName, pvNum)

    property real pvX: 0
    property real pvY: 0
    function pvPlace() {
        if (!pvItem) return
        const sc = bar.screen
        const a = pvItem.mapToItem(null, 0, 0)
        const b = pvItem.mapToItem(null, pvItem.width, pvItem.height)
        const ix = Math.min(a.x, b.x), iy = Math.min(a.y, b.y)
        const iw = Math.abs(b.x - a.x), ih = Math.abs(b.y - a.y)
        const x0 = anchors.left ? margins.left : sc.width - width - margins.right
        const y0 = anchors.top ? margins.top : sc.height - height - margins.bottom
        const W = pvPopup.implicitWidth, H = pvPopup.implicitHeight
        let x, y
        if (vertical) {
            x = pvSide === "left" ? x0 + ix + iw : x0 + ix - W
            y = y0 + iy + ih / 2 - H / 2
        } else {
            x = x0 + ix + iw / 2 - W / 2
            y = pvSide === "bottom" ? y0 + iy - H : y0 + iy + ih
        }
        pvX = Math.round(Math.max(0, Math.min(sc.width - W, x)))
        pvY = Math.round(Math.max(0, Math.min(sc.height - H, y)))
    }

    function wsHoverIn(item, n) {
        if (!Config.wsCfg.preview) return
        pvHide.stop()
        pvItem = item
        pvNum = n
        pvPlace()
        if (pvOpen) pvPlace()
        else pvShow.restart()
    }
    function wsHoverOut() {
        pvShow.stop()
        pvHide.restart()
    }
    function findHandle(e) {
        const list = ToplevelManager.toplevels.values
        return list.find(t => t.appId === e.appId && t.title === e.title) || list.find(t => t.appId === e.appId) || null
    }

    Timer { id: pvShow; interval: 220; onTriggered: bar.pvOpen = true }
    Timer { id: pvHide; interval: 140; onTriggered: bar.pvOpen = false }

    PanelWindow {
        id: pvPopup
        screen: bar.screen
        visible: (bar.pvOpen || pvBox.opacity > 0.01) && bar.pvItem !== null
        color: "transparent"
        anchors { top: true; left: true }
        margins.left: bar.pvX
        margins.top: bar.pvY
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "kryptonium-wspreview"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        implicitWidth: pvBox.width + 24
        implicitHeight: pvBox.height + 24
        onImplicitWidthChanged: bar.pvPlace()
        onImplicitHeightChanged: bar.pvPlace()

        Item {
            anchors.fill: parent
            HoverHandler { onHoveredChanged: hovered ? pvHide.stop() : pvHide.restart() }
        }

        Rectangle {
            DepthSheen {}
            DepthShadow { level: 3 }
            id: pvBox
            readonly property bool horiz: bar.pvSide === "left" || bar.pvSide === "right"
            readonly property real sign: (bar.pvSide === "top" || bar.pvSide === "left") ? -1 : 1
            property real slide: bar.pvOpen ? 0 : 10
            x: 12
            y: 12
            width: pvRow.width + 20
            height: pvRow.height + 20
            radius: Config.rLg
            color: Qt.alpha(Config.s2, 0.941)
            border.width: 1
            border.color: "#26ffffff"
            opacity: bar.pvOpen ? 1 : 0
            scale: bar.pvOpen ? 1 : 0.85
            transformOrigin: bar.pvSide === "top" ? Item.Top : (bar.pvSide === "bottom" ? Item.Bottom : (bar.pvSide === "left" ? Item.Left : Item.Right))
            transform: Translate { x: pvBox.horiz ? pvBox.sign * pvBox.slide : 0; y: pvBox.horiz ? 0 : pvBox.sign * pvBox.slide }
            Behavior on opacity { SpringAnim { token: "effectsFast" } }
            Behavior on scale { SpringAnim { token: "spatialFast" } }
            Behavior on slide { SpringAnim { token: "spatialFast" } }

            Row {
                id: pvRow
                x: 10
                y: 10
                spacing: 8

                Text {
                    visible: bar.pvWins.length === 0
                    text: I18n.tr("Empty")
                    color: "#8f8f8f"
                    font.family: Config.fontFamily
                    font.pixelSize: 12
                    padding: 6
                }

                Repeater {
                    model: bar.pvWins.slice(0, 4)

                    Item {
                        id: card
                        required property var modelData
                        required property int index
                        readonly property var handle: modelData.handle || bar.findHandle(modelData)
                        property real rv: 0
                        width: 200
                        height: thumb.height + 22
                        opacity: rv
                        scale: 0.88 + 0.12 * rv
                        transform: Translate { y: (1 - card.rv) * 12 }

                        SequentialAnimation {
                            id: cardIn
                            PauseAnimation { duration: Config.ms(60) + card.index * 55 }
                            NumberAnimation { target: card; property: "rv"; from: 0; to: 1; duration: Config.ms(380); easing.type: Easing.OutBack; easing.overshoot: 1.3 }
                        }
                        Connections {
                            target: bar
                            function onPvOpenChanged() { if (bar.pvOpen) cardIn.restart(); else card.rv = 1 }
                        }
                        Component.onCompleted: { if (bar.pvOpen) cardIn.start() }

                        Item {
                            id: thumb
                            width: 200
                            height: sv.hasContent ? Math.min(150, Math.max(60, 200 * sv.implicitHeight / Math.max(1, sv.implicitWidth))) : 100

                            Rectangle {
                                anchors.fill: parent
                                radius: Config.rSm
                                color: Config.s3
                                visible: !sv.hasContent

                                IconImage {
                                    anchors.centerIn: parent
                                    implicitSize: 40
                                    source: Config.isSelf(card.modelData.appId) ? Qt.resolvedUrl("logo-icon.svg") : Quickshell.iconPath(card.modelData.appId.toLowerCase(), "application-x-executable")
                                }
                            }

                            ScreencopyView {
                                id: sv
                                anchors.fill: parent
                                visible: hasContent
                                live: true
                                captureSource: (Config.wsCfg.thumbs && pvPopup.visible && card.handle) ? card.handle : null
                            }

                            scale: cardMa.containsMouse ? 1.04 : 1
                            Behavior on scale { SpringAnim { token: "spatialDefault" } }

                            MouseArea {
                                id: cardMa
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: if (card.handle) card.handle.activate()
                            }
                        }

                        Text {
                            y: thumb.height + 4
                            width: parent.width
                            text: card.modelData.title || card.modelData.appId
                            elide: Text.ElideRight
                            color: "#d0d0d0"
                            font.family: Config.fontFamily
                            font.pixelSize: 11
                        }
                    }
                }
            }
        }
    }

    component Island: Rectangle {
        id: isl
        property bool atStart: true
        property bool center: false
        property int delay: 1
        property bool appeared: false
        readonly property real islRadiusNow: bar.islRadius
        readonly property string im: Config.introCfg.bar
        readonly property real mag: im === "slide" ? Config.barHeight * 1.8 : 14
        property real slideOff: appeared ? 0 : ((Config.barPosition === "top" || Config.barPosition === "left") ? -mag : mag)
        default property alias content: islGrid.data

        LockGlass {
            anchors.fill: parent
            z: -1
            visible: isl.glassOn
            host: wpHost
            force: true
            radius: bar.islRadius
            strengthO: 7
            blurO: Config.glassBlur / 20
            tintO: 0.1
        }

        implicitWidth: vertical ? Math.max(Config.barHeight, islGrid.implicitWidth + 8) : islGrid.implicitWidth + 32
        implicitHeight: vertical ? islGrid.implicitHeight + 32 : Config.barHeight
        x: vertical ? (solid ? (Config.barPosition === "right" ? parent.width - width : 0) : (parent.width - width) / 2) : center ? (solid ? zoom.solidOff + (zoom.solidLen - width) / 2 : (parent.width - width) / 2) : (atStart ? (solid ? zoom.solidOff : edge) : (solid ? zoom.solidOff + zoom.solidLen - width : parent.width - width - edge))
        y: vertical ? (center ? (solid ? zoom.solidOff + (zoom.solidLen - height) / 2 : (parent.height - height) / 2) : atStart ? (solid ? zoom.solidOff : edge) : (solid ? zoom.solidOff + zoom.solidLen - height : parent.height - height - edge)) : (solid ? (Config.barPosition === "bottom" ? parent.height - height : 0) : (parent.height - height) / 2)

        radius: islRadius
        topLeftRadius: joined && !atStart ? 0 : islRadius
        bottomLeftRadius: joined && (vertical ? atStart : !atStart) ? 0 : islRadius
        topRightRadius: joined && (vertical ? !atStart : atStart) ? 0 : islRadius
        bottomRightRadius: joined && atStart ? 0 : islRadius
        color: solid ? "transparent" : Qt.alpha(Config.s2, glassOn ? Config.barOpacity / 100 * 0.3 : Config.barOpacity / 100)
        readonly property bool glassOn: Config.barGlass && !solid && !!Config.currentWallpaper
        border.width: (joined || solid) ? 0 : 1
        border.color: '#26ffffff'

        opacity: appeared || im === "none" ? 1 : 0
        scale: appeared || im === "none" ? 1 : 0.9
        transform: Translate {
            x: vertical ? isl.slideOff : 0
            y: vertical ? 0 : isl.slideOff
        }
        Behavior on opacity { enabled: isl.im !== "none"; SpringAnim { token: "effectsDefault" } }
        Behavior on scale { enabled: isl.im !== "none"; SpringAnim { token: "spatialFast" } }
        Behavior on slideOff { enabled: isl.im !== "none"; SpringAnim { token: "spatialFast" } }
        Timer { interval: isl.im === "none" ? 1 : isl.delay + (isl.im === "grow" ? 380 : 0) + (isl.im === "slide" && !isl.atStart ? 140 : 0); running: true; onTriggered: isl.appeared = true }

        HoverHandler { id: islHover }
        RoundClip {
            anchors.fill: parent
            radius: isl.islRadiusNow
            active: visible
            visible: opacity > 0.01
            opacity: Config.fxCfg.spot && islHover.hovered && !Config.barEdit ? 1 : 0
            Behavior on opacity { SpringAnim { token: "effectsDefault" } }
            RadialGradient {
                readonly property real sp: Config.barHeight * 2.4
                width: sp
                height: sp
                horizontalRadius: sp / 2
                verticalRadius: sp / 2
                x: islHover.point.position.x - sp / 2
                y: islHover.point.position.y - sp / 2
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.13) }
                    GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
                }
            }
        }

        GridLayout {
            id: islGrid
            anchors.centerIn: parent
            columns: vertical ? 1 : 100
            rowSpacing: solid ? 4 : 12
            columnSpacing: solid ? 4 : 12
        }
    }

    component Pill: Rectangle {
        id: pill
        default property alias content: pillGrid.data
        property int cross: 28
        property int pad: 8
        property int gap: 4
        property color baseColor: bar.pillBg(bar.pillA)
        property color hoverColor: bar.pillHv(bar.pillA)
        property bool hoverable: false
        property bool clickable: false
        property real bScale: 1.0
        readonly property bool hovered: pillMouse.containsMouse
        signal clicked()

        implicitWidth: vertical ? Math.max(cross, pillGrid.implicitWidth + 8) : pillGrid.implicitWidth + pad * 2
        implicitHeight: vertical ? pillGrid.implicitHeight + pad * 2 : cross
        Behavior on implicitWidth { SpringAnim { token: "spatialDefault" } }
        Behavior on implicitHeight { SpringAnim { token: "spatialDefault" } }
        radius: pillRadius
        color: (hoverable || clickable) && hovered ? hoverColor : baseColor
        Behavior on color { ColorAnimation { duration: Config.ms(150); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects } }
        scale: bScale

        GridLayout {
            id: pillGrid
            anchors.centerIn: parent
            columns: vertical ? 1 : 100
            rowSpacing: pill.gap
            columnSpacing: pill.gap
        }
        MouseArea {
            id: pillMouse
            anchors.fill: parent
            enabled: pill.hoverable || pill.clickable
            hoverEnabled: true
            acceptedButtons: pill.clickable ? Qt.LeftButton : Qt.NoButton
            onClicked: pill.clicked()
        }
    }

    component IconButton: Rectangle {
        id: ib
        property string glyph: ""
        property string glyphFont: ""
        property string icon: ""
        property int icoSize: 16
        property color glyphColor: '#d5d6d8'
        property int glyphSize: 16
        property bool hovered: false
        property real bScale: 1.0
        signal clicked()

        implicitWidth: 28
        implicitHeight: 28
        radius: pillRadius
        scale: bScale
        color: hovered ? Qt.rgba(1, 1, 1, 0.1) : Qt.rgba(1, 1, 1, 0)
        Behavior on color { ColorAnimation { duration: Config.ms(120); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects } }

        SequentialAnimation {
            id: bounce
            NumberAnimation { target: ib; property: "bScale"; to: 0.86; duration: Config.ms(110); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curIn }
            NumberAnimation { target: ib; property: "bScale"; to: 1.0; duration: Config.ms(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curSpring }
        }
        Ico {
            visible: ib.icon !== ""
            anchors.centerIn: parent
            name: ib.icon
            size: ib.icoSize
            color: ib.glyphColor
        }
        Text {
            visible: ib.icon === ""
            anchors.centerIn: parent
            text: ib.glyph
            color: ib.glyphColor
            font.family: ib.glyphFont !== "" ? ib.glyphFont : Qt.application.font.family
            font.pixelSize: ib.glyphSize
        }
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onEntered: ib.hovered = true
            onExited: ib.hovered = false
            onClicked: {
                bounce.restart()
                ib.clicked()
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        function onSurface(it, x, y) {
            if (!it || !it.visible) return false
            const p = mapToItem(it, x, y)
            return p.x >= 0 && p.y >= 0 && p.x <= it.width && p.y <= it.height
        }
        onClicked: mouse => {
            const hit = onSurface(solidBg, mouse.x, mouse.y) || onSurface(startIsland, mouse.x, mouse.y)
                || onSurface(endIsland, mouse.x, mouse.y) || onSurface(centerIsland, mouse.x, mouse.y)
                || onSurface(midBox, mouse.x, mouse.y)
            if (!hit) return
            if (Config.barRightClick === "edit") Config.barEdit = !Config.barEdit
            else if (Config.barRightClick === "panel") bar.powerRequested()
        }
    }

    Item {
        id: zoom
        width: bar.width / bar.s
        height: bar.height / bar.s
        scale: bar.s
        transformOrigin: Item.TopLeft
        Item {
            id: wpHost
            readonly property real winX: bar.vertical ? (Config.barPosition === "left" ? bar.margins.left : bar.screen.width - bar.width - bar.margins.right) : bar.margins.left
            readonly property real winY: bar.vertical ? bar.margins.top : (Config.barPosition === "top" ? bar.margins.top : bar.screen.height - bar.height - bar.margins.bottom)
            x: -winX
            y: -winY
            width: bar.screen.width
            height: bar.screen.height
            visible: false
            property alias bgTex: wpTex
            Image {
                id: wpImg
                anchors.fill: parent
                source: Config.barGlass && Config.currentWallpaper ? "file://" + Config.currentWallpaper : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                sourceSize: Qt.size(bar.screen.width / 2, bar.screen.height / 2)
                onStatusChanged: if (status === Image.Ready) wpTex.scheduleUpdate()
            }
            ShaderEffectSource { id: wpTex; sourceItem: wpImg; live: false; visible: false; width: wpHost.width; height: wpHost.height }
        }
        readonly property real zLen: bar.vertical ? height : width
        readonly property real solidMin: (bar.vertical ? startIsland.height + endIsland.height + (bar.triple ? centerIsland.height : 0) : startIsland.width + endIsland.width + (bar.triple ? centerIsland.width : 0)) + 12
        readonly property real solidLen: Math.min(zLen, Math.max(solidMin, zLen * Config.solidEff.len / 100))
        readonly property real solidOff: (zLen - solidLen) * Config.solidEff.pos / 100

        Rectangle {
            visible: solid
            id: solidBg
            readonly property bool floatAll: Config.solidEff.gap > 0
            x: vertical ? (Config.barPosition === "right" ? parent.width - Config.barHeight : 0) : zoom.solidOff
            y: vertical ? zoom.solidOff : (Config.barPosition === "bottom" ? parent.height - Config.barHeight : 0)
            width: vertical ? Config.barHeight : zoom.solidLen
            height: vertical ? zoom.solidLen : Config.barHeight
            readonly property real rr: (bar.noc ? Math.round(Config.barHeight / 2) : Config.radius)
            transform: Scale {
                origin.x: solidBg.width / 2
                origin.y: solidBg.height / 2
                xScale: vertical ? 1 : bar.growP
                yScale: vertical ? bar.growP : 1
            }
            color: Qt.alpha(Config.s2, Config.glassOn ? Config.barOpacity / 100 * 0.3 : Config.barOpacity / 100)
            LockGlass {
                anchors.fill: parent
                z: -1
                visible: Config.glassOn
                host: wpHost
                force: true
                radius: solidBg.rr
                strengthO: 7
                blurO: Config.glassBlur / 20
                tintO: 0.1
            }
            border.width: floatAll ? 1 : 0
            border.color: "#26ffffff"
            topLeftRadius: (floatAll || Config.barPosition === "bottom" || Config.barPosition === "right") ? rr : 0
            topRightRadius: (floatAll || Config.barPosition === "bottom" || Config.barPosition === "left") ? rr : 0
            bottomLeftRadius: (floatAll || Config.barPosition === "top" || Config.barPosition === "right") ? rr : 0
            bottomRightRadius: (floatAll || Config.barPosition === "top" || Config.barPosition === "left") ? rr : 0
        }

        Island {
            id: startIsland
            atStart: true
            delay: 1

            Pill {
                Layout.alignment: Qt.AlignCenter
                cross: 32
                pad: 8
                gap: 4
                IconButton {
                    Layout.alignment: Qt.AlignCenter
                    glyph: Distro.glyph
                    glyphFont: "JetBrainsMono Nerd Font"
                    glyphColor: '#d1d1d3'
                    glyphSize: 17
                    onClicked: AppLauncherState.toggle()
                }
                IconButton {
                    Layout.alignment: Qt.AlignCenter
                    icon: "image"
                    glyphColor: '#d5d6d8'
                    icoSize: 16
                    onClicked: bar.wallpaperRequested()
                }
                IconButton {
                    Layout.alignment: Qt.AlignCenter
                    icon: "settings"
                    glyphColor: '#d5d6d8'
                    icoSize: 16
                    onClicked: bar.settingsToggled()
                }
            }

            Pill {
                visible: Config.showWeather && !bar.triple
                Layout.alignment: Qt.AlignCenter
                hoverable: true
                pad: vertical ? 8 : 12
                gap: 6
                Ico {
                    Layout.alignment: Qt.AlignCenter
                    name: "cloud-sun"
                    color: '#c9cacb'
                    size: 16
                }
                Text {
                    Layout.alignment: Qt.AlignCenter
                    text: vertical ? Weather.tempText.replace("C", "") : Weather.tempText
                    color: '#c7c8c9'
                    font.family: Config.fontFamily
                    font.pixelSize: Config.fontSize
                }
            }

            Pill {
                visible: bar.miniStart.length > 0
                Layout.alignment: Qt.AlignCenter
                pad: vertical ? 5 : 6
                gap: vertical ? 6 : 8
                baseColor: "transparent"
                border.width: Config.barEdit ? 1 : 0
                border.color: Config.accent

                Repeater {
                    model: bar.miniStart
                    delegate: miniDelegate
                }
            }

            Pill {
                visible: Config.showWorkspaces && Compositor.hasWorkspaces
                Layout.alignment: Qt.AlignCenter
                baseColor: bar.pillBg(bar.wsA)
                cross: 32
                pad: 8
                gap: Config.wsCfg.style === "dots" ? 6 : 4
                Repeater {
                    model: Compositor.wsCount(bar.screenName)
                    Rectangle {
                        id: wsPill
                        Layout.alignment: Qt.AlignCenter
                        readonly property int num: index + 1
                        readonly property bool isActive: Compositor.wsActive(bar.screenName, num)
                        readonly property bool occupied: Compositor.wsOccupied(bar.screenName, num)
                        readonly property bool urgent: Compositor.wsUrgent(bar.screenName, num)
                        property bool hovered: false
                        readonly property bool dots: Config.wsCfg.style === "dots"
                        readonly property real dotLen: isActive ? 22 : 8
                        implicitWidth: dots ? (vertical ? 8 : dotLen) : 24
                        implicitHeight: dots ? (vertical ? dotLen : 8) : 24
                        Behavior on implicitWidth { SpringAnim { token: "spatialDefault" } }
                        Behavior on implicitHeight { SpringAnim { token: "spatialDefault" } }
                        radius: Math.min(implicitWidth, implicitHeight) / 2
                        color: isActive ? Config.accent : hovered ? (dots ? "#9a9a9c" : bar.pillHv(bar.wsA)) : (dots ? (occupied ? "#7a7a7c" : Config.s5) : "transparent")
                        border.width: urgent && !isActive ? 1 : 0
                        border.color: "#f7768e"
                        Behavior on color { ColorAnimation { duration: Config.ms(180); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects } }
                        Text {
                            visible: !wsPill.dots
                            anchors.centerIn: parent
                            text: wsPill.num
                            color: wsPill.isActive ? Config.s2 : (wsPill.occupied ? "#ffffff" : "#6f6f6f")
                            font.family: Config.fontFamily
                            font.pixelSize: Config.fontSize
                            Behavior on color { ColorAnimation { duration: Config.ms(180); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects } }
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onEntered: { wsPill.hovered = true; bar.wsHoverIn(wsPill, wsPill.num) }
                            onExited: { wsPill.hovered = false; bar.wsHoverOut() }
                            onClicked: Compositor.focusWorkspace(wsPill.num, bar.screenName)
                        }
                    }
                }
            }
        }

        Rectangle {
            visible: joined
            x: vertical ? startIsland.x : startIsland.x + startIsland.width
            y: vertical ? startIsland.y + startIsland.height : startIsland.y
            width: vertical ? Config.barHeight : Math.max(0, endIsland.x - x)
            height: vertical ? Math.max(0, endIsland.y - y) : Config.barHeight
            color: Qt.alpha(Config.s2, Config.barOpacity / 100)
        }

        Rectangle {
            id: midBox
            visible: bar.miniMid.length > 0 && !bar.triple
            readonly property real zl: vertical ? zoom.height : zoom.width
            x: vertical ? (Config.barPosition === "right" ? zoom.width - Config.barHeight : 0) + (Config.barHeight - width) / 2 : Math.round((zoom.width - width) / 2)
            y: vertical ? Math.round((zoom.height - height) / 2) : (Config.barPosition === "bottom" ? zoom.height - Config.barHeight : 0) + (Config.barHeight - height) / 2
            width: midGrid.implicitWidth + 12
            height: midGrid.implicitHeight + 8
            radius: Math.min(width, height) / 2
            color: bar.solid ? "transparent" : Qt.alpha(Config.s2, Config.barOpacity / 100)
            border.width: Config.barEdit ? 1 : 0
            border.color: Config.accent
            GridLayout {
                id: midGrid
                anchors.centerIn: parent
                flow: vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
                rows: vertical ? 100 : 1
                columns: vertical ? 1 : 100
                rowSpacing: 6
                columnSpacing: 6
                Repeater {
                    model: bar.miniMid
                    delegate: miniDelegate
                }
            }
        }

        Island {
            id: centerIsland
            center: true
            visible: bar.triple
            delay: 40

            Pill {
                visible: bar.miniMid.length > 0
                Layout.alignment: Qt.AlignCenter
                pad: vertical ? 5 : 6
                gap: vertical ? 6 : 8
                baseColor: "transparent"
                border.width: Config.barEdit ? 1 : 0
                border.color: Config.accent

                Repeater {
                    model: bar.miniMid
                    delegate: miniDelegate
                }
            }

            Pill {
                Layout.alignment: Qt.AlignCenter
                pad: vertical ? 8 : 14
                gap: 8
                Text {
                    Layout.alignment: Qt.AlignCenter
                    horizontalAlignment: Text.AlignHCenter
                    lineHeight: 0.9
                    text: clockText.text
                    color: '#e4e5e7'
                    font.family: Config.fontFamily
                    font.pixelSize: Config.fontSize + 1
                    font.bold: true
                }
            }

            Pill {
                visible: Config.showWeather
                Layout.alignment: Qt.AlignCenter
                hoverable: true
                pad: vertical ? 8 : 12
                gap: 6
                Ico {
                    Layout.alignment: Qt.AlignCenter
                    name: "cloud-sun"
                    color: '#c9cacb'
                    size: 16
                }
                Text {
                    Layout.alignment: Qt.AlignCenter
                    text: vertical ? Weather.tempText.replace("C", "") : Weather.tempText
                    color: '#c7c8c9'
                    font.family: Config.fontFamily
                    font.pixelSize: Config.fontSize
                }
            }

            Pill {
                visible: Config.showMedia
                Layout.alignment: Qt.AlignCenter
                cross: 32
                pad: 6
                gap: 2
                readonly property var player: Mpris.players.values[0]
                IconButton {
                    Layout.alignment: Qt.AlignCenter
                    icon: "skip-back"
                    icoSize: 14
                    onClicked: { if (parent.parent.player) parent.parent.player.previous() }
                }
                IconButton {
                    Layout.alignment: Qt.AlignCenter
                    icon: parent.parent.player && parent.parent.player.isPlaying ? "pause" : "play"
                    glyphColor: Config.accent
                    icoSize: 15
                    onClicked: { if (parent.parent.player) parent.parent.player.togglePlaying() }
                }
                IconButton {
                    Layout.alignment: Qt.AlignCenter
                    icon: "skip-forward"
                    icoSize: 14
                    onClicked: { if (parent.parent.player) parent.parent.player.next() }
                }
                Text {
                    visible: !vertical
                    Layout.alignment: Qt.AlignCenter
                    Layout.maximumWidth: 170
                    Layout.leftMargin: 4
                    elide: Text.ElideRight
                    color: '#c7c7c9'
                    font.family: Config.fontFamily
                    font.pixelSize: Config.fontSize
                    text: {
                        const p = parent.parent.player
                        if (!p || !p.trackTitle) return I18n.tr("Nothing playing")
                        return (p.trackArtist ? p.trackArtist + " - " : "") + p.trackTitle
                    }
                }
            }
        }

        Island {
            id: endIsland
            atStart: false
            delay: 80

            Pill {
                visible: bar.miniEnd.length > 0
                Layout.alignment: Qt.AlignCenter
                pad: vertical ? 5 : 6
                gap: vertical ? 6 : 8
                baseColor: "transparent"
                border.width: Config.barEdit ? 1 : 0
                border.color: Config.accent

                Repeater {
                    model: bar.miniEnd
                    delegate: miniDelegate
                }
            }

            Pill {
                visible: Config.showMedia && !bar.triple
                Layout.alignment: Qt.AlignCenter
                clickable: true
                pad: vertical ? 8 : 12
                onClicked: {
                    const player = Mpris.players.values[0]
                    if (player) player.togglePlaying()
                }
                Text {
                    visible: !vertical
                    Layout.alignment: Qt.AlignCenter
                    Layout.maximumWidth: 190
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignHCenter
                    color: '#c7c7c9'
                    font.family: Config.fontFamily
                    font.pixelSize: Config.fontSize
                    text: {
                        const player = Mpris.players.values[0]
                        if (!player || !player.trackTitle) return I18n.tr("Nothing playing")
                        return (player.trackArtist ? player.trackArtist + " - " : "") + player.trackTitle
                    }
                }
                Text {
                    visible: vertical
                    Layout.alignment: Qt.AlignCenter
                    text: "\u266B"
                    color: '#c7c7c9'
                    font.pixelSize: 15
                }
            }

            Pill {
                id: cavaPill
                visible: Config.showCava
                Layout.alignment: Qt.AlignCenter
                pad: 8
                readonly property var barValues: Cava.values

                Item {
                    Layout.alignment: Qt.AlignCenter
                    implicitWidth: vertical ? 18 : cavaPill.barValues.length * 6 - 3
                    implicitHeight: vertical ? cavaPill.barValues.length * 6 - 3 : 18
                    Repeater {
                        model: cavaPill.barValues.length
                        Rectangle {
                            readonly property real v: Math.max(2, (cavaPill.barValues[index] / 100) * 18)
                            radius: 1
                            color: "#c7c7c9"
                            x: vertical ? (18 - width) / 2 : index * 6
                            y: vertical ? index * 6 : 18 - height
                            width: vertical ? v : 3
                            height: vertical ? 3 : v
                            Behavior on width { SpringAnim { token: "spatialDefault" } }
                            Behavior on height { SpringAnim { token: "spatialDefault" } }
                        }
                    }
                }
            }

            Pill {
                id: trayPill
                visible: Config.showTray
                Layout.alignment: Qt.AlignCenter
                pad: 8
                gap: 6

                SequentialAnimation {
                    id: trayBounce
                    NumberAnimation { target: trayPill; property: "bScale"; to: 0.9; duration: Config.ms(80) }
                    NumberAnimation { target: trayPill; property: "bScale"; to: 1.0; duration: Config.ms(200); easing.type: Easing.OutBack }
                }

                Repeater {
                    model: SystemTray.items
                    IconImage {
                        required property var modelData
                        Layout.alignment: Qt.AlignCenter
                        source: modelData.icon
                        implicitSize: 16
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                trayBounce.restart()
                                modelData.activate()
                            }
                        }
                    }
                }
            }

            Pill {
                Layout.alignment: Qt.AlignCenter
                pad: vertical ? 8 : 10
                gap: 10

                Text {
                    id: clockText
                    visible: !bar.triple
                    Layout.alignment: Qt.AlignCenter
                    horizontalAlignment: Text.AlignHCenter
                    lineHeight: 0.9
                    readonly property date now: sysClock.date
                    text: {
                        if (vertical) {
                            return (Config.showDate
                                    ? Qt.formatDateTime(now, "ddd") + "\n" + Qt.formatDateTime(now, "d") + "\n" + Qt.formatDateTime(now, "MMM") + "\n"
                                    : "")
                                + Qt.formatDateTime(now, Config.hourFmt) + "\n" + Qt.formatDateTime(now, "mm") + (Config.clock24 ? "" : "\n" + Qt.formatDateTime(now, "AP"))
                        }
                        return Config.showDate
                            ? Qt.formatDateTime(now, "ddd d MMM  " + Config.timeFmtAP)
                            : Qt.formatTime(now, Config.timeFmtAP)
                    }
                    color: '#9c9d9f'
                    font.family: Config.fontFamily
                    font.pixelSize: Config.fontSize
                }
                Rectangle {
                    id: powerIconBox
                    Layout.alignment: Qt.AlignCenter
                    implicitWidth: 22
                    implicitHeight: 22
                    radius: 11
                    property bool hovered: false
                    property real bScale: 1.0
                    scale: bScale
                    color: hovered ? Config.s4 : "transparent"
                    Behavior on color { ColorAnimation { duration: Config.ms(120); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects } }

                    SequentialAnimation {
                        id: powerBounce
                        NumberAnimation { target: powerIconBox; property: "bScale"; to: 0.8; duration: Config.ms(80) }
                        NumberAnimation { target: powerIconBox; property: "bScale"; to: 1.0; duration: Config.ms(200); easing.type: Easing.OutBack }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "\u23FB"
                        font.pixelSize: 14
                        color: "#f7768e"
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: powerIconBox.hovered = true
                        onExited: powerIconBox.hovered = false
                        onClicked: {
                            powerBounce.restart()
                            bar.powerRequested()
                        }
                    }
                }
            }
        }
    }
}
