pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root
    property int users: 0
    property bool polled: false
    property int cpu: 0
    property int ram: 0
    property int disk: 0
    property int temp: 0
    property int battery: -1
    property bool charging: false
    property real ramUsedGb: 0
    property real ramTotalGb: 0
    property real rxKbps: 0
    property real txKbps: 0
    property var cpuHist: []
    property var netHist: []

    property real _pt: 0
    property real _pi: 0
    property real _prx: 0
    property real _ptx: 0
    property real _pms: 0

    Process {
        id: proc
        command: ["sh", "-c",
            "cat /sys/class/thermal/thermal_zone*/temp 2>/dev/null | " +
            "awk 'FILENAME==\"/proc/stat\" && /^cpu /{print \"c\",$2+$3+$4+$5+$6+$7+$8,$5} " +
            "FILENAME==\"/proc/meminfo\"{if($1==\"MemTotal:\")t=$2; if($1==\"MemAvailable:\")a=$2} " +
            "FILENAME==\"/proc/net/dev\" && FNR>2 && $1!~/^lo/{gsub(\":\",\" \",$0);rx+=$2;tx+=$10} " +
            "FILENAME !~ /^\\/proc/{if($1+0>mt)mt=$1+0} " +
            "END{printf \"m %d %d\\n\",(t-a)/1024,t/1024; print \"n\",rx,tx; print \"t\",mt+0}' " +
            "/proc/stat /proc/meminfo /proc/net/dev -; " +
            "df -P / | awk 'NR==2{gsub(\"%\",\"\",$5);print \"d\",$5}'; " +
            "for b in /sys/class/power_supply/BAT*; do [ -r \"$b/capacity\" ] && echo \"b $(cat $b/capacity) $(cat $b/status)\" && break; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const now = Date.now()
                root.polled = true
                for (const ln of text.split("\n")) {
                    const p = ln.trim().split(/\s+/)
                    if (p[0] === "c") {
                        const tot = Number(p[1]), idle = Number(p[2])
                        if (root._pt > 0 && tot > root._pt) root.cpu = Math.round(100 * (1 - (idle - root._pi) / (tot - root._pt)))
                        root._pt = tot; root._pi = idle
                        const h = root.cpuHist.slice(-29); h.push(root.cpu); root.cpuHist = h
                    } else if (p[0] === "m") {
                        root.ramUsedGb = Number(p[1]) / 1024
                        root.ramTotalGb = Number(p[2]) / 1024
                        root.ram = Math.round(100 * Number(p[1]) / Math.max(1, Number(p[2])))
                    } else if (p[0] === "b") {
                        root.battery = Number(p[1])
                        root.charging = p[2] === "Charging" || p[2] === "Full"
                    } else if (p[0] === "d") {
                        root.disk = Number(p[1])
                    } else if (p[0] === "t") {
                        root.temp = Math.round(Number(p[1]) / 1000)
                    } else if (p[0] === "n") {
                        const rx = Number(p[1]), tx = Number(p[2])
                        if (root._pms > 0) {
                            const dt = (now - root._pms) / 1000
                            root.rxKbps = Math.max(0, (rx - root._prx) / 1024 / dt)
                            root.txKbps = Math.max(0, (tx - root._ptx) / 1024 / dt)
                            const h = root.netHist.slice(-29); h.push(root.rxKbps + root.txKbps); root.netHist = h
                        }
                        root._prx = rx; root._ptx = tx; root._pms = now
                    }
                }
            }
        }
    }
    Timer {
        interval: root.users > 0 ? 2000 : 30000; repeat: true; triggeredOnStart: true
        running: true
        onTriggered: if (!proc.running) proc.running = true
    }
}
