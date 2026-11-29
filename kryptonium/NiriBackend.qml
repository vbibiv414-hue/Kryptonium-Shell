import Quickshell
import Quickshell.Io
import QtQuick

Scope {
    id: root

    property var wss: []
    property var kbNames: []
    property var wins: ({})

    function publishWins() {
        const ww = {}
        for (const k of Object.keys(wins)) {
            const w = wins[k]
            const ws = wss.find(x => x.id === w.workspace_id)
            if (!ws) continue
            const o = ws.output || ""
            if (!ww[o]) ww[o] = {}
            if (!ww[o][ws.idx]) ww[o][ws.idx] = []
            ww[o][ws.idx].push({ appId: w.app_id || "", title: w.title || "" })
        }
        Compositor.wsWins = ww
    }

    function publish() {
        const st = {}
        let focused = ""
        for (const w of wss) {
            const o = w.output || ""
            if (!st[o]) st[o] = { active: {}, occupied: {}, urgent: {}, count: 0 }
            const s = st[o]
            s.count++
            if (w.is_active) s.active[w.idx] = true
            if (w.active_window_id !== null && w.active_window_id !== undefined) s.occupied[w.idx] = true
            if (w.is_urgent) s.urgent[w.idx] = true
            if (w.is_focused) focused = o
        }
        Compositor.wsState = st
        Compositor.focusedOutput = focused
    }

    function handle(ev) {
        if (ev.WorkspacesChanged) {
            wss = ev.WorkspacesChanged.workspaces
            publish()
            publishWins()
        } else if (ev.WindowsChanged) {
            const m = {}
            for (const w of ev.WindowsChanged.windows) m[w.id] = w
            wins = m
            publishWins()
        } else if (ev.WindowOpenedOrChanged) {
            const w = ev.WindowOpenedOrChanged.window
            wins[w.id] = w
            winsTimer.restart()
        } else if (ev.WindowClosed) {
            delete wins[ev.WindowClosed.id]
            winsTimer.restart()
        } else if (ev.WorkspaceActivated) {
            const a = ev.WorkspaceActivated
            const t = wss.find(w => w.id === a.id)
            if (!t) return
            for (const w of wss) {
                if (w.output === t.output) w.is_active = (w.id === a.id)
                if (a.focused) w.is_focused = (w.id === a.id)
            }
            publish()
        } else if (ev.WorkspaceActiveWindowChanged) {
            const a = ev.WorkspaceActiveWindowChanged
            const t = wss.find(w => w.id === a.workspace_id)
            if (t) { t.active_window_id = a.active_window_id; publish() }
        } else if (ev.WorkspaceUrgencyChanged) {
            const a = ev.WorkspaceUrgencyChanged
            const t = wss.find(w => w.id === a.id)
            if (t) { t.is_urgent = a.urgent; publish() }
        } else if (ev.KeyboardLayoutsChanged) {
            const k = ev.KeyboardLayoutsChanged.keyboard_layouts
            kbNames = k.names || []
            Compositor.kbLayout = kbNames[k.current_idx] || ""
        } else if (ev.KeyboardLayoutSwitched) {
            Compositor.kbLayout = kbNames[ev.KeyboardLayoutSwitched.idx] || ""
        }
    }

    Process {
        id: stream
        running: true
        command: ["niri", "msg", "--json", "event-stream"]
        stdout: SplitParser {
            onRead: line => {
                try { root.handle(JSON.parse(line)) } catch (e) {}
            }
        }
        onExited: retry.restart()
    }
    Timer { id: winsTimer; interval: 60; onTriggered: root.publishWins() }
    Timer { id: retry; interval: 5000; onTriggered: stream.running = true }
}
