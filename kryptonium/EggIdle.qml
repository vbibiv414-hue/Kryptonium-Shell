import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Scope {
    id: root
    property bool up: false
    property bool talking: false
    property bool walking: false
    property real mouth: 0
    property bool blink: false
    property real cx: 0
    property real cy: 0
    property string line: ""
    property var gw: ({ x: 0, y: 0, w: 0, h: 0 })
    property bool hit: false
    property real goo: 0
    property bool held: false
    property bool probing: false
    property bool asking: false
    property bool partial: false
    property int askWs: 0
    property var cover: []
    property var cand: null
    readonly property bool busy: walking || goo > 0 || held || probing || asking
    readonly property var wl: Config.desktopWidgets[scr ? scr.name : ""] ?? []
    readonly property var scr: Config.primary
    readonly property real sw: scr ? scr.width : 1920
    readonly property real sh: scr ? scr.height : 1080
    readonly property bool canPoll: Compositor.name === "hyprland" || Compositor.name === "mango"
    readonly property var lines: [
        I18n.tr("We are Kryptonium."),
        I18n.tr("Nice shell you got there."),
        I18n.tr("Don't forget to drink water."),
        I18n.tr("I'm not a penguin. Don't ask."),
        I18n.tr("Still there? I'm watching."),
        I18n.tr("Go touch grass."),
        I18n.tr("Hello!"),
        I18n.tr("Hungry for widgets."),
        "sudo"
    ]
    readonly property var feast: [
        I18n.tr("Delicious widget."),
        I18n.tr("This one's mine now."),
        I18n.tr("Mmm, pixels.")
    ]

    readonly property var drags: [
        I18n.tr("Where are you taking me?"),
        I18n.tr("Hey, where are we going?"),
        I18n.tr("Put me down!")
    ]

    function pick() { return lines[Math.floor(Math.random() * lines.length)] }
    function say(t) {
        asking = false
        line = t
        talking = true
        talkEnd.interval = Math.max(2600, Math.min(22000, t.length * 70))
        talkEnd.restart()
    }
    function spawn() {
        pet.x = 40 + Math.random() * (sw - 200)
        pet.y = sh - 190
        up = true
        say(lines[0])
        life.restart()
        walkT.restart()
    }
    function bye() {
        up = false
        walking = false
        talking = false
        hit = false
        partial = false
        asking = false
        probing = false
        goo = 0
        line = ""
        walkAnim.stop()
        gooAnim.stop()
    }
    function go() {
        if (busy) return
        const ws = wl
        let nx = 40 + Math.random() * (sw - 200)
        let ny = sh * 0.28 + Math.random() * (sh * 0.72 - 210)
        hit = false
        if (ws.length > 0 && geoCmd.length > 0 && Math.random() < 0.65) {
            cand = ws[Math.floor(Math.random() * ws.length)]
            probing = true
            geoProc.running = true
            return
        }
        walkX.to = nx
        walkY.to = ny
        walkX.duration = Math.max(900, Math.hypot(nx - pet.x, ny - pet.y) * 14)
        walkY.duration = walkX.duration
        walking = true
        walkAnim.start()
    }
    function infect() {
        say(feast[Math.floor(Math.random() * feast.length)])
        gooAnim.restart()
    }

    readonly property var geoCmd: Compositor.name === "hyprland" ? ["hyprctl", "clients", "-j"]
        : Compositor.name === "niri" ? ["sh", "-c", "printf '{\"ws\":'; niri msg --json workspaces; printf ',\"w\":'; niri msg --json windows; printf '}'"]
        : Compositor.name === "mango" ? ["mmsg", "get", "all-clients"] : []

    function rectsOf(text) {
        const d = JSON.parse(text)
        const out = scr.name, ox = scr.x, oy = scr.y
        const full = { x: 0, y: 0, w: sw, h: sh }
        const r = []
        if (Compositor.name === "hyprland") {
            for (const c of d) {
                if (!c.mapped || c.hidden || !c.workspace || !Compositor.wsActive(out, c.workspace.id)) continue
                r.push({ x: c.at[0] - ox, y: c.at[1] - oy, w: c.size[0], h: c.size[1] })
            }
        } else if (Compositor.name === "niri") {
            const act = {}
            for (const w of d.ws) if (w.output === out && w.is_active) act[w.id] = true
            for (const w of d.w) {
                if (!act[w.workspace_id]) continue
                const l = w.layout || {}
                const p = l.tile_pos_in_workspace_view
                if (p && l.tile_size) r.push({ x: p[0], y: p[1], w: l.tile_size[0], h: l.tile_size[1] })
                else if (w.is_floating) r.push(full)
            }
        } else {
            for (const c of (Array.isArray(d) ? d : (d.clients || []))) {
                if (c.monitor !== out || c.is_minimized || !(c.tags || []).some(t => Compositor.wsActive(out, t))) continue
                const g = c.geometry || c
                if (g.width === undefined) { r.push(full); continue }
                let x = g.x, y = g.y
                if ((ox || oy) && x >= ox && y >= oy) { x -= ox; y -= oy }
                r.push({ x: x, y: y, w: g.width, h: g.height })
            }
        }
        return r
    }

    function plan(text) {
        probing = false
        let cov
        try { cov = rectsOf(text) } catch (e) { return }
        const w = cand
        if (!w) return
        const N = 16, M = 10
        const free = []
        for (let i = 0; i < N; i++) for (let j = 0; j < M; j++) {
            const px = w.x + (i + 0.5) * w.width / N, py = w.y + (j + 0.5) * w.height / M
            if (!cov.some(c => px >= c.x && px < c.x + c.w && py >= c.y && py < c.y + c.h)) free.push(px)
        }
        if (free.length === 0) { askMove(false); return }
        cover = cov
        partial = free.length < N * M
        gw = { x: w.x, y: w.y, w: w.width, h: w.height }
        hit = true
        const nx = Math.max(0, Math.min(sw - 96, free[Math.floor(Math.random() * free.length)] - 48))
        const ny = w.y >= 92 ? w.y - 92 : w.y + 8
        walkX.to = nx
        walkY.to = ny
        walkX.duration = Math.max(900, Math.hypot(nx - pet.x, ny - pet.y) * 14)
        walkY.duration = walkX.duration
        walking = true
        walkAnim.start()
    }

    function askMove(part) {
        const out = scr.name
        let n = 0
        for (let i = 1; i <= Compositor.wsCount(out) && !n; i++)
            if (!Compositor.wsActive(out, i) && !Compositor.wsOccupied(out, i)) n = i
        if (!n) { say(I18n.tr("No empty workspace for my meal.")); return }
        askWs = n
        line = part ? I18n.tr("The rest of that widget is hidden. Move to an empty workspace so I can eat it?")
                    : I18n.tr("That widget is covered. Move to an empty workspace so I can eat it?")
        talking = true
        asking = true
        talkEnd.interval = 25000
        talkEnd.restart()
        life.restart()
    }

    function answer(yes) {
        if (!yes) { say(I18n.tr("Fine. I'll starve.")); return }
        asking = false
        talkEnd.stop()
        talking = false
        line = ""
        Compositor.focusWorkspace(askWs, scr.name)
        recheck.restart()
    }

    Timer { id: recheck; interval: 700; onTriggered: { root.probing = true; geoProc.running = true } }

    Process {
        id: geoProc
        command: root.geoCmd
        stdout: StdioCollector { onStreamFinished: root.plan(text) }
        onExited: code => { if (code !== 0) root.probing = false }
    }

    IpcHandler {
        target: "tux"
        function spawn(): void { if (!root.up) root.spawn() }
    }

    IdleMonitor {
        timeout: 15
        respectInhibitors: false
        enabled: Config.styleCfg.tuxsleep !== false
        onIsIdleChanged: {
            if (!isIdle || root.up) return
            root.spawn()
            if (!Eggs.has("sleep")) Quickshell.execDetached([Quickshell.env("HOME") + "/.local/share/kryptonium/eggs.py", "sleep"])
        }
    }

    Timer { id: life; interval: 75000; onTriggered: root.bye() }
    Timer { id: talkEnd; onTriggered: { root.talking = false; root.asking = false; root.line = ""; root.mouth = 0 } }
    Timer {
        id: sayT
        interval: 9000 + Math.random() * 9000
        running: root.up
        repeat: true
        onTriggered: { interval = 9000 + Math.random() * 12000; if (!root.talking) root.say(root.pick()) }
    }
    Timer {
        id: walkT
        interval: 3000 + Math.random() * 3000
        running: root.up && !root.busy
        onTriggered: { interval = 3000 + Math.random() * 5000; root.go() }
    }
    Timer { interval: 3600; running: root.up; repeat: true; onTriggered: { root.blink = true; blinkOff.restart() } }
    Timer { id: blinkOff; interval: 120; onTriggered: root.blink = false }
    Timer { interval: 100; running: root.up && root.canPoll; repeat: true; onTriggered: if (!cur.running) cur.running = true }
    Timer {
        interval: 2200
        running: root.up && !root.canPoll
        repeat: true
        onTriggered: { root.cx = Math.random() * root.sw; root.cy = Math.random() * root.sh }
    }
    Process {
        id: cur
        command: Compositor.name === "mango" ? ["mmsg", "get", "cursorpos"] : ["hyprctl", "cursorpos"]
        stdout: StdioCollector {
            onStreamFinished: {
                const t = text.trim()
                const mx = t.match(/"?\bx\b"?\s*[:=]\s*(-?\d+(?:\.\d+)?)/)
                const my = t.match(/"?\by\b"?\s*[:=]\s*(-?\d+(?:\.\d+)?)/)
                if (mx && my) { root.cx = Number(mx[1]); root.cy = Number(my[1]); return }
                const m = t.split(/\s*,\s*/)
                if (m.length === 2 && !isNaN(Number(m[0]))) { root.cx = Number(m[0]); root.cy = Number(m[1]) }
            }
        }
    }

    PanelWindow {
        screen: root.scr
        visible: root.up || pet.opacity > 0.01
        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        mask: Region {
            item: grab
            Region {
                x: pet.x + bubble.x
                y: pet.y + bubble.y
                width: root.asking ? bubble.width : 0
                height: root.asking ? bubble.height : 0
            }
        }
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "kryptonium-tux"

        Item {
            id: grab
            x: pet.x - 24
            y: pet.y - 24
            width: 144
            height: 148
        }

        ParallelAnimation {
            id: walkAnim
            NumberAnimation { id: walkX; target: pet; property: "x"; easing.type: Easing.InOutSine }
            NumberAnimation { id: walkY; target: pet; property: "y"; easing.type: Easing.InOutSine }
            onFinished: { root.walking = false; if (root.hit) root.infect() }
        }
        SequentialAnimation {
            id: gooAnim
            NumberAnimation { target: root; property: "goo"; from: 0; to: 1; duration: 1300; easing.type: Easing.OutCubic }
            PauseAnimation { duration: 1700 }
            NumberAnimation { target: root; property: "goo"; to: 0; duration: 1000; easing.type: Easing.InCubic }
            onFinished: { root.hit = false; if (root.partial) { root.partial = false; root.askMove(true) } }
        }

        Item {
            visible: root.goo > 0.001
            x: root.gw.x
            y: root.gw.y
            width: root.gw.w
            height: root.gw.h
            Canvas {
                anchors.fill: parent
                property real g: root.goo
                onGChanged: requestPaint()
                onPaint: {
                    const c = getContext("2d")
                    c.reset()
                    const w = width, h = height, r = 14
                    c.beginPath()
                    c.moveTo(r, 0)
                    c.arcTo(w, 0, w, h, r)
                    c.arcTo(w, h, 0, h, r)
                    c.arcTo(0, h, 0, 0, r)
                    c.arcTo(0, 0, w, 0, r)
                    c.closePath()
                    c.clip()
                    const n = Math.max(4, Math.round(w / 26))
                    const ys = []
                    for (let i = 0; i <= n; i++) {
                        const f = (Math.sin(i * 2.7 + 1) + 1) / 2
                        ys.push((h + 36) * Math.max(0, Math.min(1, g * 1.6 - 0.6 * (1 - f))))
                    }
                    c.fillStyle = "#141416"
                    c.beginPath()
                    c.moveTo(0, 0)
                    c.lineTo(w, 0)
                    c.lineTo(w, ys[n])
                    for (let i = n; i > 0; i--)
                        c.quadraticCurveTo(w * i / n, ys[i], w * (i - 0.5) / n, (ys[i] + ys[i - 1]) / 2)
                    c.lineTo(0, ys[0])
                    c.closePath()
                    c.fill()
                    c.globalCompositeOperation = "destination-out"
                    for (const r of root.cover) c.fillRect(r.x - root.gw.x, r.y - root.gw.y, r.w, r.h)
                }
            }
        }
        NumberAnimation {
            target: pet
            property: "phase"
            from: 0
            to: Math.PI * 2
            duration: 640
            loops: Animation.Infinite
            running: root.walking || pet.amp > 0.01
        }
        SequentialAnimation {
            running: root.talking
            loops: Animation.Infinite
            NumberAnimation { target: root; property: "mouth"; to: 1; duration: 140; easing.type: Easing.InOutSine }
            NumberAnimation { target: root; property: "mouth"; to: 0.12; duration: 160; easing.type: Easing.InOutSine }
        }

        Item {
            id: pet
            width: 96
            height: 100
            transformOrigin: Item.Bottom
            opacity: root.up ? 1 : 0
            scale: root.up ? 1 : 0.5
            Behavior on opacity { NumberAnimation { duration: 240 } }
            Behavior on scale { NumberAnimation { duration: 400; easing.type: Easing.OutBack } }

            property real phase: 0
            property real amp: root.walking ? 1 : 0
            Behavior on amp { NumberAnimation { duration: 300; easing.type: Easing.InOutQuad } }
            readonly property real hop: Math.abs(Math.sin(phase)) * amp
            readonly property bool happy: root.talking || hov.hovered || ma.drag.active
            readonly property real dx: root.cx - ((root.scr ? root.scr.x : 0) + x + 48)
            readonly property real dy: root.cy - ((root.scr ? root.scr.y : 0) + y + 44)
            readonly property real dl: Math.max(1, Math.hypot(dx, dy))
            readonly property real kk: Math.min(1, dl / 160)
            readonly property real ux: dx / dl * kk
            readonly property real uy: dy / dl * kk

            property real hp: happy ? 1 : 0
            property real bl: root.blink ? 1 : 0
            property real sx: ux * 11
            property real sy: uy * 8
            property real tl: ux * 12
            Behavior on hp { NumberAnimation { duration: 240; easing.type: Easing.InOutQuad } }
            Behavior on bl { NumberAnimation { duration: 70 } }
            Behavior on sx { SpringAnimation { spring: 5; damping: 0.42 } }
            Behavior on sy { SpringAnimation { spring: 5; damping: 0.42 } }
            Behavior on tl { SpringAnimation { spring: 4; damping: 0.4 } }
            readonly property real eh: (28 - 12 * hp) * (1 - 0.9 * bl)
            readonly property real ew: 14 + 4 * hp - Math.abs(sx) / 11 * 2.5

            Rectangle {
                x: 12 + pet.hop * 6
                y: 90
                width: 72 - pet.hop * 12
                height: 9
                radius: 5
                color: "black"
                opacity: 0.2 - pet.hop * 0.08
            }

            Item {
                id: blob
                width: 96
                height: 96
                y: -pet.hop * 14
                transform: Scale {
                    origin.x: 48
                    origin.y: 96
                    xScale: 1 + (1 - pet.hop) * pet.amp * 0.07 + root.mouth * 0.02
                    yScale: 1 - (1 - pet.hop) * pet.amp * 0.07 - root.mouth * 0.02
                }
                rotation: pet.amp * Math.sin(pet.phase) * 4

                Rectangle {
                    anchors.fill: parent
                    radius: 48
                    color: "#141416"
                    border.width: 1
                    border.color: "#26262a"
                }

                Item {
                    x: pet.sx
                    y: pet.sy
                    width: 96
                    height: 96

                    Repeater {
                        model: [35, 63]
                        Item {
                            required property int modelData
                            x: modelData - width / 2
                            y: 42 - height / 2
                            width: pet.ew
                            height: pet.eh
                            rotation: pet.tl
                            clip: true
                            Rectangle {
                                anchors.fill: parent
                                radius: width / 2
                                color: "#f4f4f6"
                            }
                            Rectangle {
                                x: -4
                                y: (parent.height + 2) - pet.hp * (parent.height - 4)
                                width: parent.width + 8
                                height: parent.width + 8
                                radius: width / 2
                                color: "#141416"
                            }
                        }
                    }

                    Rectangle {
                        x: 48 - width / 2
                        y: 62
                        width: 12 + root.mouth * 4
                        height: 3 + root.mouth * 11
                        radius: height / 2
                        color: "#f4f4f6"
                        opacity: root.talking ? 1 : 0
                        visible: opacity > 0.01
                        Behavior on opacity { NumberAnimation { duration: 140 } }
                    }
                }
            }

            Repeater {
                model: 4
                Text {
                    id: ht
                    required property int index
                    text: "♥"
                    color: "#ff5f8f"
                    font.pixelSize: 13 + index * 2
                    x: 20 + index * 15
                    y: 6
                    opacity: 0
                    SequentialAnimation {
                        running: hov.hovered
                        loops: Animation.Infinite
                        onRunningChanged: if (!running) ht.opacity = 0
                        PauseAnimation { duration: ht.index * 280 }
                        ParallelAnimation {
                            NumberAnimation { target: ht; property: "y"; from: 8; to: -38; duration: 1200; easing.type: Easing.OutQuad }
                            SequentialAnimation {
                                NumberAnimation { target: ht; property: "opacity"; to: 1; duration: 160 }
                                PauseAnimation { duration: 600 }
                                NumberAnimation { target: ht; property: "opacity"; to: 0; duration: 440 }
                            }
                        }
                    }
                }
            }

            Rectangle {
                id: bubble
                z: 5
                visible: root.line !== ""
                width: Math.max(root.asking ? 160 : 0, Math.min(236, bt.implicitWidth + 28))
                height: bt.implicitHeight + 20 + (root.asking ? 38 : 0)
                x: Math.max(8 - pet.x, Math.min(root.sw - pet.x - width - 8, (pet.width - width) / 2))
                y: -height - 12
                radius: Config.radius
                color: Qt.rgba(0.09, 0.09, 0.11, 0.94)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.14)
                Rectangle { x: Math.max(10, Math.min(parent.width - 22, pet.width / 2 - parent.x - 6)); y: parent.height - 6; width: 12; height: 12; rotation: 45; color: parent.color }
                Text {
                    id: bt
                    x: (parent.width - width) / 2
                    y: 10
                    width: Math.min(208, implicitWidth)
                    text: root.line
                    wrapMode: Text.WordWrap
                    maximumLineCount: 9
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignHCenter
                    color: "white"
                    font.pixelSize: 13
                    font.family: Config.fontFamily
                }
                Row {
                    visible: root.asking
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 8
                    spacing: 8
                    Repeater {
                        model: [true, false]
                        Rectangle {
                            required property bool modelData
                            width: 64
                            height: 24
                            radius: 12
                            color: modelData ? Config.accent : Qt.rgba(1, 1, 1, 0.12)
                            Text {
                                anchors.centerIn: parent
                                text: parent.modelData ? I18n.tr("Yes") : I18n.tr("No")
                                color: parent.modelData ? Config.s2 : "white"
                                font.pixelSize: 12
                                font.family: Config.fontFamily
                            }
                            MouseArea { anchors.fill: parent; onClicked: root.answer(parent.modelData) }
                        }
                    }
                }
            }

            HoverHandler {
                id: hov
                onHoveredChanged: { if (hovered && root.walking) walkAnim.pause(); else if (walkAnim.paused) walkAnim.resume() }
                onPointChanged: if (hovered) {
                    root.cx = (root.scr ? root.scr.x : 0) + pet.x + point.position.x
                    root.cy = (root.scr ? root.scr.y : 0) + pet.y + point.position.y
                }
            }
            Repeater {
                model: 4
                Rectangle {
                    id: dr
                    required property int index
                    x: 20 + index * 16
                    y: 80
                    width: 8
                    height: 8
                    radius: 4
                    color: "#141416"
                    opacity: 0
                    SequentialAnimation {
                        running: ma.drag.active
                        loops: Animation.Infinite
                        onRunningChanged: if (!running) dr.opacity = 0
                        PauseAnimation { duration: dr.index * 190 }
                        ParallelAnimation {
                            NumberAnimation { target: dr; property: "opacity"; from: 1; to: 0.9; duration: 1 }
                            NumberAnimation { target: dr; property: "height"; from: 6; to: 26; duration: 700; easing.type: Easing.InQuad }
                            NumberAnimation { target: dr; property: "y"; from: 78; to: 118; duration: 700; easing.type: Easing.InQuad }
                        }
                        NumberAnimation { target: dr; property: "opacity"; to: 0; duration: 220 }
                    }
                }
            }

            MouseArea {
                id: ma
                x: -24
                y: -24
                width: 144
                height: 144
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                drag.target: pet
                drag.axis: Drag.XAndYAxis
                drag.minimumX: 0
                drag.maximumX: root.sw - 96
                drag.minimumY: 0
                drag.maximumY: root.sh - 100
                onPressed: mouse => {
                    if (mouse.button !== Qt.LeftButton) return
                    walkAnim.stop()
                    gooAnim.stop()
                    root.walking = false
                    root.hit = false
                    root.partial = false
                    root.goo = 0
                    root.held = true
                    life.restart()
                }
                onPressedChanged: if (!pressed) root.held = false
                onClicked: mouse => {
                    if (mouse.button === Qt.RightButton) root.bye()
                    else if (!drag.active) root.say(root.pick())
                }
                drag.onActiveChanged: if (drag.active) root.say(root.drags[Math.floor(Math.random() * root.drags.length)])
            }
        }
    }
}
