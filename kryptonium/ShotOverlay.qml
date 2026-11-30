import QtQuick
import Quickshell
import Quickshell.Wayland

Scope {

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: w
            required property var modelData
            screen: modelData
            anchors.top: true
            anchors.bottom: true
            anchors.left: true
            anchors.right: true
            color: "black"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            WlrLayershell.namespace: "kryptonium-shot"

            readonly property string src: "file://" + Tools.freezeBase + modelData.name + ".png"
            property real sx: 0
            property real sy: 0
            property real sw: 0
            property real sh: 0
            property bool has: false
            property string drag: ""
            property real ax: 0
            property real ay: 0
            property real ox: 0
            property real oy: 0
            readonly property real dpr: Math.max(1, modelData.devicePixelRatio || 1)

            function run(action) {
                if (!has) return
                if (action === "rec") {
                    const g = Math.round(modelData.x + sx) + "," + Math.round(modelData.y + sy) + " " + Math.round(sw) + "x" + Math.round(sh)
                    Tools.closeOverlay()
                    Tools.recordRegion(g)
                    return
                }
                const tmp = (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/kryptonium-crop-" + Date.now() + ".png"
                crop.grabToImage(function (r) {
                    r.saveToFile(tmp)
                    Tools.finishShot(tmp, action)
                    Tools.closeOverlay()
                }, Qt.size(Math.round(sw * dpr), Math.round(sh * dpr)))
            }

            Item {
                anchors.fill: parent
                focus: true
                opacity: 0
                Component.onCompleted: { opacity = 1; forceActiveFocus() }
                Behavior on opacity { SpringAnim { token: "effectsFast" } }

                Keys.onEscapePressed: Tools.closeOverlay()
                Keys.onReturnPressed: w.run("copy")
                Keys.onEnterPressed: w.run("copy")
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Space) { w.sx = 0; w.sy = 0; w.sw = w.width; w.sh = w.height; w.has = true }
                    else if (event.key === Qt.Key_S) w.run("save")
                    else if (event.key === Qt.Key_O) w.run("ocr")
                    else if (event.key === Qt.Key_R) w.run("rec")
                }

                Item {
                    id: crop
                    x: w.sx
                    y: w.sy
                    width: Math.max(1, w.sw)
                    height: Math.max(1, w.sh)
                    clip: true
                    z: -1
                    Image {
                        sourceSize: Qt.size(width * 2, height * 2)
                        x: -w.sx
                        y: -w.sy
                        width: w.width
                        height: w.height
                        source: w.src
                        fillMode: Image.Stretch
                    }
                }

                Image {
                    sourceSize: Qt.size(width * 2, height * 2)
                    anchors.fill: parent
                    source: w.src
                    fillMode: Image.Stretch
                }

                Rectangle {
                    anchors.fill: parent
                    color: Qt.rgba(0, 0, 0, 0.38)
                    opacity: w.has ? 0 : 1
                    Behavior on opacity { SpringAnim { token: "effectsFast" } }
                }

                Rectangle {
                    readonly property real big: 5000
                    visible: w.has
                    x: w.sx - big
                    y: w.sy - big
                    width: w.sw + big * 2
                    height: w.sh + big * 2
                    radius: 10 + big
                    color: "transparent"
                    border.width: big
                    border.color: Qt.rgba(0, 0, 0, 0.55)
                }

                Rectangle {
                    visible: w.has
                    x: w.sx
                    y: w.sy
                    width: w.sw
                    height: w.sh
                    radius: 10
                    color: "transparent"
                    border.width: 2
                    border.color: Config.accent
                }

                Repeater {
                    model: w.has ? [[0, 0], [1, 0], [0, 1], [1, 1]] : []
                    delegate: Rectangle {
                        required property var modelData
                        width: 14
                        height: 14
                        radius: 7
                        x: w.sx + modelData[0] * w.sw - 7
                        y: w.sy + modelData[1] * w.sh - 7
                        color: "white"
                        border.width: 2
                        border.color: Config.accent
                    }
                }

                Rectangle {
                    DepthSheen {}
                    visible: w.has
                    readonly property bool above: w.sy > 40
                    x: w.sx
                    y: above ? w.sy - height - 8 : w.sy + 8
                    width: sizeText.implicitWidth + 20
                    height: 26
                    radius: 13
                    color: Qt.alpha(Config.s1, 0.851)
                    Text {
                        id: sizeText
                        anchors.centerIn: parent
                        text: Math.round(w.sw * w.dpr) + " × " + Math.round(w.sh * w.dpr)
                        color: "white"
                        font.family: Config.fontFamily
                        font.pixelSize: 12
                        font.bold: true
                    }
                }

                Rectangle {
                    DepthSheen {}
                    visible: !w.has
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 28
                    width: hint.implicitWidth + 36
                    height: 38
                    radius: 19
                    color: Qt.alpha(Config.s1, 0.851)
                    border.width: 1
                    border.color: "#26ffffff"
                    Text {
                        id: hint
                        anchors.centerIn: parent
                        text: Tools.overlayMode === "ocr" ? "Select text to read  ·  Space = whole screen  ·  Esc cancels" : (Tools.overlayMode === "rec" ? "Select an area to record  ·  Esc cancels" : "Drag to select  ·  Space = whole screen  ·  Esc cancels")
                        color: "white"
                        font.family: Config.fontFamily
                        font.pixelSize: 13
                    }
                }

                Rectangle {
                    DepthSheen {}
                    visible: w.has && Tools.overlayMode === "shot" && w.drag === ""
                    readonly property bool below: w.sy + w.sh + 70 < w.height
                    width: btns.implicitWidth + 16
                    height: 46
                    radius: 23
                    x: Math.max(8, Math.min(w.width - width - 8, w.sx + w.sw / 2 - width / 2))
                    y: below ? w.sy + w.sh + 14 : Math.max(8, w.sy + w.sh - height - 14)
                    color: Qt.alpha(Config.s1, 0.922)
                    border.width: 1
                    border.color: "#26ffffff"
                    scale: visible ? 1 : 0.85
                    transformOrigin: Item.Top
                    Behavior on scale { SpringAnim { token: "spatialFast" } }

                    Row {
                        id: btns
                        anchors.centerIn: parent
                        spacing: 6
                        Repeater {
                            model: [
                                { t: "\uf0c5", l: "Copy", a: "copy" },
                                { t: "\uf0c7", l: "Save", a: "save" },
                                { t: "\uf031", l: "Text", a: "ocr" },
                                { t: "\uf03d", l: "Record", a: "rec" },
                                { t: "✕", l: "", a: "x" }
                            ]
                            delegate: Rectangle {
     DepthSheen {}
                                required property var modelData
                                height: 34
                                width: lab.implicitWidth + 28
                                radius: 17
                                color: bma.containsMouse ? (modelData.a === "x" ? "#ff6b6b" : Config.accent) : Config.s4
                                Behavior on color { ColorAnimation { duration: Config.ms(120) } }
                                Row {
                                    id: lab
                                    anchors.centerIn: parent
                                    spacing: 6
                                    Text {
                                        text: modelData.t
                                        color: bma.containsMouse ? Config.s2 : "white"
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 13
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                    Text {
                                        visible: modelData.l !== ""
                                        text: modelData.l
                                        color: bma.containsMouse ? Config.s2 : "white"
                                        font.family: Config.fontFamily
                                        font.pixelSize: 12
                                        font.bold: true
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                }
                                MouseArea {
                                    id: bma
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: modelData.a === "x" ? Tools.closeOverlay() : w.run(modelData.a)
                                }
                            }
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    z: -0.5
                    hoverEnabled: true
                    cursorShape: w.has && w.drag === "" ? Qt.ArrowCursor : Qt.CrossCursor
                    onPressed: m => {
                        const near = (px, py) => Math.abs(m.x - px) < 14 && Math.abs(m.y - py) < 14
                        if (w.has && near(w.sx, w.sy)) w.drag = "tl"
                        else if (w.has && near(w.sx + w.sw, w.sy)) w.drag = "tr"
                        else if (w.has && near(w.sx, w.sy + w.sh)) w.drag = "bl"
                        else if (w.has && near(w.sx + w.sw, w.sy + w.sh)) w.drag = "br"
                        else if (w.has && m.x > w.sx && m.x < w.sx + w.sw && m.y > w.sy && m.y < w.sy + w.sh) {
                            w.drag = "move"
                            w.ox = m.x - w.sx
                            w.oy = m.y - w.sy
                        } else {
                            w.drag = "new"
                            w.ax = m.x
                            w.ay = m.y
                            w.has = false
                            w.sx = m.x
                            w.sy = m.y
                            w.sw = 0
                            w.sh = 0
                        }
                    }
                    onPositionChanged: m => {
                        if (w.drag === "") return
                        const mx = Math.max(0, Math.min(m.x, w.width))
                        const my = Math.max(0, Math.min(m.y, w.height))
                        if (w.drag === "new") {
                            w.sx = Math.min(w.ax, mx)
                            w.sy = Math.min(w.ay, my)
                            w.sw = Math.abs(mx - w.ax)
                            w.sh = Math.abs(my - w.ay)
                            w.has = w.sw > 3 || w.sh > 3
                        } else if (w.drag === "move") {
                            w.sx = Math.max(0, Math.min(mx - w.ox, w.width - w.sw))
                            w.sy = Math.max(0, Math.min(my - w.oy, w.height - w.sh))
                        } else {
                            const r = w.sx + w.sw
                            const b = w.sy + w.sh
                            if (w.drag === "tl") { w.sx = Math.min(mx, r - 8); w.sy = Math.min(my, b - 8); w.sw = r - w.sx; w.sh = b - w.sy }
                            else if (w.drag === "tr") { w.sy = Math.min(my, b - 8); w.sw = Math.max(8, mx - w.sx); w.sh = b - w.sy }
                            else if (w.drag === "bl") { w.sx = Math.min(mx, r - 8); w.sw = r - w.sx; w.sh = Math.max(8, my - w.sy) }
                            else if (w.drag === "br") { w.sw = Math.max(8, mx - w.sx); w.sh = Math.max(8, my - w.sy) }
                        }
                    }
                    onReleased: m => {
                        const was = w.drag
                        w.drag = ""
                        if (was === "new" && !w.has) {
                            w.sx = 0
                            w.sy = 0
                            w.sw = w.width
                            w.sh = w.height
                            w.has = true
                        }
                        if (w.has && was !== "" && Tools.overlayMode !== "shot") w.run(Tools.overlayMode)
                    }
                }
            }
        }
    }
}
