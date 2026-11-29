import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

ColumnLayout {
    id: dm
    required property string sName
    Layout.fillWidth: true
    spacing: 8

    property var mon: null
    property string selRes: ""
    property string error: ""

    function reload() { loader.running = true }

    function parse(s) {
        const p = s.replace(/Hz$/i, "").split("@")
        return { res: p[0], rate: parseFloat(p[1]), raw: s }
    }

    readonly property var modes: mon ? mon.availableModes.map(parse) : []
    readonly property string curRes: mon ? mon.width + "x" + mon.height : ""
    readonly property real curRate: mon ? mon.refreshRate : 0
    readonly property var resList: {
        const out = []
        for (const m of modes) if (!out.includes(m.res)) out.push(m.res)
        return out
    }
    readonly property string activeRes: selRes !== "" ? selRes : curRes
    readonly property var rateList: {
        const out = []
        for (const m of modes) if (m.res === activeRes && !out.some(r => Math.abs(r.rate - m.rate) < 0.05)) out.push(m)
        return out
    }

    function applyMode(raw) {
        Compositor.setMode(sName, raw)
        selRes = ""
        reloadTimer.restart()
    }

    function pickRes(res) {
        selRes = res
        if (res === curRes) return
        let best = null
        for (const m of modes) {
            if (m.res !== res) continue
            if (!best || Math.abs(m.rate - curRate) < Math.abs(best.rate - curRate)) best = m
        }
        if (best) applyMode(best.raw)
    }

    Timer { id: reloadTimer; interval: 1200; onTriggered: dm.reload() }

    Process {
        id: loader
        command: Compositor.outputsCmd
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const l = Compositor.parseOutputs(text)
                    dm.mon = l.find(o => o.name === dm.sName) || null
                    dm.error = dm.mon ? (dm.mon.availableModes.length === 0 ? I18n.tr("Install wlr-randr to change the resolution") : "") : "Could not read this screen"
                } catch (e) {
                    dm.error = "Could not read screens"
                }
            }
        }
        stderr: StdioCollector {
            onStreamFinished: if (text.trim() !== "" && !dm.mon) dm.error = Compositor.name === "hyprland" ? "hyprctl failed" : "Needs wlr-randr or niri"
        }
    }

    Component.onCompleted: reload()
    onVisibleChanged: if (visible) reload()

    Text {
        visible: dm.error !== ""
        text: dm.error
        color: "#ff6b6b"
        font.family: Config.fontFamily
        font.pixelSize: 12
    }

    Text {
        visible: dm.mon !== null && dm.modes.length > 0
        text: I18n.tr("Resolution")
        color: "white"
        font.family: Config.fontFamily
        font.pixelSize: 13
        font.bold: true
    }
    Flow {
        visible: dm.mon !== null && dm.modes.length > 0
        Layout.fillWidth: true
        spacing: 8
        Repeater {
            model: dm.resList
            Rectangle {
                DepthSheen {}
                id: rc
                required property string modelData
                readonly property bool sel: modelData === dm.activeRes
                width: rl.implicitWidth + 24
                height: 30
                radius: 15
                color: sel ? Config.accent : (rma.containsMouse ? Config.s4 : Config.s4)
                Behavior on color { ColorAnimation { duration: Config.ms(120) } }
                Text {
                    id: rl
                    anchors.centerIn: parent
                    text: rc.modelData
                    color: rc.sel ? Config.s2 : "white"
                    font.family: Config.fontFamily
                    font.pixelSize: 12
                    font.bold: rc.sel
                }
                MouseArea { id: rma; anchors.fill: parent; hoverEnabled: true; onClicked: dm.pickRes(rc.modelData) }
            }
        }
    }

    Text {
        visible: dm.mon !== null && dm.modes.length > 0
        text: I18n.tr("Refresh rate")
        color: "white"
        font.family: Config.fontFamily
        font.pixelSize: 13
        font.bold: true
    }
    Flow {
        visible: dm.mon !== null && dm.modes.length > 0
        Layout.fillWidth: true
        spacing: 8
        Repeater {
            model: dm.rateList
            Rectangle {
                DepthSheen {}
                id: fc
                required property var modelData
                readonly property bool sel: dm.activeRes === dm.curRes && Math.abs(modelData.rate - dm.curRate) < 0.6
                width: fl.implicitWidth + 24
                height: 30
                radius: 15
                color: sel ? Config.accent : (fma.containsMouse ? Config.s4 : Config.s4)
                Behavior on color { ColorAnimation { duration: Config.ms(120) } }
                Text {
                    id: fl
                    anchors.centerIn: parent
                    text: Math.round(fc.modelData.rate) + " Hz"
                    color: fc.sel ? Config.s2 : "white"
                    font.family: Config.fontFamily
                    font.pixelSize: 12
                    font.bold: fc.sel
                }
                MouseArea { id: fma; anchors.fill: parent; hoverEnabled: true; onClicked: dm.applyMode(fc.modelData.raw) }
            }
        }
    }
}
