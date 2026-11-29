pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import QtQuick

Singleton {
    id: root

    property var values: Array(10).fill(2)
    property int users: 0

    readonly property bool desktopUses: {
        try {
            for (const k of Object.keys(Config.desktopWidgets))
                for (const w of Config.desktopWidgets[k])
                    if (w.type === "cava") return true
        } catch (e) {}
        return false
    }
    readonly property bool playing: Mpris.players.values.some(p => p.isPlaying)
    readonly property bool wanted: (Config.showCava || desktopUses || users > 0) && playing
    onWantedChanged: if (!wanted) values = Array(10).fill(2)

    readonly property string cfgPath: Quickshell.env("HOME") + "/.config/kryptonium/cava_bar.conf"
    readonly property string cfgText: [
        "[general]", "bars = 10", "framerate = 30",
        "[output]", "method = raw", "raw_target = /dev/stdout", "data_format = ascii",
        "ascii_max_range = 100", "bar_delimiter = 59", "frame_delimiter = 10"
    ].join("\n") + "\n"

    Process {
        running: root.wanted
        command: ["sh", "-c",
            "f=\"$1\"; if [ ! -f \"$f\" ]; then mkdir -p \"${f%/*}\"; " +
            "if [ -f \"$HOME/.config/hypr/cava_bar.conf\" ]; then cp \"$HOME/.config/hypr/cava_bar.conf\" \"$f\"; " +
            "else printf '%s' \"$2\" > \"$f\"; fi; fi; exec cava -p \"$f\"",
            "sh", root.cfgPath, root.cfgText]
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: data => {
                const vals = data.split(";").filter(v => v.length > 0).map(Number)
                if (vals.length >= 2) root.values = vals
            }
        }
    }
}
