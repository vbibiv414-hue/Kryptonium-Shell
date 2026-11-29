pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property string path: Quickshell.env("HOME") + "/.local/state/kryptonium/script.json"
    property string cmd: ""
    property int every: 5
    property string text: ""
    property string click: ""

    function set(c, e) {
        cmd = c
        every = e
        save.exec(["sh", "-c", 'mkdir -p "$(dirname "$1")" && printf %s "$2" > "$1"', "sh", path, JSON.stringify({ cmd: c, every: e, click: click })])
        run()
    }
    function setClick(v) {
        click = v
        save.exec(["sh", "-c", 'mkdir -p "$(dirname "$1")" && printf %s "$2" > "$1"', "sh", path, JSON.stringify({ cmd: cmd, every: every, click: v })])
    }
    function runClick() {
        if (click.trim() !== "") Quickshell.execDetached(["sh", "-c", click])
    }
    function run() {
        if (cmd.trim() === "" || proc.running) return
        proc.running = true
    }

    Process { id: save }
    Process {
        id: proc
        command: ["sh", "-c", root.cmd]
        stdout: StdioCollector { onStreamFinished: root.text = text.trim().split("\n")[0].slice(0, 24) }
    }
    Timer {
        interval: Math.max(1, root.every) * 1000
        running: Config.barWidgets.script === true && root.cmd.trim() !== ""
        repeat: true
        triggeredOnStart: true
        onTriggered: root.run()
    }
    FileView { id: file; path: root.path; blockLoading: true; printErrors: false }
    Component.onCompleted: {
        try {
            const d = JSON.parse(file.text())
            if (d.cmd) cmd = d.cmd
            if (d.every) every = d.every
            if (d.click) click = d.click
        } catch (e) {}
    }
}
