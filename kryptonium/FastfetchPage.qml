import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

ColumnLayout {
    id: pg
    spacing: 14
    Layout.fillWidth: true

    readonly property string home: Quickshell.env("HOME")
    readonly property string cfgPath: home + "/.config/fastfetch/config.jsonc"
    readonly property string defLogo: home + "/.config/fastfetch/logo.txt"
    readonly property string prevCfg: home + "/.cache/kryptonium/ff-preview.jsonc"
    readonly property string prevLogo: home + "/.cache/kryptonium/ff-logo.txt"
    readonly property var known: ["title", "separator", "os", "host", "bios", "board", "kernel", "uptime", "packages", "shell", "display", "de", "wm", "wmtheme", "theme", "icons", "font", "cursor", "terminal", "terminalfont", "cpu", "gpu", "memory", "swap", "disk", "localip", "battery", "poweradapter", "brightness", "sound", "media", "player", "processes", "datetime", "locale", "bluetooth", "wifi", "break", "colors"]
    readonly property var defaultOn: ["title", "separator", "os", "host", "kernel", "uptime", "packages", "shell", "display", "de", "wm", "terminal", "cpu", "gpu", "memory", "disk", "break", "colors"]
    readonly property var colorNames: ["default", "black", "red", "green", "yellow", "blue", "magenta", "cyan", "white", "light_red", "light_green", "light_yellow", "light_blue", "light_magenta", "light_cyan", "light_white"]

    property var base: ({})
    property var mods: []
    property string logoMode: "auto"
    property string logoName: ""
    property string logoKind: "file"
    property string logoFile: defLogo
    property string logoText: ""
    property string c1: ""
    property string c2: ""
    property int padT: 0
    property int padL: 0
    property int padR: 4
    property var padBase: ({})
    property string status: ""
    property string statusArg: ""
    property bool dirty: false
    property bool hasFf: true
    property string previewHtml: ""

    function stripJsonc(s) {
        let o = "", i = 0, n = s.length, str = false
        while (i < n) {
            const c = s[i], d = s[i + 1]
            if (str) {
                o += c
                if (c === "\\") { o += (s[i + 1] || ""); i += 2; continue }
                if (c === '"') str = false
                i++; continue
            }
            if (c === '"') { str = true; o += c; i++; continue }
            if (c === "/" && d === "/") { while (i < n && s[i] !== "\n") i++; continue }
            if (c === "/" && d === "*") { i += 2; while (i < n && !(s[i] === "*" && s[i + 1] === "/")) i++; i += 2; continue }
            o += c; i++
        }
        return o.replace(/,(\s*[}\]])/g, "$1")
    }

    function ansiHtml(src) {
        const pal = ["#000000", "#cd3131", "#0dbc79", "#e5e510", "#2472c8", "#bc3fbc", "#11a8cd", "#e5e5e5", "#666666", "#f14c4c", "#23d18b", "#f5f543", "#3b8eea", "#d670d6", "#29b8db", "#ffffff"]
        const c256 = n => {
            if (n < 16) return pal[n]
            if (n < 232) { n -= 16; const f = v => v ? 55 + v * 40 : 0; return "rgb(" + f(Math.floor(n / 36)) + "," + f(Math.floor(n / 6) % 6) + "," + f(n % 6) + ")" }
            const v = 8 + (n - 232) * 10; return "rgb(" + v + "," + v + "," + v + ")"
        }
        const s = Array.from(src)
        const rows = [[]]
        let r = 0, c = 0, sr = 0, sc = 0, fg = "", bold = false
        const sgr = nums => {
            for (let k = 0; k < nums.length; k++) {
                const x = nums[k]
                if (x === 0) { fg = ""; bold = false }
                else if (x === 1) bold = true
                else if (x === 22) bold = false
                else if (x >= 30 && x <= 37) fg = pal[x - 30]
                else if (x >= 90 && x <= 97) fg = pal[x - 90 + 8]
                else if (x === 39) fg = ""
                else if (x === 38) {
                    if (nums[k + 1] === 5) { fg = c256(nums[k + 2] || 0); k += 2 }
                    else if (nums[k + 1] === 2) { fg = "rgb(" + (nums[k + 2] || 0) + "," + (nums[k + 3] || 0) + "," + (nums[k + 4] || 0) + ")"; k += 4 }
                }
            }
        }
        const put = ch => {
            while (rows.length <= r) rows.push([])
            const row = rows[r]
            while (row.length < c) row.push({ ch: " ", fg: "", b: false })
            row[c] = { ch: ch, fg: fg, b: bold }
            c++
        }
        let i = 0
        while (i < s.length) {
            const ch = s[i]
            if (ch === "\x1b") {
                if (s[i + 1] === "[") {
                    let j = i + 2
                    while (j < s.length && !/[A-Za-z]/.test(s[j])) j++
                    const params = s.slice(i + 2, j).join(""), cmd = s[j]
                    const nums = params.replace("?", "").split(";").map(x => parseInt(x) || 0)
                    const n1 = nums[0] || 1
                    if (cmd === "m") sgr(params === "" ? [0] : nums)
                    else if (cmd === "A") r = Math.max(0, r - n1)
                    else if (cmd === "B") r += n1
                    else if (cmd === "C") c = Math.min(c + n1, 400)
                    else if (cmd === "D") c = Math.max(0, c - n1)
                    else if (cmd === "G") c = Math.min(400, Math.max(0, (nums[0] || 1) - 1))
                    else if (cmd === "s") { sr = r; sc = c }
                    else if (cmd === "u") { r = sr; c = sc }
                    i = j + 1; continue
                }
                if (s[i + 1] === "]") {
                    let j = i + 2
                    while (j < s.length && s[j] !== "\x07" && !(s[j] === "\x1b" && s[j + 1] === "\\")) j++
                    i = (s[j] === "\x07") ? j + 1 : j + 2; continue
                }
                i += 2; continue
            }
            if (ch === "\n") { r++; c = 0; i++; continue }
            if (ch === "\r") { c = 0; i++; continue }
            put(ch); i++
        }
        const esc = t => t.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
        const lines = rows.map(row => {
            let out = "", cur = null, buf = ""
            const flush = () => {
                if (buf === "") return
                const e = esc(buf)
                let h = cur.fg ? '<span style="color:' + cur.fg + '">' + e + "</span>" : e
                out += cur.b ? "<b>" + h + "</b>" : h
                buf = ""
            }
            for (const cell of row) {
                if (!cur || cur.fg !== cell.fg || cur.b !== cell.b) { flush(); cur = cell }
                buf += cell.ch
            }
            flush()
            return out
        })
        return '<pre style="margin:0">' + lines.join("\n") + "</pre>"
    }

    function defaultMods() {
        return known.map(t => ({ type: t, key: "", on: defaultOn.indexOf(t) >= 0, extra: {} }))
    }

    function parseConfig(txt) {
        let obj
        try { obj = JSON.parse(stripJsonc(txt)) }
        catch (e) {
            base = {}; mods = defaultMods()
            status = txt.trim() === "" ? "No config yet, using defaults" : "Old config could not be read, saving will overwrite it (backed up as .bak-kryptonium)"; statusArg = ""
            return
        }
        base = obj
        const lg = obj.logo
        logoMode = "auto"; logoName = ""; c1 = ""; c2 = ""; padT = 0; padL = 0; padR = 4; padBase = {}
        logoPos = (lg && typeof lg === "object" && lg.position) || "left"
        if (typeof lg === "string") { logoMode = "builtin"; logoName = lg }
        else if (lg && typeof lg === "object") {
            if (lg.type === "none") logoMode = "none"
            else if (lg.type === "file" || lg.type === "file-raw") {
                logoMode = "custom"; logoKind = lg.type
                logoFile = (lg.source || defLogo).replace(/^~/, home)
                readLogo.running = true
            } else if (lg.source) { logoMode = "builtin"; logoName = String(lg.source) }
            if (lg.padding && typeof lg.padding === "object") { padBase = lg.padding; padT = lg.padding.top || 0; padL = lg.padding.left || 0; padR = lg.padding.right || 0 }
            if (lg.color) { c1 = lg.color["1"] || ""; c2 = lg.color["2"] || "" }
        }
        const list = Array.isArray(obj.modules) ? obj.modules : null
        if (!list) mods = defaultMods()
        else {
            const out = [], seen = {}
            for (const m of list) {
                if (typeof m === "string") { out.push({ type: m, key: "", on: true, extra: {} }); seen[m] = 1 }
                else if (m && m.type) {
                    const ex = Object.assign({}, m); delete ex.type
                    const k = ex.key || ""; delete ex.key
                    out.push({ type: m.type, key: k, on: true, extra: ex }); seen[m.type] = 1
                }
            }
            for (const t of known) if (!seen[t]) out.push({ type: t, key: "", on: false, extra: {} })
            mods = out
        }
        dirty = false
        status = "Read"; statusArg = cfgPath
    }

    function build(logoPath) {
        const o = {}
        o["$schema"] = base["$schema"] || "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json"
        Object.assign(o, base)
        const old = (base.logo && typeof base.logo === "object") ? base.logo : {}
        let lg = Object.assign({}, old)
        delete lg.type; delete lg.source; delete lg.color; delete lg.padding
        if (logoMode === "none") lg = { type: "none" }
        else {
            if (logoMode === "builtin" && logoName !== "") lg.source = logoName
            if (logoMode === "custom") { lg.type = logoKind; lg.source = logoPath }
            const pd = Object.assign({}, padBase)
            const pv = { top: padT, left: padL, right: padR }
            for (const k in pv) if (pv[k] !== 0 || pd[k] !== undefined) pd[k] = pv[k]
            if (Object.keys(pd).length > 0) lg.padding = pd
            if (c1 !== "" || c2 !== "") {
                lg.color = {}
                if (c1 !== "") lg.color["1"] = c1
                if (c2 !== "") lg.color["2"] = c2
            }
        }
        if (logoPos !== "left") lg.position = logoPos; else delete lg.position
        o.logo = lg
        o.modules = mods.filter(m => m.on).map(m => {
            const hasKey = m.key !== "", hasEx = Object.keys(m.extra).length > 0
            if (!hasKey && !hasEx) return m.type
            return Object.assign({ type: m.type }, hasKey ? { key: m.key } : {}, m.extra)
        })
        return o
    }

    function setMod(i, patch) { const a = mods.slice(); a[i] = Object.assign({}, a[i], patch); mods = a; dirty = true }
    function move(i, d) {
        const j = i + d
        if (j < 0 || j >= mods.length) return
        const a = mods.slice(); const t = a[i]; a[i] = a[j]; a[j] = t; mods = a; dirty = true
    }
    function addMod(t) { const a = mods.slice(); a.push({ type: t, key: "", on: true, extra: t === "command" ? { text: "" } : (t === "custom" ? { format: "" } : {}) }); mods = a; dirty = true }
    function delMod(i) { const a = mods.slice(); a.splice(i, 1); mods = a; dirty = true }
    function resetAll() { base = {}; mods = defaultMods(); logoMode = "auto"; logoName = ""; c1 = ""; c2 = ""; padT = 0; padL = 0; padR = 4; padBase = {}; logoFile = defLogo; dirty = true; status = "Reset to defaults, press Save to write"; statusArg = "" }

    readonly property var presets: [
    {
        "name": "Minimal",
        "logo": "none",
        "c1": "",
        "c2": "",
        "keys": "",
        "title": "",
        "mods": [
            "title",
            "separator",
            "os",
            "kernel",
            "uptime",
            "shell",
            "memory"
        ]
    },
    {
        "name": "Classic",
        "logo": "auto",
        "c1": "",
        "c2": "",
        "keys": "blue",
        "title": "blue",
        "mods": [
            "title",
            "separator",
            "os",
            "host",
            "kernel",
            "uptime",
            "packages",
            "shell",
            "de",
            "wm",
            "terminal",
            "cpu",
            "gpu",
            "memory",
            "disk",
            "break",
            "colors"
        ]
    },
    {
        "name": "Hardware",
        "logo": "auto",
        "c1": "cyan",
        "c2": "blue",
        "keys": "cyan",
        "title": "cyan",
        "mods": [
            "title",
            "separator",
            "board",
            "cpu",
            "gpu",
            "memory",
            "swap",
            "disk",
            "display",
            "battery",
            "break",
            "colors"
        ]
    },
    {
        "name": "Developer",
        "logo": "auto",
        "c1": "green",
        "c2": "",
        "keys": "green",
        "title": "green",
        "mods": [
            "title",
            "separator",
            "os",
            "kernel",
            "shell",
            "terminal",
            "terminalfont",
            "wm",
            "de",
            "packages",
            "cpu",
            "memory",
            "break",
            "colors"
        ]
    },
    {
        "name": "Rainbow",
        "logo": "auto",
        "c1": "magenta",
        "c2": "cyan",
        "keys": "magenta",
        "title": "light_cyan",
        "mods": [
            "title",
            "separator",
            "os",
            "wm",
            "theme",
            "icons",
            "font",
            "cursor",
            "terminal",
            "shell",
            "break",
            "colors"
        ]
    },
    {
        "name": "Boxed",
        "art": [
            "        $1.-~~~-.",
            "   $2.--------$1(     )--------.",
            "    $2'-------$1(     )-------'",
            "          $1'-~~~-'"
        ],
        "c1": "blue",
        "c2": "cyan",
        "keys": "blue",
        "title": "blue",
        "mods": [
            {
                "type": "custom",
                "extra": {
                    "format": "\u001b[34m┌───────────┐\u001b[0m"
                }
            },
            {
                "type": "command",
                "key": "│ 󰀄 user",
                "extra": {
                    "text": "echo $USER",
                    "keyColor": "blue"
                }
            },
            {
                "type": "kernel",
                "key": "│ 󱄅 kernel",
                "extra": {
                    "keyColor": "blue"
                }
            },
            {
                "type": "os",
                "key": "│  os",
                "extra": {
                    "keyColor": "blue"
                }
            },
            {
                "type": "wm",
                "key": "│ 󱂬 wm",
                "extra": {
                    "keyColor": "blue"
                }
            },
            {
                "type": "disk",
                "key": "│ 󰋊 disk",
                "extra": {
                    "keyColor": "blue"
                }
            },
            {
                "type": "memory",
                "key": "│ 󰍛 memory",
                "extra": {
                    "keyColor": "blue"
                }
            },
            {
                "type": "packages",
                "key": "│ 󰏖 pkgs",
                "extra": {
                    "keyColor": "blue"
                }
            },
            {
                "type": "custom",
                "extra": {
                    "format": "\u001b[34m└───────────┘\u001b[0m"
                }
            },
            "break",
            {
                "type": "colors",
                "key": "",
                "extra": {
                    "symbol": "circle"
                }
            },
            "break"
        ]
    },
    {
        "name": "Tux",
        "art": [
            "      $1.--.",
            "     $1|$2o_o $1|",
            "     $1|$2:_/ $1|",
            "    $1//   \\ \\",
            "   $1(|     | )",
            "  $1/'\\_   _/`\\",
            "  $1\\___)=(___/"
        ],
        "c1": "blue",
        "c2": "yellow",
        "keys": "blue",
        "title": "blue",
        "mods": [
            "title",
            "separator",
            "os",
            "kernel",
            "uptime",
            "shell",
            "wm",
            "terminal",
            "cpu",
            "memory",
            "break",
            "colors"
        ]
    },
    {
        "name": "Gem",
        "art": [
            "      $1.-------.",
            "     $1/ $2\\  |  / $1\\",
            "    $1/   $2\\ | /   $1\\",
            "   $1<-----$2\\|/-----$1>",
            "    $1\\   $2/ | \\   $1/",
            "     $1\\ $2/  |  \\ $1/",
            "      $1'-------'"
        ],
        "c1": "cyan",
        "c2": "magenta",
        "keys": "cyan",
        "title": "cyan",
        "mods": [
            {
                "type": "custom",
                "extra": {
                    "format": "\u001b[36m╭─ system\u001b[0m"
                }
            },
            {
                "type": "os",
                "key": "│ os",
                "extra": {
                    "keyColor": "cyan"
                }
            },
            {
                "type": "kernel",
                "key": "│ kernel",
                "extra": {
                    "keyColor": "cyan"
                }
            },
            {
                "type": "uptime",
                "key": "│ up",
                "extra": {
                    "keyColor": "cyan"
                }
            },
            {
                "type": "shell",
                "key": "│ shell",
                "extra": {
                    "keyColor": "cyan"
                }
            },
            {
                "type": "custom",
                "extra": {
                    "format": "\u001b[36m├─ hardware\u001b[0m"
                }
            },
            {
                "type": "cpu",
                "key": "│ cpu",
                "extra": {
                    "keyColor": "cyan"
                }
            },
            {
                "type": "gpu",
                "key": "│ gpu",
                "extra": {
                    "keyColor": "cyan"
                }
            },
            {
                "type": "memory",
                "key": "│ mem",
                "extra": {
                    "keyColor": "cyan"
                }
            },
            {
                "type": "disk",
                "key": "│ disk",
                "extra": {
                    "keyColor": "cyan"
                }
            },
            {
                "type": "custom",
                "extra": {
                    "format": "\u001b[36m╰─\u001b[0m"
                }
            },
            "break",
            {
                "type": "colors",
                "key": "",
                "extra": {
                    "symbol": "circle"
                }
            },
            "break"
        ]
    }
]
    function dispColor(k) { return (base.display && base.display.color && base.display.color[k]) || "" }
    function setDisp(k, v) {
        const b = Object.assign({}, base)
        const d = Object.assign({}, b.display || {})
        const c = Object.assign({}, d.color || {})
        if (v === "") delete c[k]; else c[k] = v
        d.color = c
        b.display = d
        base = b
        dirty = true
    }
    function applyPreset(pr) {
        const norm = e => typeof e === "string" ? { type: e, key: "", on: true, extra: {} } : { type: e.type, key: e.key || "", on: true, extra: Object.assign({}, e.extra || {}) }
        const out = pr.mods.map(norm)
        const have = out.map(m => m.type)
        for (const t of known) if (have.indexOf(t) < 0) out.push({ type: t, key: "", on: false, extra: {} })
        mods = out
        if (pr.art) { logoMode = "custom"; logoKind = "file"; logoFile = defLogo; logoText = pr.art.join("\n") }
        else { logoMode = pr.logo; logoName = "" }
        c1 = pr.c1
        c2 = pr.c2
        const b = Object.assign({}, base)
        const d = Object.assign({}, b.display || {})
        const c = {}
        if (pr.keys !== "") c.keys = pr.keys
        if (pr.title !== "") c.title = pr.title
        d.color = c
        b.display = d
        base = b
        dirty = true
        preview()
    }
    readonly property var presets2: [{"name": "Panel", "logo": "auto", "c1": "", "c2": "", "keys": "", "title": "", "pos": "left", "w": 44, "style": "round", "mods": [{"type": "custom", "extra": {"format": "╭─ x ─╮"}}, {"type": "custom", "extra": {"format": "│ System Information"}}, {"type": "os", "key": "│  OS", "extra": {}}, {"type": "kernel", "key": "│ 󱄅 Kernel", "extra": {}}, {"type": "custom", "extra": {"format": "│"}}, {"type": "custom", "extra": {"format": "│ Desktop Environment"}}, {"type": "wm", "key": "│ 󱂬 WM", "extra": {}}, {"type": "custom", "extra": {"format": "│"}}, {"type": "custom", "extra": {"format": "│ Hardware Information"}}, {"type": "cpu", "key": "│ 󰘚 CPU", "extra": {}}, {"type": "gpu", "key": "│ 󰍹 GPU", "extra": {}}, {"type": "memory", "key": "│ 󰍛 Memory", "extra": {}}, {"type": "disk", "key": "│ 󰋊 Disk", "extra": {}}, {"type": "custom", "extra": {"format": "│"}}, {"type": "custom", "extra": {"format": "│  \u001b[31m● \u001b[32m● \u001b[33m● \u001b[34m● \u001b[35m● \u001b[36m● \u001b[37m● \u001b[0m"}}, {"type": "custom", "extra": {"format": "╰─╯"}}]}, {"name": "Panel right", "logo": "auto", "c1": "", "c2": "", "keys": "", "title": "", "pos": "right", "w": 44, "style": "round", "mods": [{"type": "custom", "extra": {"format": "╭─ x ─╮"}}, {"type": "custom", "extra": {"format": "│ System Information"}}, {"type": "os", "key": "│  OS", "extra": {}}, {"type": "kernel", "key": "│ 󱄅 Kernel", "extra": {}}, {"type": "custom", "extra": {"format": "│"}}, {"type": "custom", "extra": {"format": "│ Desktop Environment"}}, {"type": "wm", "key": "│ 󱂬 WM", "extra": {}}, {"type": "custom", "extra": {"format": "│"}}, {"type": "custom", "extra": {"format": "│ Hardware Information"}}, {"type": "cpu", "key": "│ 󰘚 CPU", "extra": {}}, {"type": "gpu", "key": "│ 󰍹 GPU", "extra": {}}, {"type": "memory", "key": "│ 󰍛 Memory", "extra": {}}, {"type": "disk", "key": "│ 󰋊 Disk", "extra": {}}, {"type": "custom", "extra": {"format": "│"}}, {"type": "custom", "extra": {"format": "│  \u001b[31m● \u001b[32m● \u001b[33m● \u001b[34m● \u001b[35m● \u001b[36m● \u001b[37m● \u001b[0m"}}, {"type": "custom", "extra": {"format": "╰─╯"}}]}, {"name": "Panel mini", "logo": "auto", "c1": "", "c2": "", "keys": "", "title": "", "pos": "left", "w": 34, "style": "square", "mods": [{"type": "custom", "extra": {"format": "╭─ x ─╮"}}, {"type": "os", "key": "│  OS", "extra": {}}, {"type": "wm", "key": "│ 󱂬 WM", "extra": {}}, {"type": "cpu", "key": "│ 󰘚 CPU", "extra": {}}, {"type": "memory", "key": "│ 󰍛 Memory", "extra": {}}, {"type": "disk", "key": "│ 󰋊 Disk", "extra": {}}, {"type": "custom", "extra": {"format": "╰─╯"}}]}, {"name": "Panel double", "logo": "auto", "c1": "", "c2": "", "keys": "", "title": "", "pos": "left", "w": 50, "style": "double", "mods": [{"type": "custom", "extra": {"format": "╭─ x ─╮"}}, {"type": "custom", "extra": {"format": "│ System"}}, {"type": "os", "key": "│  OS", "extra": {}}, {"type": "kernel", "key": "│ 󱄅 Kernel", "extra": {}}, {"type": "uptime", "key": "│ 󰅐 Uptime", "extra": {}}, {"type": "packages", "key": "│ 󰏖 Packages", "extra": {}}, {"type": "shell", "key": "│ 󰆍 Shell", "extra": {}}, {"type": "terminal", "key": "│  Terminal", "extra": {}}, {"type": "custom", "extra": {"format": "│"}}, {"type": "custom", "extra": {"format": "│ Hardware"}}, {"type": "cpu", "key": "│ 󰘚 CPU", "extra": {}}, {"type": "gpu", "key": "│ 󰍹 GPU", "extra": {}}, {"type": "memory", "key": "│ 󰍛 Memory", "extra": {}}, {"type": "disk", "key": "│ 󰋊 Disk", "extra": {}}, {"type": "custom", "extra": {"format": "│"}}, {"type": "custom", "extra": {"format": "│  \u001b[31m● \u001b[32m● \u001b[33m● \u001b[34m● \u001b[35m● \u001b[36m● \u001b[37m● \u001b[0m"}}, {"type": "custom", "extra": {"format": "╰─╯"}}]}, {"name": "Panel top", "logo": "auto", "c1": "", "c2": "", "keys": "", "title": "", "pos": "top", "w": 40, "style": "round", "pad": {"t": 0, "l": 2, "r": 0}, "mods": [{"type": "custom", "extra": {"format": "╭─ x ─╮"}}, {"type": "custom", "extra": {"format": "│ System Information"}}, {"type": "os", "key": "│  OS", "extra": {}}, {"type": "kernel", "key": "│ 󱄅 Kernel", "extra": {}}, {"type": "custom", "extra": {"format": "│"}}, {"type": "custom", "extra": {"format": "│ Desktop Environment"}}, {"type": "wm", "key": "│ 󱂬 WM", "extra": {}}, {"type": "custom", "extra": {"format": "│"}}, {"type": "custom", "extra": {"format": "│ Hardware Information"}}, {"type": "cpu", "key": "│ 󰘚 CPU", "extra": {}}, {"type": "gpu", "key": "│ 󰍹 GPU", "extra": {}}, {"type": "memory", "key": "│ 󰍛 Memory", "extra": {}}, {"type": "disk", "key": "│ 󰋊 Disk", "extra": {}}, {"type": "custom", "extra": {"format": "│"}}, {"type": "custom", "extra": {"format": "│  \u001b[31m● \u001b[32m● \u001b[33m● \u001b[34m● \u001b[35m● \u001b[36m● \u001b[37m● \u001b[0m"}}, {"type": "custom", "extra": {"format": "╰─╯"}}]}]
    property string logoPos: "left"
    property int boxW: 44
    property string boxStyle: "round"
    property string boxTitle: Quickshell.env("USER") || "user"
    readonly property var boxSets: ({ round: ["\u256d", "\u256e", "\u2570", "\u256f", "\u2500", "\u2502"], square: ["\u250c", "\u2510", "\u2514", "\u2518", "\u2500", "\u2502"], double: ["\u2554", "\u2557", "\u255a", "\u255d", "\u2550", "\u2551"] })
    function reflow() {
        const S = boxSets[boxStyle]
        const tops = ["\u256d", "\u250c", "\u2554"], bots = ["\u2570", "\u2514", "\u255a"], vs = ["\u2502", "\u2551"]
        const pad = n => S[4].repeat(Math.max(0, n))
        const t = " " + boxTitle + " "
        const fx = (m, f) => Object.assign({}, m, { extra: Object.assign({}, m.extra, { format: f }) })
        mods = mods.map(m => {
            const f = m.extra.format
            if (m.type === "custom" && typeof f === "string") {
                const c0 = f.charAt(0)
                if (tops.indexOf(c0) >= 0) return fx(m, S[0] + S[4] + t + pad(boxW - t.length - 3) + S[1])
                if (bots.indexOf(c0) >= 0) return fx(m, S[2] + pad(boxW - 2) + S[3])
                if (vs.indexOf(c0) >= 0) return fx(m, S[5] + f.slice(1))
            }
            if (vs.indexOf(m.key.charAt(0)) >= 0) return Object.assign({}, m, { key: S[5] + m.key.slice(1) })
            return m
        })
        dirty = true
    }
    function applyPreset2(pr) {
        applyPreset(pr)
        logoPos = pr.pos || "left"
        if (pr.pad) { padT = pr.pad.t; padL = pr.pad.l; padR = pr.pad.r }
        if (pr.w) { boxW = pr.w; boxStyle = pr.style || "round"; boxTitle = Quickshell.env("USER") || "user"; reflow() }
        dirty = true
        preview()
    }
    function load() { loadProc.running = true }
    function save() {
        const lp = logoMode === "custom" ? logoFile : ""
        saveProc.command = ["sh", "-c",
            'mkdir -p "$(dirname "$1")"; if [ -f "$1" ] && [ ! -f "$1.bak-kryptonium" ]; then cp "$1" "$1.bak-kryptonium"; fi; ' +
            'printf "%s\\n" "$2" > "$1" && if [ -n "$4" ]; then mkdir -p "$(dirname "$3")"; printf "%s\\n" "$4" > "$3"; fi && echo ok',
            "sh", cfgPath, JSON.stringify(build(lp), null, 2), logoFile, logoMode === "custom" ? logoText : ""]
        saveProc.running = true
    }
    function preview() {
        const j = JSON.stringify(build(logoMode === "custom" ? prevLogo : ""), null, 2)
        prevProc.command = ["sh", "-c",
            'mkdir -p "$(dirname "$1")"; printf "%s\\n" "$2" > "$1"; if [ -n "$4" ]; then printf "%s\\n" "$4" > "$3"; fi; ' +
            'command -v fastfetch >/dev/null || { echo __NOFF__; exit 0; }; fastfetch -c "$1" --pipe false 2>&1',
            "sh", prevCfg, j, prevLogo, logoMode === "custom" ? logoText : ""]
        prevProc.running = true
    }

    onLogoTextChanged: if (asciiArea.text !== logoText) asciiArea.text = logoText
    onVisibleChanged: if (visible && !dirty) load()
    Component.onCompleted: load()

    Process {
        id: loadProc
        command: ["sh", "-c", 'cat "$1" 2>/dev/null', "sh", pg.cfgPath]
        stdout: StdioCollector { onStreamFinished: pg.parseConfig(text) }
    }
    Process {
        id: readLogo
        command: ["sh", "-c", 'cat "$1" 2>/dev/null', "sh", pg.logoFile]
        stdout: StdioCollector { onStreamFinished: pg.logoText = text.replace(/\n$/, "") }
    }
    Process {
        id: saveProc
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() === "ok") { pg.dirty = false; pg.status = "Saved to"; pg.statusArg = pg.cfgPath; pg.preview() }
                else { pg.status = "Save failed, check write permission for ~/.config/fastfetch"; pg.statusArg = "" }
            }
        }
    }
    Process {
        id: prevProc
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.indexOf("__NOFF__") >= 0) { pg.hasFf = false; pg.previewHtml = ""; return }
                pg.hasFf = true
                pg.previewHtml = pg.ansiHtml(text)
            }
        }
    }

    component FfBtn: Rectangle {
        id: b
        property string label
        property color bg: Config.accent
        property color fg: Config.s2
        signal clicked()
        implicitWidth: bl.implicitWidth + 24
        implicitHeight: 32
        radius: 10
        color: bg
        opacity: enabled ? 1 : 0.35
        scale: ma.pressed ? 0.95 : 1
        Behavior on scale { SpringAnim { token: "spatialFast" } }
        Text { id: bl; anchors.centerIn: parent; text: b.label; color: b.fg; font.family: Config.fontFamily; font.pixelSize: 13; font.bold: true }
        MouseArea { id: ma; anchors.fill: parent; onClicked: b.clicked() }
    }
    component FfChip: Rectangle {
     DepthSheen {}
        id: ch
        property string label
        property bool on: false
        signal clicked()
        implicitWidth: cl.implicitWidth + 20
        implicitHeight: 28
        radius: 14
        color: on ? Config.accent : Config.s4
        scale: cma.pressed ? 0.94 : 1
        Behavior on scale { SpringAnim { token: "spatialFast" } }
        Behavior on color { ColorAnimation { duration: 140 } }
        Text { id: cl; anchors.centerIn: parent; text: ch.label; color: ch.on ? Config.s2 : "white"; font.family: Config.fontFamily; font.pixelSize: 12; font.bold: ch.on }
        MouseArea { id: cma; anchors.fill: parent; onClicked: ch.clicked() }
    }
    component FfToggle: Rectangle {
        id: tg
        property bool checked: false
        signal toggled(bool v)
        implicitWidth: 40
        implicitHeight: 22
        radius: 11
        color: checked ? Config.accent : Config.s4
        Behavior on color { ColorAnimation { duration: 140 } }
        Rectangle {
            width: 16; height: 16; radius: 8; y: 3
            x: tg.checked ? 21 : 3
            color: tg.checked ? Config.s2 : "#9a9aa5"
            Behavior on x { SpringAnim { token: "spatialFast" } }
        }
        MouseArea { anchors.fill: parent; onClicked: tg.toggled(!tg.checked) }
    }
    component FfField: TextField {
        color: "white"
        font.family: Config.fontFamily
        font.pixelSize: 13
        placeholderTextColor: "#6a6a75"
        selectByMouse: true
        leftPadding: 10
        rightPadding: 10
        implicitHeight: 32
        background: Rectangle { radius: 8; color: Config.s3; border.width: 1; border.color: parent.activeFocus ? Config.accent : Config.s4 }
    }
    component FfCard: Rectangle {
     DepthSheen {}
        default property alias content: inner.data
        Layout.fillWidth: true
        implicitHeight: inner.implicitHeight + 28
        radius: 14
        color: Config.s2
        border.width: 1
        border.color: Config.s3
        ColumnLayout { id: inner; anchors.fill: parent; anchors.margins: 14; spacing: 12 }
    }
    component FfStep: RowLayout {
        id: st
        property string label
        property int value: 0
        signal stepped(int v)
        spacing: 8
        Text { text: st.label; color: "#8a8a95"; font.family: Config.fontFamily; font.pixelSize: 12; Layout.preferredWidth: 44 }
        FfBtn { label: "−"; bg: Config.s4; fg: "white"; implicitWidth: 32; onClicked: st.stepped(Math.max(0, st.value - 1)) }
        Text { text: st.value; color: "white"; font.family: Config.fontFamily; font.pixelSize: 13; Layout.preferredWidth: 22; horizontalAlignment: Text.AlignHCenter }
        FfBtn { label: "+"; bg: Config.s4; fg: "white"; implicitWidth: 32; onClicked: st.stepped(Math.min(30, st.value + 1)) }
    }
    component FfColors: ColumnLayout {
        id: fc
        property string label
        property string value: ""
        signal picked(string v)
        spacing: 6
        Text { text: fc.label; color: "#8a8a95"; font.family: Config.fontFamily; font.pixelSize: 12 }
        Flow {
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: pg.colorNames
                delegate: FfChip {
                    required property string modelData
                    label: modelData
                    on: (modelData === "default" && fc.value === "") || modelData === fc.value
                    onClicked: fc.picked(modelData === "default" ? "" : modelData)
                }
            }
        }
    }

    Text { text: I18n.tr("Fastfetch"); color: "white"; font.family: Config.fontFamily; font.pixelSize: 20; font.bold: true }
    Text {
        Layout.fillWidth: true
        text: (pg.dirty ? I18n.tr("Unsaved") + "  ·  " : "") + I18n.tr(pg.status) + (pg.statusArg !== "" ? " " + pg.statusArg : "")
        color: pg.dirty ? Config.accent : "#8a8a95"
        font.family: Config.fontFamily
        font.pixelSize: 12
        wrapMode: Text.WordWrap
    }

    Flow {
        Layout.fillWidth: true
        spacing: 10
        FfBtn { label: I18n.tr("Save"); onClicked: pg.save() }
        FfBtn { label: I18n.tr("Preview"); bg: Config.s4; fg: "white"; onClicked: pg.preview() }
        FfBtn { label: I18n.tr("Reload from disk"); bg: Config.s4; fg: "white"; onClicked: pg.load() }
        FfBtn { label: I18n.tr("Reset"); bg: Config.s4; fg: "white"; onClicked: pg.resetAll() }
    }

    FfCard {
        Text { text: I18n.tr("Presets"); color: "white"; font.family: Config.fontFamily; font.pixelSize: 14; font.bold: true }
        Text {
            Layout.fillWidth: true
            text: I18n.tr("Pick a preset, tweak it below, then press Save.")
            color: "#8a8a95"; font.family: Config.fontFamily; font.pixelSize: 12; wrapMode: Text.WordWrap
        }
        Flow {
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: pg.presets.concat(pg.presets2)
                delegate: FfChip {
                    required property var modelData
                    label: I18n.tr(modelData.name)
                    onClicked: pg.applyPreset2(modelData)
                }
            }
        }
        FfColors { Layout.fillWidth: true; label: I18n.tr("Key color"); value: pg.dispColor("keys"); onPicked: v => pg.setDisp("keys", v) }
        FfColors { Layout.fillWidth: true; label: I18n.tr("Title color"); value: pg.dispColor("title"); onPicked: v => pg.setDisp("title", v) }
        Text { text: I18n.tr("Logo position"); color: "#8a8a95"; font.family: Config.fontFamily; font.pixelSize: 12 }
        Flow {
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: ["left", "right", "top", "bottom"]
                delegate: FfChip {
                    required property var modelData
                    label: I18n.tr(modelData.charAt(0).toUpperCase() + modelData.slice(1))
                    on: pg.logoPos === modelData
                    onClicked: { pg.logoPos = modelData; pg.dirty = true }
                }
            }
        }
        Text { text: I18n.tr("Box"); color: "#8a8a95"; font.family: Config.fontFamily; font.pixelSize: 12 }
        RowLayout {
            spacing: 8
            Text { text: I18n.tr("Width"); color: "#8a8a95"; font.family: Config.fontFamily; font.pixelSize: 12; Layout.preferredWidth: 44 }
            FfBtn { label: "\u2212"; bg: "#2a2a32"; fg: "white"; implicitWidth: 32; onClicked: { pg.boxW = Math.max(16, pg.boxW - 2); pg.reflow() } }
            Text { text: pg.boxW; color: "white"; font.family: Config.fontFamily; font.pixelSize: 13; Layout.preferredWidth: 26; horizontalAlignment: Text.AlignHCenter }
            FfBtn { label: "+"; bg: "#2a2a32"; fg: "white"; implicitWidth: 32; onClicked: { pg.boxW = Math.min(100, pg.boxW + 2); pg.reflow() } }
        }
        Flow {
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: ["round", "square", "double"]
                delegate: FfChip {
                    required property var modelData
                    label: I18n.tr(modelData === "round" ? "Rounded" : (modelData === "square" ? "Square" : "Double"))
                    on: pg.boxStyle === modelData
                    onClicked: { pg.boxStyle = modelData; pg.reflow() }
                }
            }
        }
        FfField {
            Layout.fillWidth: true
            placeholderText: I18n.tr("Box title")
            text: pg.boxTitle
            onEditingFinished: { pg.boxTitle = text; pg.reflow() }
        }
    }

    FfCard {
        Text { text: I18n.tr("Logo"); color: "white"; font.family: Config.fontFamily; font.pixelSize: 14; font.bold: true }
        Flow {
            Layout.fillWidth: true
            spacing: 8
            FfChip { label: I18n.tr("Auto (by distro)"); on: pg.logoMode === "auto"; onClicked: { pg.logoMode = "auto"; pg.dirty = true } }
            FfChip { label: I18n.tr("Built-in"); on: pg.logoMode === "builtin"; onClicked: { pg.logoMode = "builtin"; pg.dirty = true } }
            FfChip { label: I18n.tr("Custom ASCII"); on: pg.logoMode === "custom"; onClicked: { pg.logoMode = "custom"; pg.dirty = true } }
            FfChip { label: I18n.tr("None"); on: pg.logoMode === "none"; onClicked: { pg.logoMode = "none"; pg.dirty = true } }
        }

        ColumnLayout {
            visible: pg.logoMode === "builtin"
            Layout.fillWidth: true
            spacing: 6
            FfField {
                Layout.fillWidth: true
                placeholderText: I18n.tr("logo name, e.g. arch, artix, debian, nixos")
                text: pg.logoName
                onEditingFinished: { pg.logoName = text; pg.dirty = true }
            }
            Text { text: I18n.tr("List all names: fastfetch --list-logos"); color: "#8a8a95"; font.family: Config.fontFamily; font.pixelSize: 12 }
        }

        ColumnLayout {
            visible: pg.logoMode === "custom"
            Layout.fillWidth: true
            spacing: 6
            Text {
                Layout.fillWidth: true
                text: I18n.tr("Paste ASCII art here. Use $1 and $2 to colour logo colours 1 and 2.") + " " + I18n.tr("Saved to") + " " + pg.logoFile
                color: "#8a8a95"; font.family: Config.fontFamily; font.pixelSize: 12; wrapMode: Text.WordWrap
            }
            ScrollView {
                Layout.fillWidth: true
                Layout.preferredHeight: 220
                clip: true
                TextArea {
                    id: asciiArea
                    color: "white"
                    font.family: "monospace"
                    font.pixelSize: 13
                    selectByMouse: true
                    wrapMode: TextEdit.NoWrap
                    background: Rectangle { color: Config.s3; radius: 8 }
                    onTextChanged: if (activeFocus) { pg.logoText = text; pg.dirty = true }
                }
            }
            RowLayout {
                spacing: 10
                FfBtn { label: I18n.tr("Clear"); bg: Config.s4; fg: "white"; onClicked: { pg.logoText = ""; pg.dirty = true } }
                FfChip { label: I18n.tr("Keep original colours (file-raw)"); on: pg.logoKind === "file-raw"; onClicked: { pg.logoKind = pg.logoKind === "file" ? "file-raw" : "file"; pg.dirty = true } }
            }
        }

        ColumnLayout {
            visible: pg.logoMode !== "none"
            Layout.fillWidth: true
            spacing: 12
            FfColors { Layout.fillWidth: true; label: I18n.tr("Colour 1"); value: pg.c1; onPicked: v => { pg.c1 = v; pg.dirty = true } }
            FfColors { Layout.fillWidth: true; label: I18n.tr("Colour 2"); value: pg.c2; onPicked: v => { pg.c2 = v; pg.dirty = true } }
            Flow {
                Layout.fillWidth: true
                spacing: 18
                FfStep { label: I18n.tr("Top"); value: pg.padT; onStepped: v => { pg.padT = v; pg.dirty = true } }
                FfStep { label: I18n.tr("Left"); value: pg.padL; onStepped: v => { pg.padL = v; pg.dirty = true } }
                FfStep { label: I18n.tr("Right"); value: pg.padR; onStepped: v => { pg.padR = v; pg.dirty = true } }
            }
        }
    }

    FfCard {
        Text { text: I18n.tr("Modules"); color: "white"; font.family: Config.fontFamily; font.pixelSize: 14; font.bold: true }
        Text {
            Layout.fillWidth: true
            text: I18n.tr("Toggle each line, reorder with the arrows, and use the box next to it to rename the label (empty = default label).")
            color: "#8a8a95"; font.family: Config.fontFamily; font.pixelSize: 12; wrapMode: Text.WordWrap
        }
        Repeater {
            model: pg.mods
            delegate: RowLayout {
                id: mrow
                required property var modelData
                required property int index
                Layout.fillWidth: true
                spacing: 8
                FfToggle { checked: mrow.modelData.on; onToggled: v => pg.setMod(mrow.index, { on: v }) }
                Text {
                    text: mrow.modelData.type
                    color: mrow.modelData.on ? "white" : "#6a6a75"
                    font.family: Config.fontFamily
                    font.pixelSize: 13
                    Layout.preferredWidth: 96
                    elide: Text.ElideRight
                }
                FfField {
                    Layout.fillWidth: true
                    visible: mrow.modelData.type !== "break"
                    placeholderText: I18n.tr("label")
                    text: mrow.modelData.key
                    onEditingFinished: pg.setMod(mrow.index, { key: text })
                }
                FfField {
                    Layout.fillWidth: true
                    visible: mrow.modelData.type === "command"
                    placeholderText: I18n.tr("shell command")
                    text: mrow.modelData.extra.text || ""
                    onEditingFinished: pg.setMod(mrow.index, { extra: Object.assign({}, mrow.modelData.extra, { text: text }) })
                }
                FfField {
                    Layout.fillWidth: true
                    visible: mrow.modelData.type === "custom"
                    placeholderText: "format"
                    text: mrow.modelData.extra.format || ""
                    onEditingFinished: pg.setMod(mrow.index, { extra: Object.assign({}, mrow.modelData.extra, { format: text }) })
                }
                FfBtn { label: "▲"; bg: Config.s4; fg: "white"; implicitWidth: 32; enabled: mrow.index > 0; onClicked: pg.move(mrow.index, -1) }
                FfBtn { label: "▼"; bg: Config.s4; fg: "white"; implicitWidth: 32; enabled: mrow.index < pg.mods.length - 1; onClicked: pg.move(mrow.index, 1) }
                FfBtn {
                    label: "✕"; bg: "#3a2226"; fg: "#ff8a8a"; implicitWidth: 32
                    visible: mrow.modelData.type === "break" || mrow.modelData.type === "separator" || mrow.modelData.type === "command" || mrow.modelData.type === "custom"
                    onClicked: pg.delMod(mrow.index)
                }
            }
        }
        Flow {
            Layout.fillWidth: true
            spacing: 8
            FfChip { label: "+ break"; onClicked: pg.addMod("break") }
            FfChip { label: "+ separator"; onClicked: pg.addMod("separator") }
            FfChip { label: "+ command"; onClicked: pg.addMod("command") }
            FfChip { label: "+ custom"; onClicked: pg.addMod("custom") }
        }
    }

    FfCard {
        Text { text: I18n.tr("Preview"); color: "white"; font.family: Config.fontFamily; font.pixelSize: 14; font.bold: true }
        Text {
            visible: !pg.hasFf
            Layout.fillWidth: true
            text: I18n.tr("Fastfetch is not installed. Install it with pacman -S fastfetch (Artix), then press Preview again. The config can still be saved.")
            color: "#ff6b6b"; font.family: Config.fontFamily; font.pixelSize: 12; wrapMode: Text.WordWrap
        }
        Text {
            visible: pg.hasFf && pg.previewHtml === ""
            text: I18n.tr("Press Preview to try the current config (no need to save first).")
            color: "#8a8a95"; font.family: Config.fontFamily; font.pixelSize: 12
        }
        Flickable {
            visible: pg.previewHtml !== ""
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(pvText.implicitHeight + 24, 460)
            contentWidth: pvText.implicitWidth + 24
            contentHeight: pvText.implicitHeight + 24
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Rectangle { anchors.fill: parent; color: Config.s1; radius: 8; z: -1 }
            Text {
                id: pvText
                x: 12; y: 12
                textFormat: Text.RichText
                text: pg.previewHtml
                color: "#d8d8e0"
                font.family: "monospace"
                font.pixelSize: 13
            }
        }
    }
}
