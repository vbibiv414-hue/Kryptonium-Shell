import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Shapes

PanelWindow {
    id: pw
    required property var bar

    readonly property string key: bar.popKey
    readonly property string kind: key === "volume" ? "vol" : key === "net" ? "net" : key === "battery" ? "bat"
        : (key === "cpu" || key === "ram" || key === "temp") ? "sys" : key === "calendar" ? "cal" : ""
    readonly property bool wantOpen: kind !== "" && bar.popItem !== null && Config.barPopouts && !Config.barEdit
    readonly property string pos: Config.barPosition
    readonly property int gap: 8
    readonly property bool vertical: pos === "left" || pos === "right"
    readonly property string nf: "JetBrainsMono Nerd Font"

    property bool shown: false
    visible: wantOpen || shown || appear > 0.01
    onWantOpenChanged: {
        if (wantOpen) { shown = true; month = new Date(new Date().getFullYear(), new Date().getMonth(), 1); if (kind === "net") ssidProc.running = true }
        else hideTimer.restart()
    }
    Timer { id: hideTimer; interval: 180; onTriggered: pw.shown = false }
    property real appear: wantOpen ? 1 : 0
    Behavior on appear { SpringAnim { token: "spatialFast" } }

    property date month: new Date()
    property string ssid: ""

    Process {
        id: ssidProc
        command: ["sh", "-c", "nmcli -t -f active,ssid dev wifi 2>/dev/null | grep '^yes' | head -1 | cut -d: -f2"]
        stdout: StdioCollector { onStreamFinished: pw.ssid = text.trim() }
    }

    screen: bar.screen
    anchors { top: true; left: true }
    margins.left: ux
    margins.top: uy
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "kryptonium-barpopout"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    readonly property real bx0: bar.anchors.left ? bar.margins.left : bar.screen.width - bar.width - bar.margins.right
    readonly property real by0: bar.anchors.top ? bar.margins.top : bar.screen.height - bar.height - bar.margins.bottom
    readonly property rect pr: bar.popRect
    readonly property real sw: bar.screen.width
    readonly property real sh: bar.screen.height
    readonly property real pX: bx0 + pr.x
    readonly property real pY: by0 + pr.y
    readonly property real fx: Math.round(Math.max(0, Math.min(sw - cw, vertical ? (pos === "left" ? pX + pr.width + gap : pX - gap - cw) : pX + pr.width / 2 - cw / 2)))
    readonly property real fy: Math.round(Math.max(0, Math.min(sh - ch, vertical ? pY + pr.height / 2 - ch / 2 : (pos === "bottom" ? pY - gap - ch : pY + pr.height + gap))))
    readonly property real ux: Math.round(Math.min(pX, fx))
    readonly property real uy: Math.round(Math.min(pY, fy))
    readonly property real uw: Math.round(Math.max(pX + pr.width, fx + cw) - ux)
    readonly property real uh: Math.round(Math.max(pY + pr.height, fy + ch) - uy)

    property string k2: ""
    onKindChanged: if (kind !== "") k2 = kind

    readonly property real cw: k2 === "cal" ? 270 : k2 === "sys" ? 270 : k2 === "vol" ? 270 : k2 === "net" ? 260 : 230
    readonly property real ch: k2 === "cal" ? 290 : k2 === "sys" ? 196 : k2 === "vol" ? 156 : k2 === "net" ? 156 : 132
    implicitWidth: uw
    implicitHeight: uh
    color: "transparent"

    PwObjectTracker { objects: pw.wantOpen && pw.kind === "vol" ? [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] : [] }

    HoverHandler {
        onHoveredChanged: {
            if (hovered) pw.bar.popKeep()
            else pw.bar.popLeave()
        }
    }

    mask: Region { item: morph }

    Rectangle {
        id: morph
        DepthSheen {}
        DepthShadow { level: 3 }
        readonly property real t: pw.appear
        readonly property real pr0: Math.min(pw.pr.width, pw.pr.height) / 2
        x: pw.pX + (pw.fx - pw.pX) * t - pw.ux
        y: pw.pY + (pw.fy - pw.pY) * t - pw.uy
        width: Math.max(1, pw.pr.width + (pw.cw - pw.pr.width) * t)
        height: Math.max(1, pw.pr.height + (pw.ch - pw.pr.height) * t)
        radius: Math.max(0, Math.min(pr0, Math.min(width, height) / 2) + (20 - pr0) * Math.min(1, t))
        color: Qt.alpha(Config.s2, 0.949)
        border.width: 1
        border.color: "#2effffff"
        opacity: Math.min(1, t * 5)

        Item {
            anchors.fill: parent
            clip: true

        Item {
            id: body
            width: pw.cw
            height: pw.ch
            anchors.centerIn: parent
            opacity: Math.max(0, Math.min(1, (pw.appear - 0.45) * 2.2))

            Item {
                anchors.fill: parent
                anchors.margins: 14
                visible: pw.k2 === "vol"

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 8
                    Text {
                        text: Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.description ? Pipewire.defaultAudioSink.description : I18n.tr("Sound")
                        color: "#a8a8a8"
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                        font.family: Config.fontFamily
                        font.pixelSize: 11
                    }
                    Repeater {
                        model: [ { src: "sink", icon: "\uf028", off: "\uf026" }, { src: "source", icon: "\uf130", off: "\uf131" } ]
                        RowLayout {
                            id: vr
                            required property var modelData
                            readonly property var node: modelData.src === "sink" ? Pipewire.defaultAudioSink : Pipewire.defaultAudioSource
                            readonly property bool muted: !!(node && node.audio && node.audio.muted)
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: 10
                            Rectangle {
                                DepthSheen {}
                                Layout.preferredWidth: 30
                                Layout.preferredHeight: 30
                                radius: 15
                                color: vr.muted ? "#3a2a2a" : (muteMa.containsMouse ? Config.s4 : Config.s4)
                                Text { anchors.centerIn: parent; text: vr.muted ? vr.modelData.off : vr.modelData.icon; font.family: pw.nf; font.pixelSize: 13; color: vr.muted ? "#ff8a8a" : Config.accent }
                                MouseArea {
                                    id: muteMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: if (vr.node && vr.node.audio) vr.node.audio.muted = !vr.node.audio.muted
                                }
                            }
                            Slider {
                                id: vs
                                Layout.fillWidth: true
                                implicitHeight: 22
                                from: 0
                                to: 1.0
                                value: vr.node && vr.node.audio ? vr.node.audio.volume : 0
                                onMoved: if (vr.node && vr.node.audio) vr.node.audio.volume = value
                                background: Rectangle {
                                    x: vs.leftPadding
                                    y: vs.topPadding + vs.availableHeight / 2 - height / 2
                                    width: vs.availableWidth
                                    height: 6
                                    radius: 3
                                    color: Config.s5
                                    Rectangle { width: vs.visualPosition * parent.width; height: parent.height; radius: 3; color: vr.muted ? "#6a6a6a" : Config.accent }
                                }
                                handle: Rectangle {
                                    x: vs.leftPadding + vs.visualPosition * (vs.availableWidth - width)
                                    y: vs.topPadding + vs.availableHeight / 2 - height / 2
                                    width: 16
                                    height: 16
                                    radius: 8
                                    color: vr.muted ? "#8a8a8a" : Config.accent
                                }
                            }
                            Text {
                                text: vr.node && vr.node.audio ? Math.round(vr.node.audio.volume * 100) : "--"
                                color: "#9e9e9e"
                                font.family: Config.fontFamily
                                font.pixelSize: 11
                                Layout.preferredWidth: 26
                                horizontalAlignment: Text.AlignRight
                            }
                        }
                    }
                }
            }

            Item {
                anchors.fill: parent
                anchors.margins: 14
                visible: pw.k2 === "net"
                Column {
                    anchors.fill: parent
                    spacing: 6
                    Row {
                        spacing: 8
                        Text { text: "\uf1eb"; font.family: pw.nf; font.pixelSize: 15; color: Config.accent }
                        Text { text: pw.ssid !== "" ? pw.ssid : I18n.tr("Network"); color: "white"; font.family: Config.fontFamily; font.pixelSize: 13; font.bold: true }
                    }
                    Row {
                        spacing: 18
                        Text { text: "\uf063 " + pw.rate(SysStats.rxKbps); color: "#c8c8c8"; font.family: pw.nf; font.pixelSize: 12 }
                        Text { text: "\uf062 " + pw.rate(SysStats.txKbps); color: "#c8c8c8"; font.family: pw.nf; font.pixelSize: 12 }
                    }
                    Shape {
                        id: netShape
                        width: parent.width
                        height: 62
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {
                            strokeColor: Config.accent
                            strokeWidth: 2.5
                            fillColor: "transparent"
                            joinStyle: ShapePath.RoundJoin
                            PathPolyline { path: pw.spark(SysStats.netHist, netShape.width, netShape.height, 0) }
                        }
                    }
                }
            }

            Item {
                anchors.fill: parent
                anchors.margins: 14
                visible: pw.k2 === "bat"
                readonly property int pct: Math.max(0, SysStats.battery)
                Row {
                    spacing: 14
                    anchors.verticalCenter: parent.verticalCenter
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: SysStats.charging ? "\uf0e7" : "\uf240"
                        font.family: pw.nf
                        font.pixelSize: 30
                        color: SysStats.battery <= 20 && !SysStats.charging ? "#ff6b6b" : Config.accent
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6
                        Text { text: SysStats.battery + "%"; color: "white"; font.family: Config.fontFamily; font.pixelSize: 26; font.bold: true }
                        Text { text: SysStats.charging ? I18n.tr("Charging") : I18n.tr("On battery"); color: "#a0a0a0"; font.family: Config.fontFamily; font.pixelSize: 12 }
                        Rectangle {
                            width: 130
                            height: 6
                            radius: 3
                            color: Config.s5
                            Rectangle { width: parent.width * Math.max(0, Math.min(1, SysStats.battery / 100)); height: parent.height; radius: 3; color: SysStats.battery <= 20 && !SysStats.charging ? "#ff6b6b" : Config.accent }
                        }
                    }
                }
            }

            Item {
                anchors.fill: parent
                anchors.margins: 14
                visible: pw.k2 === "sys"
                Column {
                    anchors.fill: parent
                    spacing: 8
                    Repeater {
                        model: [
                            { l: "CPU", v: SysStats.cpu, t: SysStats.cpu + "%" },
                            { l: "RAM", v: SysStats.ram, t: SysStats.ramUsedGb.toFixed(1) + " / " + SysStats.ramTotalGb.toFixed(1) + " GB" },
                            { l: "Disk", v: SysStats.disk, t: SysStats.disk + "%" },
                            { l: "Temp", v: Math.min(100, SysStats.temp), t: SysStats.temp + "°C" }
                        ]
                        Column {
                            id: sr
                            required property var modelData
                            width: parent.width
                            spacing: 3
                            Row {
                                width: parent.width
                                Text { width: parent.width - stv.implicitWidth; text: sr.modelData.l; color: "#a8a8a8"; font.family: Config.fontFamily; font.pixelSize: 11; font.bold: true }
                                Text { id: stv; text: sr.modelData.t; color: "white"; font.family: Config.fontFamily; font.pixelSize: 11 }
                            }
                            Rectangle {
                                width: parent.width
                                height: 6
                                radius: 3
                                color: Config.s5
                                Rectangle {
                                    width: parent.width * Math.max(0, Math.min(1, sr.modelData.v / 100))
                                    height: parent.height
                                    radius: 3
                                    color: sr.modelData.v > 85 ? "#ff6b6b" : (sr.modelData.v > 65 ? "#ffb454" : Config.accent)
                                    Behavior on width { SpringAnim { token: "spatialSlow" } }
                                }
                            }
                        }
                    }
                }
            }

            Item {
                anchors.fill: parent
                anchors.margins: 12
                visible: pw.k2 === "cal"

                RowLayout {
                    id: calHead
                    width: parent.width
                    height: 30
                    Rectangle {
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28
                        radius: 14
                        color: pvMa.containsMouse ? Config.s4 : "transparent"
                        Text { anchors.centerIn: parent; text: "\uf053"; font.family: pw.nf; font.pixelSize: 11; color: "white" }
                        MouseArea { id: pvMa; anchors.fill: parent; hoverEnabled: true; onClicked: pw.month = new Date(pw.month.getFullYear(), pw.month.getMonth() - 1, 1) }
                    }
                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: Qt.formatDate(pw.month, "MMMM yyyy")
                        color: "white"
                        font.family: Config.fontFamily
                        font.pixelSize: 13
                        font.bold: true
                    }
                    Rectangle {
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28
                        radius: 14
                        color: nxMa.containsMouse ? Config.s4 : "transparent"
                        Text { anchors.centerIn: parent; text: "\uf054"; font.family: pw.nf; font.pixelSize: 11; color: "white" }
                        MouseArea { id: nxMa; anchors.fill: parent; hoverEnabled: true; onClicked: pw.month = new Date(pw.month.getFullYear(), pw.month.getMonth() + 1, 1) }
                    }
                }

                Grid {
                    anchors.top: calHead.bottom
                    anchors.topMargin: 6
                    width: parent.width
                    columns: 7
                    readonly property real cell: width / 7
                    Repeater {
                        model: ["M", "T", "W", "T", "F", "S", "S"]
                        Item {
                            required property string modelData
                            width: parent.cell
                            height: 22
                            Text { anchors.centerIn: parent; text: parent.modelData; color: "#7a7a7a"; font.family: Config.fontFamily; font.pixelSize: 10; font.bold: true }
                        }
                    }
                    Repeater {
                        model: 42
                        Item {
                            id: dc
                            required property int index
                            readonly property int offset: (new Date(pw.month.getFullYear(), pw.month.getMonth(), 1).getDay() + 6) % 7
                            readonly property date d: new Date(pw.month.getFullYear(), pw.month.getMonth(), index - offset + 1)
                            readonly property bool inMonth: d.getMonth() === pw.month.getMonth()
                            readonly property bool today: d.toDateString() === new Date().toDateString()
                            width: parent.cell
                            height: 26
                            Rectangle {
                                anchors.centerIn: parent
                                width: 24
                                height: 24
                                radius: 12
                                color: dc.today ? Config.accent : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: dc.d.getDate()
                                    color: dc.today ? Config.s2 : (dc.inMonth ? "white" : Config.s5)
                                    font.family: Config.fontFamily
                                    font.pixelSize: 11
                                    font.bold: dc.today
                                }
                            }
                        }
                    }
                }
            }
        }
        }
    }

    function rate(k) {
        return k >= 1024 ? (k / 1024).toFixed(1) + " MB/s" : Math.round(k) + " KB/s"
    }
    function spark(hist, w, h, top) {
        const pts = []
        const n = hist.length
        if (n < 2) return [Qt.point(0, h), Qt.point(w, h)]
        let mx = top
        if (mx <= 0) {
            mx = 1
            for (let i = 0; i < n; i++) if (hist[i] > mx) mx = hist[i]
        }
        for (let i = 0; i < n; i++)
            pts.push(Qt.point(i * w / (n - 1), h - Math.min(1, hist[i] / mx) * (h - 4) - 2))
        return pts
    }
}
