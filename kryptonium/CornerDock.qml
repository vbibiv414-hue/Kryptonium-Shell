import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris

Scope {
    id: root

    readonly property var player: Mpris.players.values[0]
    readonly property bool hasTrack: player && String(player.trackTitle) !== ""
    readonly property bool playing: hasTrack && player.playbackState === MprisPlaybackState.Playing
    readonly property bool lyricsOn: Config.styleCfg.cornerLyrics !== false
    readonly property bool statusOn: Config.styleCfg.cornerStatus !== false
    readonly property string musicPos: Config.styleCfg.cornerMusicPos || "bottom-left"
    readonly property string statusPos: Config.styleCfg.cornerStatusPos || "bottom-right"
    readonly property real musicX: Config.styleCfg.cornerMusicX === undefined ? -1 : Config.styleCfg.cornerMusicX
    readonly property real musicY: Config.styleCfg.cornerMusicY === undefined ? -1 : Config.styleCfg.cornerMusicY
    readonly property real statusX: Config.styleCfg.cornerStatusX === undefined ? -1 : Config.styleCfg.cornerStatusX
    readonly property real statusY: Config.styleCfg.cornerStatusY === undefined ? -1 : Config.styleCfg.cornerStatusY
    readonly property real musicK: Math.max(0.5, (Config.styleCfg.cornerMusicK || 100) / 100)
    readonly property real statusK: Math.max(0.5, (Config.styleCfg.cornerStatusK || 100) / 100)
    readonly property string trackKey: hasTrack ? (String(player.trackArtist) + "|" + String(player.trackTitle)) : ""
    property var lines: []
    property string loadedKey: ""
    property int lineIdx: -1
    property var cache: ({})

    readonly property string toastScreen: {
        const l = Quickshell.screens
        const f = Compositor.focusedOutput
        if (f !== "") for (let i = 0; i < l.length; i++) if (l[i].name === f) return f
        return Config.primary ? Config.primary.name : (l.length ? l[0].name : "")
    }

    function parseLrc(txt) {
        const out = []
        const rows = String(txt || "").split("\n")
        for (let i = 0; i < rows.length; i++) {
            const m = /^\s*((?:\[\d+:\d+(?:[.:]\d+)?\])+)\s*(.*)$/.exec(rows[i])
            if (!m) continue
            const tags = m[1].match(/\[\d+:\d+(?:[.:]\d+)?\]/g)
            for (let k = 0; k < tags.length; k++) {
                const t = /\[(\d+):(\d+)(?:[.:](\d+))?\]/.exec(tags[k])
                const frac = t[3] ? parseFloat("0." + t[3]) : 0
                out.push({ t: parseInt(t[1]) * 60 + parseInt(t[2]) + frac, s: m[2], w: null })
            }
        }
        out.sort((a, b) => a.t - b.t)
        return out
    }

    function findLine(ls, pos) {
        let lo = 0
        let hi = ls.length - 1
        let r = -1
        while (lo <= hi) {
            const mid = (lo + hi) >> 1
            if (ls[mid].t <= pos + root.lead) { r = mid; lo = mid + 1 } else hi = mid - 1
        }
        return r
    }

    property string fKey: ""
    property string fTitle: ""
    property string fArtist: ""
    property real fLen: 0
    property var neFallback: []
    property int neId: 0

    function normStr(x) {
        return String(x || "").toLowerCase().replace(/\(.*?\)|\[.*?\]/g, " ").replace(/[^a-z0-9À-￿]+/g, " ").trim()
    }

    function parseYrc(txt) {
        const out = []
        const rows = String(txt || "").split("\n")
        for (let i = 0; i < rows.length; i++) {
            const m = /^\[(\d+),(\d+)\](.*)$/.exec(rows[i])
            if (!m) continue
            const words = []
            const re = /\((\d+),(\d+),-?\d+\)([^(]*)/g
            let x
            while ((x = re.exec(m[3])) !== null) {
                const st = parseInt(x[1]) / 1000
                words.push({ t: st, e: st + parseInt(x[2]) / 1000, s: x[3] })
            }
            const line = words.length ? words.map(w => w.s).join("") : m[3].replace(/\(\d+,\d+,-?\d+\)/g, "")
            out.push({ t: parseInt(m[1]) / 1000, s: line, w: words.length ? words : null })
        }
        out.sort((a, b) => a.t - b.t)
        return out
    }

    function pickNe(songs) {
        const wt = normStr(fTitle)
        const wa = normStr(fArtist)
        let best = null
        let bestScore = -1e9
        for (let k = 0; k < songs.length; k++) {
            const sg = songs[k]
            const nm = normStr(sg.name)
            if (nm === "" || wt === "") continue
            if (!(nm === wt || nm.indexOf(wt) >= 0 || wt.indexOf(nm) >= 0)) continue
            const arts = (sg.ar || sg.artists || []).map(a => normStr(a.name))
            let artistOk = wa === ""
            for (let q = 0; q < arts.length; q++) {
                if (arts[q] !== "" && (wa.indexOf(arts[q]) >= 0 || arts[q].indexOf(wa) >= 0)) artistOk = true
            }
            const dur = (sg.dt || sg.duration || 0) / 1000
            const d = fLen > 0 && dur > 0 ? Math.abs(dur - fLen) : 0
            if (fLen > 0 && dur > 0 && d > 4) continue
            if (!artistOk && d > 1.5) continue
            const sc = (nm === wt ? 20 : 10) + (artistOk ? 20 : 0) - d * 3
            if (sc > bestScore) { bestScore = sc; best = sg }
        }
        return best
    }

    function finishFetch(key, ls) {
        const c = Object.assign({}, cache)
        c[key] = ls
        cache = c
        if (key === trackKey) {
            lines = ls
            loadedKey = trackKey
        }
    }

    function lrclibStart() {
        if (fKey !== trackKey) return
        fetchProc.running = true
    }

    function lrclibGiveUp() {
        finishFetch(fKey, neFallback)
    }

    onTrackKeyChanged: {
        lines = []
        lineIdx = -1
        loadedKey = ""
        neFallback = []
        kgProc.running = false
        neSearch.running = false
        neLyric.running = false
        fetchProc.running = false
        searchProc.running = false
        if (trackKey === "" || !lyricsOn) return
        if (cache[trackKey] !== undefined) {
            lines = cache[trackKey]
            loadedKey = trackKey
            return
        }
        fetchTimer.restart()
    }

    Timer {
        id: fetchTimer
        interval: 600
        onTriggered: {
            if (root.trackKey === "" || !root.player) return
            root.fKey = root.trackKey
            root.fTitle = String(root.player.trackTitle)
            root.fArtist = String(root.player.trackArtist)
            root.fLen = root.player.length > 0 ? root.player.length : 0
            root.neFallback = []
            kgProc.running = true
        }
    }

    Process {
        id: kgProc
        command: ["sh", "-c", "exec python3 \"$HOME/.local/share/kryptonium/kugou.py\" \"$@\"", "sh", root.fArtist, root.fTitle, String(Math.round(root.fLen))]
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.fKey !== root.trackKey) return
                let ls = []
                try { ls = JSON.parse(text) } catch (e) {}
                if (ls.length > 2) root.finishFetch(root.fKey, ls)
                else neSearch.running = true
            }
        }
    }

    Process {
        id: neSearch
        command: ["curl", "-sG", "--max-time", "8", "-A", "Mozilla/5.0", "-H", "Referer: https://music.163.com",
            "https://music.163.com/api/cloudsearch/pc",
            "--data-urlencode", "s=" + (root.fArtist + " " + root.fTitle).trim(),
            "--data", "type=1", "--data", "limit=8", "--data", "offset=0"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.fKey !== root.trackKey) return
                let best = null
                try {
                    const j = JSON.parse(text)
                    best = root.pickNe(j.result && j.result.songs ? j.result.songs : [])
                } catch (e) {}
                if (best && best.id) {
                    root.neId = best.id
                    neLyric.running = true
                } else root.lrclibStart()
            }
        }
    }

    Process {
        id: neLyric
        command: ["curl", "-sG", "--max-time", "8", "-A", "Mozilla/5.0", "-H", "Referer: https://music.163.com",
            "https://music.163.com/api/song/lyric",
            "--data", "id=" + root.neId, "--data", "lv=1", "--data", "kv=1", "--data", "tv=-1", "--data", "yv=1"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.fKey !== root.trackKey) return
                try {
                    const j = JSON.parse(text)
                    if (j.yrc && j.yrc.lyric) {
                        const w = root.parseYrc(j.yrc.lyric)
                        if (w.length > 0) { root.finishFetch(root.fKey, w); return }
                    }
                    if (j.lrc && j.lrc.lyric) root.neFallback = root.parseLrc(j.lrc.lyric)
                } catch (e) {}
                root.lrclibStart()
            }
        }
    }

    Process {
        id: fetchProc
        command: ["curl", "-sG", "--max-time", "8", "https://lrclib.net/api/get",
            "--data-urlencode", "artist_name=" + root.fArtist,
            "--data-urlencode", "track_name=" + root.fTitle,
            "--data-urlencode", "duration=" + Math.round(root.fLen)]
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.fKey !== root.trackKey) return
                let ls = []
                try {
                    const j = JSON.parse(text)
                    if (j && j.syncedLyrics) ls = root.parseLrc(j.syncedLyrics)
                } catch (e) {}
                if (ls.length > 0) root.finishFetch(root.fKey, ls)
                else searchProc.running = true
            }
        }
    }

    Process {
        id: searchProc
        command: ["curl", "-sG", "--max-time", "8", "https://lrclib.net/api/search",
            "--data-urlencode", "artist_name=" + root.fArtist,
            "--data-urlencode", "track_name=" + root.fTitle]
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.fKey !== root.trackKey) return
                let ls = []
                try {
                    const arr = JSON.parse(text)
                    let best = null
                    let bestD = 1e9
                    for (let k = 0; k < arr.length; k++) {
                        const x = arr[k]
                        if (!x || !x.syncedLyrics) continue
                        const d = root.fLen > 0 ? Math.abs((x.duration || 0) - root.fLen) : 0
                        if (d < bestD) { bestD = d; best = x }
                    }
                    if (best && (root.fLen <= 0 || bestD <= 6)) ls = root.parseLrc(best.syncedLyrics)
                } catch (e) {}
                if (ls.length > 0) root.finishFetch(root.fKey, ls)
                else root.lrclibGiveUp()
            }
        }
    }

    readonly property var trackOffs: Config.styleCfg.cornerLyricTrack || ({})
    readonly property real trackOff: trackOffs[trackKey] || 0
    readonly property real lead: ((Config.styleCfg.cornerLyricOffset || 0) + trackOff) / 1000

    function setTrackOff(v) {
        const m = Object.assign({}, trackOffs)
        m[trackKey] = Math.max(-5000, Math.min(5000, v))
        Config.setStyle("cornerLyricTrack", m)
        if (player) applyPos(player.position)
    }

    function lineAt(i) {
        if (i < 0 || i >= lines.length) return ""
        return lines[i].s === "" ? "♪" : lines[i].s
    }

    property real lastChange: 0
    property real slide: 0
    property real polled: 0
    property real progPos: 0
    readonly property string albumName: {
        if (!player) return ""
        try { return String(player.trackAlbum || "") } catch (e) { return "" }
    }
    function fmt(sec) {
        const t = Math.max(0, Math.floor(sec))
        const m = Math.floor(t / 60)
        const r = t % 60
        return m + ":" + (r < 10 ? "0" : "") + r
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.playing
        onTriggered: {
            if (!root.player) return
            root.player.positionChanged()
            root.progPos = root.player.position
        }
    }

    property int curWord: -1

    function synth(ln, nextT) {
        const toks = String(ln.s).split(/\s+/).filter(x => x !== "")
        if (!toks.length) return []
        const wts = toks.map(x => x.length + (/[,;:.!?\u2026\u2014]$/.test(x) ? 3 : 0))
        let total = 0
        for (let k = 0; k < wts.length; k++) total += wts[k]
        const dur = Math.min(Math.max(nextT - ln.t - 0.15, 0.4), Math.max(1.2, total * 0.22))
        let acc = 0
        const out = []
        for (let k = 0; k < toks.length; k++) {
            const t = ln.t + dur * acc / total
            acc += wts[k]
            out.push({ t: t, e: ln.t + dur * acc / total, s: toks[k] + (k < toks.length - 1 ? " " : "") })
        }
        return out
    }

    readonly property var curWords: {
        const ln = lineIdx >= 0 && lineIdx < lines.length ? lines[lineIdx] : null
        const ws = ln ? (ln.w || ln.sw) : null
        if (!ws || !ws.length) return []
        const out = []
        for (let k = 0; k < ws.length; k++) {
            const m = /^(\s*)(.*?)(\s*)$/.exec(ws[k].s)
            if (m[2] === "") {
                if (out.length) out[out.length - 1].sp = true
                continue
            }
            if (m[1] !== "" && out.length) out[out.length - 1].sp = true
            out.push({ s: m[2], sp: m[3] !== "", t: ws[k].t, e: ws[k].e })
        }
        return out
    }
    readonly property bool wordMode: curWords.length > 0
    property string curHtml: "♪"

    function esc(x) {
        return String(x).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
    }

    function rebuildHtml() {
        const ln = lineIdx >= 0 && lineIdx < lines.length ? lines[lineIdx] : null
        if (!ln) { curHtml = lineIdx < 0 ? "♪" : ""; return }
        if (!ln.w) { curHtml = esc(ln.s === "" ? "♪" : ln.s); return }
        const acc = String(Config.accent)
        let h = ""
        for (let k = 0; k < ln.w.length; k++) {
            const t = ln.w[k].s
            const m = /^(\s*)(.*?)(\s*)$/.exec(t)
            const col = k < curWord ? "#ffffff" : (k === curWord ? acc : "#7d7d89")
            h += m[1] + (m[2] !== "" ? "<font color=\"" + col + "\">" + esc(m[2]) + "</font>" : "") + m[3]
        }
        curHtml = h
    }

    onCurWordChanged: rebuildHtml()

    function applyPos(p) {
        if (typeof p !== "number" || !isFinite(p) || p < 0) return
        polled = p
        progPos = p
        const q = p + lead
        const i = lines.length ? findLine(lines, p) : -1
        const ln = i >= 0 ? lines[i] : null
        let ws = null
        if (ln) {
            ws = ln.w
            if (!ws) {
                if (!ln.sw) ln.sw = synth(ln, i + 1 < lines.length ? lines[i + 1].t : ln.t + 5)
                ws = ln.sw
            }
        }
        let wi = -1
        let b = i + 1 < lines.length ? lines[i + 1].t : 1e9
        if (ws && ws.length) {
            for (let k = 0; k < ws.length; k++) {
                const w = ws[k]
                if (q >= w.t) wi = k
                if (w.t > q && w.t < b) b = w.t
                if (w.e > q && w.e < b) b = w.e
            }
            if (q >= ws[ws.length - 1].e) wi = ws.length
        }
        if (i !== lineIdx) lineIdx = i
        if (wi !== curWord) curWord = wi
        pollT.interval = b - q < 0.3 ? 50 : 100
    }

    onLineIdxChanged: {
        rebuildHtml()
        const now = Date.now()
        if (now - lastChange > 250) slideA.restart()
        else { slideA.stop(); slide = 0 }
        lastChange = now
    }

    NumberAnimation {
        id: slideA
        target: root
        property: "slide"
        from: 1
        to: 0
        duration: Config.ms(240)
        easing.type: Easing.OutCubic
    }

    Timer {
        id: pollT
        interval: 100
        repeat: true
        running: root.playing && root.lyricsOn && root.lines.length > 0
        onTriggered: {
            if (!root.player) return
            root.player.positionChanged()
            root.applyPos(root.player.position)
        }
    }

    onPlayingChanged: if (player) { progPos = player.position; applyPos(player.position) }
    onLinesChanged: {
        rebuildHtml()
        if (player) applyPos(player.position)
    }
    onLeadChanged: if (player) applyPos(player.position)

    Connections {
        target: root.player
        ignoreUnknownSignals: true
        function onPlaybackStateChanged() { if (root.player) root.applyPos(root.player.position) }
        function onPositionChanged() {
            if (!root.player) return
            root.progPos = root.player.position
            if (!root.playing) root.applyPos(root.player.position)
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: left
            required property var modelData
            screen: modelData
            readonly property bool show: root.lyricsOn && root.hasTrack && modelData.name === root.toastScreen && (root.playing || card.opacity > 0.02)
            visible: show || card.opacity > 0.02
            readonly property bool atBottom: Config.vAlign(root.musicPos) === "bottom"
            readonly property bool isLeft: Config.hAlign(root.musicPos) === "left"
            readonly property bool free: root.musicX >= 0 && root.musicY >= 0
            property real dragX: -1
            property real dragY: -1
            readonly property bool dragging: dh.active
            Item { id: fullI; anchors.fill: parent }
            anchors.top: true
            anchors.bottom: true
            anchors.left: true
            anchors.right: true
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            mask: Region { item: left.dragging ? fullI : box }
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "kryptonium-corner-media"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            Item {
                id: box
                width: card.width * root.musicK
                height: card.height * root.musicK
                DragHandler {
                    id: dh
                    target: null
                    property real sx: 0
                    property real sy: 0
                    onActiveChanged: {
                        if (active) {
                            sx = box.x
                            sy = box.y
                            left.dragX = sx
                            left.dragY = sy
                        } else if (left.dragX >= 0) {
                            Config.setStyle("cornerMusicX", Math.round(left.dragX))
                            Config.setStyle("cornerMusicY", Math.round(left.dragY))
                            left.dragX = -1
                            left.dragY = -1
                        }
                    }
                    onTranslationChanged: {
                        if (!active) return
                        left.dragX = Math.max(0, Math.min(left.width - box.width, sx + translation.x))
                        left.dragY = Math.max(0, Math.min(left.height - box.height, sy + translation.y))
                    }
                }
                x: left.dragX >= 0 ? left.dragX : (left.free ? Math.min(root.musicX, parent.width - width) : (left.isLeft ? 14 : parent.width - width - 14))
                y: left.dragY >= 0 ? left.dragY : (left.free ? Math.min(root.musicY, parent.height - height) : (left.atBottom ? parent.height - height - 12 : 12))
            }

            Rectangle {
                id: card
                parent: box
                x: 0
                y: 0
                width: 420
                property bool sizing: false
                readonly property bool hasLyr: root.lines.length > 0
                readonly property real progH: root.player && root.player.length > 0 ? 22 : 0
                height: 84 + progH + (hasLyr ? lyrCol.implicitHeight + 16 : 0)
                Behavior on height { SpringAnim { token: "spatialDefault" } }
                transformOrigin: Item.TopLeft
                scale: root.musicK
                radius: Config.rXl
                color: Qt.alpha(Config.s1, 0.92)
                border.width: 1
                border.color: Qt.alpha("white", 0.07)
                opacity: left.show ? 1 : 0
                transform: Translate {
                    y: (left.show ? 0 : 16) * (left.atBottom ? 1 : -1)
                    Behavior on y { SpringAnim { token: "spatialDefault" } }
                }
                Behavior on opacity { SpringAnim { token: "effectsDefault" } }
                DepthSheen {}

                HoverHandler { id: hh }

                Item {
                    width: parent.width
                    height: 84

                    Rectangle {
                        id: art
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        width: 60
                        height: 60
                        radius: Config.rLg
                        color: Config.s3
                        clip: true
                        Image {
                            anchors.fill: parent
                            source: root.player ? String(root.player.trackArtUrl) : ""
                            sourceSize: Qt.size(120, 120)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            visible: status === Image.Ready
                        }
                        Text {
                            anchors.centerIn: parent
                            text: "♪"
                            color: Config.accent
                            font.pixelSize: 22
                            visible: !root.player || String(root.player.trackArtUrl) === ""
                        }
                    }

                    Column {
                        anchors.left: art.right
                        anchors.leftMargin: 12
                        anchors.right: ctl.left
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 3
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: root.player ? String(root.player.trackTitle) : ""
                            color: "white"
                            font.family: Config.fontFamily
                            font.pixelSize: 13
                            font.bold: true
                        }
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: root.player ? String(root.player.trackArtist) + (root.albumName !== "" ? "  ·  " + root.albumName : "") : ""
                            color: "#8a8a95"
                            font.family: Config.fontFamily
                            font.pixelSize: 11
                        }
                    }

                    Row {
                        id: ctl
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Repeater {
                            model: ["prev", "play", "next"]
                            delegate: Rectangle {
                                id: btn
                                required property string modelData
                                width: 28
                                height: 28
                                radius: bm.pressed ? Config.rSm : 14
                                Behavior on radius { SpringAnim { token: "spatialFast" } }
                                color: modelData === "play" ? Config.accent : (bm.containsMouse ? Config.s3 : "transparent")
                                Text {
                                    anchors.centerIn: parent
                                    text: btn.modelData === "prev" ? "⏮" : (btn.modelData === "next" ? "⏭" : (root.playing ? "⏸" : "▶"))
                                    color: btn.modelData === "play" ? Config.s0 : "#c8c8d0"
                                    font.pixelSize: 12
                                }
                                MouseArea {
                                    id: bm
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (!root.player) return
                                        if (btn.modelData === "prev") root.player.previous()
                                        else if (btn.modelData === "next") root.player.next()
                                        else root.player.togglePlaying()
                                    }
                                }
                            }
                        }
                    }
                }

                Item {
                    id: prog
                    visible: card.progH > 0
                    x: 18
                    y: 84
                    width: parent.width - 36
                    height: 22
                    readonly property real frac: root.player && root.player.length > 0 ? Math.max(0, Math.min(1, root.progPos / root.player.length)) : 0
                    Text {
                        id: pe
                        anchors.verticalCenter: parent.verticalCenter
                        width: 34
                        text: root.fmt(root.progPos)
                        color: "#8a8a95"
                        font.family: Config.fontFamily
                        font.pixelSize: 10
                    }
                    Text {
                        id: pt
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        horizontalAlignment: Text.AlignRight
                        width: 34
                        text: root.player ? root.fmt(root.player.length) : ""
                        color: "#8a8a95"
                        font.family: Config.fontFamily
                        font.pixelSize: 10
                    }
                    Rectangle {
                        id: trk
                        anchors.left: pe.right
                        anchors.right: pt.left
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 4
                        anchors.rightMargin: 4
                        height: seekMa.containsMouse || seekMa.pressed ? 6 : 4
                        radius: height / 2
                        color: Config.s3
                        Behavior on height { SpringAnim { token: "spatialFast" } }
                        Rectangle {
                            width: trk.width * prog.frac
                            height: parent.height
                            radius: parent.radius
                            color: Config.accent
                            Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.Linear } }
                        }
                        MouseArea {
                            id: seekMa
                            anchors.fill: parent
                            anchors.topMargin: -7
                            anchors.bottomMargin: -7
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: mouse => {
                                if (!root.player || !root.player.canSeek || root.player.length <= 0) return
                                const t = Math.max(0, Math.min(1, mouse.x / width)) * root.player.length
                                root.player.position = t
                                root.progPos = t
                                root.applyPos(t)
                            }
                        }
                    }
                }

                Column {
                    id: lyrCol
                    visible: card.hasLyr
                    x: 18
                    y: 84 + card.progH
                    width: parent.width - 36
                    spacing: 5
                    transform: Translate { y: root.slide * 22 }
                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        text: root.lineAt(root.lineIdx - 1)
                        color: "#5f5f6a"
                        font.family: Config.fontFamily
                        font.pixelSize: 12
                    }
                    Flow {
                        id: lflow
                        visible: root.wordMode
                        width: parent.width
                        opacity: 0.45 + 0.55 * (1 - root.slide)
                        Repeater {
                            model: root.curWords
                            Item {
                                id: wd
                                required property int index
                                required property var modelData
                                readonly property int st: index < root.curWord ? 2 : (index === root.curWord ? 1 : 0)
                                width: base.implicitWidth + (modelData.sp ? 5 : 0)
                                height: base.implicitHeight
                                function startWipe() {
                                    const qq = root.polled + root.lead
                                    const span = Math.max(0.05, modelData.e - modelData.t)
                                    const f = Math.max(0, Math.min(1, (qq - modelData.t) / span))
                                    wipe.from = base.implicitWidth * f
                                    wipe.duration = Math.max(60, (modelData.e - qq) * 1000)
                                    wipe.restart()
                                }
                                onStChanged: {
                                    if (st === 1) startWipe()
                                    else wipe.stop()
                                }
                                Component.onCompleted: if (st === 1) startWipe()
                                Text {
                                    id: base
                                    text: wd.modelData.s
                                    color: "#7d7d89"
                                    font.family: Config.fontFamily
                                    font.pixelSize: 16
                                    font.bold: true
                                }
                                Item {
                                    id: fill
                                    height: parent.height
                                    clip: true
                                    width: wd.st === 2 ? base.implicitWidth : 0
                                    Text {
                                        text: wd.modelData.s
                                        color: wd.st === 2 ? "#ffffff" : Config.accent
                                        font.family: Config.fontFamily
                                        font.pixelSize: 16
                                        font.bold: true
                                        Behavior on color { ColorAnimation { duration: Config.ms(200) } }
                                    }
                                }
                                NumberAnimation {
                                    id: wipe
                                    target: fill
                                    property: "width"
                                    to: base.implicitWidth
                                    easing.type: Easing.Linear
                                }
                            }
                        }
                    }
                    Text {
                        visible: !root.wordMode
                        width: parent.width
                        wrapMode: Text.WordWrap
                        maximumLineCount: 3
                        textFormat: Text.RichText
                        text: root.curHtml
                        color: "white"
                        font.family: Config.fontFamily
                        font.pixelSize: 16
                        font.bold: true
                        opacity: 0.45 + 0.55 * (1 - root.slide)
                    }
                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        text: root.lineAt(root.lineIdx + 1)
                        color: "#8a8a95"
                        font.family: Config.fontFamily
                        font.pixelSize: 12
                    }
                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        text: root.lineAt(root.lineIdx + 2)
                        color: "#5f5f6a"
                        font.family: Config.fontFamily
                        font.pixelSize: 12
                    }
                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        text: root.lineAt(root.lineIdx + 3)
                        color: "#4f4f59"
                        font.family: Config.fontFamily
                        font.pixelSize: 12
                    }
                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        text: root.lineAt(root.lineIdx + 4)
                        color: "#44444d"
                        font.family: Config.fontFamily
                        font.pixelSize: 12
                    }
                }

                Row {
                    visible: opacity > 0.02
                    opacity: hh.hovered && card.hasLyr ? 1 : 0
                    Behavior on opacity { SpringAnim { token: "effectsFast" } }
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 8
                    spacing: 4
                    Rectangle {
                        width: 22
                        height: 22
                        radius: 11
                        color: dm.containsMouse ? Config.s4 : Config.s3
                        Text { anchors.centerIn: parent; text: "−"; color: "white"; font.pixelSize: 13 }
                        MouseArea { id: dm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.setTrackOff(root.trackOff - 100) }
                    }
                    Text {
                        height: 22
                        verticalAlignment: Text.AlignVCenter
                        text: (root.trackOff > 0 ? "+" : "") + (root.trackOff / 1000).toFixed(1) + "s"
                        color: "#8a8a95"
                        font.family: Config.fontFamily
                        font.pixelSize: 11
                    }
                    Rectangle {
                        width: 22
                        height: 22
                        radius: 11
                        color: pm.containsMouse ? Config.s4 : Config.s3
                        Text { anchors.centerIn: parent; text: "+"; color: "white"; font.pixelSize: 13 }
                        MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.setTrackOff(root.trackOff + 100) }
                    }
                }

                TapHandler {
                    acceptedButtons: Qt.RightButton
                    onTapped: card.sizing = !card.sizing
                }

                SizeScrim {
                    anchors.fill: parent
                    radius: card.radius
                    k: root.musicK
                    key: "cornerMusicK"
                    open: card.sizing
                    onClosed: card.sizing = false
                }
            }
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: right
            required property var modelData
            screen: modelData
            readonly property bool active: Tools.recording || Notifs.dnd
            readonly property bool show: root.statusOn && active && modelData.name === root.toastScreen
            visible: show || bar.opacity > 0.02
            readonly property bool atBottom: Config.vAlign(root.statusPos) === "bottom"
            readonly property bool isLeft: Config.hAlign(root.statusPos) === "left"
            readonly property bool free: root.statusX >= 0 && root.statusY >= 0
            property real dragX: -1
            property real dragY: -1
            readonly property bool dragging: sdh.active
            Item { id: sfullI; anchors.fill: parent }
            anchors.top: true
            anchors.bottom: true
            anchors.left: true
            anchors.right: true
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            mask: Region { item: right.dragging ? sfullI : sbox }
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "kryptonium-corner-status"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            Item {
                id: sbox
                width: bar.width * root.statusK
                height: 40 * root.statusK
                DragHandler {
                    id: sdh
                    target: null
                    property real sx: 0
                    property real sy: 0
                    onActiveChanged: {
                        if (active) {
                            sx = sbox.x
                            sy = sbox.y
                            right.dragX = sx
                            right.dragY = sy
                        } else if (right.dragX >= 0) {
                            Config.setStyle("cornerStatusX", Math.round(right.dragX))
                            Config.setStyle("cornerStatusY", Math.round(right.dragY))
                            right.dragX = -1
                            right.dragY = -1
                        }
                    }
                    onTranslationChanged: {
                        if (!active) return
                        right.dragX = Math.max(0, Math.min(right.width - sbox.width, sx + translation.x))
                        right.dragY = Math.max(0, Math.min(right.height - sbox.height, sy + translation.y))
                    }
                }
                x: right.dragX >= 0 ? right.dragX : (right.free ? Math.min(root.statusX, parent.width - width) : (right.isLeft ? 14 : parent.width - width - 14))
                y: right.dragY >= 0 ? right.dragY : (right.free ? Math.min(root.statusY, parent.height - height) : (right.atBottom ? parent.height - height - 12 : 12))
            }

            Rectangle {
                id: bar
                parent: sbox
                x: 0
                y: 0
                property bool sizing: false
                height: 40
                width: Math.max(rowS.implicitWidth + 24, sizing ? 250 : 0)
                Behavior on width { SpringAnim { token: "spatialDefault" } }
                radius: 20
                color: Qt.alpha(Config.s1, 0.92)
                border.width: 1
                border.color: Qt.alpha("white", 0.07)
                opacity: right.show ? 1 : 0
                scale: root.statusK * (right.show ? 1 : 0.92)
                transformOrigin: Item.TopLeft
                Behavior on opacity { SpringAnim { token: "effectsDefault" } }
                Behavior on scale { SpringAnim { token: "spatialDefault" } }
                DepthSheen {}

                Row {
                    id: rowS
                    anchors.centerIn: parent
                    spacing: 8

                    Rectangle {
                        visible: Tools.recording
                        height: 26
                        width: recRow.implicitWidth + 18
                        radius: 13
                        color: Qt.alpha("#ff6b6b", recMa.containsMouse ? 0.32 : 0.2)
                        Row {
                            id: recRow
                            anchors.centerIn: parent
                            spacing: 6
                            Rectangle {
                                width: 8
                                height: 8
                                radius: 4
                                anchors.verticalCenter: parent.verticalCenter
                                color: "#ff6b6b"
                                SequentialAnimation on opacity {
                                    running: Tools.recording
                                    loops: Animation.Infinite
                                    NumberAnimation { to: 0.25; duration: 700; easing.type: Easing.InOutSine }
                                    NumberAnimation { to: 1; duration: 700; easing.type: Easing.InOutSine }
                                }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: Tools.recText
                                color: "#ffb4b4"
                                font.family: Config.fontFamily
                                font.pixelSize: 12
                                font.bold: true
                            }
                        }
                        MouseArea {
                            id: recMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Tools.record(false)
                        }
                    }

                    Rectangle {
                        visible: Notifs.dnd
                        height: 26
                        width: dndT.implicitWidth + 18
                        radius: 13
                        color: Qt.alpha(Config.accent, dndMa.containsMouse ? 0.32 : 0.2)
                        Text {
                            id: dndT
                            anchors.centerIn: parent
                            text: "🔕 DND"
                            color: Config.accent
                            font.family: Config.fontFamily
                            font.pixelSize: 12
                            font.bold: true
                        }
                        MouseArea {
                            id: dndMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Notifs.setDnd(false)
                        }
                    }
                }

                TapHandler {
                    acceptedButtons: Qt.RightButton
                    onTapped: bar.sizing = !bar.sizing
                }

                SizeScrim {
                    anchors.fill: parent
                    radius: bar.radius
                    k: root.statusK
                    key: "cornerStatusK"
                    open: bar.sizing
                    onClosed: bar.sizing = false
                }
            }
        }
    }
}
