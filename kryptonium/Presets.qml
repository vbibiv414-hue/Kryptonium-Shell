pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property var items: []
    property string status: ""
    readonly property string userDir: Quickshell.env("HOME") + "/.config/kryptonium/presets"
    readonly property string shipDir: Quickshell.shellDir + "/presets"

    function reload() { lister.running = true }

    function apply(p) {
        Config.applyPreset(p.cfg || {})
        if (p.cfg && p.cfg.wall) Wallpaper.apply(p.cfg.wall)
        status = I18n.tr("Applied")
    }

    function save(name, note) {
        const n = name.trim() === "" ? "Preset " + (items.length + 1) : name.trim()
        const id = n.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "") || "preset"
        const data = JSON.stringify({ name: n, note: note.trim(), cfg: Config.capture() })
        const sh = 'mkdir -p "$1" && printf %s "$2" > "$1/$3.json" && ' +
            'if command -v grim >/dev/null 2>&1; then qs -c kryptonium ipc call settings toggle; sleep 1; o=""; [ -n "$4" ] && o="-o $4"; grim $o -s 0.3 "$1/$3.png"; qs -c kryptonium ipc call settings toggle; fi'
        writer.command = ["sh", "-c", sh, "sh", userDir, data, id, Config.primary ? Config.primary.name : ""]
        writer.running = true
        status = I18n.tr("Saved")
    }

    function remove(p) {
        if (!p.user) return
        remover.command = ["sh", "-c", 'rm -f "$1" "$2"', "sh", p.file, p.thumb]
        remover.running = true
    }

    function importPreset() {
        const sh =
            'd="$1"; mkdir -p "$d"; s="$HOME/Downloads"; [ -d "$s" ] || s="$HOME"; ' +
            'if command -v zenity >/dev/null 2>&1; then files=$(zenity --file-selection --multiple --separator=$\'\\n\' --filename="$s/" --file-filter="Preset | *.json *.png" 2>/dev/null) || exit 0; ' +
            'elif command -v kdialog >/dev/null 2>&1; then files=$(kdialog --getopenfilename "$s" "*.json *.png|Preset" --multiple --separate-output 2>/dev/null) || exit 0; ' +
            'else exit 3; fi; ' +
            'bad=0; n=0; IFS=$\'\\n\'; for f in $files; do case "$f" in *.json) ' +
            'if python3 -c \'import json,sys; d=json.load(open(sys.argv[1])); assert isinstance(d["cfg"], dict)\' "$f" 2>/dev/null; then ' +
            'b=$(basename "$f" .json); cp -- "$f" "$d/$b.json"; [ -f "${f%.json}.png" ] && cp -- "${f%.json}.png" "$d/$b.png"; n=$((n+1)); else bad=1; fi;; esac; done; ' +
            '[ $bad = 1 ] && exit 4; [ $n = 0 ] && exit 0; exit 0'
        importer.command = ["bash", "-c", sh, "bash", userDir]
        importer.running = true
    }

    Process {
        id: importer
        onExited: (code, st) => {
            root.status = code === 3 ? I18n.tr("No file dialog found. Install zenity") : (code === 4 ? I18n.tr("Not a valid preset file") : I18n.tr("Imported"))
            root.reload()
        }
    }

    Process { id: writer; onExited: root.reload() }
    Process { id: remover; onExited: root.reload() }

    Process {
        id: lister
        command: ["sh", "-c", 'for f in "$1"/*.json "$2"/*.json; do [ -f "$f" ] || continue; printf "%s\t" "$f"; tr -d "\\n" < "$f"; echo; done', "sh", root.shipDir, root.userDir]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = []
                for (const l of text.split("\n")) {
                    const i = l.indexOf("\t")
                    if (i < 0) continue
                    try {
                        const p = JSON.parse(l.slice(i + 1))
                        p.file = l.slice(0, i)
                        p.thumb = p.file.replace(/\.json$/, ".png")
                        p.user = p.file.indexOf(root.userDir) === 0
                        out.push(p)
                    } catch (e) {}
                }
                root.items = out
            }
        }
    }

    Component.onCompleted: reload()
}
