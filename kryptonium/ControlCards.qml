import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

Item {
    id: cc
    required property var cp

    readonly property string nf: "JetBrainsMono Nerd Font"
    readonly property color card: Config.s3
    readonly property color cardHi: Config.s4
    readonly property var player: Mpris.players.values[0]
    property string uptime: "..."
    property bool statsOn: false
    readonly property bool needStats: cp.panelOpen
    onNeedStatsChanged: {
        if (needStats && !statsOn) { SysStats.users += 1; statsOn = true }
        else if (!needStats && statsOn) { SysStats.users -= 1; statsOn = false }
    }
    Component.onDestruction: if (statsOn) SysStats.users -= 1

    function wicon(c) {
        if (c <= 0) return "\ue30d"
        if (c <= 2) return "\ue302"
        if (c === 3) return "\ue312"
        if (c <= 48) return "\ue313"
        if (c <= 57) return "\ue319"
        if (c <= 67) return "\ue318"
        if (c <= 77) return "\ue31a"
        if (c <= 82) return "\ue319"
        return "\ue31d"
    }

    Process {
        id: upProc
        command: ["sh", "-c", "awk '{s=int($1);d=int(s/86400);h=int((s%86400)/3600);m=int((s%3600)/60); if(d>0) printf \"%dd %dh\", d, h; else if(h>0) printf \"%dh %dm\", h, m; else printf \"%dm\", m}' /proc/uptime"]
        stdout: StdioCollector { onStreamFinished: cc.uptime = text.trim() }
    }
    Timer { interval: 60000; running: cc.cp.panelOpen; repeat: true; triggeredOnStart: true; onTriggered: upProc.running = true }

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 64
            radius: 20
            color: cc.card
            opacity: cc.cp.revealT(0)
            transform: Translate { y: (1 - cc.cp.revealT(0)) * 18 }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 12

                Rectangle {
                    Layout.preferredWidth: 42
                    Layout.preferredHeight: 42
                    radius: 21
                    color: Qt.alpha(Config.accent, 0.3)
                    border.width: 1
                    border.color: Qt.alpha(Config.accent, 0.6)
                    Text {
                        anchors.centerIn: parent
                        text: (Quickshell.env("USER") || "?").charAt(0).toUpperCase()
                        color: Config.accent
                        font.family: Config.fontFamily
                        font.pixelSize: 18
                        font.bold: true
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Text { text: Quickshell.env("USER") || "user"; color: "white"; font.family: Config.fontFamily; font.pixelSize: 14; font.bold: true }
                    Text { text: "up " + cc.uptime + "  ·  " + Qt.formatTime(new Date(), Config.timeFmt); color: "#8f8f8f"; font.family: Config.fontFamily; font.pixelSize: 11 }
                }
                Repeater {
                    model: [
                        { icon: "\uf023", act: "lock" },
                        { icon: "\uf013", act: "settings" },
                        { icon: "⏻", act: "session" }
                    ]
                    Rectangle {
                        DepthSheen {}
                        id: hb
                        required property var modelData
                        Layout.preferredWidth: 34
                        Layout.preferredHeight: 34
                        radius: 17
                        color: hbMa.containsMouse ? cc.cardHi : Config.s2
                        scale: hbMa.pressed ? 0.9 : 1
                        Behavior on color { ColorAnimation { duration: Config.ms(120) } }
                        Behavior on scale { SpringAnim { token: "ctlTile" } }
                        Text { anchors.centerIn: parent; text: hb.modelData.icon; font.family: cc.nf; font.pixelSize: 13; color: "white" }
                        MouseArea {
                            id: hbMa
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                if (hb.modelData.act === "lock") { Compositor.lock(); cc.cp.closeRequested() }
                                else if (hb.modelData.act === "settings") cc.cp.settingsRequested()
                                else cc.cp.currentTab = "session"
                            }
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 104
            spacing: 10
            opacity: cc.cp.revealT(1)
            transform: Translate { y: (1 - cc.cp.revealT(1)) * 18 }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 20
                color: cc.card
                clip: true

                Image {
                    sourceSize: Qt.size(width * 2, height * 2)
                    anchors.fill: parent
                    source: cc.player && cc.player.trackArtUrl ? cc.player.trackArtUrl : ""
                    fillMode: Image.PreserveAspectCrop
                    opacity: 0.22
                    asynchronous: true
                    visible: status === Image.Ready
                }
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 2
                    Text {
                        Layout.fillWidth: true
                        text: cc.player && cc.player.trackTitle ? cc.player.trackTitle : I18n.tr("Nothing playing")
                        color: "white"
                        elide: Text.ElideRight
                        font.family: Config.fontFamily
                        font.pixelSize: 13
                        font.bold: true
                    }
                    Text {
                        Layout.fillWidth: true
                        text: cc.player && cc.player.trackArtist ? cc.player.trackArtist : ""
                        color: Config.accent
                        elide: Text.ElideRight
                        font.family: Config.fontFamily
                        font.pixelSize: 11
                    }
                    Item { Layout.fillHeight: true }
                    RowLayout {
                        spacing: 10
                        Repeater {
                            model: [
                                { a: "prev", i: "\uf048" },
                                { a: "play", i: "" },
                                { a: "next", i: "\uf051" }
                            ]
                            Rectangle {
                                id: mb
                                required property var modelData
                                readonly property bool big: modelData.a === "play"
                                Layout.preferredWidth: big ? 38 : 30
                                Layout.preferredHeight: big ? 38 : 30
                                radius: width / 2
                                color: big ? Config.accent : (mbMa.containsMouse ? cc.cardHi : Config.s2)
                                scale: mbMa.pressed ? 0.9 : 1
                                Behavior on scale { SpringAnim { token: "ctlTile" } }
                                Text {
                                    anchors.centerIn: parent
                                    text: mb.modelData.a === "play" ? (cc.player && cc.player.isPlaying ? "\uf04c" : "\uf04b") : mb.modelData.i
                                    font.family: cc.nf
                                    font.pixelSize: mb.big ? 14 : 11
                                    color: mb.big ? Config.s2 : "white"
                                }
                                MouseArea {
                                    id: mbMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: {
                                        if (!cc.player) return
                                        if (mb.modelData.a === "prev") cc.player.previous()
                                        else if (mb.modelData.a === "next") cc.player.next()
                                        else cc.player.togglePlaying()
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Rectangle {
                Layout.preferredWidth: 126
                Layout.fillHeight: true
                radius: 20
                color: cc.card
                Column {
                    anchors.centerIn: parent
                    spacing: 2
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: cc.wicon(Weather.code); font.family: cc.nf; font.pixelSize: 28; color: Config.accent }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: Weather.tempText; font.family: Config.fontFamily; font.pixelSize: 18; font.bold: true; color: "white" }
                }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 3
            rowSpacing: 8
            columnSpacing: 8
            opacity: cc.cp.revealT(2)
            transform: Translate { y: (1 - cc.cp.revealT(2)) * 18 }

            Repeater {
                model: [
                    { key: "wifi", icon: "\uf1eb", label: "Wi-Fi" },
                    { key: "bt", icon: "\uf293", label: I18n.tr("Bluetooth") },
                    { key: "dnd", icon: "\uf1f6", label: I18n.tr("DND") },
                    { key: "night", icon: "\uf186", label: I18n.tr("Night") },
                    { key: "awake", icon: "\uf0f4", label: I18n.tr("Awake") },
                    { key: "mic", icon: "\uf130", label: I18n.tr("Mic") }
                ]
                Rectangle {
                    id: tg
                    required property var modelData
                    readonly property bool lit: {
                        switch (modelData.key) {
                        case "wifi": return cc.cp.wifiEnabled
                        case "bt": return cc.cp.btOn
                        case "dnd": return Notifs.dnd
                        case "night": return Tools.nightOn
                        case "awake": return Tools.keepAwake
                        default: return !!(Pipewire.defaultAudioSource && Pipewire.defaultAudioSource.audio && !Pipewire.defaultAudioSource.audio.muted)
                        }
                    }
                    readonly property string sub: {
                        switch (modelData.key) {
                        case "wifi": return !cc.cp.wifiEnabled ? I18n.tr("Off") : (cc.cp.activeSsid !== "" ? cc.cp.activeSsid : I18n.tr("No network"))
                        case "bt": return cc.cp.btOn ? I18n.tr("On") : I18n.tr("Off")
                        default: return lit ? I18n.tr("On") : I18n.tr("Off")
                        }
                    }
                    Layout.fillWidth: true
                    Layout.preferredHeight: 54
                    radius: 18
                    color: lit ? Qt.alpha(Config.accent, 0.26) : (tgMa.containsMouse ? cc.cardHi : cc.card)
                    border.width: 1
                    border.color: lit ? Qt.alpha(Config.accent, 0.5) : "transparent"
                    scale: tgMa.pressed ? 0.95 : 1
                    Behavior on color { ColorAnimation { duration: Config.ms(160) } }
                    Behavior on scale { SpringAnim { token: "ctlTile" } }
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 12
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        spacing: 9
                        Text { anchors.verticalCenter: parent.verticalCenter; text: tg.modelData.icon; font.family: cc.nf; font.pixelSize: 16; color: tg.lit ? Config.accent : "#9a9a9a" }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 30
                            Text { width: parent.width; text: tg.modelData.label; color: "white"; elide: Text.ElideRight; font.family: Config.fontFamily; font.pixelSize: 11; font.bold: true }
                            Text { width: parent.width; text: tg.sub; color: "#8f8f8f"; elide: Text.ElideRight; font.family: Config.fontFamily; font.pixelSize: 10 }
                        }
                    }
                    MouseArea {
                        id: tgMa
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) {
                                if (tg.modelData.key === "wifi") cc.cp.currentTab = "network"
                                else if (tg.modelData.key === "bt") cc.cp.currentTab = "bluetooth"
                                return
                            }
                            switch (tg.modelData.key) {
                            case "wifi": cc.cp.toggleWifiRadio(); break
                            case "bt": cc.cp.toggleBluetooth(); break
                            case "dnd": Notifs.setDnd(!Notifs.dnd); break
                            case "night": Tools.setNight(!Tools.nightOn); break
                            case "awake": Tools.setAwake(!Tools.keepAwake); break
                            default:
                                if (Pipewire.defaultAudioSource && Pipewire.defaultAudioSource.audio)
                                    Pipewire.defaultAudioSource.audio.muted = !Pipewire.defaultAudioSource.audio.muted
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 86
            radius: 20
            color: cc.card
            opacity: cc.cp.revealT(3)
            transform: Translate { y: (1 - cc.cp.revealT(3)) * 18 }

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 0
                Repeater {
                    model: [
                        { src: "sink", icon: "\uf028" },
                        { src: "source", icon: "\uf130" }
                    ]
                    RowLayout {
                        id: vr
                        required property var modelData
                        readonly property var node: modelData.src === "sink" ? Pipewire.defaultAudioSink : Pipewire.defaultAudioSource
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 10
                        Text { text: vr.modelData.icon; font.family: cc.nf; font.pixelSize: 14; color: Config.accent; Layout.preferredWidth: 18 }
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
                                Rectangle { width: vs.visualPosition * parent.width; height: parent.height; radius: parent.radius; color: Config.accent }
                            }
                            handle: Rectangle {
                                x: vs.leftPadding + vs.visualPosition * (vs.availableWidth - width)
                                y: vs.topPadding + vs.availableHeight / 2 - height / 2
                                width: 16
                                height: 16
                                radius: 8
                                color: Config.accent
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

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 62
            radius: 20
            color: cc.card
            opacity: cc.cp.revealT(4)
            transform: Translate { y: (1 - cc.cp.revealT(4)) * 18 }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 14
                Repeater {
                    model: [
                        { label: I18n.tr("CPU"), v: SysStats.cpu },
                        { label: I18n.tr("RAM"), v: SysStats.ram },
                        { label: I18n.tr("Disk"), v: SysStats.disk }
                    ]
                    ColumnLayout {
                        id: sb
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 5
                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: sb.modelData.label; color: "#a8a8a8"; font.family: Config.fontFamily; font.pixelSize: 10; font.bold: true; Layout.fillWidth: true }
                            Text { text: sb.modelData.v + "%"; color: "white"; font.family: Config.fontFamily; font.pixelSize: 10 }
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 6
                            radius: 3
                            color: Config.s5
                            Rectangle {
                                width: parent.width * Math.max(0, Math.min(1, sb.modelData.v / 100))
                                height: parent.height
                                radius: 3
                                color: sb.modelData.v > 85 ? "#ff6b6b" : (sb.modelData.v > 65 ? "#ffb454" : Config.accent)
                                Behavior on width { SpringAnim { token: "spatialSlow" } }
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 90
            radius: 20
            color: cc.card
            opacity: cc.cp.revealT(5)
            transform: Translate { y: (1 - cc.cp.revealT(5)) * 18 }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 8
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: I18n.tr("Notifications"); color: "white"; font.family: Config.fontFamily; font.pixelSize: 12; font.bold: true; Layout.fillWidth: true }
                    Text {
                        visible: Notifs.count > 0
                        text: I18n.tr("Clear")
                        color: clrMa.containsMouse ? "white" : "#8f8f8f"
                        font.family: Config.fontFamily
                        font.pixelSize: 11
                        MouseArea { id: clrMa; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; onClicked: Notifs.clearAll() }
                    }
                }
                ListView {
                    id: nl
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 6
                    model: Notifs.tracked
                    delegate: Rectangle {
     DepthSheen {}
                        id: nd
                        required property var modelData
                        width: nl.width
                        height: 46
                        radius: 12
                        color: ndMa.containsMouse ? cc.cardHi : Config.s2
                        Behavior on color { ColorAnimation { duration: Config.ms(120) } }
                        Column {
                            anchors.fill: parent
                            anchors.margins: 8
                            spacing: 2
                            Text { width: parent.width; text: nd.modelData.summary; color: "white"; elide: Text.ElideRight; font.family: Config.fontFamily; font.pixelSize: 11; font.bold: true }
                            Text { width: parent.width; text: nd.modelData.body; color: "#8f8f8f"; elide: Text.ElideRight; font.family: Config.fontFamily; font.pixelSize: 10 }
                        }
                        MouseArea { id: ndMa; anchors.fill: parent; hoverEnabled: true; onClicked: Notifs.dismiss(nd.modelData.id) }
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: Notifs.count === 0
                        text: I18n.tr("All clear")
                        color: "#5a5a5a"
                        font.family: Config.fontFamily
                        font.pixelSize: 12
                    }
                }
            }
        }
    }
}
