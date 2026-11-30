import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Scope {

    PanelWindow {
        id: inhibWin
        implicitWidth: 1
        implicitHeight: 1
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        mask: Region {}
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "kryptonium-inhibit"
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: nl
            required property var modelData
            screen: modelData
            anchors.top: true
            anchors.bottom: true
            anchors.left: true
            anchors.right: true
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            mask: Region {}
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "kryptonium-nightlight"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            visible: tint.opacity > 0.005

            readonly property real kel: Math.max(1000, Math.min(6500, Tools.nightTemp)) / 100
            readonly property real cr: kel <= 66 ? 255 : Math.max(0, Math.min(255, 329.7 * Math.pow(kel - 60, -0.1332)))
            readonly property real cg: kel <= 66
                ? Math.max(0, Math.min(255, 99.47 * Math.log(kel) - 161.12))
                : Math.max(0, Math.min(255, 288.12 * Math.pow(kel - 60, -0.0755)))
            readonly property real cb: kel >= 66 ? 255 : (kel <= 19 ? 0 : Math.max(0, Math.min(255, 138.52 * Math.log(kel - 10) - 305.04)))
            readonly property real strength: Math.max(0.05, Math.min(0.5, (6500 - Tools.nightTemp) / 4500 * 0.42))

            Rectangle {
                id: tint
                anchors.fill: parent
                color: Qt.rgba(nl.cr / 255, nl.cg / 255, nl.cb / 255, nl.strength)
                opacity: Tools.nightOn && Tools.nightSoft ? 1 : 0
                Behavior on opacity { SpringAnim { token: "effectsSlow" } }
            }
        }
    }

    IdleInhibitor {
        window: inhibWin
        enabled: Tools.keepAwake
    }

    IpcHandler {
        target: "tools"
        function clipboard(): void { Tools.toggleClip() }
        function ocr(): void { Tools.capture("ocr") }
        function screenshot(): void { Tools.shot(false) }
        function screenshotFull(): void { Tools.shot(true) }
        function record(): void { Tools.record(false) }
        function recordFull(): void { Tools.record(true) }
        function night(): void { Tools.setNight(!Tools.nightOn) }
        function awake(): void { Tools.setAwake(!Tools.keepAwake) }
    }

    LazyLoader {
        active: Tools.overlayOpen
        ShotOverlay {}
    }

    LazyLoader {
        active: Tools.clipOpen

        PanelWindow {
            id: win
            screen: Tools.clipScreen ? Tools.clipScreen : Config.primary
            anchors.top: true
            anchors.bottom: true
            anchors.left: true
            anchors.right: true
            color: Tools.clipX < 0 ? "#66000000" : "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            WlrLayershell.namespace: "kryptonium-clipboard"

            property var items: []
            property string query: ""
            property var pins: []
            property bool imgReady: false
            readonly property string pinPath: Quickshell.env("HOME") + "/.local/state/kryptonium/clip-pins.json"
            readonly property var shown: {
                const f = items.filter(it => query === "" || it.text.toLowerCase().indexOf(query.toLowerCase()) >= 0)
                return f.filter(it => pins.indexOf(it.text) >= 0).concat(f.filter(it => pins.indexOf(it.text) < 0)).slice(0, 60)
            }
            function togglePin(it) {
                const p = pins.indexOf(it.text) >= 0 ? pins.filter(x => x !== it.text) : pins.concat([it.text])
                pins = p
                pinWriter.exec(["sh", "-c", 'mkdir -p "$(dirname "$1")" && printf %s "$2" > "$1"', "sh", pinPath, JSON.stringify(p)])
            }
            Process { id: pinWriter }
            Process {
                running: true
                command: ["sh", "-c", 'cat "$1" 2>/dev/null', "sh", win.pinPath]
                stdout: StdioCollector { onStreamFinished: { try { win.pins = JSON.parse(text) } catch (e) {} } }
            }
            Process { id: imgProc; onExited: win.imgReady = true }

            function reload() { lister.running = true }
            function pick(it) {
                picker.exec(["sh", "-c", 'cliphist decode "$1" | wl-copy; if [ "$2" = 1 ] && command -v wtype >/dev/null; then sleep 0.2; wtype -M ctrl v -m ctrl; fi', "sh", it.id, Tools.autoPaste ? "1" : "0"])
                Tools.clipOpen = false
            }
            function drop(it) {
                dropper.exec(["sh", "-c", 'printf "%s\n" "$1" | cliphist delete', "sh", it.raw])
                reloadTimer.restart()
            }

            Component.onCompleted: reload()

            Process {
                id: lister
                command: ["cliphist", "list"]
                stdout: StdioCollector {
                    onStreamFinished: {
                        const out = []
                        for (const line of text.split("\n")) {
                            const t = line.indexOf("\t")
                            if (t > 0) out.push({ id: line.slice(0, t), text: line.slice(t + 1), raw: line })
                        }
                        win.items = out
                        const ids = out.filter(o => o.text.indexOf("[[ binary data") === 0).slice(0, 12).map(o => o.id)
                        if (ids.length > 0) imgProc.exec(["sh", "-c", 'umask 077; d="${XDG_RUNTIME_DIR:-/tmp}/kryptonium-clip"; mkdir -p "$d"; for i in "$@"; do [ -s "$d/$i.png" ] || cliphist decode "$i" > "$d/$i.png" 2>/dev/null; done', "sh"].concat(ids))
                    }
                }
            }
            Process { id: picker }
            Process { id: dropper }
            Process { id: wiper; command: ["cliphist", "wipe"]; onExited: win.reload() }
            Timer { id: reloadTimer; interval: 150; onTriggered: win.reload() }

            MouseArea { anchors.fill: parent; onClicked: Tools.clipOpen = false }

            Rectangle {
                DepthSheen {}
                width: Math.min(520, parent.width - 16)
                height: Math.min(parent.height - 16, Tools.clipX < 0 ? 560 : 440)
                x: Tools.clipX < 0 ? (parent.width - width) / 2 : Math.max(8, Math.min(Tools.clipX, parent.width - width - 8))
                y: Tools.clipY < 0 ? (parent.height - height) / 2 : Math.max(8, Math.min(Tools.clipY, parent.height - height - 8))
                radius: 18
                color: Config.s1
                border.width: 1
                border.color: Config.s4

                MouseArea { anchors.fill: parent }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        Rectangle {
                            DepthSheen {}
                            Layout.fillWidth: true
                            implicitHeight: 38
                            radius: 12
                            color: Config.s3
                            TextField {
                                anchors.fill: parent
                                anchors.leftMargin: 12 + (isImg ? 40 : 0)
                                anchors.rightMargin: 12
                                background: null
                                color: "white"
                                placeholderText: I18n.tr("Search clipboard")
                                placeholderTextColor: "#6a6a75"
                                font.family: Config.fontFamily
                                font.pixelSize: 14
                                focus: true
                                onTextChanged: { win.query = text; list.currentIndex = 0 }
                                Keys.onEscapePressed: Tools.clipOpen = false
                                Keys.onDownPressed: list.currentIndex = Math.min(list.count - 1, list.currentIndex + 1)
                                Keys.onUpPressed: list.currentIndex = Math.max(0, list.currentIndex - 1)
                                Keys.onReturnPressed: if (win.shown.length > 0) win.pick(win.shown[list.currentIndex])
                            }
                        }
                        Rectangle {
                            DepthSheen {}
                            implicitWidth: clearLabel.implicitWidth + 22
                            implicitHeight: 38
                            radius: 12
                            color: clearMa.containsMouse ? "#ff6b6b" : Config.s3
                            Text { id: clearLabel; anchors.centerIn: parent; text: I18n.tr("Clear"); color: "white"; font.family: Config.fontFamily; font.pixelSize: 13; font.bold: true }
                            MouseArea { id: clearMa; anchors.fill: parent; hoverEnabled: true; onClicked: wiper.running = true }
                        }
                    }

                    ListView {
                        id: list
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 4
                        model: win.shown
                        currentIndex: 0
                        delegate: Rectangle {
                            required property var modelData
                            required property int index
                            width: list.width
                            readonly property bool isImg: modelData.text.indexOf("[[ binary data") === 0
                            height: 40
                            radius: 10
                            color: index === list.currentIndex || rowMa.containsMouse ? Config.s3 : "transparent"
                            border.width: index === list.currentIndex ? 1 : 0
                            border.color: Config.accent
                            Image {
                                visible: isImg && win.imgReady
                                x: 8
                                anchors.verticalCenter: parent.verticalCenter
                                width: 32
                                height: 32
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                                cache: false
                                source: isImg && win.imgReady ? "file://" + (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/kryptonium-clip/" + modelData.id + ".png" : ""
                            }
                            Rectangle {
                                id: pin
                                anchors.right: del.left
                                anchors.rightMargin: 6
                                anchors.verticalCenter: parent.verticalCenter
                                width: 24
                                height: 24
                                radius: 12
                                readonly property bool on: win.pins.indexOf(modelData.text) >= 0
                                visible: on || rowMa.containsMouse || pinMa.containsMouse || delMa.containsMouse
                                color: pinMa.containsMouse ? Config.s4 : "transparent"
                                Text { anchors.centerIn: parent; text: "\uf08d"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12; color: pin.on ? Config.accent : "#8a8a95" }
                                MouseArea { id: pinMa; anchors.fill: parent; hoverEnabled: true; onClicked: win.togglePin(modelData) }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.right: pin.left
                                anchors.leftMargin: 12
                                anchors.rightMargin: 8
                                text: modelData.text.replace(/\s+/g, " ")
                                elide: Text.ElideRight
                                color: "#d5d6d8"
                                font.family: Config.fontFamily
                                font.pixelSize: 13
                            }
                            MouseArea { id: rowMa; anchors.fill: parent; hoverEnabled: true; onClicked: win.pick(modelData) }
                            Rectangle {
                                DepthSheen {}
                                id: del
                                anchors.right: parent.right
                                anchors.rightMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                width: 24
                                height: 24
                                radius: 12
                                visible: rowMa.containsMouse || delMa.containsMouse
                                color: delMa.containsMouse ? "#ff6b6b" : Config.s4
                                Text { anchors.centerIn: parent; text: "✕"; color: "white"; font.pixelSize: 11 }
                                MouseArea { id: delMa; anchors.fill: parent; hoverEnabled: true; onClicked: win.drop(modelData) }
                            }
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: win.shown.length === 0
                            text: win.items.length === 0 ? I18n.tr("Empty. Needs cliphist + wl-clipboard") : I18n.tr("No matches")
                            color: "#6a6a75"
                            font.family: Config.fontFamily
                            font.pixelSize: 13
                        }
                    }
                }
            }
        }
    }
}
