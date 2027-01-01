pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick

Singleton {
    id: root

    property alias accent: adapter.accent
    readonly property bool depthFx: styleCfg.depth !== false
    property var surf: []
    readonly property color tintC: Qt.color(String(accent))
    readonly property real tintH: tintC.hslHue < 0 ? 0 : tintC.hslHue
    readonly property real tintS: Math.min(0.16, tintC.hslSaturation * 0.22)
    readonly property color s0: useWallpaperColors && surf.length === 6 ? surf[0] : Qt.hsla(tintH, tintS, 0.040, 1)
    readonly property color s1: useWallpaperColors && surf.length === 6 ? surf[1] : Qt.hsla(tintH, tintS, 0.075, 1)
    readonly property color s2: useWallpaperColors && surf.length === 6 ? surf[2] : Qt.hsla(tintH, tintS, 0.110, 1)
    readonly property color s3: useWallpaperColors && surf.length === 6 ? surf[3] : Qt.hsla(tintH, tintS, 0.150, 1)
    readonly property color s4: useWallpaperColors && surf.length === 6 ? surf[4] : Qt.hsla(tintH, tintS, 0.200, 1)
    readonly property color s5: useWallpaperColors && surf.length === 6 ? surf[5] : Qt.hsla(tintH, tintS, 0.260, 1)
    property alias radius: adapter.radius
    property alias fontFamily: adapter.fontFamily
    property alias fontSize: adapter.fontSize

    property alias barPosition: adapter.barPosition
    property alias barStyle: adapter.barStyle
    property alias barHeight: adapter.barHeight
    property alias barOpacity: adapter.barOpacity
    property alias barGlass: adapter.barGlass
    property alias cardOpacity: adapter.cardOpacity
    property alias glassBlur: adapter.glassBlur
    property alias panelOpacity: adapter.panelOpacity
    readonly property bool glassOn: barGlass && !!currentWallpaper
    property bool niriBlur: false
    readonly property bool sysBlur: glassOn && (Compositor.name === "hyprland" || niriBlur)
    onGlassOnChanged: applySysBlur()
    Process {
        id: niriGlass
        command: ["sh", "-c", "d=\"$1\"; c=\"$d/config.kdl\"; [ -f \"$c\" ] || exit 1; " +
            "printf '%s\\n' 'layer-rule {' '    match namespace=\"^quickshell-(controlpanel|wallpaperpanel|launcher)$\"' '    background-effect {' '        xray false' '    }' '}' > \"$d/kryptonium-glass.kdl\"; " +
            "if ! grep -qF kryptonium-glass.kdl \"$c\"; then cp \"$c\" \"$c.kryptonium-glass-bak\" || exit 1; printf '\\ninclude \"kryptonium-glass.kdl\"\\n' >> \"$c\"; added=1; fi; " +
            "niri validate >/dev/null 2>&1 || { [ \"$added\" ] && cp \"$c.kryptonium-glass-bak\" \"$c\"; : > \"$d/kryptonium-glass.kdl\"; exit 1; }",
            "sh", root.niriDir]
        onExited: code => root.niriBlur = code === 0
    }
    function applySysBlur() {
        if (glassOn && !niriBlur && Compositor.name === "niri") niriGlass.running = true
        if (sysBlur && Compositor.name === "hyprland") Quickshell.execDetached(["hyprctl", "eval", "hl.layer_rule({ name = 'kryptonium-glass', match = { namespace = '^quickshell-(controlpanel|wallpaperpanel|launcher)$' }, blur = true, ignore_alpha = 0.15 })"])
    }
    onSysBlurChanged: applySysBlur()
    readonly property color cardS2: glassOn ? Qt.rgba(0.04, 0.06, 0.09, cardOpacity / 100 * 0.85) : s2
    readonly property color cardS3: glassOn ? Qt.rgba(0.04, 0.06, 0.09, cardOpacity / 100) : s3
    readonly property color cardS4: glassOn ? Qt.rgba(0.04, 0.06, 0.09, Math.min(1, cardOpacity / 100 + 0.15)) : s4

    property alias showWorkspaces: adapter.showWorkspaces
    property alias showWeather: adapter.showWeather
    property alias showMedia: adapter.showMedia
    property alias showTray: adapter.showTray
    property alias showCava: adapter.showCava
    property alias showDate: adapter.showDate

    property alias useWallpaperColors: adapter.useWallpaperColors
    property alias currentWallpaper: adapter.currentWallpaper
    property alias paletteScheme: adapter.paletteScheme

    property alias pinnedApps: adapter.pinnedApps
    property alias dockAutoHide: adapter.dockAutoHide
    property alias dockEnabled: adapter.dockEnabled
    property alias dockPosition: adapter.dockPosition
    property alias dockIconSize: adapter.dockIconSize
    property alias clock24: adapter.clock24
    property alias clipMax: adapter.clipMax
    property alias launcherScale: adapter.launcherScale
    readonly property string hourFmt: clock24 ? "HH" : "hh"
    readonly property string timeFmt: clock24 ? "HH:mm" : "hh:mm"
    readonly property string timeFmtAP: clock24 ? "HH:mm" : "hh:mm AP"
    readonly property string timeFmtS: clock24 ? "HH:mm:ss" : "hh:mm:ss AP"

    property bool desktopEditMode: false
    property string desktopPresetName: ""
    property int desktopPresetTick: 0
    property alias desktopWidgets: adapter.desktopWidgets

    onBarPositionChanged: {
        if (dockPosition === barPosition) {
            const rest = ["bottom", "top", "left", "right"].filter(p => p !== barPosition)
            dockPosition = rest[0]
        }
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/kryptonium/config.json"
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) writeAdapter()
        }

        JsonAdapter {
            id: adapter
            property string accent: "#818181"
            property int radius: 12
            property string fontFamily: "sans-serif"
            property int fontSize: 13

            property int barHeight: 40
            property string barPosition: "top"
            property string barStyle: "split"
            property int barOpacity: 76
            property bool barGlass: true
            property int cardOpacity: 40
            property int glassBlur: 50
            property int panelOpacity: 55

            property bool showWorkspaces: true
            property bool showWeather: true
            property bool showMedia: true
            property bool showTray: true
            property bool showCava: true
            property bool showDate: false

            property bool useWallpaperColors: false
            property string currentWallpaper: ""
            property string paletteScheme: "scheme-tonal-spot"

            property var pinnedApps: ["kitty", "firefox", "code"]
            property bool dockAutoHide: true
            property bool dockEnabled: true
            property string dockPosition: "bottom"
            property int dockIconSize: 48
            property bool clock24: false
            property int clipMax: 750
            property int launcherScale: 100

            property var desktopWidgets: ({})
        }
    }

    Process {
        id: accentProc
        property string runningFor: ""
        stdout: StdioCollector {
            onStreamFinished: {
                try { if (root.useWallpaperColors) { const o = JSON.parse(text); root.accent = o.accent; root.surf = o.surf || [] } } catch (e) {}
            }
        }
        stderr: SplitParser {
            onRead: line => console.warn("[wallpaper colors]", line)
        }
        onExited: (code, status) => {
            if (root.colorWall !== runningFor) root.runAccentFor(root.colorWall)
        }
    }

    function runAccentFor(wallpaper) {
        accentProc.runningFor = wallpaper
        accentProc.command = ["python3", genPath, "accent", "value", wallpaper, "scheme", paletteScheme, "mode", themeMode]
        accentProc.running = true
    }

    function syncWallpaperColors() {
        if (colorWall.length === 0) return
        if (accentProc.running) return
        runAccentFor(colorWall)
    }

    onColorWallChanged: {
        if (useWallpaperColors) syncWallpaperColors()
        if (lockCfg.depthAuto && colorWall !== "") genDepth()
    }
    property string depthStatus: ""
    property bool depthBusy: false
    property string depthFor: ""
    function genDepth() {
        if (colorWall === "" || depthBusy) return
        let h = 5381; for (const ch of colorWall) h = ((h << 5) + h + ch.charCodeAt(0)) >>> 0
        depthFor = Quickshell.env("HOME") + "/.cache/kryptonium/depth-" + h.toString(16) + ".png"
        depthStatus = "Working..."
        depthBusy = true
        depthProc.command = ["sh", "-c", "mkdir -p \"${2%/*}\"; [ -s \"$2\" ] && exit 0; command -v rembg >/dev/null || exit 127; rembg i \"$1\" \"$2\"", "sh", colorWall, depthFor]
        depthProc.running = true
    }
    Process {
        id: depthProc
        stderr: SplitParser { onRead: line => console.warn("[depth]", line) }
        onExited: code => {
            root.depthBusy = false
            if (code === 0) { root.depthStatus = "Done"; root.setLock("depth", root.depthFor) }
            else root.depthStatus = code === 127 ? "rembg is not installed" : "Failed, see qs log"
        }
    }

    readonly property string path: Quickshell.env("HOME") + "/.local/state/kryptonium/ui.json"

    property var screens: ({})

    property string launcherPos: "top"
    property string launcherLayout: "island"
    property var launcherPins: []
    function setLauncherLayout(v) { launcherLayout = v; saveTimer.restart() }
    function togglePin(id) {
        const a = launcherPins.slice()
        const i = a.indexOf(id)
        if (i >= 0) a.splice(i, 1)
        else a.push(id)
        launcherPins = a
        saveTimer.restart()
    }
    property string controlPos: "top-right"
    property string wallpaperPos: "top"

    property string barVariant: "island"
    property string barRightClick: "panel"
    function setBarRightClick(v) { barRightClick = v; saveTimer.restart() }
    property string barLayout: "classic"
    function setBarLayout(v) { barLayout = v; saveTimer.restart() }
    property string primaryScreen: ""
    property bool welcomeDone: false
    property string lang: "en"
    function setLang(v) { lang = v; saveTimer.restart() }
    function isSelf(id) { return /^(org\.)?quickshell$|^kryptonium/i.test(id || "") }
    function setWelcomeDone(v) { welcomeDone = v; saveTimer.restart() }
    function setPrimaryScreen(n) { primaryScreen = n; saveTimer.restart() }
    readonly property var primary: {
        const l = Quickshell.screens
        for (let i = 0; i < l.length; i++) if (l[i].name === primaryScreen) return l[i]
        return l.length > 0 ? l[0] : null
    }
    property string notes: ""
    function setNotes(v) { notes = v; saveTimer.restart() }
    property bool barPopouts: true
    function setBarPopouts(v) { barPopouts = v; saveTimer.restart() }
    property bool controlHover: true
    function setControlHover(v) { controlHover = v; saveTimer.restart() }
    property string controlLayout: "island"
    property string wallpaperLayout: "carousel"
    property string settingsLayout: "sidebar"
    function setSettingsLayout(v) { settingsLayout = v; saveTimer.restart() }
    property string wallpaperAnim: "cascade"
    property int wallpaperWheel: 4
    readonly property bool barFlat: barVariant === "flat"
    readonly property bool barSolid: barVariant === "solid" || barVariant === "noctalia"
    property var notifCfg: ({ toasts: true, pos: "top-right", timeout: 6, max: 4, dnd: false, body: true, actions: true })
    property var islandCfg: ({ openOn: "hover", delay: 120, grow: true, style: "black", opacity: 1, top: 6, border: true, flash: true, peek: true, weatherCompact: true, weatherRow: true, btns: ["launcher", "wallpaper", "weather", "control", "settings", "lock"] })
    readonly property bool dyn: barVariant === "dynamic"
    readonly property string ctlLayout: dyn ? "island" : controlLayout
    readonly property string ctlPos: dyn ? "top-center" : controlPos
    property var liveCfg: ({ on: false, path: "", speed: 1, fit: "fill", lock: true, pauseBat: true })
    property bool liveFrameReady: false
    readonly property string liveFrame: Quickshell.env("HOME") + "/.cache/kryptonium/live-" + (() => { let h = 5381; for (const c of liveCfg.path) h = ((h << 5) + h + c.charCodeAt(0)) >>> 0; return h.toString(16) })() + ".png"
    readonly property string colorWall: liveCfg.on && liveFrameReady ? liveFrame : currentWallpaper
    readonly property string livePath: liveCfg.on ? liveCfg.path : ""
    onLivePathChanged: {
        liveFrameReady = false
        frameProc.running = false
        if (livePath !== "") frameProc.running = true
    }
    Process {
        id: frameProc
        command: ["sh", "-c", "mkdir -p \"${2%/*}\"; [ -s \"$2\" ] && exit 0; if command -v ffmpeg >/dev/null; then ffmpeg -nostdin -y -loglevel error -ss 1 -i \"$1\" -frames:v 1 \"$2\" || ffmpeg -nostdin -y -loglevel error -i \"$1\" -frames:v 1 \"$2\"; elif command -v mpv >/dev/null; then d=$(mktemp -d) && mpv --no-audio --frames=1 --vo=image --vo-image-format=png --vo-image-outdir=\"$d\" \"$1\" >/dev/null 2>&1 && mv \"$d\"/*.png \"$2\"; else echo 'install ffmpeg or mpv' >&2; exit 127; fi", "sh", root.livePath, root.liveFrame]
        stderr: SplitParser { onRead: line => console.warn("[live frame]", line) }
        onExited: code => root.liveFrameReady = code === 0
    }
    readonly property bool liveBatPause: liveCfg.pauseBat && UPower.onBattery
    function setLive(k, v) { const c = Object.assign({}, liveCfg); c[k] = v; liveCfg = c; saveTimer.restart() }
    function setIsland(k, v) { const c = Object.assign({}, islandCfg); c[k] = v; islandCfg = c; saveTimer.restart() }
    function iconSrc(n) {
        const fb = Quickshell.iconPath("application-x-executable", true)
        if (!n) return fb
        if (n.charAt(0) === "/") return "file://" + n
        return Quickshell.iconPath(n, true) || Quickshell.iconPath(n.toLowerCase(), true) || fb
    }
    function setNotif(k, v) { const c = Object.assign({}, notifCfg); c[k] = v; notifCfg = c; saveTimer.restart() }
    property var fxCfg: ({ bloom: true, shimmer: true, cascade: true, lift: true, ripple: true, spot: true })
    property var dockCfg: ({ style: "pill", magnify: true, strength: 70, dots: true, reveal: "expand" })
    property var dockReserve: ({})
    function setDockReserve(n, v) {
        if ((dockReserve[n] || 0) === v) return
        const c = Object.assign({}, dockReserve)
        c[n] = v
        dockReserve = c
    }
    function snapPx(v, scr) {
        const r = scr && scr.devicePixelRatio ? scr.devicePixelRatio : 1
        let k = 1
        for (let i = 1; i <= 8; i++) {
            if (Math.abs(r * i - Math.round(r * i)) < 0.001) { k = i; break }
        }
        return Math.max(k, Math.round(v / k) * k)
    }
    function edgeInset(side, name) {
        if (barVariant === "dynamic") return 0
        const bt = barThick[name] !== undefined ? barThick[name] : barHeight
        if (barPosition === side) return bt + barGap
        return 0
    }
    function inset(side, name) {
        return edgeInset(side, name) + (dockPosition === side ? (dockReserve[name] || 0) : 0)
    }
    function setDock(k, v) { const c = Object.assign({}, dockCfg); c[k] = v; dockCfg = c; saveTimer.restart() }
    property var styleCfg: ({ motion: "expressive", speed: 100, bounce: 100, sliderK: 100, switchIcons: true, wavy: true, waveThick: 4, shape: "default", shapeWidgets: true })
    function widgetShape(k) { const m = styleCfg.wshape; return (m && m[k]) ? m[k] : "default" }
    function setWidgetShape(k, v) { const c = Object.assign({}, styleCfg); const m = Object.assign({}, c.wshape || {}); m[k] = v; c.wshape = m; styleCfg = c; saveTimer.restart() }
    function setStyle(k, v) { const c = Object.assign({}, styleCfg); c[k] = v; styleCfg = c; saveTimer.restart() }
    Process { id: animProc }
    function applyHyprAnim() {
        if (Compositor.name !== "hyprland") return
        animProc.running = false
        animProc.command = styleCfg.hyprAnim === "smooth" ? ["sh", "-c", 'hyprctl eval "$(sed "s/__K__/$1/g" "$2")" >/dev/null 2>&1', "_", String(100 / Math.max(50, styleCfg.hyprSpeed || 100)), Quickshell.env("HOME") + "/.config/quickshell/kryptonium/hypr-anim.lua"] : ["hyprctl", "reload"]
        animProc.running = true
    }
    function setHyprAnim(m, sp) { const c = Object.assign({}, styleCfg); c.hyprAnim = m; c.hyprSpeed = sp; styleCfg = c; saveTimer.restart(); animTimer.restart() }
    Timer { id: animTimer; interval: 400; onTriggered: applyHyprAnim() }
    Timer { interval: 3500; running: true; onTriggered: if (styleCfg.hyprAnim === "smooth") applyHyprAnim() }
    Process { id: termProc }
    Timer { id: termTimer; interval: 350; onTriggered: { termProc.running = false; termProc.command = ["python3", Quickshell.env("HOME") + "/.config/quickshell/kryptonium/termprefs.py", JSON.stringify(styleCfg.term || {})]; termProc.running = true } }
    function setTerm(k, v) { const c = Object.assign({}, styleCfg); const t = Object.assign({}, c.term || {}); t[k] = v; c.term = t; styleCfg = c; saveTimer.restart(); termTimer.restart() }
    Process { id: promptProc }
    function applyPrompt() { promptProc.running = false; promptProc.command = ["python3", Quickshell.env("HOME") + "/.config/quickshell/kryptonium/termprefs.py", "--starship", "" + accent]; promptProc.running = true }
    function setHyprGlass(v) { const c = Object.assign({}, styleCfg); c.hyprGlass = v; styleCfg = c; saveTimer.restart(); Effects.radius = v ? 12 : 0; Effects.ring = v ? 2 : Effects.ring; Effects.blur = v }
    function applyGlassTerm() { const c = Object.assign({}, styleCfg); c.term = { pad: 20, cursor: "beam", trail: true }; Effects.opacity = 90; Effects.blur = true; styleCfg = c; saveTimer.restart(); termTimer.restart() }
    Process { id: curProc }
    function applyCursor() {
        const n = styleCfg.cursor
        if (!n) return
        curProc.running = false
    curProc.command = ["sh", "-c", '[ "$3" = hyprland ] && hyprctl setcursor "$1" "$2" >/dev/null 2>&1; python3 "$4" "$3" "$1" "$2" >/dev/null 2>&1; gsettings set org.gnome.desktop.interface cursor-theme "$1" 2>/dev/null; gsettings set org.gnome.desktop.interface cursor-size "$2" 2>/dev/null', "_", n, String(styleCfg.cursorSize || 24), Compositor.name, Quickshell.env("HOME") + "/.config/quickshell/kryptonium/cursor.py"]
        curProc.running = true
    }
    function setCursor(n, s) { const c = Object.assign({}, styleCfg); c.cursor = n; c.cursorSize = s; styleCfg = c; saveTimer.restart(); applyCursor() }
    Timer { interval: 3000; running: true; onTriggered: applyCursor() }
    function setMotionStyle(m) { const c = Object.assign({}, styleCfg); c.motion = m; c.bounce = m === "expressive" ? 100 : 35; styleCfg = c; saveTimer.restart() }
    function resetMotion() { const c = Object.assign({}, styleCfg); c.motion = "expressive"; c.speed = 100; c.bounce = 100; styleCfg = c; saveTimer.restart() }
    function resetComponents() { const c = Object.assign({}, styleCfg); c.sliderK = 100; c.switchIcons = true; c.wavy = true; c.waveThick = 4; styleCfg = c; saveTimer.restart() }
    function setFx(k, v) { const c = Object.assign({}, fxCfg); c[k] = v; fxCfg = c; saveTimer.restart() }
    property var introCfg: ({ lock: "curtain", bar: "pop" })
    function setIntro(k, v) { const c = Object.assign({}, introCfg); c[k] = v; introCfg = c; saveTimer.restart() }
    property var wsCfg: ({ style: "numbers", preview: true, thumbs: true })
    function setWs(k, v) { const c = Object.assign({}, wsCfg); c[k] = v; wsCfg = c; saveTimer.restart() }
    property var solidCfg: ({ len: 100, pos: 50, gap: 0 })
    function setSolid(k, v) { const c = Object.assign({}, solidCfg); c[k] = v; solidCfg = c; saveTimer.restart() }
    property var barWidgets: ({ cpu: false, ram: false, temp: false, net: false, battery: false, volume: false, calendar: false, script: false })
    function setBarWidget(k, v) { const c = Object.assign({}, barWidgets); c[k] = v; barWidgets = c; saveTimer.restart() }
    property bool barEdit: false
    property var barMini: [
        { k: "cpu", s: "end" }, { k: "ram", s: "end" }, { k: "temp", s: "end" }, { k: "net", s: "end" },
        { k: "battery", s: "end" }, { k: "volume", s: "end" }, { k: "calendar", s: "end" }, { k: "script", s: "end" }
    ]
    function moveBarMini(k, idx) {
        const arr = barMini.slice()
        const i = arr.findIndex(m => m.k === k)
        if (i < 0) return
        const me = arr[i]
        const same = arr.filter(m => m.s === me.s && barWidgets[m.k] && m.k !== k)
        arr.splice(i, 1)
        let at = arr.length
        if (idx < same.length) at = arr.indexOf(same[idx])
        else if (same.length > 0) at = arr.indexOf(same[same.length - 1]) + 1
        arr.splice(at, 0, me)
        barMini = arr
        saveTimer.restart()
    }
    function flipBarMini(k) {
        const nx = { start: "mid", mid: "end", end: "start" }
        barMini = barMini.map(m => m.k === k ? { k: m.k, s: nx[m.s], z: m.z || 1 } : m)
        saveTimer.restart()
    }
    function sizeBarMini(k, d) {
        barMini = barMini.map(m => m.k === k ? { k: m.k, s: m.s, z: Math.max(0.7, Math.min(1.3, Math.round(((m.z || 1) + d) * 10) / 10)) } : m)
        saveTimer.restart()
    }
    property var nocCfg: ({ len: 62, pos: 50, gap: 8 })
    function setNoc(k, v) { const c = Object.assign({}, nocCfg); c[k] = v; nocCfg = c; saveTimer.restart() }
    property var pillCfg: ({ widget: -1, ws: -1 })
    function setPill(k, v) { const c = Object.assign({}, pillCfg); c[k] = v; pillCfg = c; saveTimer.restart() }
    property string animLevel: "full"
    readonly property real animK: animLevel === "off" ? 0 : (animLevel === "lite" ? 0.55 : 1)
    function ms(v) { return Math.round(v * animK * 100 / Math.max(25, styleCfg.speed)) }
    readonly property int rSm: Math.round(radius * 0.5)
    readonly property int rMd: radius
    readonly property int rLg: radius + 4
    readonly property int rXl: radius + 16
    readonly property int spXs: 4
    readonly property int spSm: 8
    readonly property int spMd: 12
    readonly property int spLg: 16
    readonly property int spXl: 24
    readonly property int fsCaption: 11
    readonly property int fsBody: 13
    readonly property int fsTitle: 16
    readonly property int fsHeader: 20
    readonly property int dFast: ms(160)
    readonly property int dNormal: ms(320)
    readonly property int dSlow: ms(540)
    readonly property real bnc: Math.max(0, styleCfg.bounce / 100)
    readonly property real sliderK: Math.max(0.5, styleCfg.sliderK / 100)
    readonly property var curSpatial: [0.38, 1 + 0.21 * bnc, 0.22, 1, 1, 1]
    readonly property var curSpring: [0.42, 1 + 0.67 * bnc, 0.21, 0.9, 1, 1]
    readonly property var curEffects: [0.34, 0.8, 0.34, 1, 1, 1]
    readonly property var curOut: [0.16, 1, 0.3, 1, 1, 1]
    readonly property var curIn: [0.4, 0, 0.2, 1, 1, 1]
    readonly property real spSpeed: Math.max(0.5, Math.min(2, styleCfg.speed / 100))
    readonly property real spBounce: Math.max(0, Math.min(2, styleCfg.bounce / 100))
    readonly property var springTok: ({ lnSize: [150, 0.7], lnItem: [260, 0.68], ctlReveal: [55, 0.9], ctlPanel: [110, 0.78], ctlTab: [230, 0.72], ctlTile: [300, 0.62], spatialFast: [800, 0.6], spatialDefault: [380, 0.8], spatialSlow: [200, 0.8], islandOpen: [420, 0.58], islandClose: [360, 0.78], pillLead: [900, 0.85], pillTrail: [240, 0.9], effectsFast: [3800, 1], effectsDefault: [1600, 1], effectsSlow: [800, 1] })
    function springK(t) { return (springTok[t] || springTok.spatialDefault)[0] * spSpeed * spSpeed }
    function springZ(t) { const z = (springTok[t] || springTok.spatialDefault)[1]; return Math.max(0.25, Math.min(1, 1 - (1 - z) * spBounce)) }
    function springQs(t) { return springK(t) / 79.4 }
    function springQd(t) { return 2 * springZ(t) * Math.sqrt(springK(t)) / 75.4 * 0.93 }
    function setAnimLevel(v) { animLevel = v; saveTimer.restart() }
    readonly property var solidEff: barVariant === "noctalia" ? nocCfg : solidCfg
    function setSolidEff(k, v) { if (barVariant === "noctalia") setNoc(k, v); else setSolid(k, v) }
    property var barThick: ({})
    function setBarThick(n, v) {
        if (barThick[n] === v) return
        const c = Object.assign({}, barThick)
        c[n] = v
        barThick = c
    }
    readonly property int barGap: barVariant === "floating" ? 10 : (barSolid ? solidEff.gap : 0)
    readonly property bool barPill: barVariant === "floating" || barVariant === "rail" || barVariant === "noctalia"

    function setBarVariant(v) {
        barVariant = v
        if (v === "rail") barPosition = "left"
        else if (barPosition === "left" || barPosition === "right") barPosition = "top"
        barStyle = (v === "joined" || v === "flat") ? "joined" : "split"
        saveTimer.restart()
    }
    function setControlLayout(v) { controlLayout = v; saveTimer.restart() }
    readonly property var presetKeys: ["accent", "radius", "fontFamily", "fontSize", "barHeight", "barPosition", "barStyle", "barOpacity", "barGlass", "cardOpacity", "glassBlur", "panelOpacity", "showWorkspaces", "showWeather", "showMedia", "showTray", "showCava", "showDate", "useWallpaperColors", "paletteScheme", "dockAutoHide", "dockEnabled", "dockPosition", "dockIconSize", "clock24", "desktopWidgets", "launcherPos", "launcherLayout", "controlPos", "wallpaperPos", "barVariant", "barLayout", "barRightClick", "solidCfg", "nocCfg", "barWidgets", "barMini", "wsCfg", "introCfg", "fxCfg", "styleCfg", "dockCfg", "notifCfg", "islandCfg", "liveCfg", "controlLayout", "controlHover", "barPopouts", "wallpaperLayout", "wallpaperWheel", "wallpaperAnim", "wallpaperRealBlur", "lockCfg", "backdropCfg", "themeMode", "pillCfg", "animLevel", "settingsLayout"]
    function capture() {
        const o = {}
        for (const k of presetKeys) { const v = root[k]; if (v !== undefined) o[k] = JSON.parse(JSON.stringify(v)) }
        o.wall = currentWallpaper
        return o
    }
    function applyPreset(o) {
        for (const k of presetKeys) {
            const v = o[k]
            if (v === undefined) continue
            root[k] = (v !== null && typeof v === "object" && !Array.isArray(v)) ? Object.assign({}, root[k], v) : v
        }
        saveTimer.restart()
    }
    function setWallpaperLayout(v) { wallpaperLayout = v; saveTimer.restart() }
    property bool wallpaperRealBlur: false
    function setWallpaperRealBlur(v) { wallpaperRealBlur = v; saveTimer.restart() }
    property var backdropCfg: ({ on: false, mode: "wallpaper", blur: 64, dim: 35, tint: "#000000", color: "#14141c" })
    function setBackdrop(k, v) { const c = Object.assign({}, backdropCfg); c[k] = v; backdropCfg = c; saveTimer.restart() }
    property bool backdropRuleOk: false
    readonly property string niriDir: Quickshell.env("HOME") + "/.config/niri"
    function checkBackdropRule() {
        ruleCheck.command = ["sh", "-c", "d=\"$1\"; if grep -qs 'kryptonium-backdrop' \"$d/config.kdl\" || { [ -f \"$d/kryptonium.kdl\" ] && grep -qs 'kryptonium.kdl' \"$d/config.kdl\"; }; then echo yes; else echo no; fi", "sh", niriDir]
        ruleCheck.running = true
    }
    function installBackdropRule() {
        ruleInstall.command = ["sh", "-c",
            "d=\"$1\"; mkdir -p \"$d\"; " +
            "printf '%s\\n' 'layer-rule {' '    match namespace=\"^kryptonium-backdrop$\"' '    place-within-backdrop true' '}' > \"$d/kryptonium.kdl\"; " +
            "if ! grep -qs 'kryptonium.kdl' \"$d/config.kdl\"; then cp \"$d/config.kdl\" \"$d/config.kdl.kryptonium-bak\" 2>/dev/null; printf '\\ninclude \"kryptonium.kdl\"\\n' >> \"$d/config.kdl\"; fi",
            "sh", niriDir]
        ruleInstall.running = true
    }
    Process { id: ruleCheck; stdout: StdioCollector { onStreamFinished: root.backdropRuleOk = text.trim() === "yes" } }
    Process { id: ruleInstall; onExited: root.checkBackdropRule() }
    signal lockFxDemo()
    property var lockCfg: ({
        custom: false, blur: 48, dim: 30, frost: 12, card: 55, sync: true, color: "#a8c7fa", anim: "rise", name: "",
        sides: { clock: "on", weather: "on", system: "on", stats: "on", controls: "on", media: "on", power: "on", notifs: "on" },
        glass: true, glassRefract: 60, glassBlur: 40, glassTint: 10, pFont: "", pWeight: "bold", pScale: 100, depth: "",
        order: ["clock", "weather", "system", "stats", "controls", "media", "power"],
        pos: {}, posF: {},
        layout: "iphone", shotBg: true, floatW: 78, floatH: 72, panelOp: 45,
        rot: {}, size: {}, clockGlass: false, clockLiquid: true, clockStyle: "line", depthAuto: false,
        indicator: "dots", typeFx: "pop", errorFx: "shake", unlockFx: "fade"
    })
    function setLock(k, v) { const c = Object.assign({}, lockCfg); c[k] = v; lockCfg = c; saveTimer.restart() }
    function setLockPos(id, x, y) {
        const key = lockCfg.layout === "floating" ? "posF" : "pos"
        const p = Object.assign({}, lockCfg[key] || {}); p[id] = { x: x, y: y }
        setLock(key, p)
    }
    function setLockRot(id, deg) {
        const r = Object.assign({}, lockCfg.rot || {}); r[id] = deg
        setLock("rot", r)
    }
    function setLockSize(id, sx, sy) {
        const s = Object.assign({}, lockCfg.size || {}); s[id] = { x: sx, y: sy }
        setLock("size", s)
    }
    function resetLockLayout() {
        const c = Object.assign({}, lockCfg); c.pos = {}; c.posF = {}; c.rot = {}; c.size = {}; lockCfg = c; saveTimer.restart()
    }
    function setLockSide(id, side) {
        const s = Object.assign({}, lockCfg.sides); s[id] = side
        setLock("sides", s)
    }
    function moveLock(id, dir) {
        const o = lockCfg.order.slice()
        const i = o.indexOf(id), j = i + dir
        if (i < 0 || j < 0 || j >= o.length) return
        const t = o[i]; o[i] = o[j]; o[j] = t
        setLock("order", o)
    }
    function setWallpaperAnim(v) { wallpaperAnim = v; saveTimer.restart() }
    function setWallpaperWheel(v) { wallpaperWheel = v; saveTimer.restart() }

    function screenValue(name, key, def) {
        const s = screens[name]
        return (s && s[key] !== undefined) ? s[key] : def
    }
    function barScale(name)  { return screenValue(name, "barScale", 100) }
    function dockScale(name) { return screenValue(name, "dockScale", 100) }
    function autoFit(name)   { return screenValue(name, "autoFit", true) }

    function setScreen(name, key, value) {
        const all = Object.assign({}, screens)
        all[name] = Object.assign({}, all[name] || {})
        all[name][key] = value
        screens = all
        saveTimer.restart()
    }

    function setPanelPos(which, pos) {
        if (which === "launcher") launcherPos = pos
        else if (which === "control") controlPos = pos
        else if (which === "wallpaper") wallpaperPos = pos
        saveTimer.restart()
    }

    function hAlign(pos) {
        return pos.indexOf("left") >= 0 ? "left" : (pos.indexOf("right") >= 0 ? "right" : "center")
    }
    function vAlign(pos) {
        return pos.indexOf("top") === 0 ? "top" : (pos.indexOf("bottom") === 0 ? "bottom" : "center")
    }
    function posX(pos, parentW, w, m) {
        const h = hAlign(pos)
        return h === "left" ? m : (h === "right" ? parentW - w - m : (parentW - w) / 2)
    }
    function posY(pos, parentH, h, m) {
        const v = vAlign(pos)
        return v === "top" ? m : (v === "bottom" ? parentH - h - m : (parentH - h) / 2)
    }
    function slideY(pos) {
        const v = vAlign(pos)
        return v === "top" ? -1 : (v === "bottom" ? 1 : 0)
    }
    function slideX(pos) {
        if (slideY(pos) !== 0) return 0
        const h = hAlign(pos)
        return h === "left" ? -1 : (h === "right" ? 1 : 0)
    }
    function origin(pos) {
        const v = vAlign(pos), h = hAlign(pos)
        if (v === "top") return h === "left" ? Item.TopLeft : (h === "right" ? Item.TopRight : Item.Top)
        if (v === "bottom") return h === "left" ? Item.BottomLeft : (h === "right" ? Item.BottomRight : Item.Bottom)
        return h === "left" ? Item.Left : (h === "right" ? Item.Right : Item.Center)
    }

    property bool tplMaster: false
    property var tplEnabled: ({})
    property string themeMode: "dark"
    property string tplStatus: ""
    property string tplError: ""
    property string tplInfo: ""
    property bool tplPending: false
    property bool tplShowAll: true
    property bool tplScanning: false
    property var tplCatalog: []
    readonly property var tplVisible: tplCatalog
        .filter(t => t.installed || tplShowAll || tplEnabled[t.id] === true)
        .sort((a, b) => (b.installed - a.installed) || a.name.localeCompare(b.name))
    readonly property string themeBase: Quickshell.env("HOME") + "/.config/kryptonium"

    readonly property string genPath: Quickshell.shellPath("themegen.py")

    function tplIsOn(id) { return tplEnabled[id] === true }

    function setTpl(id, on) {
        const all = Object.assign({}, tplEnabled)
        all[id] = on
        tplEnabled = all
        saveTimer.restart()
        scheduleApply()
    }
    function selectInstalled() {
        const all = Object.assign({}, tplEnabled)
        for (const t of tplCatalog) if (t.installed) all[t.id] = true
        tplEnabled = all
        tplMaster = true
        saveTimer.restart()
        scheduleApply()
    }
    function setTplMaster(on) { tplMaster = on; saveTimer.restart(); scheduleApply() }
    function setThemeMode(m) { themeMode = m; saveTimer.restart(); scheduleApply() }
    function setTplShowAll(on) { tplShowAll = on; saveTimer.restart() }

    function scheduleApply() { applyTimer.restart() }
    Timer { id: applyTimer; interval: 700; onTriggered: root.applyThemes(false) }

    function shq(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'" }

    function scriptSetup() {
        return "command -v python3 >/dev/null 2>&1 || { echo 'python3 not found, install it first' >&2; exit 127; }\n"
    }

    function rescanTemplates() {
        if (scanProc.running) return
        tplScanning = true
        scanProc.command = ["sh", "-c", scriptSetup() + "exec python3 " + shq(genPath) + " list\n"]
        scanProc.running = true
    }
    Process {
        id: scanProc
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.tplCatalog = JSON.parse(text) }
                catch (e) { console.log("ThemeSync: scan output not understood:", text.slice(0, 200)) }
            }
        }
        stderr: StdioCollector {
            onStreamFinished: if (text.trim()) console.log("ThemeSync scan:", text.trim())
        }
        onExited: (code, status) => {
            root.tplScanning = false
            if (code === 127) root.tplError = "python3 not found, install it to use Templates"
        }
    }
    Timer { interval: 1500; running: true; onTriggered: { root.rescanTemplates(); if (root.useWallpaperColors) root.syncWallpaperColors() } }

    function applyThemes(force) {
        if (!tplMaster && !force) { tplStatus = "Sync is off"; return }
        const ids = Object.keys(tplEnabled).filter(k => tplEnabled[k] === true)
        if (ids.length === 0) { tplStatus = "No app selected"; return }
        if (themeProc.running) { tplPending = true; return }

        let accentStr = String(root.accent)
        if (accentStr.length === 9) accentStr = "#" + accentStr.slice(3)
        const useImg = false
        const scheme = paletteScheme || "scheme-tonal-spot"

        const sh = scriptSetup()
            + "exec python3 " + shq(genPath) + " apply"
            + " enabled " + shq(ids.join(","))
            + " source " + (useImg ? "image value " + shq(currentWallpaper) : "hex value " + shq(accentStr))
            + " fallback " + shq(accentStr)
            + " scheme " + shq(scheme)
            + " mode " + themeMode + "\n"

        tplError = ""
        tplInfo = ""
        tplStatus = "Applying..."
        themeProc.command = ["sh", "-c", sh]
        themeProc.running = true
    }

    Process {
        id: themeProc
        stdout: StdioCollector {
            onStreamFinished: root.tplInfo = text.trim()
        }
        stderr: StdioCollector {
            onStreamFinished: {
                root.tplError = text.trim()
                if (root.tplError) console.log("ThemeSync:", root.tplError)
            }
        }
        onExited: (code, status) => {
            const t = Qt.formatTime(new Date(), "hh:mm:ss")
            root.tplStatus = code === 0 ? "Applied at " + t
                : code === 3 ? "Applied at " + t + " (from the accent color, wallpaper unreadable)"
                : "Failed (exit code " + code + ")"
            if (root.tplPending) { root.tplPending = false; root.scheduleApply() }
        }
    }

    Connections {
        target: root
        function onCurrentWallpaperChanged() { root.scheduleApply() }
        function onPaletteSchemeChanged() { if (root.useWallpaperColors) root.syncWallpaperColors(); root.scheduleApply() }
        function onUseWallpaperColorsChanged() {
            if (root.useWallpaperColors) {
                root.syncWallpaperColors()
                if (!root.tplMaster) root.selectInstalled()
            }
            root.scheduleApply()
        }
        function onAccentChanged() { root.scheduleApply() }
    }

    FileView { id: file; path: root.path; blockLoading: true; printErrors: false }
    Process { id: saver }
    Timer { id: saveTimer; interval: 400; onTriggered: root.save() }

    function save() {
        if (saver.running) { saveTimer.restart(); return }
        const data = JSON.stringify({
            screens: screens,
            launcherPos: launcherPos,
            launcherLayout: launcherLayout,
            launcherPins: launcherPins,
            controlPos: controlPos,
            wallpaperPos: wallpaperPos,
            barVariant: barVariant,
            barLayout: barLayout,
            barRightClick: barRightClick,
            solidCfg: solidCfg,
            nocCfg: nocCfg,
            barWidgets: barWidgets,
            barMini: barMini,
            wsCfg: wsCfg,
            introCfg: introCfg,
            fxCfg: fxCfg,
            styleCfg: styleCfg,
            dockCfg: dockCfg,
            notifCfg: notifCfg,
            islandCfg: islandCfg,
            liveCfg: liveCfg,
            controlLayout: controlLayout,
            controlHover: controlHover,
            barPopouts: barPopouts,
            notes: notes,
            primaryScreen: primaryScreen,
            welcomeDone: welcomeDone,
            lang: lang,
            wallpaperLayout: wallpaperLayout,
            settingsLayout: settingsLayout,
            wallpaperWheel: wallpaperWheel,
            wallpaperAnim: wallpaperAnim,
            wallpaperRealBlur: wallpaperRealBlur,
            lockCfg: lockCfg,
            backdropCfg: backdropCfg,
            tplMaster: tplMaster,
            tplEnabled: tplEnabled,
            themeMode: themeMode,
            tplShowAll: tplShowAll,
            pillCfg: pillCfg,
            animLevel: animLevel
        }, null, 2)
        saver.command = ["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && printf '%s' \"$2\" > \"$1\"", "sh", path, data]
        saver.running = true
    }

    function firstRunDefaults() {
        tplMaster = true
        const e = { livepty: true, kitty: true }
        if (["niri", "mango", "hyprland"].indexOf(Compositor.name) >= 0) e[Compositor.name] = true
        tplEnabled = e
        saveTimer.restart()
    }

    Component.onCompleted: {
        if (barVariant === "frame") barVariant = "island"
        checkBackdropRule()
        Qt.callLater(applySysBlur)
        try {
            const raw = file.text()
            if (!raw) { firstRunDefaults(); return }
            const d = JSON.parse(raw)
            if (d.screens) screens = d.screens
            if (d.launcherPos) launcherPos = d.launcherPos
            if (d.launcherLayout) launcherLayout = d.launcherLayout
            if (Array.isArray(d.launcherPins)) launcherPins = d.launcherPins
            if (d.controlPos) controlPos = d.controlPos
            if (d.wallpaperPos) wallpaperPos = d.wallpaperPos
            if (d.barVariant) barVariant = d.barVariant
            if (d.barLayout) barLayout = d.barLayout
            if (d.barRightClick) barRightClick = d.barRightClick
            if (d.solidCfg) solidCfg = Object.assign({}, solidCfg, d.solidCfg)
            if (d.nocCfg) nocCfg = Object.assign({}, nocCfg, d.nocCfg)
            if (d.barWidgets) barWidgets = Object.assign({}, barWidgets, d.barWidgets)
            if (Array.isArray(d.barMini)) {
                const keep = d.barMini.filter(m => m && ["cpu", "ram", "temp", "net", "battery", "volume", "calendar", "script"].indexOf(m.k) >= 0 && (m.s === "start" || m.s === "mid" || m.s === "end"))
                const have = keep.map(m => m.k)
                const add = barMini.filter(m => have.indexOf(m.k) < 0)
                barMini = keep.concat(add)
            }
            if (d.notifCfg) notifCfg = Object.assign({}, notifCfg, d.notifCfg)
            if (d.islandCfg) islandCfg = Object.assign({}, islandCfg, d.islandCfg)
            if (d.liveCfg) liveCfg = Object.assign({}, liveCfg, d.liveCfg)
            if (d.fxCfg) fxCfg = Object.assign({}, fxCfg, d.fxCfg)
            if (d.styleCfg) styleCfg = Object.assign({}, styleCfg, d.styleCfg)
            if (d.dockCfg) dockCfg = Object.assign({}, dockCfg, d.dockCfg)
            if (d.pillCfg) pillCfg = Object.assign({}, pillCfg, d.pillCfg)
            if (d.animLevel === "full" || d.animLevel === "lite" || d.animLevel === "off") animLevel = d.animLevel
            if (d.introCfg) introCfg = Object.assign({}, introCfg, d.introCfg)
            if (d.wsCfg) wsCfg = Object.assign({}, wsCfg, d.wsCfg)
            if (d.controlLayout) controlLayout = d.controlLayout
            if (typeof d.controlHover === "boolean") controlHover = d.controlHover
            if (typeof d.barPopouts === "boolean") barPopouts = d.barPopouts
            if (typeof d.notes === "string") notes = d.notes
            if (typeof d.primaryScreen === "string") primaryScreen = d.primaryScreen
            if (typeof d.welcomeDone === "boolean") welcomeDone = d.welcomeDone
            if (typeof d.lang === "string") lang = d.lang
            if (d.wallpaperLayout) wallpaperLayout = d.wallpaperLayout === "strip" ? "carousel" : d.wallpaperLayout
            if (d.settingsLayout) settingsLayout = d.settingsLayout
            if (d.wallpaperWheel) wallpaperWheel = d.wallpaperWheel
            if (d.wallpaperAnim) wallpaperAnim = d.wallpaperAnim
            if (d.wallpaperRealBlur !== undefined) wallpaperRealBlur = d.wallpaperRealBlur
            if (d.backdropCfg) backdropCfg = Object.assign({}, backdropCfg, d.backdropCfg)
            if (d.lockCfg) {
                const m = Object.assign({}, lockCfg, d.lockCfg)
                m.sides = Object.assign({}, lockCfg.sides, d.lockCfg.sides || {})
                for (const k of Object.keys(m.sides)) if (m.sides[k] !== "off") m.sides[k] = "on"
                m.pos = Object.assign({}, d.lockCfg.pos || {})
                m.posF = Object.assign({}, d.lockCfg.posF || {})
                m.rot = Object.assign({}, d.lockCfg.rot || {})
                m.size = Object.assign({}, d.lockCfg.size || {})
                if (!Array.isArray(m.order) || m.order.length !== lockCfg.order.length) m.order = lockCfg.order
                if (m.layout === "full" || m.layout === "floating") m.layout = "iphone"
                lockCfg = m
            }
            if (d.tplMaster !== undefined) tplMaster = d.tplMaster
            if (d.tplEnabled) tplEnabled = d.tplEnabled
            if (d.themeMode) themeMode = d.themeMode
            if (d.tplShowAll !== undefined) tplShowAll = d.tplShowAll

            if (tplEnabled.livepty === undefined) {
                const e = Object.assign({}, tplEnabled)
                e.livepty = true
                tplEnabled = e
                saveTimer.restart()
            }
        } catch (e) {
            console.log("Config: could not read ui.json:", e)
        }
    }
}
