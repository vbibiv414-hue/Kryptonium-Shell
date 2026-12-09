pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string path: home + "/.local/state/kryptonium/tools.json"
    readonly property string shotDir: home + "/Pictures/Screenshots"
    readonly property string recDir: home + "/Videos/Recordings"

    property var deps: ({})
    property bool depsReady: false
    function has(n) { return deps[n] === true }
    readonly property bool canShot: has("grim") && has("wl-copy")
    readonly property bool canOcr: canShot && has("tesseract")
    readonly property bool canRec: has("wf-recorder")
    readonly property bool canClip: has("cliphist") && has("wl-copy") && has("wl-paste")
    readonly property bool canNight: has("wlsunset")
    function missing(list) {
        const m = list.filter(n => !has(n))
        return m.length > 0 ? "Missing: " + m.join(", ") : ""
    }

    property bool nightOn: false
    property bool nightSoft: false
    property bool nightSched: false
    property int nightFrom: 20
    property int nightTo: 6
    property bool autoPaste: false
    readonly property bool canAnnotate: has("satty") && has("slurp") && has("grim")
    property int nightTemp: 4000
    property bool keepAwake: false
    property bool clipWatch: true
    property bool clipOpen: false
    property real clipX: -1
    property real clipY: -1
    property var clipScreen: null
    property string note: ""
    property bool overlayOpen: false
    property string overlayMode: "shot"
    property string freezeBase: ""

    readonly property bool recording: recProc.running
    property int recSeconds: 0
    readonly property string recText: Math.floor(recSeconds / 60) + ":" + ("0" + (recSeconds % 60)).slice(-2)

    function setNight(v) {
        nightOn = v
        saveTimer.restart()
        applyNight()
    }
    function setTemp(v) {
        nightTemp = Math.max(1000, Math.min(6500, Math.round(v / 100) * 100))
        saveTimer.restart()
        if (nightOn) nightTimer.restart()
    }
    function setSched(on, f, e) { nightSched = on; nightFrom = f; nightTo = e; saveTimer.restart(); if (nightOn) nightTimer.restart() }
    function setAutoPaste(v) { autoPaste = v; saveTimer.restart() }
    function annotate() {
        if (!canAnnotate) { note = missing(["satty", "slurp", "grim"]); return }
        shotProc.exec(["sh", "-c", 'sleep 0.4; g=$(slurp) || exit 0; mkdir -p "$1"; grim -g "$g" - | satty -f - --copy-command wl-copy --early-exit --output-filename "$1/$(date +%F_%H-%M-%S).png"', "sh", shotDir])
    }
    function setAwake(v) { keepAwake = v; saveTimer.restart() }
    function setClipWatch(v) { clipWatch = v; saveTimer.restart() }
    function toggleClip(x, y, scr) {
        if (!canClip) { note = missing(["cliphist", "wl-copy", "wl-paste"]); return }
        if (!clipOpen) { clipX = x === undefined ? -1 : x; clipY = y === undefined ? -1 : y; clipScreen = scr === undefined ? null : scr }
        clipOpen = !clipOpen
    }

    function startNight() {
        const tp = nightTemp
        const hh = h => ("0" + h).slice(-2) + ":00"
        const la = Number(Config.styleCfg.nightLat), lo = Number(Config.styleCfg.nightLon)
        if (Config.styleCfg.nightLat && Config.styleCfg.nightLon && isFinite(la) && isFinite(lo)) nightProc.exec(["sh", "-c", 'pkill -x wlsunset 2>/dev/null; sleep 0.15; exec wlsunset -t "$1" -T 6500 -l "$2" -L "$3"', "sh", String(tp), String(la), String(lo)])
        else if (nightSched) nightProc.exec(["sh", "-c", 'pkill -x wlsunset 2>/dev/null; sleep 0.15; exec wlsunset -t "$1" -T 6500 -S "$2" -s "$3"', "sh", String(tp), hh(nightTo), hh(nightFrom)])
        else nightProc.exec(["sh", "-c", 'pkill -x wlsunset 2>/dev/null; sleep 0.15; exec wlsunset -t "$1" -T "$2" -S 06:00 -s 18:00', "sh", String(tp), String(tp + 1)])
    }

    function applyNight() {
        if (!depsReady) return
        if (nightOn && canNight) {
            nightSoft = false
            if (nightProc.running) {
                nightProc.again = true
                nightProc.stopping = true
                nightProc.running = false
            } else {
                startNight()
            }
        } else {
            nightProc.again = false
            nightSoft = nightOn
            if (nightProc.running) {
                nightProc.stopping = true
                nightProc.running = false
            } else {
                nightKill.exec(["pkill", "-x", "wlsunset"])
            }
        }
    }

    function shot(full) {
        if (!canShot) { note = missing(["grim", "wl-copy"]); return }
        if (!full) { capture("shot"); return }
        const cmd = 'sleep 0.5; mkdir -p "$1"; f="$1/$(date +%F_%H-%M-%S).png"; grim "$f" && wl-copy < "$f" && notify-send "Screenshot saved" "$f"'
        shotProc.exec(["sh", "-c", cmd, "sh", shotDir])
    }

    function capture(mode) {
        if (!canShot) { note = missing(["grim", "wl-copy"]); return }
        if (mode === "ocr" && !canOcr) { note = missing(["tesseract"]); return }
        if (mode === "rec" && !canRec) { note = missing(["wf-recorder"]); return }
        if (overlayOpen || freezeProc.running) return
        overlayMode = mode
        const base = (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/kryptonium-shot-" + Date.now() + "-"
        let cmd = ""
        let chk = ""
        for (const s of Quickshell.screens) {
            const f = base + s.name + ".png"
            cmd += "grim -o '" + s.name + "' '" + f + "' & "
            chk += "[ -s '" + f + "' ] || exit 1; "
        }
        freezeProc.base = base
        freezeProc.command = ["sh", "-c", cmd + "wait; " + chk + "exit 0"]
        freezeProc.running = true
    }

    function closeOverlay() {
        overlayOpen = false
        if (freezeBase !== "") cleanProc.exec(["sh", "-c", 'rm -f "$1"*', "sh", freezeBase])
    }

    function finishShot(tmp, action) {
        let cmd = ""
        if (action === "copy") cmd = 'wl-copy -t image/png < "$1"; rm -f "$1"'
        else if (action === "save") cmd = 'mkdir -p "$2"; f="$2/$(date +%F_%H-%M-%S).png"; cp "$1" "$f"; wl-copy -t image/png < "$f"; rm -f "$1"; notify-send "Screenshot saved" "$f"'
        else if (action === "ocr") cmd = 't=$(tesseract "$1" stdout 2>/dev/null); rm -f "$1"; if [ -n "$t" ]; then printf %s "$t" | wl-copy; notify-send "Text copied" "$(printf %s "$t" | head -c 140)"; else notify-send "No text found"; fi'
        if (cmd !== "") shotProc.exec(["sh", "-c", cmd, "sh", tmp, shotDir])
    }

    function recordRegion(g) {
        if (!canRec) { note = missing(["wf-recorder"]); return }
        if (recProc.running) return
        recSeconds = 0
        recProc.command = ["sh", "-c", 'sleep 0.4; mkdir -p "$1"; exec wf-recorder -g "$2" -f "$1/$(date +%F_%H-%M-%S).mp4"', "sh", recDir, g]
        recProc.running = true
    }

    function record(full) {
        if (recProc.running) { stopRecord(); return }
        if (!canRec) { note = missing(["wf-recorder"]); return }
        if (!full) { capture("rec"); return }
        const cmd = 'sleep 0.5; mkdir -p "$1"; exec wf-recorder -f "$1/$(date +%F_%H-%M-%S).mp4"'
        recSeconds = 0
        recProc.command = ["sh", "-c", cmd, "sh", recDir]
        recProc.running = true
    }

    function stopRecord() {
        killProc.exec(["pkill", "-INT", "wf-recorder"])
    }

    function save() {
        const data = JSON.stringify({ nightOn: nightOn, nightTemp: nightTemp, keepAwake: keepAwake, clipWatch: clipWatch, nightSched: nightSched, nightFrom: nightFrom, nightTo: nightTo, autoPaste: autoPaste })
        saver.exec(["sh", "-c", 'mkdir -p "$(dirname "$1")" && printf %s "$2" > "$1"', "sh", path, data])
    }

    FileView { id: file; path: root.path; blockLoading: true; printErrors: false }
    Process {
        running: true
        command: ["sh", "-c", 'for t in grim wl-copy wl-paste tesseract wf-recorder cliphist wlsunset notify-send satty slurp wtype; do command -v "$t" >/dev/null 2>&1 && echo "$t"; done']
        stdout: StdioCollector {
            onStreamFinished: {
                const d = {}
                for (const l of text.split("\n")) if (l.trim() !== "") d[l.trim()] = true
                root.deps = d
                root.depsReady = true
                if (root.nightOn) root.applyNight()
            }
        }
    }
    Process { id: saver }
    Process { id: shotProc }
    Process { id: killProc }
    Process { id: cleanProc }
    Process { id: nightKill }
    Process {
        id: freezeProc
        property string base: ""
        onExited: (code, status) => {
            if (code !== 0) {
                root.note = "grim failed"
                cleanProc.exec(["sh", "-c", 'rm -f "$1"*', "sh", base])
                return
            }
            root.freezeBase = base
            root.overlayOpen = true
        }
    }
    Timer { id: saveTimer; interval: 400; onTriggered: root.save() }
    Timer { id: nightTimer; interval: 250; onTriggered: if (root.nightOn && root.canNight) root.applyNight() }

    Process {
        id: nightProc
        property bool again: false
        property bool stopping: false
        onExited: (code, status) => {
            const wasStopping = stopping
            stopping = false
            if (again) {
                again = false
                root.startNight()
                return
            }
            if (!wasStopping && root.nightOn) {
                root.nightSoft = true
                root.note = "wlsunset failed (another gamma tool running?), using overlay instead"
            }
        }
    }

    Process {
        id: recProc
        onExited: (code, status) => {
            if (code !== 0 && code !== 130 && code !== 2) root.note = "wf-recorder failed (installed?)"
        }
    }
    Timer { interval: 1000; running: recProc.running; repeat: true; onTriggered: root.recSeconds++ }

    Process {
        command: ["wl-paste", "--watch", "cliphist", "-max-items", String(Config.clipMax), "store"]
        running: root.clipWatch && root.canClip
    }

    Component.onCompleted: {
        try {
            const d = JSON.parse(file.text())
            if (d.nightTemp) nightTemp = d.nightTemp
            if (typeof d.nightOn === "boolean") nightOn = d.nightOn
            if (typeof d.keepAwake === "boolean") keepAwake = d.keepAwake
            if (typeof d.clipWatch === "boolean") clipWatch = d.clipWatch
            if (typeof d.nightSched === "boolean") nightSched = d.nightSched
            if (typeof d.nightFrom === "number") nightFrom = d.nightFrom
            if (typeof d.nightTo === "number") nightTo = d.nightTo
            if (typeof d.autoPaste === "boolean") autoPaste = d.autoPaste
        } catch (e) {}
    }
}
