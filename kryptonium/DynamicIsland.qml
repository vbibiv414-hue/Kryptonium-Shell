import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import QtQuick

PanelWindow {
    id: win
    required property var modelData
    screen: modelData

    signal launcherRequested()
    signal wallpaperRequested()
    signal controlRequested()
    signal settingsRequested()

    readonly property var player: Mpris.players.values.find(p => p.isPlaying) || Mpris.players.values[0]
    readonly property bool hasTrack: !!player && !!player.trackTitle
    readonly property bool playing: !!player && player.isPlaying
    readonly property var cfg: Config.islandCfg
    property bool flash: false
    property int curWs: -1
    readonly property real compactW: flash ? 190 : playing ? 196 : (cfg.weatherCompact ? 176 : 124)
    function activeWs() {
        for (let i = 1; i <= 9; i++) if (Compositor.wsActive(modelData.name, i)) return i
        return -1
    }
    Component.onCompleted: curWs = activeWs()
    Connections {
        target: Compositor
        function onWsStateChanged() {
            const n = win.activeWs()
            if (n !== win.curWs) console.warn("island ws change", win.modelData.name, win.curWs, "->", n)
            if (n === win.curWs) return
            const pe = win.playerEntry()
            const left = win.playing && win.cfg.peek && win.curWs > 0 && !!pe && pe.ws === win.curWs
            console.warn("island ws", win.modelData.name, "prev", win.curWs, "new", n, "playing", win.playing, "peek", win.cfg.peek, "pe", pe ? pe.ws : null, "left", left)
            win.curWs = n
            if (left) {
                const sw = win.screen.width, sh = win.screen.height
                win.ghosting = true
                win.open = false
                ghost.start(pe.handle || null,
                    pe.rect || Qt.rect(sw * 0.2, sh * 0.15, sw * 0.6, sh * 0.7),
                    Qt.rect((sw - win.compactW) / 2, win.cfg.top + 4, win.compactW, 34),
                    win.player && win.player.trackArtUrl ? win.player.trackArtUrl : "")
            }
            else if (win.cfg.flash && !win.open) { win.flash = true; flashT.restart() }
        }
    }
    Timer { id: flashT; interval: 1400; onTriggered: win.flash = false }
    readonly property real openW: 432
    readonly property real btnY: cfg.weatherRow ? 118 : 84
    readonly property real ctlH: 236
    property string page: "home"
    readonly property real mediaH: 150
    readonly property real openH: page === "control" ? ctlH : page === "media" ? mediaH : btnY + 62
    function fmt(t) { t = Math.max(0, Math.floor(t || 0)); return Math.floor(t / 60) + ":" + ("0" + (t % 60)).slice(-2) }
    readonly property var sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [win.sink] }
    onOpenChanged: { if (open) { pageT.stop(); if (page !== "control") page = hasTrack ? "media" : "home" } else pageT.restart() }
    Timer { id: pageT; interval: 400; onTriggered: win.page = "home" }
    property bool ghosting: false
    property bool bump: false
    Timer { id: bumpT; interval: 220; onTriggered: win.bump = false }
    IslandGhost {
        id: ghost
        screen: win.screen
        onNear: { win.ghosting = false; win.bump = true; bumpT.restart() }
    }
    function playerEntry() {
        if (!player) return null
        const ids = [player.desktopEntry || "", player.identity || ""].map(x => x.toLowerCase()).filter(x => x)
        const w = Compositor.wsWins[modelData.name] || {}
        for (const k in w)
            for (const t of w[k]) {
                const a = (t.appId || "").toLowerCase()
                const ti = (t.title || "").toLowerCase()
                const tt = (player.trackTitle || "").toLowerCase()
                if ((a && ids.some(x => a.indexOf(x) >= 0 || x.indexOf(a) >= 0)) || (tt && ti.indexOf(tt) >= 0)) return { ws: +k, handle: t.handle, rect: t.rect }
            }
        return null
    }
    property bool pinned: false
    property bool open: false
    readonly property bool hovered: hov.hovered

    onHoveredChanged: {
        if (hovered) { leaveT.stop(); if (!open && cfg.openOn === "hover") enterT.restart() }
        else { enterT.stop(); pinned = false; leaveT.restart() }
    }
    Timer { id: enterT; interval: win.cfg.delay; onTriggered: win.open = true }
    Timer { id: leaveT; interval: 240; onTriggered: if (!win.hovered) win.open = false }

    anchors.top: true
    margins.top: cfg.top
    implicitWidth: openW + 40
    implicitHeight: Math.max(btnY + 62, ctlH, mediaH) + 40
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "kryptonium-island"
    mask: Region { item: isl }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Rectangle {
        id: isl
        DepthShadow { level: 3 }
        anchors.horizontalCenter: parent.horizontalCenter
        y: 4
        width: win.open ? win.openW : win.compactW
        height: win.open ? win.openH : 34
        radius: Math.min(height / 2, 40)
        color: Qt.alpha(cfg.style === "surface" ? Config.s1 : cfg.style === "accent" ? Qt.darker(Config.accent, 3.2) : "#000000", cfg.opacity)
        border.width: cfg.border ? 1 : 0
        border.color: win.hovered ? Qt.alpha(Config.accent, 0.5) : "#1affffff"
        transformOrigin: Item.Top
        scale: win.bump ? 1.12 : win.hovered && !win.open && win.cfg.grow ? 1.06 : 1
        readonly property real openT: Math.max(0, Math.min(1, (width - win.compactW) / (win.openW - win.compactW)))
        readonly property real inT: Math.max(0, Math.min(1, (openT - 0.55) * 2.5))

        Behavior on width { SpringAnim { token: win.open ? "islandOpen" : "islandClose" } }
        Behavior on height { SpringAnim { token: win.open ? "islandOpen" : "islandClose" } }
        Behavior on scale { SpringAnim { token: "spatialFast" } }
        Behavior on border.color { ColorAnimation { duration: Config.ms(180) } }

        HoverHandler { id: hov }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton
            onClicked: { win.open = true; win.pinned = true }
        }

        Item {
            anchors.fill: parent
            opacity: 1 - Math.min(1, isl.openT * 3)
            visible: opacity > 0.01

            Item {
                visible: win.playing && !win.flash
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 14
                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3
                    Repeater {
                        model: 4
                        Rectangle {
                            id: bar
                            required property int index
                            width: 3; height: 4; radius: 1.5
                            anchors.verticalCenter: parent.verticalCenter
                            color: Config.accent
                            SequentialAnimation on height {
                                running: win.playing && isl.openT < 0.05
                                loops: Animation.Infinite
                                NumberAnimation { to: 6 + (bar.index % 2) * 10; duration: 260 + bar.index * 70; easing.type: Easing.InOutSine }
                                NumberAnimation { to: 3 + (bar.index % 3) * 3; duration: 300 + bar.index * 50; easing.type: Easing.InOutSine }
                            }
                        }
                    }
                }
            }
            Row {
                visible: win.flash
                anchors.centerIn: parent
                spacing: 6
                Repeater {
                    model: 9
                    Rectangle {
                        required property int index
                        readonly property bool on: index + 1 === win.curWs
                        width: on ? 18 : 6; height: 6; radius: 3
                        anchors.verticalCenter: parent.verticalCenter
                        color: on ? Config.accent : "#555560"
                        Behavior on width { SpringAnim { token: "spatialFast" } }
                    }
                }
            }
            Row {
                visible: !win.playing && !win.flash
                anchors.centerIn: parent
                spacing: 8
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Qt.formatDateTime(clock.date, Config.timeFmt)
                    color: "white"
                    font.family: Config.fontFamily
                    font.pixelSize: 13
                    font.bold: true
                }
                Text {
                    visible: win.cfg.weatherCompact && !isNaN(Weather.tempC)
                    anchors.verticalCenter: parent.verticalCenter
                    text: Weather.icon(Weather.code) + " " + Weather.tempText
                    color: Config.accent
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 12
                }
            }
        }

        Item {
            width: win.openW
            height: win.openH
            anchors.horizontalCenter: parent.horizontalCenter
            opacity: isl.inT * (win.page === "home" ? 1 : 0)
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: Config.ms(140) } }

            Item {
                x: 18; y: 14
                width: parent.width - 36
                height: 56

                Row {
                    visible: win.hasTrack
                    anchors.fill: parent
                    spacing: 12
                    Item { width: 56; height: 56 }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 56 - 12 - 3 * 38 - 12
                        spacing: 2
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: win.player ? win.player.trackTitle : ""
                            color: "white"
                            font.family: Config.fontFamily
                            font.pixelSize: 14
                            font.bold: true
                        }
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: win.player ? win.player.trackArtist : ""
                            color: "#a0a0a8"
                            font.family: Config.fontFamily
                            font.pixelSize: 12
                        }
                    }
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        Repeater {
                            model: [
                                { g: "\uf048", a: 0 },
                                { g: win.playing ? "\uf04c" : "\uf04b", a: 1 },
                                { g: "\uf051", a: 2 }
                            ]
                            IslandBtn {
                                required property var modelData
                                glyph: modelData.g
                                size: 38
                                glyphSize: modelData.a === 1 ? 17 : 13
                                tint: modelData.a === 1 ? "white" : "#c8c8d0"
                                onClicked: {
                                    if (!win.player) return
                                    if (modelData.a === 0) win.player.previous()
                                    else if (modelData.a === 1) win.player.togglePlaying()
                                    else win.player.next()
                                }
                            }
                        }
                    }
                }

                Item {
                    visible: !win.hasTrack
                    anchors.fill: parent
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 0
                        Text {
                            text: Qt.formatDateTime(clock.date, Config.timeFmt)
                            color: "white"
                            font.family: Config.fontFamily
                            font.pixelSize: 30
                            font.bold: true
                        }
                        Text {
                            text: Qt.formatDate(clock.date, "dddd, d MMMM")
                            color: "#a0a0a8"
                            font.family: Config.fontFamily
                            font.pixelSize: 12
                        }
                    }
                }
            }

            Item {
                visible: win.cfg.weatherRow
                x: 18; y: 78
                width: parent.width - 36
                height: 30
                Text {
                    id: wIcon
                    anchors.verticalCenter: parent.verticalCenter
                    text: Weather.icon(Weather.code)
                    color: Config.accent
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 22
                }
                Text {
                    id: wTemp
                    anchors.left: wIcon.right
                    anchors.leftMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: Weather.tempText
                    color: "white"
                    font.family: Config.fontFamily
                    font.pixelSize: 18
                    font.bold: true
                }
                Text {
                    anchors.left: wTemp.right
                    anchors.leftMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: Weather.text(Weather.code)
                    color: "#a0a0a8"
                    font.family: Config.fontFamily
                    font.pixelSize: 12
                }
                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !isNaN(Weather.feels)
                    text: I18n.tr("Feels like") + " " + Math.round(Weather.feels) + "° · " + Math.round(Weather.humidity) + "% · " + Math.round(Weather.wind) + " km/h"
                    color: "#a0a0a8"
                    font.family: Config.fontFamily
                    font.pixelSize: 11
                }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                y: win.btnY
                spacing: 12
                Repeater {
                    model: win.cfg.btns.map(k => ({ k: k, g: ({ launcher: "\uf00a", wallpaper: "\uf03e", weather: "\uf185", control: "\uf1de", settings: "\uf013", lock: "\uf023" })[k] || "\uf128" }))
                    IslandBtn {
                        required property var modelData
                        glyph: modelData.g
                        label: modelData.k === "weather" ? Weather.tempText : ""
                        size: 44
                        glyphSize: 16
                        fill: true
                        onClicked: {
                            const k = modelData.k
                            if (k === "weather" || k === "control") { win.page = "control"; return }
                            win.open = false
                            if (k === "launcher") win.launcherRequested()
                            else if (k === "wallpaper") win.wallpaperRequested()
                                                        else if (k === "settings") win.settingsRequested()
                            else Compositor.lock()
                        }
                    }
                }
            }
        }

        Item {
            width: win.openW
            height: win.mediaH
            anchors.horizontalCenter: parent.horizontalCenter
            opacity: isl.inT * (win.page === "media" ? 1 : 0)
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: Config.ms(140) } }

            Timer {
                interval: 1000
                repeat: true
                running: parent.visible && win.playing
                onTriggered: if (win.player) win.player.positionChanged()
            }
            Column {
                x: 86; y: 18
                width: win.openW - 86 - 18 - 36
                spacing: 2
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: win.player ? win.player.trackTitle : ""
                    color: "white"
                    font.family: Config.fontFamily
                    font.pixelSize: 15
                    font.bold: true
                }
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: win.player ? win.player.trackArtist : ""
                    color: "#a0a0a8"
                    font.family: Config.fontFamily
                    font.pixelSize: 12
                }
            }
            Row {
                x: win.openW - 26 - width; y: 24
                spacing: 2.5
                Repeater {
                    model: 5
                    Rectangle {
                        id: wv
                        required property int index
                        width: 2.5; height: 4; radius: 1.25
                        anchors.verticalCenter: parent.verticalCenter
                        color: Config.accent
                        SequentialAnimation on height {
                            running: win.playing && win.page === "media" && win.open
                            loops: Animation.Infinite
                            NumberAnimation { to: 6 + (wv.index % 3) * 5; duration: 240 + wv.index * 60; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 3 + (wv.index % 2) * 3; duration: 280 + wv.index * 40; easing.type: Easing.InOutSine }
                        }
                    }
                }
            }
            Text {
                x: 18; y: 80
                text: win.fmt(win.player ? win.player.position : 0)
                color: "#a0a0a8"
                font.family: Config.fontFamily
                font.pixelSize: 10
            }
            Text {
                x: win.openW - 18 - width; y: 80
                text: "-" + win.fmt(win.player ? win.player.length - win.player.position : 0)
                color: "#a0a0a8"
                font.family: Config.fontFamily
                font.pixelSize: 10
            }
            Rectangle {
                x: 52; y: 85
                width: win.openW - 104
                height: 4
                radius: 2
                color: "#33ffffff"
                Rectangle {
                    height: parent.height
                    radius: 2
                    color: "white"
                    width: win.player && win.player.length > 0 ? parent.width * Math.min(1, win.player.position / win.player.length) : 0
                }
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -8
                    enabled: !!win.player && win.player.canSeek && win.player.length > 0
                    onClicked: mouse => win.player.position = Math.max(0, Math.min(1, (mouse.x - 8) / (width - 16))) * win.player.length
                }
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 98
                spacing: 18
                Repeater {
                    model: [{ g: "\uf048", a: 0 }, { g: win.playing ? "\uf04c" : "\uf04b", a: 1 }, { g: "\uf051", a: 2 }]
                    IslandBtn {
                        required property var modelData
                        glyph: modelData.g
                        size: 42
                        glyphSize: modelData.a === 1 ? 20 : 15
                        onClicked: {
                            if (!win.player) return
                            if (modelData.a === 0) win.player.previous()
                            else if (modelData.a === 1) win.player.togglePlaying()
                            else win.player.next()
                        }
                    }
                }
            }
            IslandBtn {
                x: win.openW - 26 - width; y: 98
                size: 38; glyphSize: 14
                glyph: "\uf00a"
                onClicked: win.page = "home"
            }
        }

        Item {
            width: win.openW
            height: win.ctlH
            anchors.horizontalCenter: parent.horizontalCenter
            opacity: isl.inT * (win.page === "control" ? 1 : 0)
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: Config.ms(140) } }

            IslandBtn { x: 12; y: 8; size: 34; glyph: "\uf053"; glyphSize: 13; onClicked: win.page = "home" }
            Text {
                x: 52; y: 8; height: 34
                verticalAlignment: Text.AlignVCenter
                text: I18n.tr("Control panel")
                color: "white"
                font.family: Config.fontFamily
                font.pixelSize: 14
                font.bold: true
            }
            IslandBtn {
                x: win.openW - 12 - width; y: 8
                size: 34; glyphSize: 14
                glyph: "\uf141"
                onClicked: { win.open = false; win.controlRequested() }
            }
            Text {
                anchors.right: parent.right
                anchors.rightMargin: 56
                y: 8; height: 34
                verticalAlignment: Text.AlignVCenter
                visible: !isNaN(Weather.tempC)
                text: Weather.icon(Weather.code) + "  " + Weather.tempText
                color: Config.accent
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 13
            }

            Row {
                x: 18; y: 54
                spacing: 10
                Repeater {
                    model: [
                        { k: "dnd", on: Config.notifCfg.dnd, g: Config.notifCfg.dnd ? "\uf1f6" : "\uf0f3" },
                        { k: "mute", on: !!win.sink && !!win.sink.audio && win.sink.audio.muted, g: !!win.sink && !!win.sink.audio && win.sink.audio.muted ? "\uf6a9" : "\uf028" },
                        { k: "wallpaper", on: false, g: "\uf03e" },
                        { k: "settings", on: false, g: "\uf013" }
                    ]
                    Rectangle {
                        id: tile
                        required property var modelData
                        width: (win.openW - 36 - 30) / 4
                        height: 52
                        radius: 18
                        color: modelData.on ? Config.accent : tma.containsMouse ? "#2a2a30" : "#1c1c1f"
                        scale: tma.pressed ? 0.94 : 1
                        Behavior on color { ColorAnimation { duration: Config.ms(140) } }
                        Behavior on scale { SpringAnim { token: "spatialFast" } }
                        Text {
                            anchors.centerIn: parent
                            text: tile.modelData.g
                            color: tile.modelData.on ? "#101014" : "white"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 17
                        }
                        MouseArea {
                            id: tma
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const k = tile.modelData.k
                                if (k === "dnd") Config.setNotif("dnd", !Config.notifCfg.dnd)
                                else if (k === "mute") { if (win.sink && win.sink.audio) win.sink.audio.muted = !win.sink.audio.muted }
                                else { win.open = false; if (k === "wallpaper") win.wallpaperRequested(); else win.settingsRequested() }
                            }
                        }
                    }
                }
            }

            IslandSlider {
                x: 18; y: 118
                width: parent.width - 36
                glyph: "\uf028"
                value: win.sink && win.sink.audio ? win.sink.audio.volume : 0
                onMoved: v => { if (win.sink && win.sink.audio) win.sink.audio.volume = v }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 168
                spacing: 22
                Repeater {
                    model: [
                        { g: "\uf023", a: "lock" },
                        { g: "\uf186", a: "suspend" },
                        { g: "\uf021", a: "reboot" },
                        { g: "\uf011", a: "poweroff" }
                    ]
                    IslandBtn {
                        required property var modelData
                        glyph: modelData.g
                        size: 44
                        glyphSize: 16
                        fill: true
                        onClicked: {
                            win.open = false
                            if (modelData.a === "lock") Compositor.lock()
                            else Quickshell.execDetached(Compositor.powerCmd(modelData.a))
                        }
                    }
                }
            }
        }

        Rectangle {
            id: art
            readonly property real t: isl.openT
            width: 22 + 34 * t
            height: width
            x: 8 + 10 * t
            y: 6 + 8 * t
            radius: 11 + 5 * t
            color: Config.s4
            clip: true
            opacity: win.flash || win.ghosting || !win.hasTrack ? 0 : ((win.playing ? 1 : isl.inT) * (win.page !== "control" || !win.open ? 1 : 0))
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: Config.ms(140) } }
            Image {
                anchors.fill: parent
                source: win.player && win.player.trackArtUrl ? win.player.trackArtUrl : ""
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(112, 112)
                asynchronous: true
            }
        }
    }
}
