import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Qt5Compat.GraphicalEffects
import QtQuick.Effects

PanelWindow {
    id: root
    WlrLayershell.namespace: "quickshell-wallpaperpanel"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.layer: (root.lay === "focus" || root.lay === "skew") ? WlrLayer.Overlay : WlrLayer.Top
    exclusionMode: (root.lay === "focus" || root.lay === "skew") ? ExclusionMode.Ignore : ExclusionMode.Normal
    property bool panelOpen: false
    property bool showWindow: false
    visible: showWindow
    Region { id: blurArea; item: panel; radius: panel.radius }
    onVisibleChanged: {
        if (visible) Config.applySysBlur()
        if (Config.niriBlur) root.BackgroundEffect.blurRegion = visible && !panel.skew && root.lay !== "focus" ? blurArea : null
    }
    signal closeRequested()
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    color: "transparent"

    readonly property string wallpaperDir: Wallpaper.dir
    property var wallpapers: []
    property string query: ""
    property string hueFilter: ""
    property var hues: ({})
    property var filteredWallpapers: {
        const q = root.importMode ? "" : root.query.toLowerCase()
        const hf = root.hueFilter
        return root.wallpapers.filter(w => (q === "" || w.toLowerCase().includes(q)) && (hf === "" || root.hues[w] === hf))
    }
    readonly property string activeWallpaper: Wallpaper.path.split("/").pop()
    readonly property string transitionType: Wallpaper.transition
    property bool importMode: false
    property real wheelSpeed: Config.wallpaperWheel
    property int hoveredIndex: -1
    property string activeSection: "wallpaper"
    readonly property string lay: Config.wallpaperLayout
    readonly property string anim: Config.wallpaperAnim

    onPanelOpenChanged: {
        if (panelOpen) {
            showWindow = true
            scanWallpapers()
        } else {
            closeTimer.start()
        }
    }
    Timer {
        id: closeTimer
        interval: 260
        onTriggered: {
            root.showWindow = false
            root.importMode = false
            root.wallpapers = []
        }
    }

    Process {
        id: listProc
        command: ["sh", "-c", "ls -1 \"$1\" 2>/dev/null | grep -Ei '\\.(jpg|jpeg|png|webp)$'", "sh", root.wallpaperDir]
        stdout: StdioCollector {
            onStreamFinished: {
                root.wallpapers = text.split("\n").filter(s => s.trim() !== "")
            }
        }
    }
    function scanWallpapers() {
        wallpapers = []
        listProc.running = true
        if (root.lay === "skew" && !hueProc.running) hueProc.running = true
    }
    Process {
        id: hueProc
        command: ["python3", "-c", `import sys, os, json, colorsys
try:
    from PIL import Image
except Exception:
    print("{}"); sys.exit(0)
d = sys.argv[1]
cache = os.path.expanduser("~/.cache/kryptonium/hues.json")
try:
    c = json.load(open(cache))
except Exception:
    c = {}
out = {}
for f in sorted(os.listdir(d)):
    if not f.lower().endswith((".jpg", ".jpeg", ".png", ".webp")):
        continue
    p = os.path.join(d, f)
    k = f + ":" + str(int(os.path.getmtime(p)))
    if k in c:
        out[f] = c[k]
        continue
    try:
        im = Image.open(p).convert("RGB")
        im.thumbnail((48, 48))
        px = list(im.getdata())
    except Exception:
        continue
    hist = [0.0] * 360
    ssum = 0.0
    tot = 0.0
    for r, g, b in px:
        h, s, v = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
        ssum += s
        if s > 0.25 and v > 0.2:
            hist[int(h * 359)] += s * v
            tot += s * v
    if ssum / max(1, len(px)) < 0.12 or tot < 1.0:
        name = "gray"
    else:
        sm = [sum(hist[(i + j) % 360] for j in range(-12, 13)) for i in range(360)]
        deg = sm.index(max(sm))
        if deg < 15 or deg >= 345: name = "red"
        elif deg < 40: name = "orange"
        elif deg < 70: name = "yellow"
        elif deg < 170: name = "green"
        elif deg < 260: name = "blue"
        elif deg < 310: name = "purple"
        else: name = "pink"
    c[k] = name
    out[f] = name
try:
    os.makedirs(os.path.dirname(cache), exist_ok=True)
    json.dump(c, open(cache, "w"))
except Exception:
    pass
print(json.dumps(out))
`, root.wallpaperDir]
        stdout: StdioCollector {
            onStreamFinished: { try { root.hues = JSON.parse(text) } catch (e) {} }
        }
    }

    function setWallpaper(filename) {
        Wallpaper.apply(root.wallpaperDir + "/" + filename)
    }
    Connections {
        target: Wallpaper
        function onImported() { if (root.panelOpen) root.scanWallpapers() }
    }

    Item {
        id: bg
        anchors.fill: parent
        visible: (root.lay === "focus" || root.lay === "skew") && root.showWindow
        opacity: root.panelOpen ? 1 : 0
        Behavior on opacity { SpringAnim { token: "effectsSlow" } }
        ScreencopyView {
            id: sc
            anchors.fill: parent
            captureSource: (bg.visible && Config.wallpaperRealBlur) ? root.screen : null
            live: false
            onCaptureSourceChanged: if (captureSource) Qt.callLater(sc.captureFrame)
        }
        Item {
            width: bg.width / 4
            height: bg.height / 4
            scale: 4
            transformOrigin: Item.TopLeft
            Image {
                id: fbImg
                anchors.fill: parent
                source: bg.visible ? "file://" + Wallpaper.path : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 480
                sourceSize.height: 270
                visible: false
            }
            FastBlur {
                anchors.fill: parent
                source: (bg.visible && sc.hasContent) ? sc : fbImg
                radius: 25
            }
        }
        Rectangle { anchors.fill: parent; color: "#ffffff"; opacity: 0.2 }
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.1 }

    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.closeRequested()
    }

    Item {
        id: fo
        anchors.fill: parent
        visible: root.lay === "focus" && root.showWindow
        opacity: root.panelOpen ? 1 : 0
        Behavior on opacity { SpringAnim { token: "effectsSlow" } }
        focus: visible
        onVisibleChanged: if (visible) forceActiveFocus()

        property var list: root.filteredWallpapers
        readonly property int n: list.length
        property real target: 0
        property real pos: 0
        property bool animOn: true
        readonly property int cur: Math.max(0, Math.min(n - 1, Math.round(target)))
        readonly property real cw: Math.min(width * 0.46, 820)
        readonly property real ch: cw * 0.58
        property real wheelAcc: 0
        Behavior on pos { enabled: fo.animOn; SpringAnim { token: "spatialSlow" } }

        function go(i) {
            if (n <= 0) return
            target = Math.max(0, Math.min(n - 1, i))
            pos = target
        }
        function apply(i) {
            if (i >= 0 && i < n) root.setWallpaper(list[i])
        }
        onListChanged: {
            animOn = false
            const i = list.indexOf(root.activeWallpaper)
            go(i < 0 ? 0 : i)
            animOn = true
        }

        Keys.onLeftPressed: go(cur - 1)
        Keys.onRightPressed: go(cur + 1)
        Keys.onReturnPressed: apply(cur)
        Keys.onEnterPressed: apply(cur)
        Keys.onEscapePressed: root.closeRequested()

        MouseArea {
            anchors.fill: parent
            onClicked: root.closeRequested()
            onWheel: wheel => {
                fo.wheelAcc += (wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : wheel.angleDelta.x)
                if (Math.abs(fo.wheelAcc) >= 120) {
                    fo.go(fo.cur + (fo.wheelAcc < 0 ? 1 : -1))
                    fo.wheelAcc = 0
                }
            }
        }

        Item {
            id: stage
            anchors.fill: parent
            scale: root.panelOpen ? 1 : 0.94
            Behavior on scale { SpringAnim { token: "spatialSlow" } }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: Math.max(24, (parent.height - fo.ch) / 2 - 90)
                text: I18n.tr("Wallpapers  ·  ") + (fo.n > 0 ? (fo.cur + 1) + " / " + fo.n : "0")
                color: "#b3ffffff"
                font.family: Config.fontFamily
                font.pixelSize: 13
                font.letterSpacing: 1.5
            }
            Rectangle {
                x: parent.width - 56; y: 20; width: 32; height: 32; radius: 16
                color: rndFo.containsMouse ? "#40ffffff" : "#22ffffff"
                Text { anchors.centerIn: parent; text: ""; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 14; color: "white" }
                MouseArea {
                    id: rndFo; anchors.fill: parent; hoverEnabled: true
                    onClicked: if (fo.n > 0) { fo.go(Math.floor(Math.random() * fo.n)); fo.apply(fo.cur) }
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: (parent.height + fo.ch) / 2 + 28
                text: fo.n > 0 ? (fo.list[fo.cur] || "") : I18n.tr("No images in ") + root.wallpaperDir
                color: "#ffffff"
                font.family: Config.fontFamily
                font.pixelSize: 14
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: (parent.height + fo.ch) / 2 + 52
                text: I18n.tr("scroll / ← → select  ·  click or Enter to apply  ·  Esc close")
                color: "#80ffffff"
                font.family: Config.fontFamily
                font.pixelSize: 11
            }

            Repeater {
                model: root.lay === "focus" ? fo.list : []
                delegate: Item {
                    id: fc
                    required property string modelData
                    required property int index
                    readonly property real d: index - fo.pos
                    readonly property real ad: Math.abs(d)
                    readonly property real s: Math.max(0.5, 1 - 0.22 * Math.min(ad, 2.2))
                    readonly property real sgn: d < 0 ? -1 : 1
                    readonly property real off: ad < 1 ? ad * 0.74 * fo.cw : 0.74 * fo.cw + (ad - 1) * 0.5 * fo.cw
                    width: fo.cw * s
                    height: fo.ch * s
                    x: stage.width / 2 + sgn * off - width / 2
                    y: (stage.height - height) / 2
                    z: 100 - ad * 10
                    visible: ad < 3.6
                    opacity: ad <= 2 ? 1 : Math.max(0, (3.6 - ad) / 1.6)
                    readonly property bool isActive: root.activeWallpaper === modelData

                    Loader {
                        anchors.fill: parent
                        active: fc.ad < 4
                        sourceComponent: Item {
                            Image {
                                id: fImg
                                anchors.fill: parent
                                source: "file://" + root.wallpaperDir + "/" + fc.modelData
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                sourceSize.width: 960
                                sourceSize.height: 640
                                visible: false
                            }
                            Rectangle { id: fMask; anchors.fill: parent; radius: 12; visible: false; layer.enabled: true }
                            MultiEffect { anchors.fill: parent; source: fImg; maskEnabled: true; maskSource: fMask }
                            Rectangle {
                                anchors.fill: parent; radius: 12; color: "black"
                                opacity: Math.min(0.5, fc.ad * 0.35)
                            }
                            Rectangle {
                                anchors.fill: parent; radius: 12; color: "transparent"
                                border.color: Config.accent
                                border.width: fc.isActive ? 3 : 0
                            }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            if (fc.ad < 0.5) fo.apply(fc.index)
                            else fo.go(fc.index)
                        }
                    }
                }
            }
        }
    }

    Item {
        id: pv
        visible: root.lay === "skew" && root.showWindow
        readonly property bool listRight: Config.hAlign(Config.wallpaperPos) === "right"
        readonly property real areaX: listRight ? 0 : panel.x + panel.width
        readonly property real areaW: listRight ? panel.x : root.width - areaX
        readonly property real ratio: root.height > 0 ? root.width / root.height : 1.7778
        readonly property real k: width / Math.max(1, root.width)
        readonly property string file: root.hoveredIndex >= 0 && root.hoveredIndex < root.filteredWallpapers.length ? root.filteredWallpapers[root.hoveredIndex] : root.activeWallpaper
        readonly property string bp: Config.barPosition
        readonly property real bt: Math.max(8, Config.barHeight * k)
        width: Math.max(200, Math.min(areaW - 140, 860))
        height: width / ratio
        x: areaX + (areaW - width) / 2
        y: (root.height - height) / 2
        opacity: root.panelOpen ? 1 : 0
        scale: root.panelOpen ? 1 : 0.94
        Behavior on opacity { SpringAnim { token: "effectsDefault" } }
        Behavior on scale { SpringAnim { token: "spatialFast" } }

        Rectangle {
            DepthSheen {}
            anchors.fill: parent
            radius: 16
            color: Config.s1
            border.width: 1
            border.color: "#40ffffff"
            clip: true

            Image {
                id: pvImg
                anchors.fill: parent
                source: pv.file !== "" ? "file://" + root.wallpaperDir + "/" + pv.file : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 960
                sourceSize.height: 540
                onSourceChanged: pvFade.restart()
                NumberAnimation { id: pvFade; target: pvImg; property: "opacity"; from: 0.15; to: 1; duration: Config.ms(260); easing.type: Easing.OutCubic }
            }

            Rectangle {
                width: parent.width * 0.42
                height: parent.height * 0.4
                x: parent.width * 0.3
                y: parent.height * 0.28
                radius: 8
                color: Qt.alpha(Config.s2, 0.800)
                border.width: 1
                border.color: "#26ffffff"
                Column {
                    x: 10
                    y: 10
                    spacing: 6
                    Repeater {
                        model: [0.7, 0.5, 0.62, 0.35]
                        Rectangle { required property real modelData; width: (pv.width * 0.42 - 20) * modelData; height: 4; radius: 2; color: "#55ffffff" }
                    }
                }
            }

            Rectangle {
                visible: Config.dockEnabled
                readonly property bool vert: Config.dockPosition === "left" || Config.dockPosition === "right"
                readonly property real th: Math.max(14, Config.dockIconSize * pv.k * 1.5)
                width: vert ? th : Math.min(parent.width * 0.5, 6 * th)
                height: vert ? Math.min(parent.height * 0.5, 6 * th) : th
                radius: th / 3
                color: Qt.alpha(Config.s2, 0.651)
                border.width: 1
                border.color: "#26ffffff"
                x: Config.dockPosition === "left" ? 8 : (Config.dockPosition === "right" ? parent.width - width - 8 : (parent.width - width) / 2)
                y: Config.dockPosition === "top" ? 8 + (pv.bp === "top" ? pv.bt : 0) : (Config.dockPosition === "bottom" ? parent.height - height - 8 - (pv.bp === "bottom" ? pv.bt : 0) : (parent.height - height) / 2)
                Flow {
                    anchors.centerIn: parent
                    spacing: 4
                    Repeater {
                        model: 5
                        Rectangle { width: parent.parent.th * 0.55; height: width; radius: width / 4; color: index === 0 ? Config.accent : "#66ffffff" }
                    }
                }
            }

            Rectangle {
                readonly property bool vert: pv.bp === "left" || pv.bp === "right"
                width: vert ? pv.bt : parent.width
                height: vert ? parent.height : pv.bt
                x: pv.bp === "right" ? parent.width - width : 0
                y: pv.bp === "bottom" ? parent.height - height : 0
                color: Qt.alpha(Config.s2, 0.902)
                Flow {
                    anchors.fill: parent
                    anchors.margins: 4
                    spacing: 4
                    flow: parent.vert ? Flow.TopToBottom : Flow.LeftToRight
                    Repeater {
                        model: 4
                        Rectangle {
                            width: index === 0 ? parent.parent.vert ? parent.parent.width - 8 : 18 : (parent.parent.vert ? parent.parent.width - 8 : 8)
                            height: parent.parent.vert ? (index === 0 ? 18 : 8) : parent.parent.height - 8
                            radius: 3
                            color: index === 0 ? Config.accent : "#66ffffff"
                        }
                    }
                }
            }
        }

        Text {
            anchors.top: parent.bottom
            anchors.topMargin: 12
            anchors.horizontalCenter: parent.horizontalCenter
            text: pv.file
            elide: Text.ElideMiddle
            width: Math.min(implicitWidth, parent.width)
            horizontalAlignment: Text.AlignHCenter
            color: "white"
            font.family: Config.fontFamily
            font.pixelSize: 13
        }
    }

    Rectangle {
        id: panel
        WpGlass { radius: panel.radius; visible: on && !panel.skew }
        visible: root.lay !== "focus"
        readonly property bool skew: root.lay === "skew"
        width: skew ? 480 : (root.lay === "strip" ? parent.width - 40 : (root.lay === "grid" ? Math.min(parent.width - 80, 860) : 680))
        height: skew ? parent.height - 80 : (root.lay === "grid" ? Math.min(parent.height - 120, 540) : (root.lay === "strip" ? 230 : 300))
        radius: skew ? 0 : 22
        color: skew ? "transparent" : Qt.alpha(Config.s2, Config.barGlass && Config.currentWallpaper ? Config.panelOpacity / 100 : 0.910)
        readonly property string pos: Config.wallpaperPos
        property real slide: (root.anim === "slide" && !root.panelOpen) ? 1 : 0
        readonly property string effPos: root.lay === "grid" ? "center"
            : (skew ? (Config.hAlign(pos) === "center" ? "left" : Config.hAlign(pos)) : (root.lay === "strip" && Config.vAlign(pos) === "center" ? "bottom" : pos))
        x: Config.posX(effPos, parent.width, width, 20) + Config.slideX(effPos) * slide * (width + 40)
        y: Config.posY(effPos, parent.height, height, 60) + Config.slideY(effPos) * slide * (height + 80) + (effPos === "center" ? slide * 40 : 0)
        transformOrigin: Config.origin(effPos)
        opacity: root.panelOpen ? 1 : 0
        scale: root.panelOpen ? 1 : (root.anim === "pop" ? 0.88 : 1)
        Behavior on slide { SpringAnim { token: "spatialSlow" } }
        Behavior on opacity { SpringAnim { token: "effectsDefault" } }
        Behavior on scale { SpringAnim { token: "spatialFast" } }

        MouseArea { anchors.fill: parent; onClicked: {} }

        Shimmer { visible: !panel.skew; open: root.panelOpen; tone: Config.accent; radius: 22 }

        DropArea {
            anchors.fill: parent
            keys: ["text/uri-list"]
            onDropped: drop => {
                if (drop.hasUrls) Wallpaper.importFiles(drop.urls.map(u => u.toString()))
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            Item {
                visible: panel.skew
                Layout.fillWidth: true
                Layout.preferredHeight: panel.skew ? 44 : 0
                Rectangle {
                    DepthSheen {}
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: 40
                    width: tbRow.implicitWidth + 20
                    radius: 20
                    color: Qt.alpha(Config.s1, 0.851)
                    border.width: 1
                    border.color: "#26ffffff"
                    Row {
                        id: tbRow
                        anchors.centerIn: parent
                        spacing: 7
                        Rectangle {
                            width: 28; height: 28; radius: 9
                            color: root.hueFilter === "" ? "#44ffffff" : "transparent"
                            border.width: root.hueFilter === "" ? 1 : 0
                            border.color: "white"
                            Ico { anchors.centerIn: parent; name: "\uf00a"; size: 13; color: "white" }
                            MouseArea { anchors.fill: parent; onClicked: root.hueFilter = "" }
                        }
                        Rectangle {
                            width: 28; height: 28; radius: 9
                            color: rndMa.containsMouse ? "#33ffffff" : "transparent"
                            Ico { anchors.centerIn: parent; name: "\uf074"; size: 13; color: "#cccccc" }
                            MouseArea {
                                id: rndMa; anchors.fill: parent; hoverEnabled: true
                                onClicked: {
                                    const l = root.filteredWallpapers
                                    if (l.length > 0) root.setWallpaper(l[Math.floor(Math.random() * l.length)])
                                }
                            }
                        }
                        Repeater {
                            model: [
                                { n: "red", c: "#ff4d1a" }, { n: "orange", c: "#ffa31a" }, { n: "yellow", c: "#ffe01a" },
                                { n: "green", c: "#3dd45a" }, { n: "blue", c: "#2a8cff" }, { n: "purple", c: "#8a2be2" },
                                { n: "pink", c: "#ff5fa2" }, { n: "gray", c: "#b0b0b0" }
                            ]
                            Rectangle {
                                required property var modelData
                                width: 24; height: 24; radius: 12
                                anchors.verticalCenter: parent.verticalCenter
                                color: modelData.c
                                border.width: root.hueFilter === modelData.n ? 3 : 0
                                border.color: "white"
                                scale: dotMa.containsMouse ? 1.12 : 1
                                Behavior on scale { SpringAnim { token: "spatialFast" } }
                                MouseArea {
                                    id: dotMa; anchors.fill: parent; hoverEnabled: true
                                    onClicked: root.hueFilter = (root.hueFilter === modelData.n ? "" : modelData.n)
                                }
                            }
                        }
                        Rectangle {
                            width: tbSearch.visible ? 96 : 28; height: 28; radius: 9
                            color: tbSearch.visible ? "#22ffffff" : "transparent"
                            Behavior on width { SpringAnim { token: "spatialFast" } }
                            property bool open: false
                            id: tbSearchBox
                            Ico {
                                x: 8; anchors.verticalCenter: parent.verticalCenter
                                name: "\uf002"; size: 13; color: "#cccccc"
                            }
                            TextField {
                                id: tbSearch
                                visible: tbSearchBox.open
                                x: 26; width: parent.width - 30; height: parent.height
                                color: "white"; font.pixelSize: 12; font.family: Config.fontFamily
                                placeholderText: I18n.tr("Search..."); placeholderTextColor: "#888888"
                                background: Item {}
                                text: root.query
                                onTextChanged: root.query = text
                                Keys.onEscapePressed: { tbSearchBox.open = false; text = "" }
                            }
                            MouseArea {
                                anchors.fill: parent
                                enabled: !tbSearchBox.open
                                onClicked: { tbSearchBox.open = true; tbSearch.forceActiveFocus() }
                            }
                        }
                    }
                }
            }

            Rectangle {
                DepthSheen {}
                Layout.fillWidth: true
                Layout.fillHeight: false
                Layout.preferredHeight: 40
                radius: 12
                color: Config.s3
                visible: root.activeSection === "wallpaper" && !panel.skew

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 8
                    Ico {
                        name: root.importMode ? "\uf067" : "\uf002"
                        color: "#888888"; size: 13
                    }
                    TextField {
                        font.family: Config.fontFamily
                        id: searchField
                        Layout.fillWidth: true
                        placeholderText: root.importMode
                            ? I18n.tr("Paste image path or URL, then Enter (or drop files here)")
                            : I18n.tr("Search wallpapers...")
                        color: "#ffffff"
                        placeholderTextColor: "#888888"
                        font.pixelSize: 12
                        background: Item {}
                        onTextChanged: root.query = text
                        onAccepted: {
                            if (!root.importMode) return
                            Wallpaper.importFiles(text.split(/\s*\n\s*/))
                            text = ""
                            root.importMode = false
                        }
                    }
                    Rectangle {
                        Layout.preferredWidth: 26; Layout.preferredHeight: 24
                        radius: 8
                        color: root.importMode ? Config.accent : (impHover.containsMouse ? Config.s4 : "transparent")
                        Ico {
                            anchors.centerIn: parent
                            name: "\uf019"
                            size: 12
                            color: root.importMode ? Config.s2 : "#aaaaaa"
                        }
                        MouseArea {
                            id: impHover
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: { root.importMode = !root.importMode; searchField.text = ""; searchField.forceActiveFocus() }
                        }
                    }
                    Rectangle {
                        Layout.preferredWidth: 26; Layout.preferredHeight: 24
                        radius: 8
                        color: dirHover.containsMouse ? Config.s4 : "transparent"
                        Ico {
                            anchors.centerIn: parent
                            name: "\uf07c"
                            size: 12
                            color: "#aaaaaa"
                        }
                        MouseArea {
                            id: dirHover
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: Wallpaper.openFolder()
                        }
                    }
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                Item {
                    visible: root.activeSection === "wallpaper"
                    anchors.fill: parent

                    Item {
                        visible: root.lay !== "grid"
                        anchors.fill: parent
                        layer.enabled: true
                        layer.effect: OpacityMask {
                            maskSource: fadeMask
                        }

                        ListView {
                            id: wallList
                            anchors.fill: parent
                            orientation: panel.skew ? ListView.Vertical : ListView.Horizontal
                            clip: true
                            spacing: panel.skew ? 8 : (root.lay === "strip" ? 10 : -18)
                            cacheBuffer: 450
                            snapMode: ListView.SnapToItem
                            model: (root.lay === "grid" || root.lay === "focus") ? [] : root.filteredWallpapers

                            NumberAnimation {
                                id: wheelAnim
                                target: wallList
                                property: panel.skew ? "contentY" : "contentX"
                                duration: Config.ms(200)
                                easing.type: Easing.OutCubic
                            }
                            onDragStarted: wheelAnim.stop()

                            delegate: Item {
                                id: wallCell
                                required property string modelData
                                required property int index

                                readonly property bool isHovered: root.hoveredIndex === index
                                readonly property bool isActive: root.activeWallpaper === modelData

                                property real flash: 0

                                property real enter: 1
                                Component.onCompleted: {
                                    if (root.anim === "cascade" && root.panelOpen) { enter = 0; enterAnim.start() }
                                }
                                SequentialAnimation {
                                    id: enterAnim
                                    PauseAnimation { duration: Config.ms(90) + Math.min(wallCell.index, 12) * 45 }
                                    NumberAnimation { target: wallCell; property: "enter"; to: 1; duration: Config.ms(620); easing.type: Easing.OutCubic }
                                }
                                opacity: enter
                                transform: Translate {
                                    x: panel.skew ? (Config.hAlign(Config.wallpaperPos) === "right" ? 1 : -1) * (1 - wallCell.enter) * 120 : 0
                                    y: panel.skew ? 0 : (1 - wallCell.enter) * 80
                                }

                                readonly property int dist: root.hoveredIndex === -1 ? 99 : Math.abs(index - root.hoveredIndex)
                                readonly property real prox: root.hoveredIndex === -1 ? 0 : Math.max(0, 1 - dist * 0.4)

                                readonly property real centerOffset: {
                                    const v = wallCell.ListView.view
                                    if (!v || v.width <= 0) return 0
                                    const d = (wallCell.x + wallCell.width / 2) - (v.contentX + v.width / 2)
                                    return Math.max(-1.6, Math.min(1.6, d / (v.width / 2.8)))
                                }
                                readonly property bool flat: root.lay === "strip" || panel.skew
                                readonly property real tiltAngle: (isHovered || flat)
                                    ? 0
                                    : Math.max(-55, Math.min(55, -centerOffset * 42))
                                readonly property real depthScale: flat ? (isHovered ? 1.05 : 1)
                                    : isHovered
                                    ? 1.14
                                    : Math.max(0.80, 1 - Math.abs(centerOffset) * 0.16)

                                width: panel.skew ? ListView.view.width : 170
                                height: panel.skew ? 150 : ListView.view.height
                                z: isHovered ? 100 : Math.round(20 - Math.abs(centerOffset) * 10)

                                NumberAnimation {
                                    id: flashAnim
                                    target: wallCell
                                    property: "flash"
                                    from: 1; to: 0
                                    duration: Config.ms(520)
                                    easing.type: Easing.OutCubic
                                }

                                RectangularGlow {
                                    id: glow
                                    x: card.x
                                    y: card.y
                                    width: card.width
                                    height: card.height
                                    scale: card.scale
                                    z: -1
                                    color: Config.accent
                                    spread: 0.16
                                    glowRadius: (wallCell.isActive ? 20 : 0) + wallCell.flash * 26
                                    cornerRadius: 16 + glowRadius
                                    opacity: Math.min(1, (wallCell.isActive ? 0.9 : 0) + wallCell.flash)
                                    visible: opacity > 0.01 && !panel.skew
                                    transform: Rotation {
                                        origin.x: glow.width / 2
                                        origin.y: glow.height / 2
                                        axis { x: 0; y: 1; z: 0 }
                                        angle: wallCell.tiltAngle
                                    }
                                    Behavior on opacity { SpringAnim { token: "effectsDefault" } }
                                }

                                Rectangle {
                                    id: card
                                    width: panel.skew ? parent.width - 60 : parent.width - 10
                                    height: panel.skew ? parent.height - 10 : parent.height - 28
                                    x: panel.skew ? 30 + (wallCell.isHovered ? 12 : 0) : (parent.width - width) / 2
                                    y: panel.skew ? 5 : 14 - (wallCell.isHovered ? 8 : 0)
                                    radius: panel.skew ? 6 : 16
                                    color: Config.s2
                                    clip: !panel.skew
                                    scale: wallCell.depthScale

                                    transform: [
                                        Rotation {
                                            origin.x: card.width / 2
                                            origin.y: card.height / 2
                                            axis { x: 0; y: 1; z: 0 }
                                            angle: wallCell.tiltAngle
                                            Behavior on angle { SpringAnim { token: "spatialFast" } }
                                        },
                                        Matrix4x4 {
                                            matrix: Qt.matrix4x4(1, panel.skew ? -0.2 : 0, 0, panel.skew ? 0.1 * card.height : 0,
                                                                 0, 1, 0, 0,
                                                                 0, 0, 1, 0,
                                                                 0, 0, 0, 1)
                                        }
                                    ]

                                    Behavior on x { SpringAnim { token: "spatialFast" } }
                                    Behavior on y { SpringAnim { token: "spatialFast" } }
                                    Behavior on scale { SpringAnim { token: "spatialFast" } }

                                    Image {
                                        id: img
                                        anchors.fill: parent
                                        source: "file://" + root.wallpaperDir + "/" + wallCell.modelData
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        sourceSize.width: 360
                                        sourceSize.height: 360
                                        visible: false
                                    }
                                    Rectangle {
                                        id: cardMask
                                        anchors.fill: parent
                                        radius: panel.skew ? 6 : 16
                                        visible: false
                                        layer.enabled: true
                                    }
                                    MultiEffect {
                                        anchors.fill: img
                                        source: img
                                        maskEnabled: true
                                        maskSource: cardMask
                                    }
                                    Rectangle {
                                        anchors.fill: parent
                                        color: "#000000"
                                        opacity: (wallCell.isHovered || wallCell.flat)
                                            ? 0
                                            : (root.hoveredIndex === -1
                                                ? Math.min(0.5, Math.abs(wallCell.centerOffset) * 0.35)
                                                : (1 - wallCell.prox) * 0.45)
                                        Behavior on opacity { SpringAnim { token: "effectsFast" } }
                                    }

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 16
                                        color: "transparent"
                                        z: 10
                                        border.color: Config.accent
                                        border.width: 3 * Math.max(wallCell.isActive ? 1 : 0, wallCell.flash)
                                        Behavior on border.width { SpringAnim { token: "spatialFast" } }
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onEntered: root.hoveredIndex = wallCell.index
                                    onExited: if (root.hoveredIndex === wallCell.index) root.hoveredIndex = -1
                                    onClicked: {
                                        root.setWallpaper(wallCell.modelData)
                                        flashAnim.restart()
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        id: fadeMask
                        anchors.fill: parent
                        visible: false
                        gradient: Gradient {
                            orientation: panel.skew ? Gradient.Vertical : Gradient.Horizontal
                            GradientStop { position: 0.0; color: "transparent" }
                            GradientStop { position: 0.06; color: "white" }
                            GradientStop { position: 0.94; color: "white" }
                            GradientStop { position: 1.0; color: "transparent" }
                        }
                    }

                    GridView {
                        id: wallGrid
                        visible: root.lay === "grid"
                        anchors.fill: parent
                        clip: true
                        cacheBuffer: 600
                        readonly property int cols: Math.max(2, Math.floor(width / 190))
                        cellWidth: Math.floor(width / cols)
                        cellHeight: Math.round(cellWidth * 0.62)
                        model: root.lay === "grid" ? root.filteredWallpapers : []
                        ScrollBar.vertical: ScrollBar { }
                        delegate: Item {
                            id: gCell
                            required property string modelData
                            required property int index
                            readonly property bool isActive: root.activeWallpaper === modelData
                            property real flash: 0
                            property real enter: 1
                            Component.onCompleted: {
                                if (root.anim === "cascade" && root.panelOpen) { enter = 0; gEnter.start() }
                            }
                            SequentialAnimation {
                                id: gEnter
                                PauseAnimation { duration: Config.ms(60) + Math.min(index, 20) * 30 }
                                NumberAnimation { target: gCell; property: "enter"; to: 1; duration: Config.ms(520); easing.type: Easing.OutCubic }
                            }
                            opacity: enter
                            transform: Translate { y: (1 - gCell.enter) * 50 }
                            width: wallGrid.cellWidth; height: wallGrid.cellHeight
                            NumberAnimation { id: gFlash; target: gCell; property: "flash"; from: 1; to: 0; duration: Config.ms(520); easing.type: Easing.OutCubic }
                            Rectangle {
                                DepthSheen {}
                                anchors.fill: parent; anchors.margins: 6
                                radius: 14; color: Config.s2; clip: true
                                scale: gMa.containsMouse ? 1.04 : 1
                                Behavior on scale { SpringAnim { token: "spatialFast" } }
                                Image {
                                    id: gImg
                                    anchors.fill: parent
                                    source: "file://" + root.wallpaperDir + "/" + gCell.modelData
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    sourceSize.width: 360; sourceSize.height: 260
                                    visible: false
                                }
                                Rectangle { id: gMask; anchors.fill: parent; radius: 14; visible: false; layer.enabled: true }
                                MultiEffect { anchors.fill: gImg; source: gImg; maskEnabled: true; maskSource: gMask }
                                Rectangle {
                                    anchors.fill: parent; radius: 14; color: "transparent"; z: 5
                                    border.color: Config.accent
                                    border.width: 3 * Math.max(gCell.isActive ? 1 : 0, gCell.flash)
                                    Behavior on border.width { SpringAnim { token: "spatialFast" } }
                                }
                            }
                            MouseArea {
                                id: gMa
                                anchors.fill: parent; hoverEnabled: true
                                onClicked: { root.setWallpaper(gCell.modelData); gFlash.restart() }
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.NoButton
                        hoverEnabled: false
                        enabled: root.lay !== "grid"
                        onWheel: (wheel) => {
                            const maxX = Math.max(0, panel.skew ? wallList.contentHeight - wallList.height : wallList.contentWidth - wallList.width)
                            if (maxX <= 0) { wheel.accepted = false; return }
                            const cardStep = (panel.skew ? 150 : 170) + wallList.spacing
                            const px = wheel.pixelDelta.y !== 0 ? wheel.pixelDelta.y : wheel.pixelDelta.x
                            const ang = wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : wheel.angleDelta.x
                            const step = px !== 0 ? px * root.wheelSpeed * 1.5 : (ang / 120) * cardStep * root.wheelSpeed
                            const from = wheelAnim.running ? wheelAnim.to : (panel.skew ? wallList.contentY : wallList.contentX)
                            wheelAnim.stop()
                            wheelAnim.to = Math.max(0, Math.min(maxX, from - step))
                            wheelAnim.start()
                            wheel.accepted = true
                        }
                    }
                }

                Item {
                    visible: root.activeSection === "effects"
                    anchors.fill: parent
                    GridLayout {
                        anchors.fill: parent
                        columns: 4
                        rowSpacing: 8
                        columnSpacing: 8
                        Repeater {
                            model: Wallpaper.transitions
                            Rectangle {
                                id: transBtn
                                required property string modelData
                                property bool hovered: false
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 10
                                color: root.transitionType === modelData ? Config.accent : (hovered ? Config.s4 : Config.s3)
                                Behavior on color { ColorAnimation { duration: Config.ms(150) } }
                                Text {
                                    font.family: Config.fontFamily
                                    anchors.centerIn: parent
                                    text: transBtn.modelData
                                    font.pixelSize: 12
                                    color: root.transitionType === transBtn.modelData ? Config.s2 : "#ffffff"
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onEntered: transBtn.hovered = true
                                    onExited: transBtn.hovered = false
                                    onClicked: Wallpaper.setTransition(transBtn.modelData)
                                }
                            }
                        }
                    }
                }

                Item {
                    visible: root.activeSection === "color"
                    anchors.fill: parent
                    GridLayout {
                        anchors.fill: parent
                        columns: 8
                        rowSpacing: 12
                        columnSpacing: 12
                        Repeater {
                            model: ["#ffffff", "#ff6b6b", "#ffd93d", "#6bcf7f", "#4d9de0", "#c77dff", "#ff8fab", "#f4a259"]
                            Rectangle {
                                id: colorBtn
                                required property string modelData
                                Layout.preferredWidth: 44
                                Layout.preferredHeight: 44
                                Layout.alignment: Qt.AlignCenter
                                radius: 22
                                color: modelData
                                border.width: Config.accent === modelData ? 4 : 0
                                border.color: "#ffffff"
                                scale: colorTap.pressed ? 0.9 : 1
                                Behavior on border.width { SpringAnim { token: "spatialFast" } }
                                Behavior on scale { SpringAnim { token: "spatialFast" } }
                                MouseArea {
                                    id: colorTap
                                    anchors.fill: parent
                                    onClicked: {
                                        Config.useWallpaperColors = false
                                        Config.accent = colorBtn.modelData
                                    }
                                }
                            }
                        }
                    }
                }
            }

            RowLayout {
                visible: !panel.skew
                Layout.fillWidth: true
                Layout.fillHeight: false
                Layout.preferredHeight: 34
                spacing: 6

                Repeater {
                    model: [
                        { key: "wallpaper", label: I18n.tr("Wallpapers") },
                        { key: "color", label: "colors" }
                    ]
                    Rectangle {
                        id: tabBtn
                        required property var modelData
                        property bool hovered: false
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 9
                        color: root.activeSection === modelData.key ? Config.accent : (hovered ? Config.s4 : Config.s3)
                        Behavior on color { ColorAnimation { duration: Config.ms(150) } }
                        Text {
                            font.family: Config.fontFamily
                            anchors.centerIn: parent
                            text: tabBtn.modelData.label
                            font.pixelSize: 11
                            color: root.activeSection === tabBtn.modelData.key ? Config.s2 : "#ffffff"
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onEntered: tabBtn.hovered = true
                            onExited: tabBtn.hovered = false
                            onClicked: root.activeSection = tabBtn.modelData.key
                        }
                    }
                }
            }
        }
    }
}
