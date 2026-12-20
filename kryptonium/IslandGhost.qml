import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Effects

PanelWindow {
    id: g
    property var handle: null
    property rect from: Qt.rect(0, 0, 0, 0)
    property rect to: Qt.rect(0, 0, 0, 0)
    property string art: ""
    property real p: 0
    property bool active: false
    property bool nearFired: false
    signal near()

    function start(h, f, t, a) {
        handle = h; from = f; to = t; art = a
        nearFired = false
        p = 0
        active = true
        anim.restart()
    }

    visible: active
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "kryptonium-ghost"
    mask: Region {}

    onPChanged: if (p > 0.8 && !nearFired) { nearFired = true; near() }

    NumberAnimation {
        id: anim
        target: g
        property: "p"
        from: 0
        to: 1
        duration: Config.ms(820)
        easing.type: Easing.BezierSpline
        easing.bezierCurve: [0.4, 0.1, 0.3, 1, 1, 1]
        onFinished: g.active = false
    }

    readonly property real lift: Math.sin(Math.min(1, p / 0.45) * Math.PI)

    MultiEffect {
        id: blurSrc
        x: g.width + 50
        width: g.from.width
        height: g.from.height
        source: src
        blurEnabled: true
        blurMax: 48
        blur: Math.min(1, g.p * 1.5)
    }

    Item {
        id: src
        x: g.width + 50
        y: g.height + 50
        width: g.from.width
        height: g.from.height
        Rectangle {
            anchors.fill: parent
            radius: 28
            color: "#101014"
            clip: true
            Image {
                anchors.fill: parent
                source: g.art
                fillMode: Image.PreserveAspectCrop
                opacity: 0.5
            }
            ScreencopyView {
                anchors.fill: parent
                captureSource: g.handle
                live: g.active
                visible: hasContent
            }
        }
    }

    Item {
        id: flat
        visible: g.active && fx.status === ShaderEffect.Error
        x: g.from.x
        y: g.from.y
        width: g.from.width
        height: g.from.height
        opacity: 1 - Math.max(0, Math.min(1, (g.p - 0.6) / 0.4))
        transform: Scale {
            origin.x: g.to.x + g.to.width / 2 - flat.x
            origin.y: g.to.y + g.to.height / 2 - flat.y
            xScale: 1 - 0.95 * g.p
            yScale: 1 - 0.95 * g.p
        }
        ShaderEffectSource { anchors.fill: parent; sourceItem: src; live: true }
    }

    ShaderEffect {
        id: fx
        onStatusChanged: if (status === ShaderEffect.Error) console.warn("kryptonium island ghost shader:", log)
        x: g.from.x
        y: g.from.y - 30 * g.lift
        width: g.from.width
        height: g.from.height
        scale: 1 + 0.04 * g.lift
        visible: g.active
        mesh: GridMesh { resolution: Qt.size(4, 64) }
        property real p: Math.max(0, (g.p - 0.12) / 0.88)
        property size sz: Qt.size(width, height)
        property point tgt: Qt.point(g.to.x + g.to.width / 2 - g.from.x, g.to.y + g.to.height / 2 - (g.from.y - 30 * g.lift))
        property var source: ShaderEffectSource { sourceItem: blurSrc; live: true; hideSource: false }
        vertexShader: Qt.resolvedUrl("shaders/genie.vert.qsb")
        fragmentShader: Qt.resolvedUrl("shaders/genie.frag.qsb")
    }
}
