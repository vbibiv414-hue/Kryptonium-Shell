import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Shapes

Item {
    id: ct
    required property var cp

    readonly property string nf: "JetBrainsMono Nerd Font"
    readonly property color card: Config.s3
    readonly property color cardHi: Config.s4
    readonly property var tabNames: [
        { icon: "\uf015", label: I18n.tr("Dash") },
        { icon: "\uf001", label: I18n.tr("Media") },
        { icon: "\uf080", label: I18n.tr("Performance") },
        { icon: "\uf185", label: I18n.tr("Weather") }
    ]
    property int tab: 0
    property real tabP: tab
    Behavior on tabP { SpringAnim { token: "ctlTab" } }

    property string uptime: "..."
    readonly property bool needStats: cp.panelOpen && tab === 2
    property bool statsOn: false
    onNeedStatsChanged: {
        if (needStats && !statsOn) { SysStats.users += 1; statsOn = true }
        else if (!needStats && statsOn) { SysStats.users -= 1; statsOn = false }
    }
    readonly property bool needCava: cp.panelOpen && tab === 1
    property bool cavaOn: false
    onNeedCavaChanged: {
        if (needCava && !cavaOn) { Cava.users += 1; cavaOn = true }
        else if (!needCava && cavaOn) { Cava.users -= 1; cavaOn = false }
    }
    Component.onDestruction: {
        if (statsOn) SysStats.users -= 1
        if (cavaOn) Cava.users -= 1
    }

    Connections {
        target: ct.cp
        function onPanelOpenChanged() { if (ct.cp.panelOpen) ct.tab = 0 }
    }

    Process {
        id: upProc
        command: ["sh", "-c", "awk '{s=int($1);d=int(s/86400);h=int((s%86400)/3600);m=int((s%3600)/60); if(d>0) printf \"%dd %dh\", d, h; else if(h>0) printf \"%dh %dm\", h, m; else printf \"%dm\", m}' /proc/uptime"]
        stdout: StdioCollector { onStreamFinished: ct.uptime = text.trim() }
    }
    Timer { interval: 60000; running: ct.cp.panelOpen; repeat: true; triggeredOnStart: true; onTriggered: upProc.running = true }

    Timer {
        id: clockTick
        interval: 1000
        running: ct.cp.panelOpen
        repeat: true
        triggeredOnStart: true
        property date now: new Date()
        onTriggered: now = new Date()
    }

    function codeText(c) {
        if (c < 0) return I18n.tr("Unknown")
        if (c === 0) return I18n.tr("Clear sky")
        if (c <= 2) return I18n.tr("Partly cloudy")
        if (c === 3) return I18n.tr("Overcast")
        if (c <= 48) return I18n.tr("Fog")
        if (c <= 57) return I18n.tr("Drizzle")
        if (c <= 67) return I18n.tr("Rain")
        if (c <= 77) return I18n.tr("Snow")
        if (c <= 82) return I18n.tr("Rain showers")
        if (c <= 86) return I18n.tr("Snow showers")
        return I18n.tr("Thunderstorm")
    }
    function wicon(c) {
        if (c < 0) return "\ue30d"
        if (c === 0) return "\ue30d"
        if (c <= 2) return "\ue302"
        if (c === 3) return "\ue312"
        if (c <= 48) return "\ue313"
        if (c <= 57) return "\ue319"
        if (c <= 67) return "\ue318"
        if (c <= 77) return "\ue31a"
        if (c <= 82) return "\ue319"
        if (c <= 86) return "\ue31a"
        return "\ue31d"
    }
    function fmtTime(sec) {
        if (!(sec >= 0)) return "0:00"
        const s = Math.floor(sec)
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0")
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
    function fmtRate(k) {
        return k >= 1024 ? (k / 1024).toFixed(1) + " MB/s" : Math.round(k) + " KB/s"
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 38
            spacing: 10
            opacity: ct.cp.revealT(0)
            transform: Translate { y: (1 - ct.cp.revealT(0)) * 18 }

            Rectangle {
                DepthSheen {}
                Layout.preferredHeight: 38
                Layout.preferredWidth: tabRow.implicitWidth + 8
                radius: 19
                color: Config.s2

                Rectangle {
                    id: hl
                    y: 4
                    height: parent.height - 8
                    radius: height / 2
                    color: Qt.alpha(Config.accent, 0.28)
                    border.width: 1
                    border.color: Qt.alpha(Config.accent, 0.55)
                    x: 4 + hlL
                    width: hlR - hlL
                    property real hlL: 0
                    property real hlR: 80
                    property bool goRight: true
                    function go(nx, nw) {
                        goRight = nx + nw / 2 >= (hlL + hlR) / 2
                        hlL = nx
                        hlR = nx + nw
                    }
                    Behavior on hlL { SpringAnim { token: hl.goRight ? "pillTrail" : "pillLead" } }
                    Behavior on hlR { SpringAnim { token: hl.goRight ? "pillLead" : "pillTrail" } }
                }

                Row {
                    id: tabRow
                    x: 4
                    y: 4
                    height: parent.height - 8
                    spacing: 0

                    Repeater {
                        model: ct.tabNames
                        Item {
                            id: tb
                            required property var modelData
                            required property int index
                            height: tabRow.height
                            width: tl.implicitWidth + 30
                            readonly property bool sel: ct.tab === index
                            onSelChanged: if (sel) hl.go(x, width)
                            onWidthChanged: if (sel) hl.go(x, width)
                            onXChanged: if (sel) hl.go(x, width)
                            Component.onCompleted: if (sel) hl.go(x, width)
                            Row {
                                id: tl
                                anchors.centerIn: parent
                                spacing: 7
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: tb.modelData.icon
                                    font.family: ct.nf
                                    font.pixelSize: 12
                                    color: tb.sel ? Config.accent : (tbMa.containsMouse ? "#ffffff" : "#8f8f8f")
                                    Behavior on color { ColorAnimation { duration: Config.ms(140) } }
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: tb.modelData.label
                                    font.family: Config.fontFamily
                                    font.pixelSize: 12
                                    font.bold: true
                                    color: tb.sel ? "#ffffff" : (tbMa.containsMouse ? "#ffffff" : "#8f8f8f")
                                    Behavior on color { ColorAnimation { duration: Config.ms(140) } }
                                }
                            }
                            MouseArea {
                                id: tbMa
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: ct.tab = tb.index
                            }
                        }
                    }
                }
            }

            Item { Layout.fillWidth: true }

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
                    Layout.preferredWidth: 36
                    Layout.preferredHeight: 36
                    radius: 18
                    color: hbMa.containsMouse ? ct.cardHi : Config.s2
                    scale: hbMa.pressed ? 0.9 : 1
                    Behavior on color { ColorAnimation { duration: Config.ms(120) } }
                    Behavior on scale { SpringAnim { token: "ctlTile" } }
                    Text {
                        anchors.centerIn: parent
                        text: hb.modelData.icon
                        font.family: ct.nf
                        color: "white"
                        font.pixelSize: 13
                    }
                    MouseArea {
                        id: hbMa
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            if (hb.modelData.act === "lock") { Compositor.lock(); ct.cp.closeRequested() }
                            else if (hb.modelData.act === "settings") ct.cp.settingsRequested()
                            else ct.cp.currentTab = "session"
                        }
                    }
                }
            }
        }

        Item {
            id: body
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            opacity: ct.cp.revealT(1)

            Item {
                readonly property real rel: 0 - ct.tabP
                width: body.width
                height: body.height
                x: rel * 60
                opacity: Math.max(0, 1 - Math.abs(rel))
                visible: opacity > 0.01

                RowLayout {
                    anchors.fill: parent
                    spacing: 12

                    Rectangle {
                        Layout.preferredWidth: 170
                        Layout.fillHeight: true
                        radius: 18
                        color: ct.card

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 16
                            spacing: 4
                            Text {
                                text: Qt.formatTime(clockTick.now, Config.timeFmt)
                                color: "white"
                                font.family: Config.fontFamily
                                font.pixelSize: 40
                                font.bold: true
                            }
                            Text {
                                text: Qt.formatDate(clockTick.now, "dddd, d MMM")
                                color: "#a8a8a8"
                                font.family: Config.fontFamily
                                font.pixelSize: 13
                            }
                            Item { Layout.fillHeight: true }
                            RowLayout {
                                spacing: 10
                                Text {
                                    text: ct.wicon(Weather.code)
                                    font.family: ct.nf
                                    font.pixelSize: 26
                                    color: Config.accent
                                }
                                ColumnLayout {
                                    spacing: 0
                                    Text { text: Weather.tempText; color: "white"; font.family: Config.fontFamily; font.pixelSize: 18; font.bold: true }
                                    Text { text: ct.codeText(Weather.code); color: "#8f8f8f"; font.family: Config.fontFamily; font.pixelSize: 11 }
                                }
                            }
                            RowLayout {
                                Layout.topMargin: 6
                                spacing: 8
                                Text { text: "\uf017"; font.family: ct.nf; font.pixelSize: 12; color: "#8f8f8f" }
                                Text { text: "up " + ct.uptime; color: "#8f8f8f"; font.family: Config.fontFamily; font.pixelSize: 12 }
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 10

                        GridLayout {
                            Layout.fillWidth: true
                            columns: 3
                            rowSpacing: 8
                            columnSpacing: 8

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
                                        case "wifi": return ct.cp.wifiEnabled
                                        case "bt": return ct.cp.btOn
                                        case "dnd": return Notifs.dnd
                                        case "night": return Tools.nightOn
                                        case "awake": return Tools.keepAwake
                                        default: return !!(Pipewire.defaultAudioSource && Pipewire.defaultAudioSource.audio && !Pipewire.defaultAudioSource.audio.muted)
                                        }
                                    }
                                    readonly property string sub: {
                                        switch (modelData.key) {
                                        case "wifi": return !ct.cp.wifiEnabled ? I18n.tr("Off") : (ct.cp.activeSsid !== "" ? ct.cp.activeSsid : I18n.tr("Not connected"))
                                        case "bt": return ct.cp.btOn ? I18n.tr("On") : I18n.tr("Off")
                                        default: return lit ? I18n.tr("On") : I18n.tr("Off")
                                        }
                                    }
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 52
                                    radius: 16
                                    color: lit ? Qt.alpha(Config.accent, 0.26) : (tgMa.containsMouse ? ct.cardHi : ct.card)
                                    border.width: 1
                                    border.color: lit ? Qt.alpha(Config.accent, 0.5) : "transparent"
                                    scale: tgMa.pressed ? 0.95 : 1
                                    Behavior on color { ColorAnimation { duration: Config.ms(160) } }
                                    Behavior on scale { SpringAnim { token: "ctlTile" } }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 11
                                        anchors.rightMargin: 8
                                        spacing: 8
                                        Text {
                                            text: tg.modelData.icon
                                            font.family: ct.nf
                                            font.pixelSize: 16
                                            color: tg.lit ? Config.accent : "#9a9a9a"
                                        }
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 0
                                            Text {
                                                Layout.fillWidth: true
                                                text: tg.modelData.label
                                                color: "white"
                                                elide: Text.ElideRight
                                                font.family: Config.fontFamily
                                                font.pixelSize: 11
                                                font.bold: true
                                            }
                                            Text {
                                                Layout.fillWidth: true
                                                text: tg.sub
                                                color: "#8f8f8f"
                                                elide: Text.ElideRight
                                                font.family: Config.fontFamily
                                                font.pixelSize: 10
                                            }
                                        }
                                        Text {
                                            visible: tg.modelData.key === "wifi" || tg.modelData.key === "bt"
                                            text: "\uf054"
                                            font.family: ct.nf
                                            font.pixelSize: 10
                                            color: chMa.containsMouse ? "white" : "#6a6a6a"
                                            MouseArea {
                                                id: chMa
                                                anchors.fill: parent
                                                anchors.margins: -8
                                                hoverEnabled: true
                                                onClicked: ct.cp.currentTab = tg.modelData.key === "wifi" ? "network" : "bluetooth"
                                            }
                                        }
                                    }
                                    MouseArea {
                                        id: tgMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        z: -1
                                        onClicked: {
                                            switch (tg.modelData.key) {
                                            case "wifi": ct.cp.toggleWifiRadio(); break
                                            case "bt": ct.cp.toggleBluetooth(); break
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
                            Layout.fillHeight: true
                            radius: 16
                            color: ct.card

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
                                        Text {
                                            text: vr.modelData.icon
                                            font.family: ct.nf
                                            font.pixelSize: 14
                                            color: Config.accent
                                            Layout.preferredWidth: 18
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
                                                Rectangle {
                                                    width: vs.visualPosition * parent.width
                                                    height: parent.height
                                                    radius: parent.radius
                                                    color: Config.accent
                                                }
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
                    }

                    Rectangle {
                        Layout.preferredWidth: 180
                        Layout.fillHeight: true
                        radius: 18
                        color: ct.card

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: I18n.tr("Notifications")
                                    color: "white"
                                    font.family: Config.fontFamily
                                    font.pixelSize: 12
                                    font.bold: true
                                    Layout.fillWidth: true
                                }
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
                                    height: 52
                                    radius: 12
                                    color: ndMa.containsMouse ? ct.cardHi : Config.s2
                                    Behavior on color { ColorAnimation { duration: Config.ms(120) } }
                                    Column {
                                        anchors.fill: parent
                                        anchors.margins: 9
                                        spacing: 2
                                        Text {
                                            width: parent.width
                                            text: nd.modelData.summary
                                            color: "white"
                                            elide: Text.ElideRight
                                            font.family: Config.fontFamily
                                            font.pixelSize: 11
                                            font.bold: true
                                        }
                                        Text {
                                            width: parent.width
                                            text: nd.modelData.body
                                            color: "#8f8f8f"
                                            elide: Text.ElideRight
                                            font.family: Config.fontFamily
                                            font.pixelSize: 10
                                        }
                                    }
                                    MouseArea {
                                        id: ndMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onClicked: Notifs.dismiss(nd.modelData.id)
                                    }
                                }
                                Text {
                                    anchors.centerIn: parent
                                    visible: Notifs.count === 0
                                    text: "\uf0f3\n\n" + I18n.tr("All clear")
                                    horizontalAlignment: Text.AlignHCenter
                                    color: "#5a5a5a"
                                    font.family: ct.nf
                                    font.pixelSize: 14
                                }
                            }
                        }
                    }
                }
            }

            Item {
                id: pMedia
                readonly property real rel: 1 - ct.tabP
                readonly property var player: Mpris.players.values[0]
                width: body.width
                height: body.height
                x: rel * 60
                opacity: Math.max(0, 1 - Math.abs(rel))
                visible: opacity > 0.01

                Timer {
                    interval: 500
                    running: pMedia.visible && pMedia.player && pMedia.player.isPlaying
                    repeat: true
                    onTriggered: pMedia.player.positionChanged()
                }

                RowLayout {
                    anchors.fill: parent
                    spacing: 16

                    Rectangle {
                        Layout.preferredWidth: 250
                        Layout.preferredHeight: 250
                        Layout.alignment: Qt.AlignVCenter
                        radius: 22
                        color: ct.card
                        clip: true

                        Image {
                            sourceSize: Qt.size(width * 2, height * 2)
                            anchors.fill: parent
                            source: pMedia.player && pMedia.player.trackArtUrl ? pMedia.player.trackArtUrl : ""
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            visible: status === Image.Ready
                        }
                        Text {
                            anchors.centerIn: parent
                            text: "\uf001"
                            font.family: ct.nf
                            font.pixelSize: 56
                            color: Config.s5
                            visible: !(pMedia.player && pMedia.player.trackArtUrl)
                        }
                        Rectangle {
                            anchors.fill: parent
                            radius: 22
                            color: "transparent"
                            border.width: 1
                            border.color: "#26ffffff"
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 6

                        Item { Layout.fillHeight: true }

                        Text {
                            Layout.fillWidth: true
                            text: pMedia.player && pMedia.player.trackTitle ? pMedia.player.trackTitle : I18n.tr("Nothing playing")
                            color: "white"
                            elide: Text.ElideRight
                            font.family: Config.fontFamily
                            font.pixelSize: 22
                            font.bold: true
                        }
                        Text {
                            Layout.fillWidth: true
                            text: pMedia.player && pMedia.player.trackArtist ? pMedia.player.trackArtist : ""
                            color: Config.accent
                            elide: Text.ElideRight
                            font.family: Config.fontFamily
                            font.pixelSize: 14
                        }
                        Text {
                            Layout.fillWidth: true
                            text: pMedia.player && pMedia.player.trackAlbum ? pMedia.player.trackAlbum : ""
                            color: "#8f8f8f"
                            elide: Text.ElideRight
                            font.family: Config.fontFamily
                            font.pixelSize: 12
                        }

                        Item { Layout.preferredHeight: 6 }

                        Item {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 18
                            readonly property real len: pMedia.player && pMedia.player.lengthSupported ? pMedia.player.length : 0
                            readonly property real pos: pMedia.player && pMedia.player.positionSupported ? pMedia.player.position : 0
                            readonly property real frac: len > 0 ? Math.max(0, Math.min(1, pos / len)) : 0
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                height: 6
                                radius: 3
                                color: Config.s5
                                Rectangle {
                                    width: parent.width * parent.parent.frac
                                    height: parent.height
                                    radius: 3
                                    color: Config.accent
                                    Behavior on width { SpringAnim { token: "spatialSlow" } }
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: mouse => {
                                    const p = pMedia.player
                                    if (p && p.canSeek && parent.len > 0) p.position = mouse.x / width * parent.len
                                }
                            }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: ct.fmtTime(pMedia.player ? pMedia.player.position : 0); color: "#8f8f8f"; font.family: Config.fontFamily; font.pixelSize: 11; Layout.fillWidth: true }
                            Text { text: ct.fmtTime(pMedia.player ? pMedia.player.length : 0); color: "#8f8f8f"; font.family: Config.fontFamily; font.pixelSize: 11 }
                        }

                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 14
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
                                    Layout.preferredWidth: big ? 52 : 40
                                    Layout.preferredHeight: big ? 52 : 40
                                    radius: width / 2
                                    color: big ? Config.accent : (mbMa.containsMouse ? ct.cardHi : ct.card)
                                    scale: mbMa.pressed ? 0.9 : 1
                                    Behavior on color { ColorAnimation { duration: Config.ms(120) } }
                                    Behavior on scale { SpringAnim { token: "ctlTile" } }
                                    Text {
                                        anchors.centerIn: parent
                                        text: mb.modelData.a === "play" ? (pMedia.player && pMedia.player.isPlaying ? "\uf04c" : "\uf04b") : mb.modelData.i
                                        font.family: ct.nf
                                        font.pixelSize: mb.big ? 18 : 14
                                        color: mb.big ? Config.s2 : "white"
                                    }
                                    MouseArea {
                                        id: mbMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onClicked: {
                                            const p = pMedia.player
                                            if (!p) return
                                            if (mb.modelData.a === "prev") p.previous()
                                            else if (mb.modelData.a === "next") p.next()
                                            else p.togglePlaying()
                                        }
                                    }
                                }
                            }
                        }

                        Item { Layout.preferredHeight: 4 }

                        Item {
                            id: viz
                            Layout.fillWidth: true
                            Layout.preferredHeight: 34
                            readonly property int n: Cava.values.length
                            readonly property real bw: (width - (n - 1) * 5) / n
                            Repeater {
                                model: viz.n
                                Rectangle {
                                    required property int index
                                    readonly property real v: Math.max(0.06, Math.min(1, (Cava.values[index] || 0) / 100))
                                    x: index * (viz.bw + 5)
                                    width: viz.bw
                                    height: Math.max(3, 34 * v)
                                    y: 34 - height
                                    radius: 3
                                    color: Qt.alpha(Config.accent, 0.35 + 0.65 * v)
                                    Behavior on height { SpringAnim { token: "spatialFast" } }
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }
                    }
                }
            }

            Item {
                readonly property real rel: 2 - ct.tabP
                width: body.width
                height: body.height
                x: rel * 60
                opacity: Math.max(0, 1 - Math.abs(rel))
                visible: opacity > 0.01

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 12

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 150
                        spacing: 12

                        Repeater {
                            model: [
                                { label: I18n.tr("CPU"), v: SysStats.cpu, txt: SysStats.cpu + "%", sub: "" },
                                { label: I18n.tr("RAM"), v: SysStats.ram, txt: SysStats.ram + "%", sub: SysStats.ramUsedGb.toFixed(1) + " / " + SysStats.ramTotalGb.toFixed(1) + " GB" },
                                { label: I18n.tr("Disk"), v: SysStats.disk, txt: SysStats.disk + "%", sub: "/" },
                                { label: I18n.tr("Temp"), v: Math.min(100, SysStats.temp), txt: SysStats.temp + "°", sub: "" }
                            ]
                            Rectangle {
                                id: gg
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 18
                                color: ct.card
                                readonly property real frac: Math.max(0, Math.min(1, modelData.v / 100))
                                readonly property color tone: frac > 0.85 ? "#ff6b6b" : (frac > 0.65 ? "#ffb454" : Config.accent)
                                property real shown: frac
                                Behavior on shown { SpringAnim { token: "spatialSlow" } }

                                Shape {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: 12
                                    width: 96
                                    height: 96
                                    preferredRendererType: Shape.CurveRenderer
                                    ShapePath {
                                        strokeColor: Config.s5
                                        strokeWidth: 9
                                        fillColor: "transparent"
                                        capStyle: ShapePath.RoundCap
                                        PathAngleArc { centerX: 48; centerY: 48; radiusX: 40; radiusY: 40; startAngle: 135; sweepAngle: 270 }
                                    }
                                    ShapePath {
                                        strokeColor: gg.tone
                                        strokeWidth: 9
                                        fillColor: "transparent"
                                        capStyle: ShapePath.RoundCap
                                        PathAngleArc { centerX: 48; centerY: 48; radiusX: 40; radiusY: 40; startAngle: 135; sweepAngle: Math.max(0.5, 270 * gg.shown) }
                                    }
                                    Text {
                                        anchors.centerIn: parent
                                        text: gg.modelData.txt
                                        color: "white"
                                        font.family: Config.fontFamily
                                        font.pixelSize: 18
                                        font.bold: true
                                    }
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: 112
                                    text: gg.modelData.label
                                    color: "#a8a8a8"
                                    font.family: Config.fontFamily
                                    font.pixelSize: 12
                                    font.bold: true
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: 129
                                    text: gg.modelData.sub
                                    color: "#6f6f6f"
                                    font.family: Config.fontFamily
                                    font.pixelSize: 10
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 12

                        Repeater {
                            model: [
                                { label: I18n.tr("CPU history"), net: false },
                                { label: I18n.tr("Network"), net: true }
                            ]
                            Rectangle {
                                id: sc
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 18
                                color: ct.card
                                clip: true

                                Text {
                                    x: 14
                                    y: 10
                                    text: sc.modelData.label
                                    color: "#a8a8a8"
                                    font.family: Config.fontFamily
                                    font.pixelSize: 12
                                    font.bold: true
                                }
                                Text {
                                    anchors.right: parent.right
                                    anchors.rightMargin: 14
                                    y: 10
                                    text: sc.modelData.net ? ("\uf063 " + ct.fmtRate(SysStats.rxKbps) + "   \uf062 " + ct.fmtRate(SysStats.txKbps)) : (SysStats.cpu + "%")
                                    color: "white"
                                    font.family: ct.nf
                                    font.pixelSize: 11
                                }
                                Shape {
                                    id: sparkShape
                                    x: 0
                                    y: 34
                                    width: parent.width
                                    height: parent.height - 34
                                    preferredRendererType: Shape.CurveRenderer
                                    ShapePath {
                                        strokeColor: Config.accent
                                        strokeWidth: 2.5
                                        fillColor: "transparent"
                                        joinStyle: ShapePath.RoundJoin
                                        capStyle: ShapePath.RoundCap
                                        PathPolyline {
                                            path: ct.spark(sc.modelData.net ? SysStats.netHist : SysStats.cpuHist, sparkShape.width, sparkShape.height, sc.modelData.net ? 0 : 100)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Item {
                readonly property real rel: 3 - ct.tabP
                width: body.width
                height: body.height
                x: rel * 60
                opacity: Math.max(0, 1 - Math.abs(rel))
                visible: opacity > 0.01

                RowLayout {
                    anchors.fill: parent
                    spacing: 12

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 20
                        color: ct.card

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 20
                            spacing: 2

                            RowLayout {
                                spacing: 16
                                Text {
                                    text: ct.wicon(Weather.code)
                                    font.family: ct.nf
                                    font.pixelSize: 64
                                    color: Config.accent
                                }
                                ColumnLayout {
                                    spacing: 0
                                    Text { text: Weather.tempText; color: "white"; font.family: Config.fontFamily; font.pixelSize: 54; font.bold: true }
                                    Text { text: ct.codeText(Weather.code); color: "#a8a8a8"; font.family: Config.fontFamily; font.pixelSize: 15 }
                                }
                            }

                            Item { Layout.fillHeight: true }

                            Repeater {
                                model: [
                                    { icon: "\uf2c9", label: I18n.tr("Feels like"), v: isNaN(Weather.feels) ? "--" : Math.round(Weather.feels) + "°C" },
                                    { icon: "\uf043", label: I18n.tr("Humidity"), v: isNaN(Weather.humidity) ? "--" : Math.round(Weather.humidity) + "%" },
                                    { icon: "\ue34b", label: I18n.tr("Wind"), v: isNaN(Weather.wind) ? "--" : Math.round(Weather.wind) + " km/h" }
                                ]
                                RowLayout {
                                    id: wr
                                    required property var modelData
                                    Layout.fillWidth: true
                                    spacing: 10
                                    Text { text: wr.modelData.icon; font.family: ct.nf; font.pixelSize: 13; color: Config.accent; Layout.preferredWidth: 20 }
                                    Text { text: wr.modelData.label; color: "#a8a8a8"; font.family: Config.fontFamily; font.pixelSize: 13; Layout.fillWidth: true }
                                    Text { text: wr.modelData.v; color: "white"; font.family: Config.fontFamily; font.pixelSize: 13; font.bold: true }
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 270
                        Layout.fillHeight: true
                        radius: 20
                        color: ct.card

                        Column {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 4

                            Repeater {
                                model: Weather.daily
                                Rectangle {
                                    id: fd
                                    required property var modelData
                                    required property int index
                                    width: parent.width
                                    height: 52
                                    radius: 14
                                    color: index === 0 ? Qt.alpha(Config.accent, 0.16) : "transparent"
                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 10
                                        anchors.rightMargin: 10
                                        spacing: 10
                                        Text {
                                            text: fd.index === 0 ? I18n.tr("Today") : I18n.tr(fd.modelData.day)
                                            color: "white"
                                            font.family: Config.fontFamily
                                            font.pixelSize: 13
                                            font.bold: true
                                            Layout.preferredWidth: 46
                                        }
                                        Text {
                                            text: ct.wicon(fd.modelData.code)
                                            font.family: ct.nf
                                            font.pixelSize: 18
                                            color: Config.accent
                                            Layout.preferredWidth: 26
                                        }
                                        Item { Layout.fillWidth: true }
                                        Text { text: Math.round(fd.modelData.min) + "°"; color: "#8f8f8f"; font.family: Config.fontFamily; font.pixelSize: 13 }
                                        Text { text: Math.round(fd.modelData.max) + "°"; color: "white"; font.family: Config.fontFamily; font.pixelSize: 13; font.bold: true }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
