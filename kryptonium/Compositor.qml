pragma Singleton
import Quickshell
import QtQuick

Singleton {

    readonly property string name: {
        const env = n => (Quickshell.env(n) || "")
        const d = env("XDG_CURRENT_DESKTOP").toLowerCase()
        if (d.indexOf("hyprland") >= 0) return "hyprland"
        if (d.indexOf("niri") >= 0) return "niri"
        if (d.indexOf("mango") >= 0) return "mango"
        if (env("HYPRLAND_INSTANCE_SIGNATURE") !== "") return "hyprland"
        if (env("NIRI_SOCKET") !== "") return "niri"
        if (env("MANGO_INSTANCE_SIGNATURE") !== "") return "mango"
        return "unknown"
    }
    readonly property bool hasWorkspaces: name === "hyprland" || name === "niri" || name === "mango"

    property var wsState: ({})
    property string kbLayout: ""
    property string focusedOutput: ""
    property var wsWins: ({})
    property bool mmsgNew: true
    readonly property string mangoMon: Quickshell.env("HOME") + "/.config/quickshell/kryptonium/mangomon.py"

    function _ws(out) {
        const s = wsState[out]
        if (s) return s
        const k = Object.keys(wsState)
        return k.length === 1 ? wsState[k[0]] : null
    }
    function wsActive(out, n)   { const s = _ws(out); return !!(s && s.active[n]) }
    function wsOccupied(out, n) { const s = _ws(out); return !!(s && s.occupied[n]) }
    function wsUrgent(out, n)   { const s = _ws(out); return !!(s && s.urgent[n]) }
    function wsWindows(out, n) {
        const k = Object.keys(wsWins)
        const s = wsWins[out] || (k.length === 1 ? wsWins[k[0]] : null)
        return (s && s[n]) || []
    }
    function wsCount(out) { const s = _ws(out); return (s && s.count) ? s.count : 9 }

    function exec(cmd) { Quickshell.execDetached(cmd) }

    function focusWorkspace(n, out) {
        if (name === "hyprland") {
            exec(["hyprctl", "dispatch", "hl.dsp.focus({ workspace = " + n + " })"])
        } else if (name === "niri") {
            if (out && focusedOutput !== "" && out !== focusedOutput)
                exec(["sh", "-c", "niri msg action focus-monitor \"$1\" && niri msg action focus-workspace \"$2\"", "sh", out, "" + n])
            else
                exec(["niri", "msg", "action", "focus-workspace", "" + n])
        } else if (name === "mango") {
            exec(mmsgNew ? ["mmsg", "dispatch", "view," + n + ",0"] : ["mmsg", "-s", "-d", "view," + n + ",0"])
        }
    }

    function logout() {
        if (name === "hyprland") exec(["hyprctl", "dispatch", "hl.dsp.exit()"])
        else if (name === "niri") exec(["niri", "msg", "action", "quit", "--skip-confirmation"])
        else if (name === "mango") exec(mmsgNew ? ["mmsg", "dispatch", "quit"] : ["mmsg", "-q"])
        else exec(["sh", "-c", "loginctl terminate-user \"$USER\""])
    }

    function lock() {
        if (Config.lockCfg.custom) { Lock.lock(false); return }
        exec(["sh", "-c",
            "for l in hyprlock swaylock gtklock waylock; do command -v $l >/dev/null 2>&1 && exec $l; done; exec loginctl lock-session"])
    }

    function refocus() {
        if (name === "hyprland")
            exec(["sh", "-c", "hyprctl dispatch cyclenext; hyprctl dispatch cyclenext prev"])
    }

    readonly property string versionCmd: name === "hyprland" ? "hyprctl version | head -n1 | sed 's/ built.*//'"
        : name === "niri" ? "niri --version"
        : name === "mango" ? "echo \"mango $(mango -v 2>&1 | head -n1)\""
        : "echo \"${XDG_CURRENT_DESKTOP:-Unknown}\""

    readonly property var outputsCmd: name === "hyprland" ? ["hyprctl", "monitors", "-j"]
        : name === "niri" ? ["niri", "msg", "--json", "outputs"]
        : name === "mango" ? ["sh", "-c", "if command -v wlr-randr >/dev/null 2>&1; then exec wlr-randr --json; else exec mmsg get all-monitors; fi"]
        : ["wlr-randr", "--json"]

    function parseOutputs(text) {
        const d = JSON.parse(text)
        if (name === "hyprland") return d
        const res = []
        const uniq = a => a.filter((v, i) => a.indexOf(v) === i)
        if (name === "niri") {
            for (const k of Object.keys(d)) {
                const o = d[k]
                const modes = o.modes || []
                const cur = (o.current_mode !== null && o.current_mode !== undefined) ? modes[o.current_mode] : null
                res.push({
                    name: o.name || k,
                    width: cur ? cur.width : 0, height: cur ? cur.height : 0,
                    refreshRate: cur ? cur.refresh_rate / 1000 : 0,
                    availableModes: uniq(modes.map(m => m.width + "x" + m.height + "@" + (m.refresh_rate / 1000).toFixed(3) + "Hz"))
                })
            }
        } else {
            for (const o of (Array.isArray(d) ? d : (d.monitors || []))) {
                if (o.enabled === false) continue
                const modes = o.modes || []
                const cur = modes.find(m => m.current)
                res.push({
                    name: o.name,
                    width: cur ? cur.width : (o.width || 0), height: cur ? cur.height : (o.height || 0),
                    refreshRate: cur ? cur.refresh : 0,
                    availableModes: uniq(modes.map(m => m.width + "x" + m.height + "@" + m.refresh.toFixed(3) + "Hz"))
                })
            }
        }
        return res
    }

    function setMode(output, modeStr) {
        const m = modeStr.replace(/Hz$/i, "")
        if (name === "niri") {
            exec(["niri", "msg", "output", output, "mode", m])
        } else if (name === "hyprland") {
            const luaCmd = "hl.monitor({ output = '" + output + "', mode = '" + modeStr + "', position = 'auto', scale = 'auto' })"
            const blurCmd = "hl.layer_rule({ match = { namespace = 'quickshell-controlpanel' }, blur = 0.2 })"
            const script =
                "CONF=\"$HOME/.config/hypr/quickshell-monitors.conf\"; " +
                "HCONF=\"$HOME/.config/hypr/hyprland.conf\"; " +
                "mkdir -p \"$HOME/.config/hypr\"; touch \"$CONF\"; " +
                "grep -vF 'monitor = " + output + ",' \"$CONF\" > \"$CONF.tmp\" 2>/dev/null; " +
                "echo 'monitor = " + output + ", " + m + ", auto, auto' >> \"$CONF.tmp\"; " +
                "mv \"$CONF.tmp\" \"$CONF\"; " +
                "grep -qF \"source = $CONF\" \"$HCONF\" 2>/dev/null || echo \"source = $CONF\" >> \"$HCONF\"; " +
                "hyprctl eval \"" + luaCmd + "\"; " +
                "hyprctl eval \"" + blurCmd + "\""
            exec(["bash", "-c", script])
        } else if (name === "mango") {
            exec(["python3", mangoMon, "mode", output, m])
        } else {
            exec(["wlr-randr", "--output", output, "--mode", m])
        }
    }

    function parseLayout(text) {
        const d = JSON.parse(text)
        const res = []
        if (name === "hyprland") {
            for (const m of d) {
                const sc = m.scale || 1
                const rot = (m.transform || 0) % 2 === 1
                const w = Math.round((rot ? m.height : m.width) / sc)
                const h = Math.round((rot ? m.width : m.height) / sc)
                res.push({ name: m.name, x: m.x, y: m.y, w: w, h: h, scale: sc,
                           mode: m.width + "x" + m.height + "@" + Number(m.refreshRate).toFixed(3) })
            }
        } else if (name === "niri") {
            for (const k of Object.keys(d)) {
                const o = d[k]
                if (!o.logical) continue
                res.push({ name: o.name || k, x: o.logical.x, y: o.logical.y, w: o.logical.width, h: o.logical.height,
                           scale: o.logical.scale || 1, mode: "" })
            }
        } else {
            for (const o of (Array.isArray(d) ? d : (d.monitors || []))) {
                if (o.enabled === false) continue
                const cur = (o.modes || []).find(m => m.current)
                const sc = o.scale || 1
                const rot = String(o.transform || "normal").indexOf("90") >= 0 || String(o.transform || "").indexOf("270") >= 0
                const mw = cur ? cur.width : (o.width || 0)
                const mh = cur ? cur.height : (o.height || 0)
                res.push({ name: o.name, x: o.position ? o.position.x : (o.x || 0), y: o.position ? o.position.y : (o.y || 0),
                           w: Math.round((rot ? mh : mw) / sc), h: Math.round((rot ? mw : mh) / sc), scale: sc, mode: "" })
            }
        }
        return res
    }

    function applyLayout(list) {
        if (name === "niri") {
            for (const m of list) exec(["niri", "msg", "output", m.name, "position", "set", String(m.x), String(m.y)])
        } else if (name === "hyprland") {
            let script = 'CONF="$HOME/.config/hypr/quickshell-monitors.conf"; HCONF="$HOME/.config/hypr/hyprland.conf"; ' +
                'mkdir -p "$HOME/.config/hypr"; touch "$CONF"; '
            for (const m of list) {
                const pos = m.x + "x" + m.y
                const line = "monitor = " + m.name + ", " + m.mode + ", " + pos + ", " + m.scale
                const lua = "hl.monitor({ output = '" + m.name + "', mode = '" + m.mode + "Hz', position = '" + pos + "', scale = '" + m.scale + "' })"
                script += 'grep -vF "monitor = ' + m.name + ',"  "$CONF" > "$CONF.tmp" 2>/dev/null; ' +
                    'echo "' + line + '" >> "$CONF.tmp"; mv "$CONF.tmp" "$CONF"; ' +
                    'hyprctl eval "' + lua + '"; '
            }
            script += 'grep -qF "source = $CONF" "$HCONF" 2>/dev/null || echo "source = $CONF" >> "$HCONF"'
            exec(["bash", "-c", script])
        } else if (name === "mango") {
            const l = list.map(m => ({ name: m.name, x: m.x, y: m.y, scale: m.scale, pw: Math.round(m.w * m.scale), ph: Math.round(m.h * m.scale) }))
            exec(["python3", mangoMon, "layout", JSON.stringify(l)])
        } else {
            for (const m of list) exec(["wlr-randr", "--output", m.name, "--pos", m.x + "," + m.y])
        }
    }
}
