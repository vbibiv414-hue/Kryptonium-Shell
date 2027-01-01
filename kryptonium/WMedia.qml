import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Mpris

Item {
    id: w
    readonly property var p: Mpris.players.values[0]
    readonly property bool has: p && p.trackTitle ? true : false
    readonly property bool playing: p ? p.playbackState === MprisPlaybackState.Playing : false
    readonly property real prog: has && p.length > 0 ? Math.min(1, p.position / p.length) : 0
    Timer { interval: 1000; repeat: true; running: w.playing; onTriggered: w.p.positionChanged() }

    Rectangle { anchors.fill: parent; radius: Math.min(height * 0.2, 28); color: WTheme.surface }

    Item {
        id: art
        x: w.height * 0.12; y: w.height * 0.12
        width: w.height * 0.76; height: width
        Canvas {
            renderTarget: Canvas.FramebufferObject
            anchors.fill: parent
            property real pr: w.prog
            onPrChanged: requestPaint()
            onWidthChanged: requestPaint()
            Connections { target: WTheme; function onAccentChanged() { parent.requestPaint() } }
            onPaint: {
                const ctx = getContext("2d"); ctx.reset()
                const c = width / 2, r = c - 3
                ctx.lineWidth = 3; ctx.lineCap = "round"
                ctx.strokeStyle = WTheme.track
                ctx.beginPath(); ctx.arc(c, c, r, 0, Math.PI * 2); ctx.stroke()
                ctx.strokeStyle = WTheme.fill
                ctx.beginPath(); ctx.arc(c, c, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.max(0.005, pr)); ctx.stroke()
            }
        }
        Item {
            anchors.centerIn: parent
            width: parent.width - 16; height: width
            Image {
                id: img
                anchors.fill: parent
                source: w.p && w.p.trackArtUrl ? w.p.trackArtUrl : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 320
                sourceSize.height: 320
                visible: false
                layer.enabled: true
            }
            WShape { slot: "media"; id: mask; anchors.fill: parent; visible: false; layer.enabled: true; kind: "cookie"; lobes: 10; amp: 0.035; color: "white" }
            MultiEffect {
                anchors.fill: parent
                source: img
                maskEnabled: true
                maskSource: mask
                visible: img.status === Image.Ready
            }
            WShape { slot: "media"; anchors.fill: parent; kind: "cookie"; lobes: 10; amp: 0.035; color: WTheme.surfaceHi; visible: img.status !== Image.Ready }
            Text { anchors.centerIn: parent; visible: img.status !== Image.Ready; text: "♫"; color: WTheme.sub; font.pixelSize: parent.width * 0.4 }
        }
    }

    Column {
        anchors.left: art.right; anchors.leftMargin: w.height * 0.12
        anchors.right: parent.right; anchors.rightMargin: w.height * 0.12
        anchors.verticalCenter: parent.verticalCenter
        spacing: w.height * 0.04
        Text { width: parent.width; elide: Text.ElideRight; font.family: Config.fontFamily; text: w.has ? w.p.trackTitle : I18n.tr("Nothing playing"); color: WTheme.text; font.pixelSize: w.height * 0.1; font.bold: true }
        Text { width: parent.width; elide: Text.ElideRight; font.family: Config.fontFamily; text: w.has ? (w.p.trackArtist || "") : " "; color: WTheme.sub; font.pixelSize: w.height * 0.08 }
        Item { width: 1; height: w.height * 0.02 }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: w.height * 0.045
            scale: Math.min(1, parent.width / implicitWidth)
            Repeater {
                model: [ "prev", "back", "play", "fwd", "next" ]
                delegate: Rectangle {
                    required property string modelData
                    readonly property bool big: modelData === "play"
                    width: big ? w.height * 0.3 : w.height * 0.17; height: w.height * 0.17
                    radius: height / 2
                    color: big ? WTheme.fill : (ma.containsMouse ? WTheme.surfaceHi : WTheme.surfaceHi)
                    scale: ma.pressed ? 0.9 : 1
                    Behavior on scale { SpringAnim { token: "spatialFast" } }
                    Text {
                        anchors.centerIn: parent
                        font.family: WTheme.iconFont
                        font.pixelSize: parent.height * 0.42
                        color: parent.big ? WTheme.ink : WTheme.text
                        text: ({ prev: "\uf048", back: "\uf04a", play: w.playing ? "\uf04c" : "\uf04b", fwd: "\uf04e", next: "\uf051" })[parent.modelData]
                    }
                    MouseArea {
                        id: ma; anchors.fill: parent; hoverEnabled: true
                        onClicked: {
                            if (!w.p) return
                            const m = parent.modelData
                            if (m === "prev") w.p.previous()
                            else if (m === "next") w.p.next()
                            else if (m === "play") w.p.togglePlaying()
                            else if (w.p.canSeek) w.p.position = Math.max(0, Math.min(w.p.length, w.p.position + (m === "fwd" ? 10 : -10)))
                        }
                    }
                }
            }
        }
    }
}
