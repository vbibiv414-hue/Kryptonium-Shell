import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire

Scope {
    id: root

    property bool shown: false
    property string mode: "volume"
    property bool ready: false

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : false
    readonly property string volIcon: {
        if (muted || volume <= 0) return "\uf026"
        if (volume < 0.5) return "\uf027"
        return "\uf028"
    }

    property string imeName: ""
    property string imeCode: "EN"
    property string imeLabel: "English"
    property string lockName: "Caps Lock"
    property bool lockOn: false
    property var lockState: ({})

    function prettify(s) {
        const t = s.replace(/[-_:]+/g, " ").trim()
        return t.charAt(0).toUpperCase() + t.slice(1)
    }

    function describeIme(name) {
        const n = name.toLowerCase()
        const rules = [
            [/unikey|bamboo|viet/, "VI", "Tiếng Việt"],
            [/mozc|anthy|kkc|japan/, "JP", "Japanese"],
            [/hangul|korea/, "KO", "Korean"],
            [/pinyin|chewing|rime|shuangpin|cangjie|wubi|chinese/, "ZH", "Chinese"],
            [/german|deutsch/, "DE", null],
            [/^spanish/, "ES", null],
            [/^french/, "FR", null],
            [/^russian/, "RU", null],
            [/^portuguese/, "PT", null],
            [/^italian/, "IT", null],
            [/^arabic/, "AR", null],
            [/^thai/, "TH", null],
            [/^english/, "EN", null]
        ]
        for (const r of rules)
            if (r[0].test(n)) return { code: r[1], label: r[2] || prettify(name) }

        if (n === "keyboard-us") return { code: "EN", label: "English" }
        let m = n.match(/^keyboard-([a-z]+)/)
        if (m) return { code: m[1].toUpperCase(), label: prettify(name.slice(9)) }
        m = n.match(/^xkb:([a-z]+):/)
        if (m) return { code: m[1] === "us" ? "EN" : m[1].toUpperCase(), label: prettify(name) }
        const code = n.replace(/[^a-z0-9]/g, "").slice(0, 2).toUpperCase()
        return { code: code || "??", label: prettify(name) }
    }

    readonly property string imeScript: `
FC=$(command -v fcitx5-remote 2>/dev/null)
IB=$(command -v ibus 2>/dev/null)
[ -z "$FC$IB" ] && exit 0
get() {
  if [ -n "$FC" ]; then
    s=$(fcitx5-remote 2>/dev/null)
    case "$s" in
      1|2) echo "fcitx5 $s $(fcitx5-remote -n 2>/dev/null)"; return;;
    esac
  fi
  if [ -n "$IB" ]; then
    e=$(ibus engine 2>/dev/null)
    [ -n "$e" ] && echo "ibus 2 $e"
  fi
}
last=""
while kill -0 $PPID 2>/dev/null; do
  cur=$(get)
  if [ "$cur" != "$last" ]; then
    [ -n "$cur" ] && echo "$cur"
    last="$cur"
  fi
  if [ -n "$cur" ]; then sleep 0.3; else sleep 1.5; fi
done
`

    function show(m) {
        if (!ready) return
        mode = m
        shown = true
        hideTimer.restart()
    }

    property string imeSource: ""

    function handleIme(raw) {
        const parts = raw.trim().split(/\s+/)
        if (parts.length < 3) return
        if (parts[0] === "comp" && imeSource !== "" && imeSource !== "comp") return
        imeSource = parts[0]
        const name = (parts[0] === "fcitx5" && parts[1] === "1")
            ? "keyboard-us"
            : parts.slice(2).join(" ")
        if (name === imeName) return
        const first = imeName === ""
        imeName = name
        const d = describeIme(name)
        imeCode = d.code
        imeLabel = d.label
        if (!first) show("ime")
    }

    readonly property string lockScript: `
ls /sys/class/leds/*::capslock/brightness >/dev/null 2>&1 || exit 0
st() { r=0; for f in /sys/class/leds/*::$1/brightness; do v=0; { read -r v < "$f"; } 2>/dev/null; [ "\${v:-0}" != 0 ] && r=1; done; }
lc=""; ln=""
while kill -0 $PPID 2>/dev/null; do
  st capslock; c=$r; st numlock; n=$r
  [ "$c" != "$lc" ] && echo "caps $c"
  [ "$n" != "$ln" ] && echo "num $n"
  lc=$c; ln=$n
  sleep 0.5
done
`

    function handleLock(raw) {
        const p = raw.trim().split(" ")
        if (p.length < 2) return
        const on = p[1] === "1"
        const first = lockState[p[0]] === undefined
        lockState[p[0]] = on
        if (first) return
        lockName = p[0] === "caps" ? "Caps Lock" : "Num Lock"
        lockOn = on
        show("lock")
    }

    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    Connections {
        target: root.sink ? root.sink.audio : null
        function onVolumeChanged() { root.show("volume") }
        function onMutedChanged() { root.show("volume") }
    }

    Connections {
        target: Compositor
        function onKbLayoutChanged() {
            if (Compositor.kbLayout !== "") root.handleIme("comp 2 " + Compositor.kbLayout)
        }
    }
    Component.onCompleted: {
        if (Compositor.kbLayout !== "") handleIme("comp 2 " + Compositor.kbLayout)
    }

    Process {
        running: true
        command: ["sh", "-c", root.imeScript]
        stdout: SplitParser { onRead: data => root.handleIme(data) }
    }

    Process {
        running: true
        command: ["sh", "-c", root.lockScript]
        stdout: SplitParser { onRead: data => root.handleLock(data) }
    }

    Timer { id: hideTimer; interval: 1600; onTriggered: root.shown = false }
    Timer { interval: 1500; running: true; onTriggered: root.ready = true }

    PanelWindow {
        visible: true
        anchors.bottom: true
        margins.bottom: 70
            + (Config.barPosition === "bottom" ? Config.barHeight + 4 : 0)
            + (Config.dockEnabled && Config.dockPosition === "bottom" ? Config.dockIconSize + 24 : 0)
        implicitWidth: 400
        implicitHeight: 120
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "kryptonium-osd"
        mask: Region {}

        Rectangle {
            DepthSheen {}
            DepthShadow { level: 3 }
            id: card
            readonly property string nf: "JetBrainsMono Nerd Font"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            property real fullW: root.mode === "volume" ? 300 : root.mode === "lock" ? Math.min(340, Math.max(200, lockRow.implicitWidth + 40)) : Math.min(340, Math.max(200, imeRow.implicitWidth + 40))
            property real rv: root.shown ? 1 : 0
            readonly property real body: Math.max(0, Math.min(1, (rv - 0.6) * 2.5))
            width: Math.max(1, 56 + (fullW - 56) * rv)
            height: Math.max(1, 34 + 26 * rv)
            radius: height / 2
            color: Qt.alpha(Config.s2, Config.glassOn ? 0.55 : 0.941)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.1)
            opacity: Math.min(1, rv * 5)

            Behavior on rv { SpringAnim { token: "spatialFast" } }
            Behavior on fullW { SpringAnim { token: "spatialDefault" } }

            Item {
                width: card.fullW; height: 60; anchors.centerIn: parent
                opacity: (root.mode === "volume" ? 1 : 0) * card.body
                scale: root.mode === "volume" ? 1 : 0.92
                Behavior on opacity { SpringAnim { token: "effectsFast" } }
                Behavior on scale { SpringAnim { token: "spatialDefault" } }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 18
                    spacing: 14

                    Rectangle {
                        id: volBadge
                        Layout.preferredWidth: 40
                        Layout.preferredHeight: 40
                        Layout.alignment: Qt.AlignVCenter
                        radius: 20
                        color: Config.styleCfg.shape === "default" ? (root.muted ? Config.s4 : Config.accent) : "transparent"
                        Behavior on color { ColorAnimation { duration: Config.ms(200); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects } }

                        ShapeBadge {
                            anchors.fill: parent
                            visible: Config.styleCfg.shape !== "default"
                            shape: Config.styleCfg.shape
                            fill: root.muted ? Config.s4 : Config.accent
                            Behavior on fill { ColorAnimation { duration: Config.ms(200); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects } }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: root.volIcon
                            font.family: card.nf
                            font.pixelSize: 17
                            color: root.muted ? "#9a9aa4" : Config.s2
                        }

                        SequentialAnimation {
                            id: bump
                            NumberAnimation { target: volBadge; property: "scale"; to: 1.18; duration: Config.ms(90); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects }
                            NumberAnimation { target: volBadge; property: "scale"; to: 1; duration: Config.ms(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curSpring }
                        }
                        Connections {
                            target: root
                            function onVolumeChanged() { bump.restart() }
                            function onMutedChanged() { bump.restart() }
                        }
                    }

                    WaveBar {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        visible: Config.styleCfg.wavy
                        value: root.muted ? 0 : Math.min(root.volume, 1)
                        thick: Math.round(Config.styleCfg.waveThick * Config.sliderK)
                        fill: root.muted ? "#5a5a65" : Config.accent
                        track: Config.s4
                        run: root.shown
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.round(10 * Config.sliderK)
                        Layout.alignment: Qt.AlignVCenter
                        visible: !Config.styleCfg.wavy
                        radius: height / 2
                        color: Config.s4

                        Rectangle {
                            height: parent.height
                            radius: height / 2
                            width: Math.max(parent.height, parent.width * Math.min(root.volume, 1))
                            color: root.muted ? "#5a5a65" : Config.accent
                            Behavior on width { SpringAnim { token: "spatialDefault" } }
                            Behavior on color { ColorAnimation { duration: Config.ms(180); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects } }
                        }
                    }

                    Text {
                        text: root.muted ? I18n.tr("Muted") : Math.round(root.volume * 100)
                        color: "white"
                        font.family: Config.fontFamily
                        font.pixelSize: 14
                        font.bold: true
                        horizontalAlignment: Text.AlignRight
                        Layout.preferredWidth: 42
                        Layout.alignment: Qt.AlignVCenter
                    }
                }
            }

            Item {
                width: card.fullW; height: 60; anchors.centerIn: parent
                opacity: (root.mode === "ime" ? 1 : 0) * card.body
                scale: root.mode === "ime" ? 1 : 0.92
                Behavior on opacity { SpringAnim { token: "effectsFast" } }
                Behavior on scale { SpringAnim { token: "spatialDefault" } }

                RowLayout {
                    id: imeRow
                    anchors.centerIn: parent
                    spacing: 14

                    Rectangle {
                        id: badge
                        property string code: root.imeCode
                        Layout.preferredWidth: 42
                        Layout.preferredHeight: 42
                        Layout.alignment: Qt.AlignVCenter
                        radius: Config.rLg
                        color: Config.styleCfg.shape === "default" ? Config.accent : "transparent"

                        ShapeBadge {
                            anchors.fill: parent
                            visible: Config.styleCfg.shape !== "default"
                            shape: Config.styleCfg.shape
                            fill: Config.accent
                        }
                        transform: Rotation {
                            id: flip
                            origin.x: badge.width / 2
                            origin.y: badge.height / 2
                            axis { x: 0; y: 1; z: 0 }
                            angle: 0
                        }

                        Text {
                            anchors.centerIn: parent
                            text: badge.code
                            color: Config.s2
                            font.family: Config.fontFamily
                            font.pixelSize: 18
                            font.bold: true
                        }

                        SequentialAnimation {
                            id: flipAnim
                            NumberAnimation { target: flip; property: "angle"; to: 90; duration: Config.ms(110); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curIn }
                            ScriptAction { script: badge.code = root.imeCode }
                            NumberAnimation { target: flip; property: "angle"; from: -90; to: 0; duration: Config.ms(320); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curSpring }
                        }
                        Connections {
                            target: root
                            function onImeCodeChanged() { flipAnim.restart() }
                        }
                    }

                    Text {
                        id: imeLbl
                        text: root.imeLabel
                        elide: Text.ElideRight
                        Layout.maximumWidth: 230
                        Layout.alignment: Qt.AlignVCenter
                        color: "white"
                        font.family: Config.fontFamily
                        font.pixelSize: 15
                        font.bold: true
                        transform: Translate { id: lblShift; y: 0 }
                        onTextChanged: lblAnim.restart()

                        ParallelAnimation {
                            id: lblAnim
                            NumberAnimation { target: imeLbl; property: "opacity"; from: 0; to: 1; duration: Config.ms(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects }
                            NumberAnimation { target: lblShift; property: "y"; from: 8; to: 0; duration: Config.ms(300); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curSpatial }
                        }
                    }
                }
            }

            Item {
                width: card.fullW; height: 60; anchors.centerIn: parent
                opacity: (root.mode === "lock" ? 1 : 0) * card.body
                scale: root.mode === "lock" ? 1 : 0.92
                Behavior on opacity { SpringAnim { token: "effectsFast" } }
                Behavior on scale { SpringAnim { token: "spatialDefault" } }

                RowLayout {
                    id: lockRow
                    anchors.centerIn: parent
                    spacing: 14

                    Rectangle {
                        Layout.preferredWidth: 42
                        Layout.preferredHeight: 42
                        Layout.alignment: Qt.AlignVCenter
                        radius: Config.rLg
                        color: root.lockOn ? Config.accent : Config.s4
                        Behavior on color { ColorAnimation { duration: Config.ms(200); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects } }
                        Text {
                            anchors.centerIn: parent
                            text: root.lockName === "Caps Lock" ? "Aa" : "1"
                            color: root.lockOn ? Config.s2 : "#9a9aa4"
                            font.family: Config.fontFamily
                            font.pixelSize: 18
                            font.bold: true
                        }
                    }

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        text: I18n.tr(root.lockName) + " " + (root.lockOn ? I18n.tr("on") : I18n.tr("off"))
                        color: "white"
                        font.family: Config.fontFamily
                        font.pixelSize: 15
                        font.bold: true
                    }
                }
            }
        }
    }
}
