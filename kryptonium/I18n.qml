pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Strings.js" as S

Scope {
    id: root

    readonly property string fdir: Quickshell.env("HOME") + "/.local/share/kryptonium/fonts"
    readonly property bool cjk: Config.lang === "zh" || Config.lang === "ja"
    property bool ready: false

    function tr(s) {
        const d = S.table[Config.lang]
        return d && d[s] !== undefined ? d[s] : s
    }

    onCjkChanged: if (cjk && !ready) ensure.running = true
    Component.onCompleted: if (cjk) ensure.running = true

    Process {
        id: ensure
        command: ["sh", "-c",
            'd="$1"; mkdir -p "$d"; ' +
            'if [ -n "$(fc-list :lang=zh family 2>/dev/null)" ] && [ -n "$(fc-list :lang=ja family 2>/dev/null)" ]; then echo sys; exit 0; fi; ' +
            'get() { f="$d/$2"; [ -s "$f" ] && return 0; u="https://github.com/notofonts/noto-cjk/raw/main/Sans/SubsetOTF/$1/$2"; ' +
            '(curl -fsSL -o "$f.tmp" "$u" || wget -qO "$f.tmp" "$u") && [ "$(wc -c < "$f.tmp")" -gt 1000000 ] && mv "$f.tmp" "$f"; }; ' +
            'get SC NotoSansSC-Regular.otf; get JP NotoSansJP-Regular.otf; ' +
            '[ -s "$d/NotoSansSC-Regular.otf" ] && [ -s "$d/NotoSansJP-Regular.otf" ] && echo ok',
            "sh", root.fdir]
        stdout: StdioCollector { onStreamFinished: root.ready = text.indexOf("ok") >= 0 }
    }

    FontLoader { source: root.ready ? "file://" + root.fdir + "/NotoSansSC-Regular.otf" : "" }
    FontLoader { source: root.ready ? "file://" + root.fdir + "/NotoSansJP-Regular.otf" : "" }
}
