import Quickshell
import Quickshell.Io
import QtQuick

Scope {
    id: root

    property string mode: "probe"

    Process {
        running: true
        command: ["sh", "-c",
            "command -v mmsg >/dev/null 2>&1 || { echo none; exit 0; }; " +
            "if timeout 2 mmsg --help 2>&1 | grep -q 'watch'; then echo new; else echo old; fi"]
        stdout: SplitParser {
            onRead: line => {
                const m = line.trim()
                if (m !== "new" && m !== "old" && m !== "none") return
                root.mode = m
                Compositor.mmsgNew = (m !== "old")
            }
        }
    }

    Process {
        running: root.mode === "new"
        command: ["mmsg", "watch", "all-tags"]
        stdout: SplitParser { onRead: line => root.onTagsJson(line) }
    }
    Process {
        running: root.mode === "new"
        command: ["mmsg", "watch", "keyboardlayout"]
        stdout: SplitParser {
            onRead: line => {
                try { Compositor.kbLayout = JSON.parse(line).layout || "" } catch (e) {}
            }
        }
    }

    Process {
        running: root.mode === "new"
        command: ["mmsg", "watch", "all-monitors"]
        stdout: SplitParser { onRead: line => root.onMonitorsJson(line) }
    }

    function onMonitorsJson(line) {
        try {
            const d = JSON.parse(line)
            const l = Array.isArray(d) ? d : (d.monitors || d.all_monitors || [])
            const f = l.find(m => m.active)
            if (f) Compositor.focusedOutput = f.name
        } catch (e) {}
    }

    function onTagsJson(line) {
        try {
            const d = JSON.parse(line)
            const st = {}
            for (const e of (d.all_tags || [])) {
                const s = { active: {}, occupied: {}, urgent: {}, count: 9 }
                for (const t of e.tags) {
                    if (t.is_active) s.active[t.index] = true
                    if (t.client_count > 0) s.occupied[t.index] = true
                    if (t.is_urgent) s.urgent[t.index] = true
                }
                st[e.monitor] = s
            }
            Compositor.wsState = st
            clientsTimer.restart()
        } catch (e) {}
    }

    Timer { id: clientsTimer; interval: 150; onTriggered: clientsProc.running = true }
    Process {
        id: clientsProc
        command: ["mmsg", "get", "all-clients"]
        stdout: StdioCollector { onStreamFinished: root.onClients(text) }
    }

    function onClients(txt) {
        try {
            const d = JSON.parse(txt)
            const ww = {}
            for (const c of (Array.isArray(d) ? d : (d.clients || []))) {
                if (!c.monitor || c.is_minimized) continue
                const m = ww[c.monitor] || (ww[c.monitor] = {})
                for (const t of (c.tags || [])) (m[t] || (m[t] = [])).push({ appId: c.appid || "", title: c.title || "" })
            }
            Compositor.wsWins = ww
        } catch (e) {}
    }

    property var oldState: ({})

    Process {
        running: root.mode === "old"
        command: ["mmsg", "-w", "-t", "-k"]
        stdout: SplitParser { onRead: line => root.onOldLine(line) }
    }

    function onOldLine(line) {
        const p = line.trim().split(/\s+/)
        if (p.length < 3) return
        if (p[1] === "tag" && p.length >= 5) {
            const out = p[0], n = p[2], state = parseInt(p[3]), clients = parseInt(p[4])
            const s = oldState[out] || (oldState[out] = { active: {}, occupied: {}, urgent: {}, count: 9 })
            if (state === 1) s.active[n] = true; else delete s.active[n]
            if (state === 2) s.urgent[n] = true; else delete s.urgent[n]
            if (clients > 0) s.occupied[n] = true; else delete s.occupied[n]
            oldPublish.restart()
        } else if (p[1] === "kb_layout") {
            Compositor.kbLayout = p.slice(2).join(" ")
        }
    }
    Timer {
        id: oldPublish
        interval: 30
        onTriggered: Compositor.wsState = JSON.parse(JSON.stringify(root.oldState))
    }
}
