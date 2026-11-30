import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

Scope {
    id: root
    signal settingsRequested()

    property bool live: false
    property bool booted: false
    property int page: 0
    readonly property bool want: booted && live
    readonly property var steps: {
        const s = [
            { id: "hello", t: I18n.tr("Welcome to Kryptonium"), d: I18n.tr("A small, fast Wayland shell. This quick tour shows what is where. It takes less than a minute.") },
            { id: "bar", t: I18n.tr("The bar"), d: I18n.tr("Workspaces on the left, clock in the middle, status on the right. Hover a stat for a quick popup, right-click for options.") },
            { id: "launcher", t: I18n.tr("Launcher"), d: I18n.tr("Search apps, or just type: math like 2*(3+4), a timer with \"timer 5\", \">\" to run a command, \"?\" to search the web, \"#\" for wallpapers, \":\" for emoji, \"@\" for open windows and \"/\" for actions.") },
            { id: "corner", t: I18n.tr("Corner dock"), d: I18n.tr("Music with synced lyrics on one side and a status pill on the other. Drag them anywhere and right-click to resize.") },
            { id: "menu", t: I18n.tr("Right-click the desktop"), d: I18n.tr("Quick access to wallpaper, settings, launcher, clipboard history and night light.") }
        ]
        if (Config.dockEnabled) s.push({ id: "dock", t: I18n.tr("Dock"), d: I18n.tr("Your favourite apps at the screen edge. Pin or unpin from the launcher with a right-click.") })
        s.push({ id: "control", t: I18n.tr("Control panel"), d: I18n.tr("Volume, network, notifications and quick toggles in one place. Open it from the bar.") })
        if (Config.lockCfg.custom) s.push({ id: "lock", t: I18n.tr("Lock screen"), d: I18n.tr("Type your password and a shape pops up for every key. The screen locks itself when you are away.") })
        s.push({ id: "start", t: I18n.tr("You're all set"), d: I18n.tr("Everything is configured from Settings and applies instantly. Pick up where you like:") })
        return s
    }
    readonly property int count: steps.length
    readonly property string curId: steps[Math.min(page, count - 1)].id

    function open() { page = 0; live = true }
    function close() { live = false }
    function later(fn) { close(); Qt.callLater(fn) }
    function next() { if (page < count - 1) page++; else close() }
    function prev() { if (page > 0) page-- }
    function act(i) {
        if (i === 0) later(() => root.settingsRequested())
        else if (i === 1) later(() => AppLauncherState.open())
        else later(() => Tools.toggleClip())
    }

    Timer { interval: 2500; running: true; onTriggered: { root.booted = true; if (!Config.welcomeDone) { root.live = true; Config.setWelcomeDone(true) } } }

    PanelWindow {
        id: win
        screen: Config.primary
        property real k: root.want ? 1 : 0
        Behavior on k { SpringAnim { token: "spatialSlow" } }
        visible: root.want || k > 0.01
        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        WlrLayershell.namespace: "kryptonium-welcome"

        Rectangle {
            anchors.fill: parent
            color: "black"
            opacity: 0.55 * Math.min(1, win.k)
            MouseArea { anchors.fill: parent; onClicked: root.close() }
        }

        FocusScope {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: root.close()
            Keys.onRightPressed: root.next()
            Keys.onReturnPressed: root.next()
            Keys.onLeftPressed: root.prev()

            Rectangle {
                DepthSheen {}
                DepthShadow { level: 4 }
                anchors.centerIn: parent
                width: Math.min(880, parent.width - 48)
                height: Math.min(520, parent.height - 48)
                radius: Config.rXl
                color: Qt.alpha(Config.s2, 0.941)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.1)
                opacity: Math.min(1, win.k)
                scale: 0.92 + 0.08 * win.k
                clip: true

                MouseArea { anchors.fill: parent }

                WelcomeMock {
                    id: mock
                    x: 28
                    y: 28
                    width: Math.min(500, parent.width * 0.57)
                    height: width * 0.625
                    focusId: root.curId
                    opacity: Math.min(1, win.k * 1.4)
                }

                Item {
                    id: pane
                    x: mock.x + mock.width + 28
                    y: 28
                    width: parent.width - x - 28
                    height: parent.height - 28 - 84

                    Repeater {
                        model: root.steps
                        Item {
                            id: stp
                            required property var modelData
                            required property int index
                            readonly property bool cur: root.page === index
                            anchors.fill: parent
                            opacity: cur ? 1 : 0
                            visible: opacity > 0.01
                            transform: Translate { x: stp.cur ? 0 : (root.page > stp.index ? -24 : 24); Behavior on x { SpringAnim { token: "spatialDefault" } } }
                            Behavior on opacity { SpringAnim { token: "effectsDefault" } }

                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                spacing: 12
                                Text {
                                    width: parent.width
                                    wrapMode: Text.WordWrap
                                    text: stp.modelData.t
                                    font.family: Config.fontFamily
                                    font.pixelSize: stp.modelData.id === "hello" ? 28 : 24
                                    font.bold: true
                                    color: "white"
                                }
                                Text {
                                    width: parent.width
                                    wrapMode: Text.WordWrap
                                    lineHeight: 1.25
                                    text: stp.modelData.d
                                    font.family: Config.fontFamily
                                    font.pixelSize: 13
                                    color: "#c8c8d2"
                                }
                                Column {
                                    visible: stp.modelData.id === "start"
                                    width: parent.width
                                    spacing: 8
                                    Repeater {
                                        model: [ { g: "", l: I18n.tr("Open Settings") }, { g: "", l: I18n.tr("Open the launcher") }, { g: "", l: I18n.tr("Clipboard history") } ]
                                        Rectangle {
                                            id: hb
                                            required property var modelData
                                            required property int index
                                            width: parent.width
                                            height: 40
                                            radius: Config.rMd
                                            color: hbMa.containsMouse ? Config.s4 : Config.s3
                                            scale: hbMa.pressed ? 0.98 : 1
                                            Behavior on scale { SpringAnim { token: "spatialFast" } }
                                            Behavior on color { ColorAnimation { duration: Config.ms(150) } }
                                            Row {
                                                anchors.verticalCenter: parent.verticalCenter
                                                x: 14
                                                spacing: 12
                                                Text { anchors.verticalCenter: parent.verticalCenter; text: hb.modelData.g; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 15; color: Config.accent }
                                                Text { anchors.verticalCenter: parent.verticalCenter; text: hb.modelData.l; font.family: Config.fontFamily; font.pixelSize: 13; color: "white" }
                                            }
                                            MouseArea { id: hbMa; anchors.fill: parent; hoverEnabled: true; onClicked: root.act(hb.index) }
                                        }
                                    }
                                    Row {
                                        spacing: 10
                                        topPadding: 6
                                        Rectangle {
                                            width: 40
                                            height: 22
                                            radius: 11
                                            color: Config.welcomeDone ? Config.s5 : Config.accent
                                            Behavior on color { ColorAnimation { duration: Config.ms(160) } }
                                            Rectangle { y: 3; x: Config.welcomeDone ? 3 : 21; width: 16; height: 16; radius: 8; color: "white"; Behavior on x { SpringAnim { token: "spatialFast" } } }
                                            MouseArea { anchors.fill: parent; onClicked: Config.setWelcomeDone(!Config.welcomeDone) }
                                        }
                                        Text { anchors.verticalCenter: parent.verticalCenter; text: I18n.tr("Show this guide at login"); font.family: Config.fontFamily; font.pixelSize: 12; color: "#b8b8c2" }
                                    }
                                }
                            }
                        }
                    }
                }

                RowLayout {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: 24
                    height: 40
                    spacing: 10

                    Rectangle {
                        Layout.preferredHeight: 36
                        Layout.preferredWidth: skipTxt.implicitWidth + 28
                        radius: 18
                        color: skipMa.containsMouse ? Qt.rgba(1, 1, 1, 0.1) : Qt.rgba(1, 1, 1, 0)
                        Behavior on color { ColorAnimation { duration: Config.ms(150) } }
                        Text { id: skipTxt; anchors.centerIn: parent; text: I18n.tr("Skip"); font.family: Config.fontFamily; font.pixelSize: 13; color: "#b8b8c2" }
                        MouseArea { id: skipMa; anchors.fill: parent; hoverEnabled: true; onClicked: root.close() }
                    }

                    Item { Layout.fillWidth: true }

                    Row {
                        spacing: 7
                        Layout.alignment: Qt.AlignVCenter
                        Repeater {
                            model: root.count
                            Rectangle {
                                required property int index
                                width: root.page === index ? 18 : 7
                                height: 7
                                radius: 3.5
                                color: root.page === index ? Config.accent : Qt.rgba(1, 1, 1, 0.22)
                                Behavior on width { SpringAnim { token: "spatialDefault" } }
                                Behavior on color { ColorAnimation { duration: Config.ms(200) } }
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        Layout.preferredHeight: 36
                        Layout.preferredWidth: 72
                        radius: 18
                        visible: root.page > 0
                        color: backMa.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.07)
                        Behavior on color { ColorAnimation { duration: Config.ms(150) } }
                        Text { anchors.centerIn: parent; text: I18n.tr("Back"); font.family: Config.fontFamily; font.pixelSize: 13; color: "white" }
                        MouseArea { id: backMa; anchors.fill: parent; hoverEnabled: true; onClicked: root.prev() }
                    }
                    Rectangle {
                        Layout.preferredHeight: 36
                        Layout.preferredWidth: 84
                        radius: 18
                        color: Config.accent
                        scale: nextMa.pressed ? 0.95 : (nextMa.containsMouse ? 1.05 : 1)
                        Behavior on scale { SpringAnim { token: "spatialFast" } }
                        Text { anchors.centerIn: parent; text: root.page === root.count - 1 ? I18n.tr("Close") : I18n.tr("Next"); font.family: Config.fontFamily; font.pixelSize: 13; font.bold: true; color: Config.s2 }
                        MouseArea { id: nextMa; anchors.fill: parent; onClicked: root.next() }
                    }
                }
            }
        }
    }
}
