import Quickshell
import Quickshell.Io
import QtQuick

Scope {
    id: root
    property int level: 100
    readonly property int pct: SysStats.battery
    readonly property bool low: pct >= 0 && !SysStats.charging
    onPctChanged: check()
    onLowChanged: check()
    function check() {
        if (!low) { level = 100; return }
        const t = pct <= 5 ? 5 : pct <= 10 ? 10 : pct <= 20 ? 20 : 100
        if (t < level) { level = t; if (t < 100) warn() }
    }
    function warn() {
        proc.running = false
        proc.command = ["notify-send", "-u", pct <= 10 ? "critical" : "normal", I18n.tr("Battery low"), I18n.tr("%1% left. Plug in the charger").replace("%1", String(pct))]
        proc.running = true
    }
    Process { id: proc }
}
