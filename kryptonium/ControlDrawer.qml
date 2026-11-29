import Quickshell
import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Shapes

Item {
    id: dw
    required property var cp

    readonly property string nf: "JetBrainsMono Nerd Font"
    readonly property color card: Config.s3
    readonly property color cardHi: Config.s4
    readonly property var tabs: [
        { icon: "\uf252", label: I18n.tr("Timer") },
        { icon: "\uf017", label: I18n.tr("Stopwatch") },
        { icon: "\uf0f4", label: I18n.tr("Pomodoro") },
        { icon: "\uf249", label: I18n.tr("Notes") },
        { icon: "\uf0e7", label: I18n.tr("Actions") }
    ]
    property int tab: 0
    property real now: Date.now()

    property real tTotal: 300
    property bool tRunning: false
    property real tEnd: 0
    property real tLeft: 300
    readonly property real tRemain: tRunning ? Math.max(0, (tEnd - now) / 1000) : tLeft

    property bool sRunning: false
    property real sStart: 0
    property real sBase: 0
    property var laps: []
    readonly property real sElapsed: sBase + (sRunning ? now - sStart : 0)

    property int pPhase: 0
    property int pDone: 0
    property int focusMin: 25
    property bool pRunning: false
    property real pEnd: 0
    property real pLeft: 25 * 60
    readonly property real pTotal: (pPhase === 0 ? focusMin : (pPhase === 1 ? 5 : 15)) * 60
    readonly property real pRemain: pRunning ? Math.max(0, (pEnd - now) / 1000) : pLeft
    readonly property var phaseNames: ["Focus", "Short break", "Long break"]

    Timer {
        interval: dw.cp.panelOpen ? 60 : 500
        running: dw.tRunning || dw.sRunning || dw.pRunning
        repeat: true
        onTriggered: {
            dw.now = Date.now()
            if (dw.tRunning && dw.now >= dw.tEnd) dw.timerDone()
            if (dw.pRunning && dw.now >= dw.pEnd) dw.pomoDone()
        }
    }

    function fmt(sec) {
        const s = Math.max(0, Math.ceil(sec))
        return String(Math.floor(s / 60)).padStart(2, "0") + ":" + String(s % 60).padStart(2, "0")
    }
    function fmtMs(ms) {
        const t = Math.max(0, Math.floor(ms))
        const m = Math.floor(t / 60000)
        const s = Math.floor((t % 60000) / 1000)
        const c = Math.floor((t % 1000) / 10)
        return String(m).padStart(2, "0") + ":" + String(s).padStart(2, "0") + "." + String(c).padStart(2, "0")
    }
    function notify(title, body) {
        Quickshell.execDetached(["notify-send", "-a", "Kryptonium", title, body])
    }

    function timerToggle() {
        if (tRunning) {
            tLeft = Math.max(0, (tEnd - Date.now()) / 1000)
            tRunning = false
        } else {
            if (tLeft <= 0) tLeft = tTotal
            now = Date.now()
            tEnd = now + tLeft * 1000
            tRunning = true
        }
    }
    function timerReset() {
        tRunning = false
        tLeft = tTotal
    }
    function timerSet(sec) {
        tTotal = Math.max(60, Math.min(5940, sec))
        tRunning = false
        tLeft = tTotal
    }
    function timerDone() {
        tRunning = false
        tLeft = 0
        notify(I18n.tr("Timer finished"), fmt(tTotal))
    }

    function swToggle() {
        if (sRunning) {
            sBase += Date.now() - sStart
            sRunning = false
        } else {
            now = Date.now()
            sStart = now
            sRunning = true
        }
    }
    function swLap() {
        if (!sRunning && sElapsed === 0) return
        const l = laps.slice()
        l.unshift(sElapsed)
        laps = l.slice(0, 20)
    }
    function swReset() {
        sRunning = false
        sBase = 0
        laps = []
    }

    function pomoToggle() {
        if (pRunning) {
            pLeft = Math.max(0, (pEnd - Date.now()) / 1000)
            pRunning = false
        } else {
            now = Date.now()
            pEnd = now + pLeft * 1000
            pRunning = true
        }
    }
    function pomoSetPhase(ph) {
        pRunning = false
        pPhase = ph
        pLeft = pTotal
    }
    function pomoNext() {
        let ph
        if (pPhase === 0) {
            pDone += 1
            ph = (pDone % 4 === 0) ? 2 : 1
        } else {
            ph = 0
        }
        pomoSetPhase(ph)
    }
    function pomoDone() {
        const was = pPhase
        pomoNext()
        notify(was === 0 ? I18n.tr("Focus session done") : I18n.tr("Break over"), was === 0 ? "Time for a break" : "Back to focus")
    }
    function pomoFocus(m) {
        focusMin = m
        if (pPhase === 0) pomoSetPhase(0)
    }

    Rectangle {
        DepthSheen {}
        id: rail
        width: 62
        height: parent.height
        radius: 20
        color: Config.s2

        Rectangle {
            x: 6
            width: rail.width - 12
            height: 50
            radius: 16
            y: 6 + dw.tab * 56
            color: Qt.alpha(Config.accent, 0.28)
            border.width: 1
            border.color: Qt.alpha(Config.accent, 0.55)
            Behavior on y { SpringAnim { token: "spatialFast" } }
        }

        Column {
            x: 6
            y: 6
            spacing: 6
            Repeater {
                model: dw.tabs
                Item {
                    id: rt
                    required property var modelData
                    required property int index
                    width: rail.width - 12
                    height: 50
                    readonly property bool sel: dw.tab === index
                    Column {
                        anchors.centerIn: parent
                        spacing: 3
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: rt.modelData.icon
                            font.family: dw.nf
                            font.pixelSize: 16
                            color: rt.sel ? Config.accent : (rtMa.containsMouse ? "white" : "#8f8f8f")
                            Behavior on color { ColorAnimation { duration: Config.ms(140) } }
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: rt.modelData.label
                            font.family: Config.fontFamily
                            font.pixelSize: 8
                            color: rt.sel ? "white" : "#7a7a7a"
                        }
                    }
                    MouseArea { id: rtMa; anchors.fill: parent; hoverEnabled: true; onClicked: dw.tab = rt.index }
                }
            }
        }

        Column {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 8
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6
            Repeater {
                model: [
                    { icon: "\uf013", act: "settings" },
                    { icon: "⏻", act: "session" }
                ]
                Rectangle {
                    id: rb
                    required property var modelData
                    width: 38
                    height: 38
                    radius: 19
                    color: rbMa.containsMouse ? dw.cardHi : "transparent"
                    Text { anchors.centerIn: parent; text: rb.modelData.icon; font.family: dw.nf; font.pixelSize: 14; color: "#c8c8c8" }
                    MouseArea {
                        id: rbMa
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: rb.modelData.act === "settings" ? dw.cp.settingsRequested() : (dw.cp.currentTab = "session")
                    }
                }
            }
        }
    }

    Item {
        id: content
        anchors.left: rail.right
        anchors.leftMargin: 14
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom

        Item {
            id: timeTabs
            anchors.fill: parent
            visible: dw.tab <= 2

            readonly property real frac: dw.tab === 0 ? (dw.tTotal > 0 ? dw.tRemain / dw.tTotal : 0)
                : dw.tab === 1 ? ((dw.sElapsed % 60000) / 60000)
                : (dw.pTotal > 0 ? dw.pRemain / dw.pTotal : 0)
            readonly property color tone: dw.tab === 2 ? (dw.pPhase === 0 ? Config.accent : "#7be0a4") : Config.accent
            property real shown: frac
            Behavior on shown { enabled: dw.tab !== 1; SpringAnim { token: "spatialDefault" } }

            Shape {
                id: ring
                anchors.horizontalCenter: parent.horizontalCenter
                y: 8
                width: 230
                height: 230
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: Config.s4
                    strokeWidth: 12
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: 115; centerY: 115; radiusX: 104; radiusY: 104; startAngle: -90; sweepAngle: 359.9 }
                }
                ShapePath {
                    strokeColor: timeTabs.tone
                    strokeWidth: 12
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: 115; centerY: 115; radiusX: 104; radiusY: 104; startAngle: -90; sweepAngle: Math.max(0.5, 359.9 * (dw.tab === 1 ? timeTabs.frac : timeTabs.shown)) }
                }
                Column {
                    anchors.centerIn: parent
                    spacing: 4
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: dw.tab === 0 ? dw.fmt(dw.tRemain) : dw.tab === 1 ? dw.fmtMs(dw.sElapsed) : dw.fmt(dw.pRemain)
                        color: "white"
                        font.family: Config.fontFamily
                        font.pixelSize: dw.tab === 1 ? 34 : 44
                        font.bold: true
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: dw.tab === 0 ? (dw.tRunning ? I18n.tr("Running") : (dw.tRemain <= 0 ? I18n.tr("Done") : I18n.tr("Ready")))
                            : dw.tab === 1 ? (dw.sRunning ? I18n.tr("Running") : I18n.tr("Stopped"))
                            : I18n.tr(dw.phaseNames[dw.pPhase]) + "  ·  " + dw.pDone + I18n.tr(" done")
                        color: "#a0a0a0"
                        font.family: Config.fontFamily
                        font.pixelSize: 12
                    }
                }
            }

            Column {
                anchors.top: ring.bottom
                anchors.topMargin: 14
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: 12

                Flow {
                    visible: dw.tab === 0
                    width: parent.width
                    spacing: 8
                    Repeater {
                        model: [60, 300, 600, 900, 1800, 3600]
                        Rectangle {
                            id: pc
                            required property int modelData
                            readonly property bool sel: Math.round(dw.tTotal) === modelData
                            width: 54
                            height: 30
                            radius: 15
                            color: sel ? Config.accent : (pcMa.containsMouse ? dw.cardHi : dw.card)
                            Behavior on color { ColorAnimation { duration: Config.ms(120) } }
                            Text { anchors.centerIn: parent; text: (pc.modelData / 60) + "m"; color: pc.sel ? Config.s2 : "white"; font.family: Config.fontFamily; font.pixelSize: 12; font.bold: pc.sel }
                            MouseArea { id: pcMa; anchors.fill: parent; hoverEnabled: true; onClicked: dw.timerSet(pc.modelData) }
                        }
                    }
                }

                Row {
                    visible: dw.tab === 0
                    spacing: 8
                    anchors.horizontalCenter: parent.horizontalCenter
                    Repeater {
                        model: [-5, -1, 1, 5]
                        Rectangle {
                            id: ac
                            required property int modelData
                            width: 56
                            height: 30
                            radius: 15
                            color: acMa.containsMouse ? dw.cardHi : dw.card
                            Text { anchors.centerIn: parent; text: (ac.modelData > 0 ? "+" : "") + ac.modelData + "m"; color: "white"; font.family: Config.fontFamily; font.pixelSize: 12 }
                            MouseArea { id: acMa; anchors.fill: parent; hoverEnabled: true; onClicked: dw.timerSet(dw.tTotal + ac.modelData * 60) }
                        }
                    }
                }

                Flow {
                    visible: dw.tab === 2
                    width: parent.width
                    spacing: 8
                    Repeater {
                        model: [15, 25, 30, 45, 50]
                        Rectangle {
                            id: fc
                            required property int modelData
                            readonly property bool sel: dw.focusMin === modelData
                            width: 54
                            height: 30
                            radius: 15
                            color: sel ? Config.accent : (fcMa.containsMouse ? dw.cardHi : dw.card)
                            Behavior on color { ColorAnimation { duration: Config.ms(120) } }
                            Text { anchors.centerIn: parent; text: fc.modelData + "m"; color: fc.sel ? Config.s2 : "white"; font.family: Config.fontFamily; font.pixelSize: 12; font.bold: fc.sel }
                            MouseArea { id: fcMa; anchors.fill: parent; hoverEnabled: true; onClicked: dw.pomoFocus(fc.modelData) }
                        }
                    }
                }

                Row {
                    spacing: 10
                    anchors.horizontalCenter: parent.horizontalCenter
                    Repeater {
                        model: {
                            if (dw.tab === 0) return [{ a: "reset", t: I18n.tr("Reset") }, { a: "go", t: "" }]
                            if (dw.tab === 1) return [{ a: "lap", t: I18n.tr("Lap") }, { a: "go", t: "" }, { a: "reset", t: I18n.tr("Reset") }]
                            return [{ a: "reset", t: I18n.tr("Reset") }, { a: "go", t: "" }, { a: "skip", t: I18n.tr("Skip") }]
                        }
                        Rectangle {
                            id: cb
                            required property var modelData
                            readonly property bool go: modelData.a === "go"
                            readonly property bool running: dw.tab === 0 ? dw.tRunning : dw.tab === 1 ? dw.sRunning : dw.pRunning
                            width: go ? 110 : 76
                            height: 42
                            radius: 21
                            color: go ? Config.accent : (cbMa.containsMouse ? dw.cardHi : dw.card)
                            scale: cbMa.pressed ? 0.94 : 1
                            Behavior on color { ColorAnimation { duration: Config.ms(120) } }
                            Behavior on scale { SpringAnim { token: "ctlTile" } }
                            Text {
                                anchors.centerIn: parent
                                text: cb.go ? (cb.running ? I18n.tr("Pause") : I18n.tr("Start")) : cb.modelData.t
                                color: cb.go ? Config.s2 : "white"
                                font.family: Config.fontFamily
                                font.pixelSize: 13
                                font.bold: true
                            }
                            MouseArea {
                                id: cbMa
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: {
                                    const a = cb.modelData.a
                                    if (dw.tab === 0) { if (a === "go") dw.timerToggle(); else dw.timerReset() }
                                    else if (dw.tab === 1) { if (a === "go") dw.swToggle(); else if (a === "lap") dw.swLap(); else dw.swReset() }
                                    else { if (a === "go") dw.pomoToggle(); else if (a === "skip") dw.pomoNext(); else dw.pomoSetPhase(dw.pPhase) }
                                }
                            }
                        }
                    }
                }

                ListView {
                    visible: dw.tab === 1
                    width: parent.width
                    height: Math.max(0, content.height - ring.height - 150)
                    clip: true
                    spacing: 4
                    model: dw.laps
                    delegate: Rectangle {
                        id: lr
                        required property real modelData
                        required property int index
                        width: ListView.view.width
                        height: 30
                        radius: 10
                        color: dw.card
                        Text { x: 12; anchors.verticalCenter: parent.verticalCenter; text: I18n.tr("Lap ") + (dw.laps.length - lr.index); color: "#a0a0a0"; font.family: Config.fontFamily; font.pixelSize: 12 }
                        Text { anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; text: dw.fmtMs(lr.modelData); color: "white"; font.family: Config.fontFamily; font.pixelSize: 12 }
                    }
                }
            }
        }

        Rectangle {
            visible: dw.tab === 3
            anchors.fill: parent
            radius: 18
            color: dw.card

            ScrollView {
                anchors.fill: parent
                anchors.margins: 6
                TextArea {
                    text: Config.notes
                    placeholderText: I18n.tr("Write something down...")
                    placeholderTextColor: "#5a5a5a"
                    color: "white"
                    font.family: Config.fontFamily
                    font.pixelSize: 14
                    wrapMode: TextEdit.Wrap
                    selectByMouse: true
                    background: null
                    onTextChanged: if (text !== Config.notes) Config.setNotes(text)
                }
            }
        }

        GridLayout {
            visible: dw.tab === 4
            anchors.fill: parent
            columns: 2
            rowSpacing: 10
            columnSpacing: 10

            Repeater {
                model: [
                    { key: "lock", icon: "\uf023", label: I18n.tr("Lock") },
                    { key: "shot", icon: "\uf030", label: I18n.tr("Screenshot") },
                    { key: "clip", icon: "\uf0ea", label: I18n.tr("Clipboard") },
                    { key: "night", icon: "\uf186", label: I18n.tr("Night light") },
                    { key: "awake", icon: "\uf0f4", label: I18n.tr("Keep awake") },
                    { key: "dnd", icon: "\uf1f6", label: I18n.tr("Do not disturb") },
                    { key: "mute", icon: "\uf026", label: I18n.tr("Mute sound") },
                    { key: "settings", icon: "\uf013", label: I18n.tr("Settings") }
                ]
                Rectangle {
                    id: qa
                    required property var modelData
                    readonly property bool lit: {
                        switch (modelData.key) {
                        case "night": return Tools.nightOn
                        case "awake": return Tools.keepAwake
                        case "dnd": return Notifs.dnd
                        case "mute": return !!(Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio && Pipewire.defaultAudioSink.audio.muted)
                        default: return false
                        }
                    }
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.maximumHeight: 84
                    radius: 18
                    color: lit ? Qt.alpha(Config.accent, 0.26) : (qaMa.containsMouse ? dw.cardHi : dw.card)
                    border.width: 1
                    border.color: lit ? Qt.alpha(Config.accent, 0.5) : "transparent"
                    scale: qaMa.pressed ? 0.95 : 1
                    Behavior on color { ColorAnimation { duration: Config.ms(140) } }
                    Behavior on scale { SpringAnim { token: "ctlTile" } }
                    Column {
                        anchors.centerIn: parent
                        spacing: 6
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: qa.modelData.icon; font.family: dw.nf; font.pixelSize: 20; color: qa.lit ? Config.accent : "#c0c0c0" }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: qa.modelData.label; font.family: Config.fontFamily; font.pixelSize: 11; color: "white" }
                    }
                    MouseArea {
                        id: qaMa
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            switch (qa.modelData.key) {
                            case "lock": Compositor.lock(); dw.cp.closeRequested(); break
                            case "shot": dw.cp.closeRequested(); shotDelay.restart(); break
                            case "clip": dw.cp.closeRequested(); Tools.toggleClip(); break
                            case "night": Tools.setNight(!Tools.nightOn); break
                            case "awake": Tools.setAwake(!Tools.keepAwake); break
                            case "dnd": Notifs.setDnd(!Notifs.dnd); break
                            case "mute":
                                if (Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio)
                                    Pipewire.defaultAudioSink.audio.muted = !Pipewire.defaultAudioSink.audio.muted
                                break
                            default: dw.cp.settingsRequested()
                            }
                        }
                    }
                }
            }
        }
    }

    Timer { id: shotDelay; interval: 350; onTriggered: Tools.shot(false) }
}
