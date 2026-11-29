import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

Item {
    id: w
    property string kind: "calendar"
    readonly property real s: Math.min(width, height)

    property int batLevel: -1
    property bool batCharging: false
    property string ssid: ""
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real vol: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : false

    function speed(k) {
        return k >= 1024 ? (k / 1024).toFixed(1) + " MB/s" : Math.round(k) + " KB/s"
    }

    Component.onCompleted: if (kind === "net") SysStats.users += 1
    Component.onDestruction: if (kind === "net") SysStats.users -= 1

    SystemClock { id: clk; enabled: w.kind === "calendar"; precision: SystemClock.Minutes }
    PwObjectTracker { objects: w.kind === "volume" ? [Pipewire.defaultAudioSink] : [] }

    Process {
        id: batProc
        command: ["sh", "-c", "for b in /sys/class/power_supply/BAT*; do [ -r \"$b/capacity\" ] && echo \"$(cat $b/capacity) $(cat $b/status)\" && break; done"]
        stdout: SplitParser {
            onRead: l => {
                const p = l.trim().split(/\s+/)
                w.batLevel = parseInt(p[0])
                w.batCharging = p[1] === "Charging" || p[1] === "Full"
            }
        }
    }
    Timer { interval: 10000; repeat: true; triggeredOnStart: true; running: w.kind === "battery"; onTriggered: batProc.running = true }

    Process {
        id: ssidProc
        command: ["sh", "-c", "nmcli -t -f ACTIVE,SSID dev wifi 2>/dev/null | awk -F: '$1==\"yes\"{print $2; exit}'"]
        stdout: SplitParser { onRead: l => w.ssid = l.trim() }
    }
    Timer { interval: 15000; repeat: true; triggeredOnStart: true; running: w.kind === "net"; onTriggered: ssidProc.running = true }

    WShape {
        visible: w.kind === "calendar"
        anchors.fill: parent
        kind: "cookie"
        lobes: 10
        amp: 0.06
        color: WTheme.surface
    }
    Column {
        visible: w.kind === "calendar"
        anchors.centerIn: parent
        spacing: -w.s * 0.03
        Text { anchors.horizontalCenter: parent.horizontalCenter; font.family: Config.fontFamily; text: Qt.formatDate(clk.date, "ddd").toUpperCase(); color: WTheme.sub; font.pixelSize: w.s * 0.12; font.bold: true }
        Text { anchors.horizontalCenter: parent.horizontalCenter; font.family: Config.fontFamily; text: Qt.formatDate(clk.date, "dd"); color: WTheme.text; font.pixelSize: w.s * 0.4; font.bold: true }
        Text { anchors.horizontalCenter: parent.horizontalCenter; font.family: Config.fontFamily; text: Qt.formatDate(clk.date, "MMM"); color: WTheme.fill; font.pixelSize: w.s * 0.14; font.bold: true }
    }

    Rectangle {
        id: pill
        visible: w.kind === "battery" || w.kind === "volume"
        readonly property real level: w.kind === "battery" ? Math.max(0, w.batLevel) / 100 : (w.muted ? 0 : Math.min(1, w.vol))
        readonly property bool low: w.kind === "battery" && w.batLevel >= 0 && w.batLevel <= 20 && !w.batCharging
        property real shown: level
        Behavior on shown { SpringAnim { token: "spatialSlow" } }
        anchors.centerIn: parent
        width: Math.min(w.width, w.height * 0.56)
        height: w.height
        radius: width / 2
        color: WTheme.surface
        clip: true

        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: parent.height * pill.shown
            color: pill.low ? "#ff6b6b" : WTheme.fill
        }
        Column {
            anchors.centerIn: parent
            spacing: pill.width * 0.06
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                font.family: WTheme.iconFont
                text: w.kind === "battery" ? (w.batCharging ? "\uf0e7" : "\uf240") : (w.muted ? "\uf026" : "\uf028")
                font.pixelSize: pill.width * 0.3
                color: pill.shown > 0.62 ? WTheme.ink : WTheme.text
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                font.family: Config.fontFamily
                text: w.kind === "battery" ? (w.batLevel < 0 ? "--" : w.batLevel + "%") : Math.round(w.vol * 100) + "%"
                font.pixelSize: pill.width * 0.24
                font.bold: true
                color: pill.shown > 0.45 ? WTheme.ink : WTheme.text
            }
        }
    }

    Rectangle {
        visible: w.kind === "net"
        anchors.fill: parent
        radius: height / 2
        color: WTheme.surface

        Rectangle {
            id: netBadge
            x: parent.height * 0.14
            anchors.verticalCenter: parent.verticalCenter
            width: parent.height * 0.72
            height: width
            radius: width / 2
            color: WTheme.fill
            Text { anchors.centerIn: parent; font.family: WTheme.iconFont; text: "\uf1eb"; font.pixelSize: parent.width * 0.5; color: WTheme.ink }
        }
        Column {
            anchors.left: netBadge.right
            anchors.leftMargin: parent.height * 0.14
            anchors.right: parent.right
            anchors.rightMargin: parent.height * 0.3
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1
            Text {
                width: parent.width
                elide: Text.ElideRight
                font.family: Config.fontFamily
                text: w.ssid !== "" ? w.ssid : "Offline"
                color: WTheme.text
                font.pixelSize: w.height * 0.2
                font.bold: true
            }
            Text {
                width: parent.width
                elide: Text.ElideRight
                font.family: Config.fontFamily
                text: "\u2193 " + w.speed(SysStats.rxKbps)
                color: WTheme.sub
                font.pixelSize: w.height * 0.14
            }
            Text {
                width: parent.width
                elide: Text.ElideRight
                font.family: Config.fontFamily
                text: "\u2191 " + w.speed(SysStats.txKbps)
                color: WTheme.sub
                font.pixelSize: w.height * 0.14
            }
        }
    }
}
