import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import Qt5Compat.GraphicalEffects
import QtQuick

Item {
    id: lc
    property bool preview: false
    property bool interactive: false
    property string screenName: ""
    property string demoBuf: ""
    property string demoErr: ""
    property bool demoUnl: false
    readonly property string bufText: preview ? demoBuf : Lock.buffer
    readonly property string errText: preview ? demoErr : Lock.error
    readonly property bool busyNow: preview ? false : Lock.busy
    readonly property bool unlockingNow: preview ? demoUnl : Lock.unlocking
    focus: !preview || interactive

    readonly property var cfg: Config.lockCfg
    readonly property color baseAcc: cfg.sync ? Config.accent : cfg.color
    readonly property real tintHue: baseAcc.hslHue < 0 ? 0 : baseAcc.hslHue
    readonly property real tintSat: baseAcc.hslHue < 0 ? 0 : Math.min(0.85, baseAcc.hslSaturation)
    readonly property color acc: saturn ? Qt.hsla(tintHue, tintSat * 0.9, 0.8, 1) : baseAcc
    readonly property string nf: "JetBrainsMono Nerd Font"
    readonly property int colW: 330
    readonly property string userName: cfg.name !== "" ? cfg.name : (function () {
        const u = Quickshell.env("USER") || "user"
        return u.charAt(0).toUpperCase() + u.slice(1)
    })()
    property date now: new Date()
    property real enter: 0
    property real introP: 0
    readonly property string introMode: Config.introCfg.lock
    readonly property real bgOp: introMode === "curtain" ? (introP >= 0.7 ? 1 : 0) : 1
    property string kernel: "..."
    property string uptime: "..."
    property int bright: 0
    property real pulse: 0
    property real flash: 0

    property bool editing: false
    property string liveId: ""
    property real liveX: 0
    property real liveY: 0
    property string liveRotId: ""
    property real liveRot: 0
    function rotOf(id) { return (cfg.rot && cfg.rot[id]) || 0 }
    readonly property bool floating: cfg.layout === "floating"
    readonly property bool stack: cfg.layout === "stack"
    readonly property bool phone: cfg.layout === "iphone"
    property bool unlockPhase: false
    property alias bgTex: bgTexSrc
    readonly property real upTarget: phone && !unlockPhase ? 0 : 1
    property real upP: upTarget
    Behavior on upP { NumberAnimation { duration: Config.ms(450); easing.type: Easing.BezierSpline; easing.bezierCurve: [0.32, 0.72, 0, 1, 1, 1] } }
    readonly property bool shapesOn: cfg.indicator === "shapes"
    readonly property bool typingNow: bufText.length > 0
    readonly property real stackH: 280 + 14 + 36 + 14 + 82 + 12 + (typingNow ? 40 : 100)
    function stackY(id) {
        const top = Math.max(16, (stage.height - stackH) / 2)
        if (id === "clock") return top
        if (id === "power") return top + 294
        if (id === "password") return top + 344
        return top + 438
    }
    readonly property bool saturn: false
    readonly property bool rings: false
    property string satActive: ""
    Timer { id: satClear; interval: 450; onTriggered: { if (lc.bufText.length === 0) lc.satActive = "" } }
    function satHover(id, on) {
        if (on) { satClear.stop(); satActive = id }
        else if (satActive === id) satClear.restart()
    }
    onBufTextChanged: {
        if (phone && bufText.length > 0) unlockPhase = true
        if (saturn && bufText.length > 0) { satClear.stop(); satActive = "password" } }
    function satPos(id, w, h) {
        const it = sat.item
        if (!it) return Qt.point(0, 0)
        const c = it.moonCenter(id)
        const x = Math.max(16, Math.min(lc.width - w - 16, c.x - w / 2))
        const rr = it.moonRadius ? it.moonRadius(id) : 34
        const below = c.y + rr + 8
        const y = below + h > lc.height - 16 ? Math.max(16, c.y - rr - 8 - h) : below
        return Qt.point(x, y)
    }
    readonly property real blurAmt: saturn ? Math.max(cfg.blur, 56) : (phone ? cfg.blur * upP : cfg.blur)
    function defPos(id) {
        const w = Math.max(stage.width, 1)
        const L = 40 / w, R = 1 - (colW + 40) / w
        const t = { clock: [L, 0.04], weather: [L, 0.17], system: [L, 0.27],
                    stats: [R, 0.04], controls: [R, 0.25], media: [R, 0.40], power: [R, 0.52],
                    greeting: [0.5, 0.26], password: [0.5, 0.80] }[id] || [0.4, 0.4]
        return { x: t[0], y: t[1] }
    }
    function posOf(id) { return ((floating ? cfg.posF : cfg.pos) || {})[id] || defPos(id) }
    readonly property var sysVals: [
        Distro.name, lc.kernel, lc.uptime, SysStats.cpu + "% cpu",
        SysStats.ramUsedGb.toFixed(1) + " / " + SysStats.ramTotalGb.toFixed(1) + " GB", SysStats.disk + "% disk"
    ]
    readonly property var statVals: [
        { v: SysStats.cpu, t: SysStats.cpu + "%" },
        { v: SysStats.ram, t: SysStats.ram + "%" },
        { v: SysStats.disk, t: SysStats.disk + "%" },
        { v: Math.min(100, SysStats.temp), t: SysStats.temp + "°C" }
    ]
    function comp(id) {
        return ({ clock: cClock, weather: cWeather, system: cSystem, stats: cStats,
                  controls: cControls, media: cMedia, power: cPower })[id]
    }

    Component.onCompleted: {
        SysStats.users++
        if (preview) { enter = 1; introP = 1 } else playIntro()
        if (!preview || interactive) forceActiveFocus()
        kernelProc.running = true
        upProc.running = true
        briGet.running = true
    }
    Component.onDestruction: SysStats.users--
    onVisibleChanged: if (visible && (!preview || interactive)) forceActiveFocus()
    Timer { id: demoErrTimer; interval: 1800; onTriggered: lc.demoErr = "" }
    Timer { id: demoUnlTimer; interval: 1100; onTriggered: lc.demoUnl = false }
    function fxError() {
        if (cfg.errorFx === "shake") shake.restart()
        else if (cfg.errorFx === "flash") flashAnim.restart()
    }
    function fxType() { if (cfg.typeFx === "glow") pulseAnim.restart() }
    property int demoStep: 0
    Timer {
        id: demoFxTimer
        interval: 160
        repeat: true
        onTriggered: {
            if (lc.demoStep < 6) { lc.demoBuf += "x"; lc.fxType() }
            else { lc.demoErr = "Wrong password"; lc.demoBuf = ""; demoErrTimer.restart(); lc.fxError(); stop() }
            lc.demoStep++
        }
    }
    Connections {
        target: Config
        function onLockFxDemo() {
            if (!lc.preview) return
            lc.demoBuf = ""; lc.demoErr = ""; lc.demoStep = 0
            demoFxTimer.restart()
        }
    }

    function playIntro() {
        introAnim.stop()
        enter = 0
        introP = 0
        introAnim.restart()
    }
    function replayIntro() { playIntro() }
    readonly property int introDur: introMode === "curtain" ? 1500 : (introMode === "iris" ? 950 : (introMode === "blinds" ? 850 : 1))
    ParallelAnimation {
        id: introAnim
        NumberAnimation { target: lc; property: "introP"; from: 0; to: 1; duration: lc.introDur }
        SequentialAnimation {
            PauseAnimation { duration: lc.introDur * 0.55 }
            NumberAnimation { target: lc; property: "enter"; from: 0; to: 1; duration: Config.ms(lc.saturn ? 2400 : 1000); easing.type: Easing.OutCubic }
        }
    }
    Timer { interval: 1000; running: lc.visible; repeat: true; onTriggered: lc.now = new Date() }
    function ent(i) { return Math.max(0, Math.min(1, lc.enter * 1.7 - i * 0.14)) }

    opacity: unlockingNow && cfg.unlockFx !== "none" ? 0 : 1
    scale: unlockingNow && cfg.unlockFx === "zoom" ? 1.08 : 1
    Behavior on opacity { SpringAnim { token: "effectsDefault" } }
    Behavior on scale { SpringAnim { token: "spatialDefault" } }

    readonly property string greeting: {
        const h = now.getHours()
        return h < 5 ? I18n.tr("Good night,") : (h < 12 ? I18n.tr("Good morning,") : (h < 18 ? I18n.tr("Good afternoon,") : I18n.tr("Good evening,")))
    }
    function weatherText(c) {
        if (c < 0) return "..."
        if (c === 0) return I18n.tr("Clear")
        if (c <= 3) return I18n.tr("Cloudy")
        if (c <= 48) return I18n.tr("Foggy")
        if (c <= 67) return I18n.tr("Rain")
        if (c <= 77) return I18n.tr("Snow")
        if (c <= 82) return I18n.tr("Showers")
        return I18n.tr("Thunderstorm")
    }

    Process { id: kernelProc; command: ["uname", "-r"]; stdout: StdioCollector { onStreamFinished: lc.kernel = text.trim() } }
    Process {
        id: upProc
        command: ["bash", "-c", "awk '{s=int($1); printf \"%dh %dm\", s/3600, (s%3600)/60}' /proc/uptime"]
        stdout: StdioCollector { onStreamFinished: lc.uptime = text.trim() }
    }
    Process {
        id: briGet
        command: ["bash", "-c", "brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d %"]
        stdout: StdioCollector { onStreamFinished: lc.bright = parseInt(text.trim()) || 0 }
    }
    Process { id: briSet }
    Process { id: powerProc }
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    readonly property string bgSource: (lc.floating && !lc.preview && Lock.shot !== "" && lc.screenName !== "") ? "file://" + Lock.shot + lc.screenName + ".png"
        : (Config.liveCfg.on && Config.liveFrameReady ? "file://" + Config.liveFrame
        : Wallpaper.path !== "" ? "file://" + Wallpaper.path : "")
    Item {
    id: bgStack
    anchors.fill: parent
    Rectangle { anchors.fill: parent; color: Config.s1 }
    Item {
        id: blurBox
        visible: lc.blurAmt > 0
        opacity: lc.bgOp
        width: lc.width / 4
        height: lc.height / 4
        scale: 4
        transformOrigin: Item.TopLeft
        Image {
            id: bg
            anchors.fill: parent
            source: blurBox.visible ? lc.bgSource : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: 480
            sourceSize.height: 270
            visible: false
        }
        FastBlur {
            anchors.fill: parent
            source: bg
            radius: Math.max(1, lc.blurAmt / 4)
            layer.enabled: lc.saturn
            layer.effect: Colorize { hue: lc.tintHue; saturation: lc.tintSat * 0.55; lightness: -0.12 }
        }
    }
    Image {
        anchors.fill: parent
        visible: lc.blurAmt <= 0 || (lc.phone && lc.upP < 1)
        opacity: lc.phone ? (1 - lc.upP) * lc.bgOp : lc.bgOp
        source: visible ? lc.bgSource : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: 1920
        sourceSize.height: 1080
    }
    Rectangle { anchors.fill: parent; color: "black"; opacity: Math.max(lc.cfg.dim * (lc.phone ? 0.3 + 0.7 * lc.upP : 1), lc.rings ? 100 : (lc.saturn ? 82 : 0)) / 100 * lc.bgOp }
    Rectangle { anchors.fill: parent; color: "white"; opacity: (lc.saturn ? 0 : lc.cfg.frost / 100 * (lc.phone ? lc.upP : 1)) * lc.bgOp }
    }
    ShaderEffectSource { id: bgTexSrc; sourceItem: bgStack; live: true; visible: false; width: lc.width; height: lc.height }
    Loader {
        id: sat
        anchors.fill: parent
        active: lc.saturn
        property string file: lc.rings ? "LockRings.qml" : "LockSaturn.qml"
        function load() { setSource(file, {
            enter: Qt.binding(() => lc.enter),
            acc: Qt.binding(() => lc.acc),
            nf: Qt.binding(() => lc.nf),
            activeId: Qt.binding(() => lc.satActive),
            zoomIn: Qt.binding(() => true)
        }) }
        onFileChanged: if (active) load()
        Component.onCompleted: load()
    }
    Connections {
        target: sat.item
        ignoreUnknownSignals: true
        function onMoonHover(id, on) { lc.satHover(id, on) }
    }
    IntroFx { anchors.fill: parent; mode: lc.introMode; p: lc.introP; accent: lc.acc }

    Keys.enabled: !preview || interactive
    Keys.onPressed: event => {
        if (preview) {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                if (event.modifiers & Qt.ShiftModifier) { demoUnl = true; demoUnlTimer.restart() }
                else { demoErr = "Wrong password"; demoBuf = ""; demoErrTimer.restart(); fxError() }
            } else if (event.key === Qt.Key_Backspace) demoBuf = demoBuf.slice(0, -1)
            else if (event.key === Qt.Key_Escape) demoBuf = ""
            else if (event.text.length === 1 && event.text.charCodeAt(0) >= 32) { demoBuf += event.text; fxType() }
            event.accepted = true
            return
        }
        if (Lock.busy || Lock.unlocking) { event.accepted = true; return }
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) Lock.submit()
        else if (event.key === Qt.Key_Backspace) Lock.buffer = Lock.buffer.slice(0, -1)
        else if (event.key === Qt.Key_Escape) { if (lc.phone && Lock.buffer === "") lc.unlockPhase = false; Lock.buffer = "" }
        else if (event.text.length === 1 && event.text.charCodeAt(0) >= 32
                 && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)))
            Lock.buffer += event.text
        event.accepted = true
    }

    Text {
        visible: Lock.testMode && !lc.preview
        anchors.horizontalCenter: parent.horizontalCenter
        y: 14
        text: I18n.tr("TEST MODE  ·  unlocking in ") + Lock.testLeft + "s"
        color: "#ffd166"; font.family: Config.fontFamily; font.pixelSize: 12; font.bold: true
    }

    LockPhone { anchors.fill: parent; host: lc; visible: lc.phone }

    Item {
        id: stage
        x: lc.floating ? (lc.width - width) / 2 : 0
        y: lc.floating ? (lc.height - height) / 2 : 0
        width: lc.floating ? lc.width * lc.cfg.floatW / 100 : lc.width
        height: lc.floating ? lc.height * lc.cfg.floatH / 100 : lc.height
        Rectangle {
            DepthSheen {}
            anchors.fill: parent
            visible: lc.floating
            radius: Config.rXl + 2
            color: Qt.alpha(Config.s1, lc.cfg.panelOp / 100)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.14)
            opacity: lc.ent(0)
            scale: 0.96 + 0.04 * lc.ent(0)
        }
    }

    Repeater {
        id: widgetRep
        parent: stage
        model: lc.cfg.order
        Item {
            id: wd
            required property string modelData
            required property int index
            readonly property var p: lc.posOf(modelData)
            readonly property bool shown: !lc.saturn || lc.satActive === modelData
            property real zoomK: shown ? 1 : 0
            Behavior on zoomK { enabled: lc.saturn; SpringAnim { token: "spatialFast" } }
            visible: !lc.phone && lc.cfg.sides[modelData] !== "off" && (!lc.stack || modelData === "clock" || modelData === "power" || modelData === "media") && (!lc.saturn || opacity > 0.01)
            width: ld.item ? ld.item.width : 0
            height: ld.item ? ld.item.height : 0
            x: lc.stack ? (stage.width - width) / 2 : lc.saturn ? lc.satPos(modelData, width, height).x : (lc.liveId === modelData ? lc.liveX : p.x * stage.width)
            y: lc.stack ? lc.stackY(modelData) : lc.saturn ? lc.satPos(modelData, width, height).y : (lc.liveId === modelData ? lc.liveY : p.y * stage.height)
            rotation: lc.liveRotId === modelData ? lc.liveRot : lc.rotOf(modelData)
            transformOrigin: lc.saturn ? Item.Top : Item.Center
            opacity: lc.ent(index) * (shown ? 1 : 0) * ((lc.stack && modelData === "media" && lc.typingNow) ? 0 : 1)
            Behavior on y { enabled: lc.stack; SpringAnim { token: "spatialDefault" } }
            Behavior on scale { enabled: lc.stack; SpringAnim { token: "spatialDefault" } }
            Behavior on opacity { enabled: lc.saturn || lc.stack; SpringAnim { token: "effectsFast" } }
            scale: (lc.stack && modelData === "media" && lc.typingNow) ? 0.82 : (lc.saturn ? 0.4 + 0.6 * zoomK : (lc.cfg.anim === "zoom" ? 0.9 + 0.1 * lc.ent(index) : 1))
            transform: Translate { y: lc.saturn ? 0 : (lc.cfg.anim === "rise" ? (1 - lc.ent(index)) * 40 : 0) }
            MouseArea {
                anchors.fill: parent
                enabled: lc.saturn && wd.shown
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
                onEntered: lc.satHover(wd.modelData, true)
                onExited: lc.satHover(wd.modelData, false)
            }
            Loader { id: ld; sourceComponent: lc.comp(wd.modelData) }
            LockDragHandle { anchors.fill: parent; host: lc; key: wd.modelData; item: wd }
        }
    }

    Component {
        id: cClock
        Item {
            width: lc.stack ? 280 : lc.colW
            height: lc.stack ? 280 : 104
            LockCard {
            visible: !lc.stack
            width: lc.colW; height: 104
            Column {
                anchors.centerIn: parent
                spacing: 4
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatTime(lc.now, Config.timeFmtS)
                    color: "white"; font.family: Config.fontFamily; font.pixelSize: 34; font.bold: true
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatDate(lc.now, "dddd, d MMMM yyyy")
                    color: Qt.rgba(1, 1, 1, 0.6); font.family: Config.fontFamily; font.pixelSize: 12
                }
            }
        }
            LockCookie { visible: lc.stack; width: 280; height: 280; now: lc.now; acc: lc.acc; nf: lc.nf }
        }
    }

    Component {
        id: cWeather
        LockCard {
            width: lc.colW; height: 84
            Row {
                anchors.fill: parent; anchors.margins: 18
                spacing: 16
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: isNaN(Weather.tempC) ? "--" : Math.round(Weather.tempC) + "°C"
                    color: lc.acc; font.family: Config.fontFamily; font.pixelSize: 30; font.bold: true
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    Text { text: lc.weatherText(Weather.code); color: "white"; font.family: Config.fontFamily; font.pixelSize: 14; font.bold: true }
                    Text { text: I18n.tr("Weather"); color: Qt.rgba(1, 1, 1, 0.5); font.family: Config.fontFamily; font.pixelSize: 11 }
                }
            }
        }
    }

    Component {
        id: cSystem
        LockCard {
            width: lc.colW; height: 28 + sysCol.implicitHeight
            Column {
                id: sysCol
                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                anchors.margins: 18; anchors.topMargin: 14
                spacing: 8
                Text { text: I18n.tr("System"); color: Qt.rgba(1, 1, 1, 0.5); font.family: Config.fontFamily; font.pixelSize: 10; font.bold: true }
                Repeater {
                    model: ["", "", "", "", "", ""]
                    Row {
                        required property string modelData
                        required property int index
                        spacing: 12
                        Text { width: 18; text: parent.modelData; font.family: lc.nf; font.pixelSize: 13; color: lc.acc; horizontalAlignment: Text.AlignHCenter }
                        Text { text: lc.sysVals[parent.index]; font.family: Config.fontFamily; font.pixelSize: 12; color: "white" }
                    }
                }
            }
        }
    }

    Component {
        id: cStats
        LockCard {
            width: lc.colW; height: 28 + statCol.implicitHeight
            Column {
                id: statCol
                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                anchors.margins: 18; anchors.topMargin: 14
                spacing: 10
                Repeater {
                    model: ["CPU", "RAM", "Disk", "Temp"]
                    Item {
                        required property string modelData
                        required property int index
                        readonly property var d: lc.statVals[index]
                        width: statCol.width; height: 22
                        Text { width: 40; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData; font.family: Config.fontFamily; font.pixelSize: 11; color: Qt.rgba(1, 1, 1, 0.6) }
                        Rectangle {
                            x: 46; anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 46 - 46; height: 8; radius: 4; color: Qt.rgba(1, 1, 1, 0.12)
                            Rectangle {
                                width: parent.width * Math.max(0, Math.min(100, parent.parent.d.v)) / 100
                                height: parent.height; radius: 4; color: lc.acc
                                Behavior on width { SpringAnim { token: "spatialDefault" } }
                            }
                        }
                        Text { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: parent.d.t; font.family: Config.fontFamily; font.pixelSize: 11; color: "white" }
                    }
                }
            }
        }
    }

    Component {
        id: cControls
        LockCard {
            width: lc.colW; height: 104
            Column {
                anchors.fill: parent; anchors.margins: 18
                spacing: 14
                Row {
                    width: parent.width; spacing: 12
                    Text { width: 18; anchors.verticalCenter: parent.verticalCenter; text: ""; font.family: lc.nf; font.pixelSize: 14; color: lc.acc }
                    LockSlider {
                        width: parent.width - 30; acc: lc.acc
                        value: Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio ? Pipewire.defaultAudioSink.audio.volume : 0
                        onMoved: if (Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio) Pipewire.defaultAudioSink.audio.volume = value
                    }
                }
                Row {
                    width: parent.width; spacing: 12
                    Text { width: 18; anchors.verticalCenter: parent.verticalCenter; text: ""; font.family: lc.nf; font.pixelSize: 14; color: lc.acc }
                    LockSlider {
                        width: parent.width - 30; acc: lc.acc
                        from: 0; to: 100
                        value: lc.bright
                        onMoved: { lc.bright = value; briSet.command = ["brightnessctl", "set", Math.round(value) + "%"]; briSet.running = true }
                    }
                }
            }
        }
    }

    Component {
        id: cMedia
        LockCard {
            id: mediaCard
            readonly property var player: Mpris.players.values[0]
            width: lc.colW; height: 78
            Column {
                x: 18; anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 150
                spacing: 3
                Text { width: parent.width; elide: Text.ElideRight; text: mediaCard.player && mediaCard.player.trackTitle ? mediaCard.player.trackTitle : I18n.tr("Nothing playing"); color: "white"; font.family: Config.fontFamily; font.pixelSize: 13; font.bold: true }
                Text { width: parent.width; elide: Text.ElideRight; text: mediaCard.player && mediaCard.player.trackArtist ? mediaCard.player.trackArtist : ""; color: Qt.rgba(1, 1, 1, 0.55); font.family: Config.fontFamily; font.pixelSize: 11 }
            }
            Row {
                anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                Repeater {
                    model: [ { a: "prev", i: "" }, { a: "play", i: "" }, { a: "next", i: "" } ]
                    Rectangle {
                        id: mb
                        required property var modelData
                        width: 34; height: 34; radius: 17
                        color: modelData.a === "play" ? lc.acc : Qt.rgba(1, 1, 1, 0.12)
                        Text {
                            anchors.centerIn: parent
                            text: mb.modelData.a === "play" ? ((mediaCard.player && mediaCard.player.isPlaying) ? "" : "") : mb.modelData.i
                            font.family: lc.nf; font.pixelSize: 11; color: mb.modelData.a === "play" ? Config.s2 : "white"
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                const p = mediaCard.player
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
    }

    Component {
        id: cPower
        Item {
            width: lc.stack ? 360 : pwOld.width
            height: lc.stack ? 36 : pwOld.height
            Row {
            id: pwOld
            visible: !lc.stack
            spacing: 10
            Repeater {
                model: [
                    { l: "Suspend", i: "", c: Compositor.powerCmd("suspend") },
                    { l: "Reboot", i: "", c: Compositor.powerCmd("reboot") },
                    { l: "Shutdown", i: "", c: Compositor.powerCmd("poweroff") }
                ]
                LockCard {
                    id: pb
                    required property var modelData
                    width: (lc.colW - 20) / 3; height: 62; radius: Config.rLg
                    color: pbMa.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.alpha(Config.s1, Config.lockCfg.card / 100)
                    scale: pbMa.pressed ? 0.94 : 1
                    Behavior on scale { SpringAnim { token: "spatialDefault" } }
                    Column {
                        anchors.centerIn: parent; spacing: 5
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: pb.modelData.i; font.family: lc.nf; font.pixelSize: 16; color: lc.acc }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: pb.modelData.l; font.family: Config.fontFamily; font.pixelSize: 10; color: "white" }
                    }
                    MouseArea {
                        id: pbMa; anchors.fill: parent; hoverEnabled: true
                        onClicked: { powerProc.command = pb.modelData.c; powerProc.running = true }
                    }
                }
            }
        }
            LockPowerChips {
                visible: lc.stack
                anchors.horizontalCenter: parent.horizontalCenter
                acc: lc.acc
                nf: lc.nf
                tempText: SysStats.temp + "°C"
                onRun: cmd => { powerProc.command = cmd; powerProc.running = true }
            }
        }
    }

    Column {
        id: greet
        parent: stage
        readonly property var p: lc.posOf("greeting")
        x: lc.liveId === "greeting" ? lc.liveX : p.x * stage.width - width / 2
        y: lc.liveId === "greeting" ? lc.liveY : p.y * stage.height
        rotation: lc.liveRotId === "greeting" ? lc.liveRot : lc.rotOf("greeting")
        transformOrigin: Item.Center
        spacing: 0
        visible: !lc.saturn && !lc.stack && !lc.phone
        opacity: lc.ent(0)
        scale: lc.cfg.anim === "zoom" ? 0.9 + 0.1 * lc.ent(0) : 1
        transform: Translate { y: lc.cfg.anim === "rise" ? (1 - lc.ent(0)) * 40 : 0 }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: lc.greeting
            color: Qt.rgba(1, 1, 1, 0.85); font.family: Config.fontFamily; font.pixelSize: 58; font.weight: Font.Light
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: lc.userName
            color: lc.acc; font.family: Config.fontFamily; font.pixelSize: 92; font.bold: true
        }
    }
    LockDragHandle { parent: stage; x: greet.x; y: greet.y; width: greet.width; height: greet.height; rotation: greet.rotation; host: lc; key: "greeting"; item: greet; centered: true; visible: lc.editing && !lc.phone }

    Item {
        id: passWrap
        parent: stage
        readonly property var p: lc.posOf("password")
        width: lc.stack ? 360 : 380; height: lc.stack ? 82 : 78
        readonly property bool shown: !lc.saturn || lc.satActive === "password" || lc.bufText.length > 0 || lc.errText !== "" || lc.busyNow
        visible: !lc.phone && (!lc.saturn || opacity > 0.01)
        x: lc.stack ? (stage.width - width) / 2 : lc.saturn ? lc.satPos("password", width, height).x : (lc.liveId === "password" ? lc.liveX : p.x * stage.width - width / 2)
        y: lc.stack ? lc.stackY("password") : lc.saturn ? lc.satPos("password", width, height).y : (lc.liveId === "password" ? lc.liveY : p.y * stage.height)
        rotation: lc.liveRotId === "password" ? lc.liveRot : lc.rotOf("password")
        transformOrigin: Item.Center
        opacity: lc.ent(3) * (shown ? 1 : 0)
        Behavior on y { enabled: lc.stack; SpringAnim { token: "spatialDefault" } }
            Behavior on scale { enabled: lc.stack; SpringAnim { token: "spatialDefault" } }
            Behavior on opacity { enabled: lc.saturn || lc.stack; SpringAnim { token: "effectsFast" } }
        property real zoomK: shown ? 1 : 0
        Behavior on zoomK { enabled: lc.saturn; SpringAnim { token: "spatialFast" } }
        scale: lc.saturn ? 0.4 + 0.6 * zoomK : 1
        MouseArea {
            anchors.fill: parent
            z: -1
            enabled: lc.saturn && passWrap.shown
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
            onEntered: lc.satHover("password", true)
            onExited: lc.satHover("password", false)
        }
        transform: Translate { y: lc.cfg.anim === "rise" ? (1 - lc.ent(3)) * 40 : 0 }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: lc.errText !== "" ? lc.errText : (lc.busyNow ? I18n.tr("Checking...") : "")
            color: lc.errText !== "" ? "#ff7b7b" : Qt.rgba(1, 1, 1, 0.6)
            font.family: Config.fontFamily; font.pixelSize: 12
        }
        LockCard {
            id: passBox
            y: 24
            width: parent.width; height: lc.stack ? 56 : 52; radius: lc.stack ? 28 : 26
            border.width: 1 + lc.pulse * 2 + lc.flash * 2
            border.color: lc.flash > 0.01 ? Qt.rgba(1, 0.48, 0.48, 0.4 + lc.flash * 0.6)
                : (lc.pulse > 0.01 ? Qt.rgba(lc.acc.r, lc.acc.g, lc.acc.b, 0.3 + lc.pulse * 0.7) : Qt.rgba(1, 1, 1, 0.18))
            Text { visible: !lc.stack; x: 20; anchors.verticalCenter: parent.verticalCenter; text: ""; font.family: lc.nf; font.pixelSize: 14; color: lc.acc }
            Text {
                x: lc.stack ? (parent.width - width) / 2 : 50; anchors.verticalCenter: parent.verticalCenter
                visible: lc.bufText.length === 0
                text: I18n.tr("Type your password...")
                color: Qt.rgba(1, 1, 1, 0.45); font.family: Config.fontFamily; font.pixelSize: 13
            }
            Text { visible: lc.stack; x: 26; y: 9; text: "Password"; font.family: Config.fontFamily; font.pixelSize: 9; color: Qt.rgba(1, 1, 1, 0.4) }
            Row {
                id: indRow
                readonly property int n: Math.min(lc.bufText.length, 24)
                readonly property real avail: passBox.width - (lc.stack ? 60 : 70)
                readonly property real nat: lc.shapesOn ? 24 : (lc.cfg.indicator === "bars" ? 12 : (lc.cfg.indicator === "stars" ? 12 : 9))
                readonly property real gap: lc.cfg.indicator === "bars" ? 4 : (lc.shapesOn ? 2 : 6)
                readonly property real fitT: n > 0 ? Math.min(1, (avail + gap) / (n * (nat + gap))) : 1
                property real fit: fitT
                Behavior on fit { SpringAnim { token: "spatialFast" } }
                property int hi: 10
                onNChanged: if (n > hi) hi = n
                x: lc.stack ? (passBox.width - width) / 2 : (lc.shapesOn ? 50 + Math.max(0, (passBox.width - 70 - width) / 2) : 50)
                Behavior on x { SpringAnim { token: "spatialFast" } }
                anchors.verticalCenter: parent.verticalCenter
                spacing: indRow.gap * indRow.fit
                visible: lc.cfg.indicator !== "hidden"
                Repeater {
                    model: Math.min(indRow.hi, 24)
                    Item {
                        id: ind
                        readonly property var shapeNames: ["flower", "cookie6", "squircle", "pill", "sunny", "clover4", "hexagon", "cookie9", "heart", "gem", "diamond", "pentagon", "verysunny", "arch", "cookie12", "triangle"]
                        readonly property string shapeName: shapeNames[(index * 5 + 2 + Math.floor(index / 3)) % shapeNames.length]
                        readonly property bool act: index === Math.min(lc.bufText.length, 24) - 1
                        readonly property bool on: index < lc.bufText.length
                        readonly property bool anim: lc.cfg.typeFx === "pop" || lc.shapesOn
                        property real k: on ? 1 : 0
                        Behavior on k { enabled: ind.anim; SpringAnim { token: "spatialDefault" } }
                        readonly property real rot: -70 * (1 - Math.min(1, ind.k))
                        visible: on || k > 0.01
                        width: indRow.nat * indRow.fit * Math.max(0, ind.anim ? ind.k : (ind.on ? 1 : 0))
                        height: lc.shapesOn ? 24 : 20
                        scale: ind.anim ? Math.max(0, ind.k) : 1
                        Rectangle {
                            visible: lc.cfg.indicator !== "stars" && !lc.shapesOn
                            anchors.centerIn: parent
                            width: (lc.cfg.indicator === "bars" ? 12 : 9) * indRow.fit
                            height: (lc.cfg.indicator === "bars" ? 4 : 9) * indRow.fit
                            radius: lc.cfg.indicator === "bars" ? 2 : 4.5
                            color: "white"
                        }
                        Text {
                            visible: lc.cfg.indicator === "stars" && !lc.shapesOn
                            anchors.centerIn: parent
                            anchors.verticalCenterOffset: 3
                            text: "*"; color: "white"; font.family: Config.fontFamily; font.pixelSize: Math.max(8, Math.round(22 * indRow.fit)); font.bold: true
                        }
                        ShapeBadge {
                            visible: lc.shapesOn
                            anchors.centerIn: parent
                            width: 24
                            height: 24
                            shape: ind.shapeName
                            fill: lc.acc
                            spin: ind.rot
                            scale: (ind.act ? 1 : 0.74) * indRow.fit
                            Behavior on scale { SpringAnim { token: "spatialFast" } }
                        }
                    }
                }
            }
            SequentialAnimation {
                id: shake
                NumberAnimation { target: passBox; property: "x"; to: -12; duration: 50 }
                NumberAnimation { target: passBox; property: "x"; to: 12; duration: 70 }
                NumberAnimation { target: passBox; property: "x"; to: -8; duration: 60 }
                NumberAnimation { target: passBox; property: "x"; to: 0; duration: 60 }
            }
            SequentialAnimation {
                id: pulseAnim
                NumberAnimation { target: lc; property: "pulse"; to: 1; duration: 70 }
                NumberAnimation { target: lc; property: "pulse"; to: 0; duration: 380; easing.type: Easing.OutCubic }
            }
            SequentialAnimation {
                id: flashAnim
                NumberAnimation { target: lc; property: "flash"; to: 1; duration: 80 }
                PauseAnimation { duration: 220 }
                NumberAnimation { target: lc; property: "flash"; to: 0; duration: 500; easing.type: Easing.OutCubic }
            }
            Connections {
                target: Lock
                function onErrorChanged() { if (!lc.preview && Lock.error !== "") lc.fxError() }
                function onBufferChanged() { if (!lc.preview && Lock.buffer.length > 0) lc.fxType() }
            }
        }
        LockDragHandle { anchors.fill: parent; host: lc; key: "password"; item: passWrap; centered: true }
    }

    Rectangle {
        id: mediaMini
        parent: stage
        readonly property var pl: Mpris.players.values[0]
        visible: lc.stack && opacity > 0.01
        opacity: lc.stack && lc.typingNow && pl && pl.trackTitle ? 1 : 0
        Behavior on opacity { SpringAnim { token: "effectsFast" } }
        x: (stage.width - width) / 2
        y: lc.stackY("password") + 90
        width: Math.min(260, miniTxt.implicitWidth + 36)
        height: 28
        radius: 14
        color: Qt.alpha(Config.s2, 0.94)
        Text {
            id: miniTxt
            anchors.centerIn: parent
            width: Math.min(implicitWidth, 224)
            elide: Text.ElideRight
            text: mediaMini.pl && mediaMini.pl.trackTitle ? "\uf001  " + mediaMini.pl.trackTitle : ""
            color: "white"
            font.family: Config.fontFamily
            font.pixelSize: 11
        }
    }

    MouseArea {
        parent: stage
        anchors.fill: parent
        enabled: lc.editing && !lc.phone
        visible: lc.editing && !lc.phone
        z: 2000
        property Item cur: null
        property string curKey: ""
        property string mode: "move"
        property real sx: 0
        property real sy: 0
        property real startX: 0
        property real startY: 0

        function cands() {
            const c = [ { k: "password", it: passWrap }, { k: "greeting", it: greet } ]
            for (let i = widgetRep.count - 1; i >= 0; i--) {
                const it = widgetRep.itemAt(i)
                if (it && it.visible) c.push({ k: it.modelData, it: it })
            }
            return c
        }
        function hit(px, py) {
            const c = cands()
            for (let i = 0; i < c.length; i++) {
                const it = c[i].it
                const cx = it.x + it.width / 2, cy = it.y + it.height / 2
                const R = it.height / 2 + 34
                const a = (lc.rotOf(c[i].k) - 90) * Math.PI / 180
                if (Math.hypot(px - (cx + R * Math.cos(a)), py - (cy + R * Math.sin(a))) <= 18)
                    return { c: c[i], mode: "rotate" }
            }
            for (let j = 0; j < c.length; j++) {
                const it = c[j].it
                const cx = it.x + it.width / 2, cy = it.y + it.height / 2
                const r = -lc.rotOf(c[j].k) * Math.PI / 180
                const dx = px - cx, dy = py - cy
                const lx = dx * Math.cos(r) - dy * Math.sin(r)
                const ly = dx * Math.sin(r) + dy * Math.cos(r)
                if (Math.abs(lx) <= it.width / 2 && Math.abs(ly) <= it.height / 2) return { c: c[j], mode: "move" }
            }
            return null
        }
        function finish() {
            if (cur) {
                if (mode === "rotate") {
                    Config.setLockRot(curKey, Math.round(lc.liveRot * 10) / 10)
                } else {
                    const centered = curKey === "greeting" || curKey === "password"
                    Config.setLockPos(curKey, (lc.liveX + (centered ? cur.width / 2 : 0)) / stage.width, lc.liveY / stage.height)
                }
            }
            lc.liveId = ""
            lc.liveRotId = ""
            cur = null
        }
        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        onPressed: mouse => {
            const h = hit(mouse.x, mouse.y)
            if (!h) return
            cur = h.c.it; curKey = h.c.k; mode = h.mode
            sx = mouse.x; sy = mouse.y
            if (mode === "rotate") {
                lc.liveRot = lc.rotOf(curKey)
                lc.liveRotId = curKey
            } else {
                startX = cur.x; startY = cur.y
                lc.liveX = startX; lc.liveY = startY
                lc.liveId = curKey
            }
        }
        onPositionChanged: mouse => {
            if (!pressed || !cur) return
            if (mode === "rotate") {
                const cx = cur.x + cur.width / 2, cy = cur.y + cur.height / 2
                let a = Math.atan2(mouse.y - cy, mouse.x - cx) * 180 / Math.PI + 90
                if (a > 180) a -= 360
                const snap = Math.round(a / 15) * 15
                if (Math.abs(a - snap) < 4) a = snap
                lc.liveRot = a
            } else {
                lc.liveX = Math.max(0, Math.min(stage.width - cur.width, startX + mouse.x - sx))
                lc.liveY = Math.max(0, Math.min(stage.height - cur.height, startY + mouse.y - sy))
            }
        }
        onReleased: finish()
        onCanceled: finish()
        onDoubleClicked: mouse => {
            const h = hit(mouse.x, mouse.y)
            if (h) Config.setLockRot(h.c.k, 0)
        }
    }
}
