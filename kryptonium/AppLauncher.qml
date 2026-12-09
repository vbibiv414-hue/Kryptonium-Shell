import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

PanelWindow {
    id: root
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.layer: WlrLayer.Overlay
    property bool showWindow: false
    property bool windowReady: false
    property bool cascadeOn: false
    Timer { id: cascadeTimer; interval: 1000; onTriggered: root.cascadeOn = false }
    visible: showWindow
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    color: "transparent"

    readonly property string scrName: screen ? screen.name : ""
    readonly property real insT: Config.inset("top", scrName)
    readonly property real insB: Config.inset("bottom", scrName)
    readonly property real insL: Config.inset("left", scrName)
    readonly property real insR: Config.inset("right", scrName)
    exclusionMode: ExclusionMode.Ignore

    readonly property bool expanded: AppLauncherState.launcherOpen && windowReady

    Connections {
        target: AppLauncherState
        function onLauncherOpenChanged() {
            if (AppLauncherState.launcherOpen) {
                root.showWindow = true
            } else {
                closeTimer.start()
            }
        }
    }

    Timer {
        id: closeTimer
        interval: 320
        onTriggered: root.showWindow = false
    }

    Timer {
        id: readyTimer
        interval: 20
        onTriggered: root.windowReady = true
    }

    property int selIdx: 0
    property var wpFiles: []
    readonly property string wpDir: Wallpaper.dir
    readonly property bool wpMode: AppLauncherState.searchText.trim().startsWith("#")
    Process {
        running: root.showWindow
        command: ["sh", "-c", "ls -1 \"$1\" 2>/dev/null | grep -Ei '\\.(jpg|jpeg|png|webp)$'", "sh", root.wpDir]
        stdout: StdioCollector {
            onStreamFinished: root.wpFiles = text.split("\n").filter(f => f.trim() !== "")
        }
    }
    readonly property string lay: Config.launcherLayout
    property string tab: "all"
    readonly property real cellW: lay === "grid" ? 112 : 96
    readonly property int colCount: lay === "list" ? 1 : Math.max(1, Math.floor((launcherPanel.width - 32) / cellW))

    function calc(src) {
        const s = src.toLowerCase().replace(/\s+/g, "").replace(/\u00d7/g, "*").replace(/\u00f7/g, "/").replace(/,/g, ".")
        if (s === "" || !/^[0-9a-z+\-*\/%^().]+$/.test(s)) return NaN
        let i = 0
        const fn = { sqrt: Math.sqrt, abs: Math.abs, round: Math.round, floor: Math.floor, ceil: Math.ceil, sin: Math.sin, cos: Math.cos, tan: Math.tan, log: Math.log10, ln: Math.log }
        function peek() { return s[i] }
        function num() {
            let j = i
            while (j < s.length && /[0-9.]/.test(s[j])) j++
            if (j === i) return NaN
            const v = parseFloat(s.slice(i, j))
            i = j
            return v
        }
        function atom() {
            if (peek() === "(") {
                i++
                const v = expr()
                if (peek() !== ")") return NaN
                i++
                return v
            }
            if (peek() === "-") { i++; return -atom() }
            if (peek() === "+") { i++; return atom() }
            if (/[a-z]/.test(peek() || "")) {
                let j = i
                while (j < s.length && /[a-z]/.test(s[j])) j++
                const name = s.slice(i, j)
                i = j
                if (name === "pi") return Math.PI
                if (name === "e") return Math.E
                if (fn[name] && peek() === "(") {
                    i++
                    const v = expr()
                    if (peek() !== ")") return NaN
                    i++
                    return fn[name](v)
                }
                return NaN
            }
            return num()
        }
        function power() {
            let v = atom()
            while (peek() === "^") { i++; v = Math.pow(v, atom()) }
            return v
        }
        function term() {
            let v = power()
            while (peek() === "*" || peek() === "/" || peek() === "%") {
                const o = s[i++]
                const r = power()
                v = o === "*" ? v * r : (o === "/" ? v / r : v % r)
            }
            return v
        }
        function expr() {
            let v = term()
            while (peek() === "+" || peek() === "-") {
                const o = s[i++]
                const r = term()
                v = o === "+" ? v + r : v - r
            }
            return v
        }
        const v = expr()
        return i === s.length && isFinite(v) ? v : NaN
    }

    function fuzzy(q, t) {
        if (t === "") return 0
        const idx = t.indexOf(q)
        if (idx === 0) return 100
        if (idx > 0) return t[idx - 1] === " " || t[idx - 1] === "-" ? 80 : 60
        let qi = 0, last = -2, score = 0
        for (let k = 0; k < t.length && qi < q.length; k++) {
            if (t[k] === q[qi]) {
                score += (k === last + 1) ? 6 : (k === 0 || t[k - 1] === " " ? 5 : 2)
                last = k
                qi++
            }
        }
        return qi === q.length ? Math.min(45, score) : 0
    }

    Timer {
        id: ipcDelay
        interval: 340
        property var args: []
        onTriggered: Quickshell.execDetached(args)
    }
    function ipc(target, fnName) {
        ipcDelay.args = ["qs", "ipc", "--pid", String(Quickshell.processId), "call", target, fnName]
        ipcDelay.restart()
    }

    readonly property var actionList: [
        { icon: "\uf023", title: I18n.tr("Lock screen"), sub: I18n.tr("Lock now"), run: () => Lock.lock(false) },
        { icon: "\uf186", title: I18n.tr("Suspend"), sub: I18n.tr("Sleep the machine"), run: () => Quickshell.execDetached(["loginctl", "suspend"]) },
        { icon: "\uf021", title: I18n.tr("Reboot"), sub: I18n.tr("Restart"), run: () => Quickshell.execDetached(["loginctl", "reboot"]) },
        { icon: "\uf011", title: I18n.tr("Power off"), sub: I18n.tr("Shut down"), run: () => Quickshell.execDetached(["loginctl", "poweroff"]) },
        { icon: "\uf013", title: I18n.tr("Settings"), sub: I18n.tr("Open Kryptonium settings"), run: () => root.ipc("settings", "toggle") },
        { icon: "\uf1de", title: I18n.tr("Control panel"), sub: I18n.tr("Toggles, audio, notifications"), run: () => root.ipc("controlpanel", "toggle") },
        { icon: "\uf03e", title: I18n.tr("Wallpapers"), sub: I18n.tr("Pick a wallpaper"), run: () => root.ipc("wallpaper", "toggle") },
        { icon: "\uf03e", title: I18n.tr("Browse wallpapers here"), sub: I18n.tr("Same as typing #"), keepOpen: true, run: () => { AppLauncherState.searchText = "#" } },
        { icon: "\uf0ea", title: I18n.tr("Clipboard history"), sub: I18n.tr("Search what you copied"), run: () => Tools.toggleClip() },
        { icon: "\uf030", title: I18n.tr("Screenshot region"), sub: I18n.tr("Select an area"), run: () => Tools.shot(false) },
        { icon: "\uf044", title: I18n.tr("Screenshot and annotate"), sub: I18n.tr("Draw on it before saving. Needs satty"), run: () => Tools.annotate() },
        { icon: "\uf03d", title: I18n.tr("Record screen"), sub: I18n.tr("Start or stop recording"), run: () => Tools.record(false) },
        { icon: "\uf186", title: Tools.nightOn ? I18n.tr("Night light off") : I18n.tr("Night light on"), sub: I18n.tr("Warm the screen"), run: () => Tools.setNight(!Tools.nightOn) },
        { icon: "\uf0f4", title: Tools.keepAwake ? I18n.tr("Allow sleep") : I18n.tr("Keep awake"), sub: I18n.tr("Block idle and screen off"), run: () => Tools.setAwake(!Tools.keepAwake) },
        { icon: "\uf1f6", title: Notifs.dnd ? I18n.tr("Disable Do Not Disturb") : I18n.tr("Do Not Disturb"), sub: I18n.tr("Silence popups"), run: () => Notifs.setDnd(!Notifs.dnd) }
    ]

    property var emojiList: []
    Process {
        id: emojiProc
        stdout: StdioCollector { onStreamFinished: root.emojiList = text.split("\n").filter(l => l).map(l => { const p = l.split("\t"); return { c: p[0], n: p[1] } }) }
    }
    Timer {
        id: emojiDelay
        interval: 90
        onTriggered: {
            emojiProc.running = false
            emojiProc.command = ["python3", Quickshell.env("HOME") + "/.config/quickshell/kryptonium/emoji.py", AppLauncherState.searchText.trim().slice(1).trim()]
            emojiProc.running = true
        }
    }
    Connections {
        target: AppLauncherState
        function onSearchTextChanged() { if (AppLauncherState.searchText.trim().startsWith(":")) emojiDelay.restart() }
    }

    readonly property var extras: {
        const raw = AppLauncherState.searchText.trim()
        if (!root.showWindow || raw === "") return []
        const out = []
        if (raw.startsWith("#")) {
            const q = raw.slice(1).trim().toLowerCase()
            const cur = Wallpaper.path.split("/").pop()
            for (const f of root.wpFiles) {
                const nm = f.replace(/\.[^.]+$/, "")
                if (q !== "" && root.fuzzy(q, nm.toLowerCase()) <= 0) continue
                out.push({ icon: "\uf03e", title: nm, sub: f === cur ? I18n.tr("Current wallpaper") : I18n.tr("Enter to apply"), thumb: "file://" + root.wpDir + "/" + f, keepOpen: true,
                           run: () => Wallpaper.apply(root.wpDir + "/" + f) })
            }
            return out
        }
        if (raw.startsWith("/")) {
            const q = raw.slice(1).toLowerCase()
            for (const a of root.actionList) {
                if (q === "" || root.fuzzy(q, a.title.toLowerCase()) > 0) out.push(a)
            }
            return out
        }
        if (raw.startsWith(":")) {
            for (const e of root.emojiList) out.push({ icon: e.c, title: e.n, sub: I18n.tr("Enter copies the emoji"), run: () => Quickshell.execDetached(["sh", "-c", 'printf %s "$1" | wl-copy', "sh", e.c]) })
            return out
        }
        if (raw.startsWith("@")) {
            const q = raw.slice(1).trim().toLowerCase()
            for (const t of ToplevelManager.toplevels.values) {
                const nm = t.title || t.appId
                if (q === "" || (nm + " " + t.appId).toLowerCase().includes(q)) out.push({ icon: "\uf2d0", title: nm, sub: t.appId, run: () => t.activate() })
            }
            return out
        }
        if (raw.startsWith(">")) {
            const cmd = raw.slice(1).trim()
            if (cmd !== "") out.push({ icon: "\uf120", title: I18n.tr("Run  ") + cmd, sub: I18n.tr("In a shell"), run: () => Quickshell.execDetached(["sh", "-c", cmd]) })
            return out
        }
        const tm = raw.match(/^timer\s+(\d+(?:\.\d+)?)\s*(s|m|h)?$/i)
        if (tm) {
            const unit = (tm[2] || "m").toLowerCase()
            const secs = Math.round(parseFloat(tm[1]) * ({ s: 1, m: 60, h: 3600 })[unit])
            out.push({ icon: "\uf017", title: I18n.tr("Timer") + " " + tm[1] + unit, sub: I18n.tr("Notifies when time is up"),
                       run: () => Quickshell.execDetached(["sh", "-c", 'sleep "$1"; notify-send -u critical "$2" "$3"', "sh", String(secs), I18n.tr("Timer"), I18n.tr("Time is up")]) })
            return out
        }
        const v = root.calc(raw)
        if (!isNaN(v) && /[-+*\/%^()]|sqrt|sin|cos|tan|log|ln|pi/.test(raw)) {
            const txt = Math.abs(v) >= 1e15 || (v !== 0 && Math.abs(v) < 1e-9) ? v.toExponential(6) : String(Math.round(v * 1e10) / 1e10)
            out.push({ icon: "\uf1ec", title: "= " + txt, sub: I18n.tr("Enter copies the result"), run: () => Quickshell.execDetached(["sh", "-c", 'printf %s "$1" | wl-copy', "sh", txt]) })
        }
        if (raw.length >= 3 && !raw.startsWith("?")) {
            const wq = raw.toLowerCase()
            const cur = Wallpaper.path.split("/").pop()
            let n = 0
            for (const f of root.wpFiles) {
                const nm = f.replace(/\.[^.]+$/, "")
                if (!nm.toLowerCase().includes(wq)) continue
                out.push({ icon: "\uf03e", title: nm, sub: f === cur ? I18n.tr("Current wallpaper") : I18n.tr("Wallpaper, Enter to apply"), thumb: "file://" + root.wpDir + "/" + f, keepOpen: false,
                           run: () => Wallpaper.apply(root.wpDir + "/" + f) })
                if (++n >= 3) break
            }
        }
        const web = raw.startsWith("?") ? raw.slice(1).trim() : raw
        if (web !== "" && (raw.startsWith("?") || root.filteredApps.length === 0)) {
            out.push({ icon: "\uf002", title: I18n.tr("Search the web for \"") + web + "\"", sub: I18n.tr("Opens your browser"), run: () => Quickshell.execDetached(["xdg-open", "https://duckduckgo.com/?q=" + encodeURIComponent(web)]) })
        }
        return out
    }

    function runSelected() {
        const n = root.extras.length
        if (root.selIdx < n) {
            const ex = root.extras[root.selIdx]
            ex.run()
            if (!ex.keepOpen) AppLauncherState.close()
        } else if (root.filteredApps.length > 0) {
            launchApp(root.filteredApps[Math.min(root.filteredApps.length - 1, root.selIdx - n)])
        }
    }

    function moveSel(dx, dy) {
        const n = root.extras.length
        const total = n + root.filteredApps.length
        if (total === 0) return
        const cols = root.colCount
        let i = root.selIdx
        if (i < n) {
            i = dy !== 0 ? i + dy : i
            if (i >= n) i = n < total ? n : n - 1
        } else {
            const g = i - n
            if (dy < 0 && g < cols && n > 0) i = n - 1
            else if (dy !== 0) i = i + dy * cols
            else i = i + dx
        }
        root.selIdx = Math.max(0, Math.min(total - 1, i))
        if (root.selIdx >= n) {
            if (root.lay === "list") appList.positionViewAtIndex(root.selIdx - n, ListView.Contain)
            else grid.positionViewAtIndex(root.selIdx - n, GridView.Contain)
        }
    }

    readonly property var selfEntry: ({
        id: "kryptonium-settings",
        name: "Kryptonium Settings",
        icon: "",
        command: ["qs", "-c", "kryptonium", "ipc", "call", "settings", "toggle"],
        runInTerminal: false,
        workingDirectory: ""
    })

    property var filteredApps: {
        if (!root.showWindow) return []
        const query = AppLauncherState.searchText.toLowerCase().trim()
        if (query.startsWith("/") || query.startsWith(">") || query.startsWith("?") || query.startsWith("#") || query.startsWith(":") || query.startsWith("@")) return []
        const real = DesktopEntries.applications.values
        const all = real.some(a => a.id === "kryptonium-settings") ? real : real.concat([root.selfEntry])
        if (query === "" && root.lay === "grid" && root.tab === "pinned") {
            return Config.launcherPins.map(id => all.find(a => a.id === id)).filter(a => a !== undefined)
        }
        if (query === "" && root.lay === "grid" && root.tab === "recent") {
            return AppLauncherState.recentIds.map(id => all.find(a => a.id === id)).filter(a => a !== undefined)
        }
        if (query === "") {
            const recent = AppLauncherState.recentIds
                .map(id => all.find(a => a.id === id))
                .filter(a => a !== undefined)
            const rest = all.filter(a => !AppLauncherState.recentIds.includes(a.id))
            return recent.concat(rest)
        }
        const scored = []
        for (const a of all) {
            let sc = root.fuzzy(query, a.name.toLowerCase())
            if (sc === 0) sc = Math.min(30, root.fuzzy(query, (a.genericName || "").toLowerCase()))
            if (sc === 0) sc = Math.min(25, root.fuzzy(query, (a.comment || "").toLowerCase()))
            if (sc > 0) scored.push({ a: a, s: sc + (AppLauncherState.recentIds.includes(a.id) ? 8 : 0) })
        }
        scored.sort((x, y) => y.s - x.s)
        return scored.map(x => x.a)
    }

    Rectangle {
        anchors.fill: parent
        color: Config.fxCfg.bloom ? "transparent" : "#000000cc"
        opacity: Config.fxCfg.bloom ? 1 : (AppLauncherState.launcherOpen ? 1 : 0)
        Behavior on opacity { SpringAnim { token: "effectsFast" } }

        Bloom {
            open: AppLauncherState.launcherOpen
            ox: safe.x + launcherPanel.x + launcherPanel.width / 2
            oy: safe.y + launcherPanel.y + launcherPanel.height / 2
            glow: Config.accent
            dim: 0.8
        }

        MouseArea {
            anchors.fill: parent
            onClicked: AppLauncherState.close()
        }
    }

    Item {
        id: safe
        x: root.insL
        y: root.insT
        width: parent.width - root.insL - root.insR
        height: parent.height - root.insT - root.insB
    Item {
        id: flareL
        readonly property real s: Math.round(Math.min(Config.rLg, launcherPanel.height))
        readonly property bool isTop: launcherPanel.va === "top"
        visible: launcherPanel.flare && s >= 1
        width: s
        height: s
        clip: true
        x: launcherPanel.x - s
        y: isTop ? launcherPanel.y : launcherPanel.y + launcherPanel.height - s
        Rectangle {
            x: -flareL.s * 2
            y: flareL.isTop ? flareL.s - flareL.s * 2 : -flareL.s * 2
            width: flareL.s * 4
            height: flareL.s * 4
            radius: flareL.s * 2
            color: "transparent"
            border.width: flareL.s
            border.color: Qt.alpha(Config.s2, Config.barOpacity / 100)
        }
    }
    Item {
        id: flareR
        readonly property real s: flareL.s
        readonly property bool isTop: flareL.isTop
        visible: flareL.visible
        width: s
        height: s
        clip: true
        x: launcherPanel.x + launcherPanel.width
        y: flareL.y
        Rectangle {
            x: flareR.s - flareR.s * 2
            y: flareR.isTop ? flareR.s - flareR.s * 2 : -flareR.s * 2
            width: flareR.s * 4
            height: flareR.s * 4
            radius: flareR.s * 2
            color: "transparent"
            border.width: flareR.s
            border.color: Qt.alpha(Config.s2, Config.barOpacity / 100)
        }
    }
    Rectangle {
        id: launcherPanel
        readonly property string pos: root.lay === "list" ? "bottom" : (root.lay === "grid" ? "center" : Config.launcherPos)
        x: Config.posX(pos, parent.width, width, 20)
        readonly property string va: Config.vAlign(pos)
        readonly property bool flare: Config.frameOn && Config.panelFlare && (va === "top" || va === "bottom")
        y: Config.posY(pos, parent.height, height, flare ? 0 : (va === "top" ? 4 : 12))
        width: root.expanded ? Math.round((root.lay === "list" ? 580 : (root.lay === "grid" ? 760 : 460)) * Config.launcherScale / 100) : 130
        height: root.expanded ? (root.lay === "list" ? Math.min(parent.height - 100, 110 + Math.min(8, Math.max(1, root.extras.length + root.filteredApps.length)) * 56) : (root.lay === "grid" ? Math.min(parent.height - 120, 560) : 480)) : 36
        radius: root.lay === "island" ? Config.rMd : Config.rXl
        topLeftRadius: flare && va === "top" ? 0 : radius
        topRightRadius: flare && va === "top" ? 0 : radius
        bottomLeftRadius: flare && va === "bottom" ? 0 : radius
        bottomRightRadius: flare && va === "bottom" ? 0 : radius
        color: flare ? Qt.alpha(Config.s2, Config.barOpacity / 100) : Qt.alpha(Config.s1, 0.902)
        border.width: flare ? 0 : 1
        border.color: '#26ffffff'
        clip: true

        Behavior on width { SpringAnim { token: "lnSize" } }
        Behavior on height { SpringAnim { token: "lnSize" } }

        MouseArea {
            anchors.fill: parent
        }

        Shimmer { open: root.expanded; tone: Config.accent; radius: root.lay === "island" ? Config.rMd : Config.rXl }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12
            opacity: root.expanded ? 1 : 0
            Behavior on opacity { SpringAnim { token: "effectsDefault" } }

            TextField {
                font.family: Config.fontFamily
                id: searchField
                Layout.fillWidth: true
                placeholderText: I18n.tr("Search apps...   / actions   > command   ? web   # wallpapers   or type math")
                text: AppLauncherState.searchText
                onTextChanged: { AppLauncherState.searchText = text; root.selIdx = 0 }
                color: '#cdcdcd'
                font.pixelSize: 16
                background: Rectangle {
                    radius: 10
                    color: Qt.alpha(Config.s5, 0.510)
                }
                Keys.onEscapePressed: AppLauncherState.close()
                Keys.onReturnPressed: root.runSelected()
                Keys.onEnterPressed: root.runSelected()
                Keys.onDownPressed: root.moveSel(0, 1)
                Keys.onUpPressed: root.moveSel(0, -1)
                Keys.onRightPressed: event => { if (cursorPosition >= text.length || root.selIdx >= root.extras.length) { root.moveSel(1, 0); event.accepted = true } else event.accepted = false }
                Keys.onLeftPressed: event => { if (root.selIdx > root.extras.length) { root.moveSel(-1, 0); event.accepted = true } else event.accepted = false }
                Keys.onTabPressed: root.moveSel(0, 1)
            }

            ListView {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(count, root.wpMode ? 7 : 5) * 52 - 4
                visible: count > 0
                clip: true
                spacing: 4
                interactive: count > (root.wpMode ? 7 : 5)
                model: root.extras
                currentIndex: Math.min(root.selIdx, count - 1)

                add: ListAdd {}
                remove: ListRemove {}
                displaced: ListDisplace {}

                delegate: Rectangle {
     DepthSheen {}
                    id: exRow
                    required property var modelData
                    required property int index
                    readonly property bool sel: root.selIdx === index
                    width: ListView.view.width
                    height: 48
                    radius: Config.rMd
                    color: sel ? Qt.rgba(Config.accent.r, Config.accent.g, Config.accent.b, 0.22) : Config.s3
                    border.width: sel ? 1 : 0
                    border.color: Config.accent
                    Behavior on color { ColorAnimation { duration: Config.ms(120); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects } }

                    Ripple { id: exRipple; tone: Config.accent; radius: Config.rMd }

                    Rectangle {
                        id: exIcon
                        anchors.left: parent.left
                        anchors.leftMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        width: exRow.modelData.thumb ? 60 : 32
                        height: exRow.modelData.thumb ? 38 : 32
                        radius: exRow.modelData.thumb ? 9 : 16
                        color: exRow.sel ? Config.accent : Config.s4
                        Text {
                            visible: !exRow.modelData.thumb
                            anchors.centerIn: parent
                            text: exRow.modelData.icon
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 14
                            color: exRow.sel ? Config.s2 : "#d5d6d8"
                        }
                    }
                    RoundClip {
                        visible: !!exRow.modelData.thumb
                        anchors.fill: exIcon
                        radius: 9
                        z: 2
                        Image {
                            anchors.fill: parent
                            source: exRow.modelData.thumb || ""
                            sourceSize.width: 160
                            sourceSize.height: 100
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                    }
                    Column {
                        anchors.left: exIcon.right
                        anchors.leftMargin: 10
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1
                        Text {
                            width: parent.width
                            text: exRow.modelData.title
                            elide: Text.ElideRight
                            color: "white"
                            font.family: Config.fontFamily
                            font.pixelSize: 14
                            font.bold: true
                        }
                        Text {
                            width: parent.width
                            text: exRow.modelData.sub
                            elide: Text.ElideRight
                            color: '#9a9aa5'
                            font.family: Config.fontFamily
                            font.pixelSize: 11
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: root.selIdx = exRow.index
                        onPressed: mouse => exRipple.burst(mouse.x, mouse.y)
                        onClicked: root.runSelected()
                    }
                }
            }

            Row {
                visible: root.lay === "grid" && AppLauncherState.searchText.trim() === ""
                Layout.alignment: Qt.AlignHCenter
                spacing: 8
                Repeater {
                    model: [ { k: "pinned", l: "Pinned" }, { k: "recent", l: "Recent" }, { k: "all", l: "All" } ]
                    delegate: Rectangle {
     DepthSheen {}
                        required property var modelData
                        width: tabLabel.implicitWidth + 28
                        height: 30
                        radius: 15
                        color: root.tab === modelData.k ? Config.accent : (tabMa.containsMouse ? Config.s4 : Config.s3)
                        Behavior on color { ColorAnimation { duration: Config.ms(140); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects } }
                        Text {
                            id: tabLabel
                            anchors.centerIn: parent
                            text: modelData.l
                            color: root.tab === modelData.k ? Config.s2 : "#d5d6d8"
                            font.family: Config.fontFamily
                            font.pixelSize: 12
                            font.bold: true
                        }
                        MouseArea { id: tabMa; anchors.fill: parent; hoverEnabled: true; onClicked: { root.tab = modelData.k; root.selIdx = root.extras.length } }
                    }
                }
            }

            ListView {
                id: appList
                visible: root.lay === "list"
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 4
                model: root.lay === "list" ? root.filteredApps : []

                Rectangle {
                    id: selPill
                    parent: appList.contentItem
                    z: -1
                    readonly property int li: root.selIdx - root.extras.length
                    visible: root.lay === "list" && li >= 0 && li < appList.count
                    width: appList.width
                    height: 52
                    radius: Config.rLg
                    color: Qt.rgba(Config.accent.r, Config.accent.g, Config.accent.b, 0.22)
                    border.width: 1
                    border.color: Config.accent
                    y: pillY.value
                }
                Spring { id: pillY; target: Math.max(0, selPill.li) * 56; token: "lnItem" }

                delegate: Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool isSel: root.selIdx === root.extras.length + index
                    readonly property bool pinned: Config.launcherPins.indexOf(modelData.id) >= 0
                    property bool ready: false
                    property real enter: 1
                    width: ListView.view.width
                    height: 52
                    radius: Config.rLg
                    color: "transparent"
                    border.width: 0
                    border.color: Config.accent
                    opacity: Math.min(1, enter * 1.5)
                    Behavior on color { ColorAnimation { duration: Config.ms(120); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects } }
                    Component.onCompleted: {
                        if (root.cascadeOn && Config.fxCfg.cascade && index < 12) {
                            enter = 0
                            rowIn.start()
                        }
                    }
                    SequentialAnimation {
                        id: rowIn
                        PauseAnimation { duration: Config.ms(40) + row.index * 35 }
                        ScriptAction { script: { row.ready = true; row.enter = 1 } }
                    }
                    transform: Translate { y: (1 - row.enter) * 18 }
                    Behavior on enter { enabled: row.ready; SpringAnim { token: "lnItem" } }

                    Ripple { id: rowRipple; tone: Config.accent; radius: Config.rLg }

                    IconImage {
                        id: rowIcon
                        anchors.left: parent.left
                        anchors.leftMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        implicitSize: 34
                        source: Quickshell.iconPath(row.modelData.icon, "application-x-executable")
                    }
                    Column {
                        anchors.left: rowIcon.right
                        anchors.leftMargin: 12
                        anchors.right: pinDot.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1
                        Text {
                            width: parent.width
                            text: row.modelData.name
                            elide: Text.ElideRight
                            color: "white"
                            font.family: Config.fontFamily
                            font.pixelSize: 14
                            font.bold: true
                        }
                        Text {
                            width: parent.width
                            text: row.modelData.comment || row.modelData.genericName || ""
                            elide: Text.ElideRight
                            color: '#9a9aa5'
                            font.family: Config.fontFamily
                            font.pixelSize: 11
                        }
                    }
                    Rectangle {
                        id: pinDot
                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        width: 8
                        height: 8
                        radius: 4
                        color: Config.accent
                        opacity: row.pinned ? 1 : 0
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onEntered: root.selIdx = root.extras.length + row.index
                        onPressed: mouse => rowRipple.burst(mouse.x, mouse.y)
                        onClicked: mouse => { if (mouse.button === Qt.RightButton) Config.togglePin(row.modelData.id); else launchApp(row.modelData) }
                    }
                }
            }

            GridView {
                id: grid
                visible: root.lay !== "list"
                Layout.fillWidth: true
                Layout.fillHeight: true
                cellWidth: root.cellW
                cellHeight: root.cellW
                clip: true
                model: root.lay === "list" ? [] : root.filteredApps

                Rectangle {
                    id: gridPill
                    parent: grid.contentItem
                    z: -1
                    readonly property int gi: root.selIdx - root.extras.length
                    visible: root.lay !== "list" && gi >= 0 && gi < grid.count
                    width: root.cellW - 8
                    height: root.cellW - 8
                    radius: Config.rMd
                    color: '#656565'
                    x: gpx.value
                    y: gpy.value
                }
                Spring { id: gpx; target: (Math.max(0, gridPill.gi) % root.colCount) * root.cellW; token: "lnItem" }
                Spring { id: gpy; target: Math.floor(Math.max(0, gridPill.gi) / root.colCount) * root.cellW; token: "lnItem" }

                delegate: Rectangle {
                    id: cell
                    required property var modelData
                    required property int index
                    width: root.cellW - 8
                    height: root.cellW - 8
                    radius: Config.rMd
                    readonly property bool pinned: Config.launcherPins.indexOf(modelData.id) >= 0
                    property bool hovered: false
                    property real enter: 1
                    property bool ready: false
                    readonly property bool isSel: root.selIdx === root.extras.length + index
                    property real hv: (hovered || isSel) && Config.fxCfg.lift ? 1 : 0
                    readonly property int cols: root.colCount
                    Behavior on hv { SpringAnim { token: "lnItem" } }
                    Component.onCompleted: {
                        if (root.cascadeOn && Config.fxCfg.cascade && index < 28) {
                            enter = 0
                            cellIn.start()
                        }
                    }
                    SequentialAnimation {
                        id: cellIn
                        PauseAnimation { duration: Config.ms(60) + ((index % cell.cols) + Math.floor(index / cell.cols)) * 38 }
                        ScriptAction { script: { cell.ready = true; cell.enter = 1 } }
                    }
                    opacity: Math.min(1, cell.enter * 1.5)
                    Behavior on enter { enabled: cell.ready; SpringAnim { token: "lnItem" } }
                    scale: (0.6 + 0.4 * cell.enter) * (1 + 0.07 * cell.hv)
                    color: hovered ? '#656565' : "transparent"
                    Behavior on color { ColorAnimation { duration: Config.ms(120); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects } }

                    Ripple { id: cellRipple; tone: Config.accent; radius: Config.rMd }

                    Rectangle {
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: 8
                        width: 7
                        height: 7
                        radius: 4
                        color: Config.accent
                        opacity: cell.pinned ? 1 : 0
                    }

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 5
                        height: 3
                        radius: 2
                        width: 26 * cell.hv
                        color: Config.accent
                        opacity: cell.hv
                    }

                    Column {
                        anchors.centerIn: parent
                        spacing: 6

                        IconImage {
                            anchors.horizontalCenter: parent.horizontalCenter
                            transform: Translate { y: -4 * cell.hv }
                            source: cell.modelData.id === "kryptonium-settings" ? Qt.resolvedUrl("logo-icon.svg") : Quickshell.iconPath(cell.modelData.icon, "application-x-executable")
                            implicitSize: 40
                        }

                        Text {
                            font.family: Config.fontFamily
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 80
                            text: cell.modelData.name
                            color: '#dcdcdc'
                            font.pixelSize: 11
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: { cell.hovered = true; root.selIdx = root.extras.length + cell.index }
                        onExited: cell.hovered = false
                        onPressed: mouse => cellRipple.burst(mouse.x, mouse.y)
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: mouse => { if (mouse.button === Qt.RightButton) Config.togglePin(cell.modelData.id); else launchApp(cell.modelData) }
                    }
                }
            }
        }
    }
    }

    function launchApp(app) {
        const isVSCode = /(^|[-._])(vs)?code([-._]|$)/.test(app.id.toLowerCase())
            || app.name.toLowerCase().includes("visual studio code")

        const cmd = app.command.filter(tok =>
            tok !== "@@" && !/^@@[a-zA-Z]$/.test(tok) && !/^%[a-zA-Z%]$/.test(tok)
        )

        if (app.id === "kryptonium-settings") {
            root.ipc("settings", "toggle")
        } else if (isVSCode) {
            const win = ToplevelManager.toplevels.values.find(t => /^code$/i.test(t.appId))
            if (win) win.activate()
            else Quickshell.execDetached(["code"])
        } else if (app.runInTerminal) {
            const termScript = [
                'if command -v kitty >/dev/null 2>&1; then exec kitty "$@"; fi',
                'if command -v foot >/dev/null 2>&1; then exec foot "$@"; fi',
                'if command -v alacritty >/dev/null 2>&1; then exec alacritty -e "$@"; fi',
                'if command -v ghostty >/dev/null 2>&1; then exec ghostty -e "$@"; fi',
                'if command -v wezterm >/dev/null 2>&1; then exec wezterm start -- "$@"; fi',
                'if command -v konsole >/dev/null 2>&1; then exec konsole -e "$@"; fi',
                'exec xterm -e "$@"'
            ].join("\n")
            Quickshell.execDetached(["sh", "-c", termScript, "term"].concat(cmd))
        } else {
            const script = [
                'app=$1; dir=$2; shift 2',
                'log="${XDG_CACHE_HOME:-$HOME/.cache}/launcher.log"',
                'export PATH="$PATH:$HOME/.local/bin:/usr/local/bin:/usr/bin:$HOME/.local/share/flatpak/exports/bin:/var/lib/flatpak/exports/bin:/snap/bin"',
                'export XDG_DATA_DIRS="$HOME/.local/share/flatpak/exports/share:/var/lib/flatpak/exports/share:/var/lib/snapd/desktop:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"',
                'export DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS:-unix:path=$XDG_RUNTIME_DIR/bus}"',
                '[ -d "$dir" ] && cd "$dir" || cd "$HOME"',
                'exec </dev/null',
                'gtk-launch "$app" >/dev/null 2>&1 && exit 0',
                'rc=$?',
                'mkdir -p "${log%/*}"',
                'echo "$(date +%T) gtk-launch $app lỗi ($rc) -> chạy thẳng: $*" >>"$log"',
                'command -v "$1" >/dev/null 2>&1 || { echo "  không tìm thấy lệnh: $1" >>"$log"; exit 127; }',
                'exec "$@" >>"$log" 2>&1'
            ].join("\n")

            const args = ["bash", "-c", script, "launcher", app.id, app.workingDirectory || ""]
            cmd.forEach(t => args.push(t))
            Quickshell.execDetached(args)
        }

        AppLauncherState.recordLaunch(app.id)
        AppLauncherState.close()
    }

    onVisibleChanged: {
        if (visible) {
            cascadeOn = true
            cascadeTimer.restart()
            windowReady = false
            readyTimer.restart()
            searchField.forceActiveFocus()
        } else {
            windowReady = false
        }
    }
}
