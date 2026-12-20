import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick

Scope {
    id: root

    function rebuild() {
        const st = {}
        for (const m of Hyprland.monitors.values) {
            st[m.name] = { active: {}, occupied: {}, urgent: {}, count: 9 }
            const aw = m.activeWorkspace
            if (aw) st[m.name].active[aw.id] = true
        }
        for (const w of Hyprland.workspaces.values) {
            if (w.id <= 0) continue
            const s = st[w.monitor ? w.monitor.name : ""]
            if (!s) continue
            const tl = w.toplevels
            if (!tl || tl.values.length > 0) s.occupied[w.id] = true
            if (w.urgent) s.urgent[w.id] = true
        }
        const ww = {}
        for (const w of Hyprland.workspaces.values) {
            if (w.id <= 0 || !w.monitor) continue
            const o = w.monitor.name
            if (!ww[o]) ww[o] = {}
            const tl = w.toplevels ? w.toplevels.values : []
            ww[o][w.id] = tl.map(t => {
                const io = t.lastIpcObject || {}
                const m = w.monitor
                return { appId: io["class"] || (t.wayland ? t.wayland.appId : "") || "", title: t.title || "", handle: t.wayland, rect: io.at && io.size ? Qt.rect(io.at[0] - m.x, io.at[1] - m.y, io.size[0], io.size[1]) : null }
            })
        }
        Compositor.wsWins = ww
        Compositor.wsState = st
        Compositor.focusedOutput = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
    }

    Timer { id: debounce; interval: 40; onTriggered: root.rebuild() }

    Connections {
        target: Hyprland.workspaces
        function onValuesChanged() { debounce.restart() }
    }
    Connections {
        target: Hyprland.monitors
        function onValuesChanged() { debounce.restart() }
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            const n = event.name
            if (n === "activelayout") {
                const i = event.data.indexOf(",")
                Compositor.kbLayout = event.data.slice(i + 1)
            } else if (/^(workspace|focusedmon|createworkspace|destroyworkspace|moveworkspace|openwindow|closewindow|movewindow|windowtitle|monitor)/.test(n)) {
                debounce.restart()
            }
        }
    }

    Process {
        running: true
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const kb = JSON.parse(text).keyboards
                    const main = kb.find(k => k.main) || kb[0]
                    if (main && main.active_keymap && Compositor.kbLayout === "") Compositor.kbLayout = main.active_keymap
                } catch (e) {}
            }
        }
    }

    Component.onCompleted: rebuild()
}
