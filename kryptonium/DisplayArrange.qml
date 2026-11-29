import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Item {
    id: da
    Layout.fillWidth: true
    implicitHeight: 250

    property var mons: []
    property var orig: []
    property real k: 0.1
    property real ox: 0
    property real oy: 0
    property bool dirty: false
    property string status: ""

    function reload() {
        loader.running = true
    }

    function frame(list) {
        let x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9, mw = 0, mh = 0
        for (const m of list) {
            x0 = Math.min(x0, m.x); y0 = Math.min(y0, m.y)
            x1 = Math.max(x1, m.x + m.w); y1 = Math.max(y1, m.y + m.h)
            mw = Math.max(mw, m.w); mh = Math.max(mh, m.h)
        }
        x0 -= mw * 0.6; x1 += mw * 0.6; y0 -= mh * 0.6; y1 += mh * 0.6
        const kk = Math.min(canvas.width / (x1 - x0), canvas.height / (y1 - y0))
        k = kk
        ox = (canvas.width - (x1 - x0) * kk) / 2 - x0 * kk
        oy = (canvas.height - (y1 - y0) * kk) / 2 - y0 * kk
    }

    function overlaps(a, b) {
        return a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h
    }

    function snap(idx, lx, ly) {
        const me = mons[idx]
        const thr = 80
        let best = null
        let bestD = 1e18
        for (let j = 0; j < mons.length; j++) {
            if (j === idx) continue
            const o = mons[j]
            const xs = [o.x, o.x + o.w - me.w, o.x + (o.w - me.w) / 2]
            const ys = [o.y, o.y + o.h - me.h, o.y + (o.h - me.h) / 2]
            let cx = lx, cy = ly
            for (const v of xs) if (Math.abs(lx - v) < thr) { cx = v; break }
            for (const v of ys) if (Math.abs(ly - v) < thr) { cy = v; break }
            cx = Math.max(o.x - me.w + 40, Math.min(o.x + o.w - 40, cx))
            cy = Math.max(o.y - me.h + 40, Math.min(o.y + o.h - 40, cy))
            const cands = [
                { x: o.x + o.w, y: cy }, { x: o.x - me.w, y: cy },
                { x: cx, y: o.y + o.h }, { x: cx, y: o.y - me.h }
            ]
            for (const c of cands) {
                const box = { x: c.x, y: c.y, w: me.w, h: me.h }
                let ok = true
                for (let t = 0; t < mons.length; t++) if (t !== idx && overlaps(box, mons[t])) { ok = false; break }
                if (!ok) continue
                const d = (c.x - lx) * (c.x - lx) + (c.y - ly) * (c.y - ly)
                if (d < bestD) { bestD = d; best = c }
            }
        }
        return best
    }

    function move(idx, lx, ly) {
        const c = snap(idx, lx, ly)
        if (!c) return
        const l = mons.map(m => Object.assign({}, m))
        l[idx].x = Math.round(c.x)
        l[idx].y = Math.round(c.y)
        mons = l
        dirty = true
    }

    function apply() {
        let minX = 1e9, minY = 1e9
        for (const m of mons) { minX = Math.min(minX, m.x); minY = Math.min(minY, m.y) }
        const l = mons.map(m => Object.assign({}, m, { x: m.x - minX, y: m.y - minY }))
        Compositor.applyLayout(l)
        status = "Applied"
        dirty = false
        reloadTimer.restart()
    }

    function reset() {
        mons = orig.map(m => Object.assign({}, m))
        dirty = false
        status = ""
    }

    Timer { id: reloadTimer; interval: 1200; onTriggered: da.reload() }

    Process {
        id: loader
        command: Compositor.outputsCmd
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const l = Compositor.parseLayout(text)
                    da.orig = l.map(m => Object.assign({}, m))
                    da.mons = l
                    da.frame(l)
                    da.dirty = false
                } catch (e) {
                    da.status = "Could not read the screens"
                }
            }
        }
    }

    Component.onCompleted: reload()
    onVisibleChanged: if (visible) reload()

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        Rectangle {
            DepthSheen {}
            id: canvas
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 12
            color: Config.s1
            border.width: 1
            border.color: Config.s3
            clip: true
            onWidthChanged: if (da.mons.length > 0) da.frame(da.orig.length > 0 ? da.orig : da.mons)

            Repeater {
                model: da.mons
                Rectangle {
                    id: mon
                    required property var modelData
                    required property int index
                    property real dx: 0
                    property real dy: 0
                    readonly property bool main: Config.primary && Config.primary.name === modelData.name
                    x: da.ox + modelData.x * da.k + dx
                    y: da.oy + modelData.y * da.k + dy
                    width: modelData.w * da.k
                    height: modelData.h * da.k
                    radius: 6
                    z: ma.pressed ? 10 : 1
                    color: ma.pressed ? Qt.alpha(Config.accent, 0.5) : Qt.alpha(Config.accent, 0.28)
                    border.width: 2
                    border.color: Config.accent
                    Behavior on x { enabled: !ma.pressed; SpringAnim { token: "spatialFast" } }
                    Behavior on y { enabled: !ma.pressed; SpringAnim { token: "spatialFast" } }

                    Column {
                        anchors.centerIn: parent
                        spacing: 2
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: mon.modelData.name + (mon.main ? "  ★" : "")
                            color: "white"
                            font.family: Config.fontFamily
                            font.pixelSize: 13
                            font.bold: true
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: Math.round(mon.modelData.w * mon.modelData.scale) + " x " + Math.round(mon.modelData.h * mon.modelData.scale)
                            color: "#c8c8d0"
                            font.family: Config.fontFamily
                            font.pixelSize: 11
                        }
                    }

                    MouseArea {
                        id: ma
                        anchors.fill: parent
                        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        property real sx: 0
                        property real sy: 0
                        onPressed: mouse => {
                            const p = mapToItem(canvas, mouse.x, mouse.y)
                            sx = p.x
                            sy = p.y
                        }
                        onPositionChanged: mouse => {
                            if (!pressed) return
                            const p = mapToItem(canvas, mouse.x, mouse.y)
                            mon.dx = p.x - sx
                            mon.dy = p.y - sy
                        }
                        onReleased: {
                            const lx = mon.modelData.x + mon.dx / da.k
                            const ly = mon.modelData.y + mon.dy / da.k
                            mon.dx = 0
                            mon.dy = 0
                            da.move(mon.index, lx, ly)
                        }
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: da.mons.length === 0
                text: I18n.tr("No screens found")
                color: "#6a6a72"
                font.family: Config.fontFamily
                font.pixelSize: 13
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Text {
                Layout.fillWidth: true
                text: da.status !== "" ? da.status : I18n.tr("Drag a screen to where it sits on your desk, then press Apply")
                color: "#8f8f98"
                font.family: Config.fontFamily
                font.pixelSize: 12
                elide: Text.ElideRight
            }
            Rectangle {
                implicitWidth: rl.implicitWidth + 24
                implicitHeight: 32
                radius: 10
                color: Config.s4
                opacity: da.dirty ? 1 : 0.4
                Text { id: rl; anchors.centerIn: parent; text: I18n.tr("Reset"); color: "white"; font.family: Config.fontFamily; font.pixelSize: 13; font.bold: true }
                MouseArea { anchors.fill: parent; enabled: da.dirty; onClicked: da.reset() }
            }
            Rectangle {
                implicitWidth: al.implicitWidth + 24
                implicitHeight: 32
                radius: 10
                color: Config.accent
                opacity: da.dirty ? 1 : 0.4
                Text { id: al; anchors.centerIn: parent; text: I18n.tr("Apply"); color: Config.s2; font.family: Config.fontFamily; font.pixelSize: 13; font.bold: true }
                MouseArea { anchors.fill: parent; enabled: da.dirty; onClicked: da.apply() }
            }
        }
    }
}
