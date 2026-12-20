pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    readonly property string defaultDir: Quickshell.env("HOME") + "/wallpaper"
    property string dir: defaultDir
    property int slideMin: 0
    property int stepMode: 0
    readonly property string stateFile: Quickshell.env("HOME") + "/.config/kryptonium/wallpaper.conf"

    property string path: ""
    readonly property string defaultPath: Quickshell.shellDir + "/default-wallpaper.jpg"
    property string preview: ""
    property bool quick: false
    readonly property string shown: preview !== "" ? preview : path
    function setPreview(p) { quick = true; preview = p }
    function clearPreview() {
        if (preview === "") return
        quick = true
        preview = ""
        Qt.callLater(() => { quick = false })
    }
    readonly property var transitions: ["fade", "wipe", "slide", "zoom", "wave", "clouds", "ripple", "blinds"]
    property string transition: "fade"
    signal imported()

    function apply(full) {
        if (!full) return
        quick = false
        preview = ""
        path = full
        save()
        Config.currentWallpaper = full
    }

    function setTransition(t) {
        transition = t
        save()
    }

    function pickTransition() {
        return transition === "random" ? transitions[Math.floor(Math.random() * transitions.length)] : transition
    }

    function setDir(p) {
        p = String(p).trim().replace(/^~(?=\/|$)/, Quickshell.env("HOME")).replace(/\/+$/, "")
        if (p === "") p = defaultDir
        if (p[0] !== "/" || p === dir) return
        dir = p
        Quickshell.execDetached(["mkdir", "-p", dir])
        save()
        imported()
    }

    function setSlide(m) {
        slideMin = m
        save()
    }

    function step(mode) {
        stepMode = mode
        listProc.running = true
    }

    function stepTo(l) {
        if (l.length === 0) return
        const i = l.indexOf(path.slice(path.lastIndexOf("/") + 1))
        const n = stepMode === 2 ? (i + 1 + Math.floor(Math.random() * Math.max(1, l.length - 1))) % l.length
                                 : (i + (stepMode === 0 ? 1 : -1) + l.length) % l.length
        apply(dir + "/" + l[n])
    }

    Process {
        id: listProc
        command: ["sh", "-c", "ls -1 \"$1\" 2>/dev/null | grep -Ei '\\.(jpg|jpeg|png|webp)$'", "sh", root.dir]
        stdout: StdioCollector { onStreamFinished: root.stepTo(text.split("\n").filter(s => s !== "")) }
    }

    Timer {
        interval: root.slideMin * 60000
        running: root.slideMin > 0 && !Config.liveCfg.on
        repeat: true
        onTriggered: root.step(2)
    }

    function save() {
        saveProc.command = ["sh", "-c",
            "mkdir -p \"${1%/*}\"; printf '%s\\n%s\\n%s\\n%s\\n' \"$2\" \"$3\" \"$4\" \"$5\" > \"$1\"",
            "sh", stateFile, (path === defaultPath ? "" : path), transition, dir, slideMin]
        saveProc.running = true
    }
    Process { id: saveProc }

    Process {
        running: true
        command: ["cat", root.stateFile]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.split("\n")
                if (l[0] && l[0].length > 0) root.path = l[0]
                else if (Config.currentWallpaper) root.path = Config.currentWallpaper
                else root.path = root.defaultPath
                if (l[1] === "random" || root.transitions.indexOf(l[1]) >= 0) root.transition = l[1]
                if (l[2] && l[2][0] === "/") root.dir = l[2]
                const m = parseInt(l[3])
                if (m > 0) root.slideMin = m
                Quickshell.execDetached(["mkdir", "-p", root.dir])
            }
        }
    }

    function importFiles(items) {
        const args = []
        for (let s of items) {
            s = String(s).trim()
            if (s === "") continue
            if (s.startsWith("file://")) { try { s = decodeURIComponent(s.slice(7)) } catch (e) { s = s.slice(7) } }
            else if (s.startsWith("~/")) s = Quickshell.env("HOME") + s.slice(1)
            args.push(s)
        }
        if (args.length === 0) return
        importProc.command = ["bash", "-c",
            "d=\"$1\"; shift; mkdir -p \"$d\"; " +
            "isimg() { case \"${1,,}\" in *.jpg|*.jpeg|*.png|*.webp) return 0;; esac; return 1; }; " +
            "for f in \"$@\"; do " +
            "if [ -d \"$f\" ]; then " +
            "find \"$f\" -maxdepth 3 -type f 2>/dev/null | while IFS= read -r x; do isimg \"$x\" && cp -n -- \"$x\" \"$d\"/; done; " +
            "else case \"$f\" in http://*|https://*) n=\"${f%%\\?*}\"; n=\"${n##*/}\"; isimg \"$n\" && curl -fsSL -o \"$d/$n\" \"$f\" ;; " +
            "*) isimg \"$f\" && cp -n -- \"$f\" \"$d\"/ ;; esac; fi; done",
            "bash", dir].concat(args)
        importProc.running = true
    }
    Process {
        id: importProc
        onExited: root.imported()
    }

    function openFolder() { Quickshell.execDetached(["xdg-open", dir]) }
}
