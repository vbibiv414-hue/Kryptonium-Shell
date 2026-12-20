import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Shapes
import QtQuick.Effects

Variants {
    model: Quickshell.screens

    PanelWindow {
        id: win
        required property var modelData
        screen: modelData

        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "kryptonium-wallpaper"
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: Config.s1

        readonly property int px: Math.round(modelData.width * modelData.devicePixelRatio)
        readonly property int py: Math.round(modelData.height * modelData.devicePixelRatio)

        component Layer: Item {
            id: lyr
            property string kind: "fade"
            property real p: 1
            property bool pending: false
            property bool animate: true
            property alias source: im.source
            property real sw: 0
            property real sh: 0
            property int dw: 0
            property int dh: 0
            signal finished()
            signal failed()

            readonly property bool masked: kind === "wave" || kind === "clouds" || kind === "ripple" || kind === "blinds"
            width: kind === "wipe" ? sw * p : sw
            height: sh
            x: kind === "slide" ? sw * (1 - p) : 0
            opacity: (kind === "fade" || kind === "zoom") ? p : 1
            scale: kind === "zoom" ? 1.08 - 0.08 * p : 1
            clip: kind === "wipe"

            Image {
                id: im
                visible: !(lyr.masked && lyr.p < 1)
                width: lyr.sw
                height: lyr.sh
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                sourceSize.width: lyr.dw
                sourceSize.height: lyr.dh
                onStatusChanged: {
                    if (!lyr.pending) return
                    if (status === Image.Ready) {
                        lyr.pending = false
                        if (lyr.animate) anim.restart()
                        else { lyr.p = 1; lyr.finished() }
                    } else if (status === Image.Error) {
                        lyr.pending = false
                        lyr.failed()
                    }
                }
            }

            Loader {
                anchors.fill: parent
                active: lyr.masked && lyr.p < 1
                sourceComponent: lyr.kind === "wave" ? waveFx : (lyr.kind === "clouds" ? cloudFx : (lyr.kind === "ripple" ? rippleFx : blindsFx))
            }

            Component {
                id: waveFx
                Item {
                    id: fx
                    readonly property real amp: lyr.sh * 0.04
                    function edge(lead, shift, closed) {
                        const a = []
                        const n = 140
                        const y0 = (lyr.sh + 2 * amp) * (1 - lyr.p) - amp + lead
                        const tau = Math.PI * 2
                        for (let i = 0; i <= n; i++) {
                            const u = i / n
                            const w = 0.7 * Math.sin(u * tau * 2.2 + lyr.p * 10 + shift) + 0.3 * Math.sin(u * tau * 4.6 - lyr.p * 13 + shift * 1.7)
                            a.push(Qt.point(lyr.sw * u, y0 + amp * w))
                        }
                        if (closed) {
                            a.push(Qt.point(lyr.sw, lyr.sh + 60))
                            a.push(Qt.point(0, lyr.sh + 60))
                        }
                        return a
                    }
                    Item {
                        id: waveMask
                        width: lyr.sw
                        height: lyr.sh
                        layer.enabled: true
                        visible: false
                        Shape {
                            anchors.fill: parent
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                fillColor: "white"
                                strokeColor: "transparent"
                                strokeWidth: 0
                                PathPolyline { path: fx.edge(0, 0, true) }
                            }
                        }
                    }
                    MultiEffect {
                        anchors.fill: parent
                        source: im
                        maskEnabled: true
                        maskSource: waveMask
                    }
                    Shape {
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer
                        opacity: Math.max(0, Math.min(1, (0.96 - lyr.p) / 0.12))
                        ShapePath {
                            fillColor: "transparent"
                            strokeColor: "#e6ffffff"
                            strokeWidth: 5
                            capStyle: ShapePath.RoundCap
                            joinStyle: ShapePath.RoundJoin
                            PathPolyline { path: fx.edge(0, 0, false) }
                        }
                        ShapePath {
                            fillColor: "transparent"
                            strokeColor: "#80ffffff"
                            strokeWidth: 3
                            capStyle: ShapePath.RoundCap
                            joinStyle: ShapePath.RoundJoin
                            PathPolyline { path: fx.edge(fx.amp * 1.6, 1.3, false) }
                        }
                    }
                }
            }

            Component {
                id: cloudFx
                Item {
                    id: fx
                    readonly property int cols: 6
                    readonly property int rows: 4
                    readonly property real rad: Math.sqrt(lyr.sw * lyr.sw / (cols * cols) + lyr.sh * lyr.sh / (rows * rows)) * 1.25
                    readonly property var puffs: {
                        const a = []
                        for (let r = 0; r < rows; r++)
                            for (let c = 0; c < cols; c++)
                                a.push({
                                    x: (c + 0.5 + (Math.random() - 0.5) * 0.9) / cols,
                                    y: (r + 0.5 + (Math.random() - 0.5) * 0.9) / rows,
                                    d: Math.random() * 0.35
                                })
                        return a
                    }
                    Item {
                        id: cloudMask
                        width: lyr.sw
                        height: lyr.sh
                        layer.enabled: true
                        visible: false
                        Rectangle {
                            anchors.fill: parent
                            color: "white"
                            opacity: Math.max(0, Math.min(1, (lyr.p - 0.82) / 0.18))
                        }
                        Repeater {
                            model: fx.puffs
                            Shape {
                                id: puff
                                required property var modelData
                                readonly property real q: Math.max(0, Math.min(1, (lyr.p - modelData.d) / 0.65))
                                readonly property real r: fx.rad * q
                                visible: r > 1
                                x: modelData.x * lyr.sw - r
                                y: modelData.y * lyr.sh - r
                                width: r * 2
                                height: r * 2
                                ShapePath {
                                    strokeColor: "transparent"
                                    strokeWidth: 0
                                    fillGradient: RadialGradient {
                                        centerX: puff.r
                                        centerY: puff.r
                                        centerRadius: puff.r
                                        focalX: puff.r
                                        focalY: puff.r
                                        GradientStop { position: 0; color: "white" }
                                        GradientStop { position: 0.55; color: "#f2ffffff" }
                                        GradientStop { position: 1; color: "#00ffffff" }
                                    }
                                    startX: 0
                                    startY: 0
                                    PathLine { x: puff.width; y: 0 }
                                    PathLine { x: puff.width; y: puff.height }
                                    PathLine { x: 0; y: puff.height }
                                    PathLine { x: 0; y: 0 }
                                }
                            }
                        }
                    }
                    MultiEffect {
                        anchors.fill: parent
                        source: im
                        maskEnabled: true
                        maskSource: cloudMask
                    }
                    Rectangle {
                        anchors.fill: parent
                        color: "white"
                        opacity: 0.22 * Math.sin(Math.PI * lyr.p)
                    }
                }
            }

            Component {
                id: rippleFx
                Item {
                    id: fx
                    readonly property real dia: Math.sqrt(lyr.sw * lyr.sw + lyr.sh * lyr.sh) * 1.02 * lyr.p
                    Item {
                        id: rippleMask
                        width: lyr.sw
                        height: lyr.sh
                        layer.enabled: true
                        visible: false
                        Rectangle {
                            width: fx.dia
                            height: fx.dia
                            radius: fx.dia / 2
                            x: (lyr.sw - width) / 2
                            y: (lyr.sh - height) / 2
                            color: "white"
                        }
                    }
                    MultiEffect {
                        anchors.fill: parent
                        source: im
                        maskEnabled: true
                        maskSource: rippleMask
                    }
                    Rectangle {
                        width: fx.dia
                        height: fx.dia
                        radius: fx.dia / 2
                        x: (lyr.sw - width) / 2
                        y: (lyr.sh - height) / 2
                        color: "transparent"
                        border.width: 4
                        border.color: "#99ffffff"
                        opacity: 1 - lyr.p
                    }
                }
            }

            Component {
                id: blindsFx
                Item {
                    id: fx
                    readonly property int n: 12
                    Item {
                        id: blindsMask
                        width: lyr.sw
                        height: lyr.sh
                        layer.enabled: true
                        visible: false
                        Repeater {
                            model: fx.n
                            Rectangle {
                                required property int index
                                x: index * lyr.sw / fx.n - 1
                                width: lyr.sw / fx.n + 2
                                height: lyr.sh * Math.max(0, Math.min(1, (lyr.p - index * 0.05) / 0.45))
                                color: "white"
                            }
                        }
                    }
                    MultiEffect {
                        anchors.fill: parent
                        source: im
                        maskEnabled: true
                        maskSource: blindsMask
                    }
                }
            }

            NumberAnimation {
                id: anim
                target: lyr
                property: "p"
                from: 0; to: 1
                duration: (lyr.kind === "wave" || lyr.kind === "clouds") ? 1200 : (lyr.masked ? 850 : 650)
                easing.type: lyr.masked ? Easing.InOutSine : Easing.InOutCubic
                onFinished: lyr.finished()
            }
        }
        MouseArea {
            anchors.fill: parent
            z: 100
            acceptedButtons: Qt.RightButton
            onClicked: mouse => ContextMenu.openAt(win.screen, mouse.x, mouse.y)
        }
        Item {
            id: stage
            anchors.fill: parent
            visible: !(Config.liveCfg.on && Config.liveCfg.path !== "")

            property int front: 0
            property string current: ""

            function show(path) {
                if (!path || path === current) return
                const first = current === ""
                const inc = front === 0 ? l1 : l0
                const out = front === 0 ? l0 : l1
                current = path
                out.z = 1
                inc.z = 2
                inc.kind = Wallpaper.quick ? "fade" : Wallpaper.pickTransition()
                inc.animate = !first
                inc.p = 0
                inc.pending = true
                const url = "file://" + path
                if (inc.source.toString() === url) inc.source = ""
                inc.source = url
            }
            function settle(inc) {
                const out = inc === l0 ? l1 : l0
                front = inc === l0 ? 0 : 1
                out.source = ""
            }

            Layer { id: l0; z: 1; sw: stage.width; sh: stage.height; dw: win.px; dh: win.py; onFinished: stage.settle(l0); onFailed: { l0.source = ""; stage.current = "" } }
            Layer { id: l1; z: 1; sw: stage.width; sh: stage.height; dw: win.px; dh: win.py; onFinished: stage.settle(l1); onFailed: { l1.source = ""; stage.current = "" } }

            Connections {
                target: Wallpaper
                function onShownChanged() { stage.show(Wallpaper.shown) }
            }
            Component.onCompleted: stage.show(Wallpaper.shown)
        }

        Loader {
            anchors.fill: parent
            z: 1
            active: Config.liveCfg.on && Config.liveCfg.path !== ""
            source: "LiveWallpaper.qml"
        }
    }
}
