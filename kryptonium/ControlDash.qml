import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

Item {
    id: dash
    required property var cp

    readonly property color ink: Config.s2
    readonly property color cardBg: Config.s3
    readonly property string nf: "JetBrainsMono Nerd Font"
    property string tab: "notifs"
    property string uptime: "..."
    property date month: new Date(new Date().getFullYear(), new Date().getMonth(), 1)

    property var monitors: []
    property string activeMon: ""
    property int bright: 0
    readonly property var curMon: monitors.find(mo => mo.name === activeMon)
    function refreshDisplay() { monProc.running = true; briGet.running = true }
    function isCurMode(modeStr) {
        const m = curMon
        if (!m) return false
        const parts = modeStr.split("@")
        return parts[0] === (m.width + "x" + m.height) && Math.round(parseFloat(parts[1])) === Math.round(m.refreshRate)
    }
    onTabChanged: if (tab === "display") refreshDisplay()
    Connections { target: dash.cp; function onPanelOpenChanged() { if (dash.cp.panelOpen && dash.tab === "display") dash.refreshDisplay() } }

    Process {
        id: monProc
        command: Compositor.outputsCmd
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = Compositor.parseOutputs(text)
                    dash.monitors = d
                    if (d.length > 0 && !d.find(mo => mo.name === dash.activeMon)) dash.activeMon = d[0].name
                } catch (e) { console.log("ControlDash: không đọc được danh sách màn hình:", e) }
            }
        }
    }
    Timer { interval: 600; onTriggered: monProc.running = true }
    Process {
        id: briGet
        command: ["bash", "-c", "brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d %"]
        stdout: StdioCollector { onStreamFinished: dash.bright = parseInt(text.trim()) || 0 }
    }
    Process { id: briSet }

    function shiftMonth(d) { month = new Date(month.getFullYear(), month.getMonth() + d, 1) }
    function clearAll() {
        const l = cp.notifList.values.slice()
        for (let i = 0; i < l.length; i++) l[i].dismiss()
    }

    Process {
        id: upProc
        command: ["bash", "-c", "awk '{s=int($1); printf \"%dh, %dm\", s/3600, (s%3600)/60}' /proc/uptime"]
        stdout: StdioCollector { onStreamFinished: dash.uptime = text.trim() }
    }
    Timer { interval: 60000; running: dash.cp.panelOpen; repeat: true; triggeredOnStart: true; onTriggered: upProc.running = true }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            spacing: 8
            opacity: dash.cp.revealT(0)
            transform: Translate { y: (1 - dash.cp.revealT(0)) * 20 }

            Rectangle {
                Layout.preferredWidth: 36; Layout.preferredHeight: 36; radius: 18
                color: Config.accent
                Text { anchors.centerIn: parent; text: Distro.glyph; font.family: dash.nf; font.pixelSize: 18; color: dash.ink }
            }
            Text {
                text: "Up " + dash.uptime
                color: "white"; font.family: Config.fontFamily; font.pixelSize: 14; font.bold: true
                Layout.fillWidth: true; leftPadding: 4
            }
            Repeater {
                model: [
                    { icon: "", act: "settings" },
                    { icon: "", act: "lock" },
                    { icon: "", act: "session" }
                ]
                Rectangle {
                    DepthSheen {}
                    id: hb
                    required property var modelData
                    Layout.preferredWidth: 34; Layout.preferredHeight: 34; radius: 17
                    color: hbMa.containsMouse ? Config.s5 : dash.cardBg
                    scale: hbMa.pressed ? 0.9 : 1
                    Behavior on color { ColorAnimation { duration: Config.ms(140) } }
                    Behavior on scale { SpringAnim { token: "ctlTile" } }
                    Text { anchors.centerIn: parent; text: hb.modelData.icon; font.family: dash.nf; font.pixelSize: 13; color: "white" }
                    MouseArea {
                        id: hbMa; anchors.fill: parent; hoverEnabled: true
                        onClicked: {
                            if (hb.modelData.act === "settings") dash.cp.settingsRequested()
                            else if (hb.modelData.act === "lock") { Compositor.lock(); dash.cp.closeRequested() }
                            else dash.cp.currentTab = "session"
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            opacity: dash.cp.revealT(1)
            transform: Translate { y: (1 - dash.cp.revealT(1)) * 20 }

            Repeater {
                model: [
                    { key: "network", icon: "", title: I18n.tr("Internet") },
                    { key: "bluetooth", icon: "", title: I18n.tr("Bluetooth") }
                ]
                Rectangle {
                    id: bt
                    required property var modelData
                    readonly property bool lit: modelData.key === "network" ? dash.cp.wifiEnabled : dash.cp.btOn
                    readonly property string sub: {
                        if (modelData.key === "network") return dash.cp.wifiEnabled ? (dash.cp.activeSsid !== "" ? dash.cp.activeSsid : I18n.tr("Not connected")) : I18n.tr("Off")
                        return dash.cp.btOn ? I18n.tr("On") : I18n.tr("Off")
                    }
                    Layout.fillWidth: true
                    Layout.preferredHeight: 58
                    radius: 29
                    color: lit ? Config.accent : dash.cardBg
                    Behavior on color { ColorAnimation { duration: Config.ms(180) } }
                    scale: bodyMa.pressed ? 0.97 : 1
                    Behavior on scale { SpringAnim { token: "ctlTile" } }

                    MouseArea { id: bodyMa; anchors.fill: parent; onClicked: dash.cp.currentTab = bt.modelData.key }

                    Rectangle {
                        DepthSheen {}
                        x: 8; anchors.verticalCenter: parent.verticalCenter
                        width: 42; height: 42; radius: 21
                        color: bt.lit ? Qt.rgba(0, 0, 0, 0.14) : Config.s5
                        Text { anchors.centerIn: parent; text: bt.modelData.icon; font.family: dash.nf; font.pixelSize: 16; color: bt.lit ? dash.ink : "white" }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: bt.modelData.key === "network" ? dash.cp.toggleWifiRadio() : dash.cp.toggleBluetooth()
                        }
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 60; width: parent.width - 72
                        spacing: 1
                        Text { text: bt.modelData.title; font.family: Config.fontFamily; font.pixelSize: 12; font.bold: true; color: bt.lit ? dash.ink : "white" }
                        Text {
                            width: parent.width; elide: Text.ElideRight
                            text: bt.sub; font.family: Config.fontFamily; font.pixelSize: 10
                            color: bt.lit ? Qt.rgba(0, 0, 0, 0.6) : "#9a9aa4"
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            opacity: dash.cp.revealT(2)
            transform: Translate { y: (1 - dash.cp.revealT(2)) * 20 }

            Repeater {
                model: [
                    { key: "mic", icon: "", off: "", title: I18n.tr("Mic") },
                    { key: "sound", icon: "", off: "", title: I18n.tr("Sound") },
                    { key: "profile", icon: "", off: "", title: I18n.tr("Power") }
                ]
                Rectangle {
                    id: st
                    required property var modelData
                    readonly property var node: modelData.key === "mic" ? Pipewire.defaultAudioSource : Pipewire.defaultAudioSink
                    readonly property bool hasAudio: !!(node && node.audio)
                    readonly property bool lit: modelData.key === "profile" ? false : (hasAudio && !node.audio.muted)
                    Layout.fillWidth: true
                    Layout.preferredHeight: 48
                    radius: 24
                    color: lit ? Config.accent : dash.cardBg
                    Behavior on color { ColorAnimation { duration: Config.ms(180) } }
                    scale: stMa.pressed ? 0.96 : 1
                    Behavior on scale { SpringAnim { token: "ctlTile" } }
                    Row {
                        anchors.centerIn: parent
                        spacing: 8
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: st.lit ? st.modelData.icon : st.modelData.off
                            font.family: dash.nf; font.pixelSize: 15; color: st.lit ? dash.ink : "white"
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: st.modelData.title; font.family: Config.fontFamily; font.pixelSize: 11; font.bold: true
                            color: st.lit ? dash.ink : "white"
                        }
                    }
                    MouseArea {
                        id: stMa; anchors.fill: parent
                        onClicked: {
                            if (st.modelData.key === "profile") dash.cp.currentTab = "profile"
                            else if (st.hasAudio) st.node.audio.muted = !st.node.audio.muted
                        }
                    }
                }
            }
        }

        RowLayout {
            id: extraRow
            Layout.fillWidth: true
            spacing: 10
            opacity: dash.cp.revealT(2)
            transform: Translate { y: (1 - dash.cp.revealT(2)) * 20 }
            property bool air: false
            property string kbdDev: ""
            property int kbdPct: 0

            Process {
                id: airChk
                command: ["sh", "-c", "rfkill list 2>/dev/null | grep -q 'Soft blocked: yes' && echo on || echo off"]
                stdout: StdioCollector { onStreamFinished: extraRow.air = text.trim() === "on" }
            }
            Process { id: airSet; onRunningChanged: if (!running) airChk.running = true }
            Process {
                id: kbdChk
                command: ["sh", "-c", "brightnessctl -m -c leds 2>/dev/null | grep kbd_backlight | head -1 | cut -d, -f1,4"]
                stdout: StdioCollector {
                    onStreamFinished: {
                        const p = text.trim().split(",")
                        extraRow.kbdDev = p[0] || ""
                        extraRow.kbdPct = parseInt(p[1]) || 0
                    }
                }
            }
            Process { id: kbdSet; onRunningChanged: if (!running) kbdChk.running = true }
            Component.onCompleted: { airChk.running = true; kbdChk.running = true }

            Repeater {
                model: [ { key: "caf", icon: "\uf0f4", title: "Caffeine" }, { key: "air", icon: "\uf072", title: "Airplane" } ].concat(extraRow.kbdDev !== "" ? [ { key: "kbd", icon: "\uf11c", title: "Keys light" } ] : [])
                Rectangle {
                    id: xt
                    required property var modelData
                    readonly property bool lit: modelData.key === "caf" ? Tools.keepAwake : modelData.key === "air" ? extraRow.air : extraRow.kbdPct > 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    radius: 20
                    color: lit ? Config.accent : dash.cardBg
                    Behavior on color { ColorAnimation { duration: Config.ms(180) } }
                    scale: xtMa.pressed ? 0.96 : 1
                    Behavior on scale { SpringAnim { token: "ctlTile" } }
                    Row {
                        anchors.centerIn: parent
                        spacing: 8
                        Text { anchors.verticalCenter: parent.verticalCenter; text: xt.modelData.icon; font.family: dash.nf; font.pixelSize: 14; color: xt.lit ? dash.ink : "white" }
                        Text { anchors.verticalCenter: parent.verticalCenter; text: I18n.tr(xt.modelData.title); font.family: Config.fontFamily; font.pixelSize: 11; font.bold: true; color: xt.lit ? dash.ink : "white" }
                    }
                    MouseArea {
                        id: xtMa
                        anchors.fill: parent
                        onClicked: {
                            if (xt.modelData.key === "caf") Tools.setAwake(!Tools.keepAwake)
                            else if (xt.modelData.key === "air") { airSet.command = ["rfkill", extraRow.air ? "unblock" : "block", "all"]; airSet.running = true }
                            else { kbdSet.command = ["brightnessctl", "-d", extraRow.kbdDev, "set", extraRow.kbdPct >= 100 ? "0%" : extraRow.kbdPct > 0 ? "100%" : "50%"]; kbdSet.running = true }
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 34
            spacing: 0
            opacity: dash.cp.revealT(3)
            transform: Translate { y: (1 - dash.cp.revealT(3)) * 20 }

            Repeater {
                model: [ { key: "notifs", icon: "", label: I18n.tr("Notifications") }, { key: "audio", icon: "", label: I18n.tr("Audio") }, { key: "display", icon: "", label: I18n.tr("Display") } ]
                Item {
                    id: tb
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    readonly property bool on: dash.tab === modelData.key
                    Row {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -2
                        spacing: 6
                        Text { text: tb.modelData.icon; font.family: dash.nf; font.pixelSize: 12; color: tb.on ? Config.accent : "#8f8f99"; anchors.verticalCenter: parent.verticalCenter }
                        Text { text: tb.modelData.label; font.family: Config.fontFamily; font.pixelSize: 12; font.bold: tb.on; color: tb.on ? Config.accent : "#8f8f99"; anchors.verticalCenter: parent.verticalCenter }
                    }
                    Rectangle {
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        height: 2; radius: 1
                        width: tb.on ? parent.width * 0.55 : 0
                        color: Config.accent
                        Behavior on width { SpringAnim { token: "spatialDefault" } }
                    }
                    MouseArea { anchors.fill: parent; onClicked: dash.tab = tb.modelData.key }
                }
            }
        }

        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: dash.tab === "notifs" ? 0 : (dash.tab === "audio" ? 1 : 2)
            opacity: dash.cp.revealT(4)
            transform: Translate { y: (1 - dash.cp.revealT(4)) * 20 }

            ColumnLayout {
                spacing: 8
                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 8
                    model: dash.cp.notifList.values
                    delegate: Rectangle {
                        id: nc
                        required property var modelData
                        width: ListView.view.width
                        height: 66
                        radius: 16
                        color: dash.cardBg
                        scale: ncMa.pressed ? 0.98 : 1
                        Behavior on scale { SpringAnim { token: "ctlTile" } }
                        Rectangle {
                            x: 10; anchors.verticalCenter: parent.verticalCenter
                            width: 40; height: 40; radius: 20
                            color: Qt.alpha(Config.accent, 0.25)
                            Text {
                                anchors.centerIn: parent
                                text: (nc.modelData.appName || "?").charAt(0).toUpperCase()
                                font.family: Config.fontFamily; font.pixelSize: 16; font.bold: true; color: Config.accent
                            }
                        }
                        Column {
                            x: 60; width: parent.width - 72
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2
                            Text { width: parent.width; elide: Text.ElideRight; text: nc.modelData.appName || ""; font.family: Config.fontFamily; font.pixelSize: 9; color: "#8f8f99" }
                            Text { width: parent.width; elide: Text.ElideRight; text: nc.modelData.summary; font.family: Config.fontFamily; font.pixelSize: 12; font.bold: true; color: "white" }
                            Text { width: parent.width; elide: Text.ElideRight; text: nc.modelData.body; font.family: Config.fontFamily; font.pixelSize: 10; color: "#a9a9b3" }
                        }
                        MouseArea { id: ncMa; anchors.fill: parent; onClicked: nc.modelData.dismiss() }
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: dash.cp.notifList.values.length === 0
                        text: I18n.tr("No notifications"); font.family: Config.fontFamily; font.pixelSize: 11; color: "#6a6a73"
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: dash.cp.notifList.values.length + I18n.tr(" notifications")
                        font.family: Config.fontFamily; font.pixelSize: 10; color: "#8f8f99"
                        Layout.fillWidth: true
                    }
                    Rectangle {
                        DepthSheen {}
                        Layout.preferredWidth: 72; Layout.preferredHeight: 28; radius: 14
                        color: clrMa.containsMouse ? Config.s5 : dash.cardBg
                        Row {
                            anchors.centerIn: parent; spacing: 6
                            Text { text: ""; font.family: dash.nf; font.pixelSize: 11; color: "white"; anchors.verticalCenter: parent.verticalCenter }
                            Text { text: I18n.tr("Clear"); font.family: Config.fontFamily; font.pixelSize: 11; color: "white"; anchors.verticalCenter: parent.verticalCenter }
                        }
                        MouseArea { id: clrMa; anchors.fill: parent; hoverEnabled: true; onClicked: dash.clearAll() }
                    }
                }
            }

            ColumnLayout {
                spacing: 12
                Repeater {
                    model: [ { out: true, icon: "", label: I18n.tr("Output") }, { out: false, icon: "", label: I18n.tr("Input") } ]
                    Rectangle {
                        id: ar
                        required property var modelData
                        readonly property var node: modelData.out ? Pipewire.defaultAudioSink : Pipewire.defaultAudioSource
                        Layout.fillWidth: true
                        Layout.preferredHeight: 62
                        radius: 16
                        color: dash.cardBg
                        Text { x: 14; y: 8; text: ar.modelData.label; font.family: Config.fontFamily; font.pixelSize: 10; color: "#8f8f99" }
                        Text {
                            anchors.right: parent.right; anchors.rightMargin: 14; y: 8
                            text: ar.node && ar.node.audio ? Math.round(ar.node.audio.volume * 100) + "%" : "--"
                            font.family: Config.fontFamily; font.pixelSize: 10; color: "#8f8f99"
                        }
                        Text { x: 14; y: 30; text: ar.modelData.icon; font.family: dash.nf; font.pixelSize: 14; color: Config.accent }
                        Slider {
                            id: sl
                            x: 40; y: 26; width: parent.width - 54; height: 24
                            from: 0; to: 1
                            value: ar.node && ar.node.audio ? ar.node.audio.volume : 0
                            onMoved: if (ar.node && ar.node.audio) ar.node.audio.volume = value
                            background: Rectangle {
                                x: sl.leftPadding; y: sl.topPadding + sl.availableHeight / 2 - height / 2
                                width: sl.availableWidth; height: 8; radius: 4; color: Config.s5
                                Rectangle { width: sl.visualPosition * parent.width; height: parent.height; radius: 4; color: Config.accent }
                            }
                            handle: Rectangle {
                                x: sl.leftPadding + sl.visualPosition * (sl.availableWidth - width)
                                y: sl.topPadding + sl.availableHeight / 2 - height / 2
                                width: 18; height: 18; radius: 9; color: Config.accent
                            }
                        }
                    }
                }
                Rectangle {
                    id: mc
                    readonly property var player: Mpris.players.values[0]
                    Layout.fillWidth: true
                    Layout.preferredHeight: 72
                    radius: 16
                    color: dash.cardBg
                    Column {
                        x: 14; anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 150
                        spacing: 2
                        Text {
                            width: parent.width; elide: Text.ElideRight
                            text: mc.player && mc.player.trackTitle ? mc.player.trackTitle : I18n.tr("Nothing playing")
                            font.family: Config.fontFamily; font.pixelSize: 12; font.bold: true; color: "white"
                        }
                        Text {
                            width: parent.width; elide: Text.ElideRight
                            text: mc.player && mc.player.trackArtist ? mc.player.trackArtist : ""
                            font.family: Config.fontFamily; font.pixelSize: 10; color: "#9a9aa4"
                        }
                    }
                    Row {
                        anchors.right: parent.right; anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6
                        Repeater {
                            model: [ { i: "", a: "prev" }, { i: "", a: "play" }, { i: "", a: "next" } ]
                            Rectangle {
                                DepthSheen {}
                                id: mb
                                required property var modelData
                                width: 36; height: 36; radius: 18
                                color: modelData.a === "play" ? Config.accent : Config.s5
                                Text {
                                    anchors.centerIn: parent
                                    text: mb.modelData.a === "play" ? ((mc.player && mc.player.isPlaying) ? "" : "") : mb.modelData.i
                                    font.family: dash.nf; font.pixelSize: 12
                                    color: mb.modelData.a === "play" ? dash.ink : "white"
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        const p = mc.player
                                        if (!p) return
                                        if (mb.modelData.a === "prev") p.previous()
                                        else if (mb.modelData.a === "next") p.next()
                                        else p.togglePlaying()
                                    }
                                }
                            }
                        }
                    }
                }
                ListView {
                    id: appMix
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(contentHeight, 150)
                    visible: contentHeight > 0
                    clip: true
                    model: Pipewire.nodes.values.filter(n => n.isStream)
                    PwObjectTracker { objects: appMix.model }
                    delegate: Item {
                        id: ap
                        required property var modelData
                        readonly property bool isApp: !!modelData.audio && !!modelData.properties && modelData.properties["media.class"] === "Stream/Output/Audio"
                        width: ListView.view.width
                        height: isApp ? 52 : 0
                        visible: isApp
                        Rectangle {
                            width: parent.width
                            height: 44
                            radius: 14
                            color: dash.cardBg
                            Text {
                                x: 14
                                anchors.verticalCenter: parent.verticalCenter
                                width: 90
                                elide: Text.ElideRight
                                text: ap.isApp ? (ap.modelData.properties["application.name"] || ap.modelData.description || ap.modelData.name) : ""
                                font.family: Config.fontFamily
                                font.pixelSize: 11
                                font.bold: true
                                color: "white"
                            }
                            Slider {
                                x: 112
                                width: parent.width - 112 - 44
                                anchors.verticalCenter: parent.verticalCenter
                                from: 0
                                to: 1
                                value: ap.isApp ? ap.modelData.audio.volume : 0
                                onMoved: ap.modelData.audio.volume = value
                                background: Rectangle {
                                    y: (parent.height - 6) / 2
                                    height: 6
                                    radius: 3
                                    color: "#3a3a40"
                                    Rectangle { width: parent.parent.visualPosition * parent.width; height: parent.height; radius: 3; color: Config.accent }
                                }
                                handle: Item {}
                            }
                            Text {
                                anchors.right: parent.right
                                anchors.rightMargin: 14
                                anchors.verticalCenter: parent.verticalCenter
                                text: ap.isApp && ap.modelData.audio.muted ? "\uf026" : "\uf028"
                                font.family: dash.nf
                                font.pixelSize: 14
                                color: "white"
                                MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: ap.modelData.audio.muted = !ap.modelData.audio.muted }
                            }
                        }
                    }
                }
                Item { Layout.fillHeight: true }
            }
            ColumnLayout {
                spacing: 10

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 62
                    radius: 16
                    color: dash.cardBg
                    Text { x: 14; y: 8; text: I18n.tr("Brightness"); font.family: Config.fontFamily; font.pixelSize: 10; color: "#8f8f99" }
                    Text { anchors.right: parent.right; anchors.rightMargin: 14; y: 8; text: dash.bright + "%"; font.family: Config.fontFamily; font.pixelSize: 10; color: "#8f8f99" }
                    Text { x: 14; y: 30; text: ""; font.family: dash.nf; font.pixelSize: 14; color: Config.accent }
                    Slider {
                        id: briSl
                        x: 40; y: 26; width: parent.width - 54; height: 24
                        from: 1; to: 100
                        value: dash.bright
                        onMoved: { dash.bright = Math.round(value); briSet.command = ["brightnessctl", "set", Math.round(value) + "%"]; briSet.running = true }
                        background: Rectangle {
                            x: briSl.leftPadding; y: briSl.topPadding + briSl.availableHeight / 2 - height / 2
                            width: briSl.availableWidth; height: 8; radius: 4; color: Config.s5
                            Rectangle { width: briSl.visualPosition * parent.width; height: parent.height; radius: 4; color: Config.accent }
                        }
                        handle: Rectangle {
                            x: briSl.leftPadding + briSl.visualPosition * (briSl.availableWidth - width)
                            y: briSl.topPadding + briSl.availableHeight / 2 - height / 2
                            width: 18; height: 18; radius: 9; color: Config.accent
                        }
                    }
                }
                Item { Layout.fillHeight: true }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 292
            radius: 20
            color: dash.cardBg
            opacity: dash.cp.revealT(5)
            transform: Translate { y: (1 - dash.cp.revealT(5)) * 20 }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 28
                    Rectangle {
                        Layout.preferredWidth: 28; Layout.preferredHeight: 28; radius: 14
                        color: pMa.containsMouse ? Config.s5 : "transparent"
                        Text { anchors.centerIn: parent; text: ""; font.family: dash.nf; font.pixelSize: 11; color: "white" }
                        MouseArea { id: pMa; anchors.fill: parent; hoverEnabled: true; onClicked: dash.shiftMonth(-1) }
                    }
                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: Qt.formatDate(dash.month, "MMMM yyyy")
                        font.family: Config.fontFamily; font.pixelSize: 13; font.bold: true; color: "white"
                    }
                    Rectangle {
                        Layout.preferredWidth: 28; Layout.preferredHeight: 28; radius: 14
                        color: nMa.containsMouse ? Config.s5 : "transparent"
                        Text { anchors.centerIn: parent; text: ""; font.family: dash.nf; font.pixelSize: 11; color: "white" }
                        MouseArea { id: nMa; anchors.fill: parent; hoverEnabled: true; onClicked: dash.shiftMonth(1) }
                    }
                }

                Grid {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    columns: 7
                    readonly property real cw: width / 7
                    readonly property real chh: height / 7
                    Repeater {
                        model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                        Item {
                            required property string modelData
                            width: parent.cw; height: parent.chh
                            Text { anchors.centerIn: parent; text: parent.modelData; font.family: Config.fontFamily; font.pixelSize: 10; font.bold: true; color: "#8f8f99" }
                        }
                    }
                    Repeater {
                        model: 42
                        Item {
                            id: dc
                            required property int index
                            readonly property date d: new Date(dash.month.getFullYear(), dash.month.getMonth(), 1 - ((dash.month.getDay() + 6) % 7) + index)
                            readonly property bool inMonth: d.getMonth() === dash.month.getMonth()
                            readonly property bool today: d.toDateString() === new Date().toDateString()
                            width: parent.cw; height: parent.chh
                            Rectangle {
                                anchors.centerIn: parent
                                width: Math.min(parent.width, parent.height) - 2; height: width; radius: width / 2
                                color: dc.today ? Config.accent : "transparent"
                            }
                            Text {
                                anchors.centerIn: parent
                                text: dc.d.getDate()
                                font.family: Config.fontFamily; font.pixelSize: 11
                                font.bold: dc.today
                                color: dc.today ? dash.ink : (dc.inMonth ? "white" : "#55555e")
                            }
                        }
                    }
                }
            }
        }
    }
}
