import Quickshell
import Quickshell.Wayland
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

PanelWindow {
    id: root
    WlrLayershell.namespace: "quickshell-controlpanel"
    screen: Config.primary
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    property bool panelOpen: false
    property string requestedTab: ""
    property string currentTab: ""
    property bool showWindow: false
    property real reveal: revSp.value
    signal closeRequested()
    signal settingsRequested()
    readonly property var notifList: Notifs.tracked
    visible: showWindow
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    color: "transparent"

    readonly property string scrName: screen ? screen.name : ""
    readonly property real insT: Config.inset("top", scrName)
    readonly property real insB: Config.inset("bottom", scrName)
    readonly property real insL: Config.inset("left", scrName)
    readonly property real insR: Config.inset("right", scrName)
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay

    function revealT(i) {
        return Math.max(0, Math.min(1, (root.reveal - i * 0.08) / 0.45))
    }

    property bool hoverOpened: false
    property bool seen: false
    readonly property bool hoverClose: hoverOpened && Config.ctlLayout !== "center"
    signal openRequested()
    function hoverOpen() {
        hoverOpened = true
        openRequested()
    }
    Timer {
        interval: 2200
        running: root.panelOpen && root.hoverClose && !root.seen
        onTriggered: root.closeRequested()
    }
    Timer {
        id: leaveTimer
        interval: 450
        onTriggered: root.closeRequested()
    }

    onPanelOpenChanged: {
        seen = false
        leaveTimer.stop()
        if (!panelOpen) hoverOpened = false
        if (panelOpen) {
            currentTab = requestedTab
            showWindow = true
            checkWifiStatus()
            if (updateCount === "...") updateProc.running = true
        } else {
            currentTab = ""
            closeTimer.start()
            if (Bluetooth.defaultAdapter) Bluetooth.defaultAdapter.discovering = false
        }
    }
    Spring { id: revSp; target: root.panelOpen ? 1 : 0; token: "ctlReveal" }
    Timer {
        id: closeTimer
        interval: 260
        onTriggered: {
            root.showWindow = false
            Compositor.refocus()
        }
    }
    Process { id: actionProc }
    function runAction(cmd) {
        Quickshell.execDetached(cmd)
        root.closeRequested()
    }

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource]
    }

    readonly property string weatherTemp: isNaN(Weather.tempC) ? "--" : Math.round(Weather.tempC) + "\u00B0"
    readonly property int weatherCode: Weather.code
    function weatherIcon(c) {
        if (c < 0) return "\uf185"
        if (c === 0) return "\uf185"
        if (c <= 3) return "\uf0c2"
        if (c <= 48) return "\uf75f"
        if (c <= 67) return "\uf73d"
        if (c <= 77) return "\uf2dc"
        if (c <= 82) return "\uf740"
        return "\uf76c"
    }
    function fetchWeather() { Weather.refresh() }
    Component.onCompleted: checkWifiStatus()

    property string updateCount: "..."
    Process {
        id: updateProc
        command: ["bash", "-c", "checkupdates 2>/dev/null | wc -l"]
        stdout: SplitParser { onRead: line => root.updateCount = line.trim() }
    }
    Timer {
        interval: 1800000
        running: true
        repeat: true
        onTriggered: updateProc.running = true
    }

    property var wifiNetworks: []
    property string wifiPassword: ""
    property string selectedSsid: ""
    property bool wifiEnabled: true
    property string activeSsid: ""

    Process {
        id: wifiStatusProc
        command: ["nmcli", "-t", "-f", "TYPE,NAME", "connection", "show", "--active"]
        stdout: SplitParser {
            onRead: line => {
                const parts = line.split(":")
                if (parts.length < 2) return
                if (parts[0] === "802-11-wireless") root.activeSsid = parts[1]
            }
        }
    }
    Process {
        id: wifiRadioStatusProc
        command: ["nmcli", "radio", "wifi"]
        stdout: SplitParser { onRead: line => root.wifiEnabled = line.trim() === "enabled" }
    }
    function checkWifiStatus() {
        root.activeSsid = ""
        wifiStatusProc.running = true
        wifiRadioStatusProc.running = true
    }

    Process {
        id: wifiScanProc
        command: ["nmcli", "-t", "-f", "SSID,SIGNAL,SECURITY,ACTIVE", "device", "wifi", "list"]
        stdout: SplitParser {
            onRead: line => {
                const parts = line.split(":")
                if (parts.length < 4 || parts[0] === "") return
                const entry = { ssid: parts[0], signal: parts[1], security: parts[2], active: parts[3] === "yes" }
                if (entry.active) root.activeSsid = entry.ssid
                const existing = root.wifiNetworks.find(n => n.ssid === entry.ssid)
                if (!existing) root.wifiNetworks = root.wifiNetworks.concat([entry])
            }
        }
    }
    function scanWifi() {
        wifiNetworks = []
        activeSsid = ""
        wifiScanProc.running = true
    }

    Process {
        id: wifiConnectProc
        onRunningChanged: if (!running) root.scanWifi()
    }
    function connectWifi(ssid, hasSecurity) {
        if (hasSecurity && wifiPassword !== "") {
            wifiConnectProc.command = ["nmcli", "device", "wifi", "connect", ssid, "password", wifiPassword]
        } else {
            wifiConnectProc.command = ["nmcli", "device", "wifi", "connect", ssid]
        }
        wifiConnectProc.running = true
        wifiPassword = ""
    }
    Process {
        id: wifiDisconnectProc
        onRunningChanged: if (!running) root.scanWifi()
    }
    function disconnectWifi(ssid) {
        wifiDisconnectProc.command = ["nmcli", "connection", "down", ssid]
        wifiDisconnectProc.running = true
    }
    Process {
        id: wifiRadioProc
        onRunningChanged: if (!running && root.wifiEnabled) wifiRescanTimer.restart()
    }
    Timer { id: wifiRescanTimer; interval: 1500; onTriggered: root.scanWifi() }
    function toggleWifiRadio() {
        wifiEnabled = !wifiEnabled
        if (!wifiEnabled) { wifiNetworks = []; activeSsid = ""; selectedSsid = "" }
        wifiRadioProc.command = ["nmcli", "radio", "wifi", wifiEnabled ? "on" : "off"]
        wifiRadioProc.running = true
    }

    property string currentProfile: ""
    Process {
        id: profileGetProc
        command: ["powerprofilesctl", "get"]
        stdout: SplitParser { onRead: line => root.currentProfile = line.trim() }
    }
    Process { id: profileSetProc }
    function setProfile(name) {
        profileSetProc.command = ["powerprofilesctl", "set", name]
        profileSetProc.running = true
        currentProfile = name
    }

    property int cpuPct: 0
    property int memPct: 0
    property string thermalC: "N/A"
    property int storagePct: 0
    property var corePcts: []

    Process {
        id: sysMonProc
        command: ["bash", Quickshell.shellDir + "/scripts/sysmonitor.sh"]
        stdout: SplitParser {
            onRead: line => {
                const parts = line.split("|")
                if (parts.length < 5) return
                root.cpuPct = parseInt(parts[0]) || 0
                root.memPct = parseInt(parts[1]) || 0
                root.thermalC = parts[2]
                root.storagePct = parseInt(parts[3]) || 0
                root.corePcts = parts[4].split(",").filter(s => s !== "").map(s => parseInt(s) || 0)
            }
        }
    }
    Timer {
        interval: 2000
        running: root.panelOpen
        repeat: true
        triggeredOnStart: true
        onTriggered: sysMonProc.running = true
    }

    property string batPercent: "N/A"
    property string batStatus: "N/A"
    property string batCycles: "N/A"
    property string batVoltage: "N/A"
    property string batWattage: "N/A"
    property string batHealth: "N/A"
    property string batTemp: "N/A"

    Process {
        id: batProc
        command: ["bash", Quickshell.shellDir + "/scripts/battery.sh"]
        stdout: SplitParser {
            onRead: line => {
                const p = line.split("|")
                if (p.length < 7) return
                root.batPercent = p[0]; root.batStatus = p[1]; root.batCycles = p[2]
                root.batVoltage = p[3]; root.batWattage = p[4]; root.batHealth = p[5]; root.batTemp = p[6]
            }
        }
    }
    Timer {
        interval: 5000
        running: root.panelOpen
        repeat: true
        triggeredOnStart: true
        onTriggered: batProc.running = true
    }

    readonly property string btPath: Quickshell.env("HOME") + "/.local/state/kryptonium/bluetooth"
    property bool btRestored: false

    FileView { id: btFile; path: root.btPath; printErrors: false }
    Process { id: btSaveProc }

    function saveBluetooth(on) {
        btSaveProc.command = ["sh", "-c",
            "mkdir -p \"$(dirname \"$1\")\" && echo \"$2\" > \"$1\"",
            "sh", btPath, on ? "on" : "off"]
        btSaveProc.running = true
    }

    function restoreBluetooth() {
        const a = Bluetooth.defaultAdapter
        if (!a || btRestored) return
        btRestored = true
        const want = btFile.text().trim()
        if (want === "on") a.enabled = true
        else if (want === "off") a.enabled = false
    }

    function toggleBluetooth() {
        const a = Bluetooth.defaultAdapter
        if (!a) return
        a.enabled = !a.enabled
        saveBluetooth(a.enabled)
    }

    Connections {
        target: Bluetooth
        function onDefaultAdapterChanged() { root.restoreBluetooth() }
    }
    Timer { interval: 1000; running: true; onTriggered: root.restoreBluetooth() }

    readonly property bool btOn: !!(Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.enabled)

    Connections {
        target: Bluetooth.defaultAdapter
        function onEnabledChanged() {
            const a = Bluetooth.defaultAdapter
            if (a && a.enabled && root.currentTab === "bluetooth") a.discovering = true
        }
    }

    component OffState: Item {
        id: offState
        property string icon: ""
        property string title: ""
        property string hint: ""
        property bool canTurnOn: true
        signal turnOn()

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 8
            Text { text: offState.icon; font.family: "JetBrainsMono Nerd Font"; color: "#5a5a5a"; font.pixelSize: 34; Layout.alignment: Qt.AlignHCenter }
            Text { font.family: Config.fontFamily; text: offState.title; color: "#ffffff"; font.pixelSize: 14; font.bold: true; Layout.alignment: Qt.AlignHCenter }
            Text { font.family: Config.fontFamily; text: offState.hint; color: "#7a7a7a"; font.pixelSize: 11; Layout.alignment: Qt.AlignHCenter }
            Rectangle {
                visible: offState.canTurnOn
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 6
                width: 90; height: 28; radius: 8
                color: offTap.pressed ? Qt.darker(Config.accent, 1.3) : Config.accent
                scale: offTap.pressed ? 0.94 : 1
                Behavior on color { ColorAnimation { duration: Config.ms(100); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects } }
                Behavior on scale { SpringAnim { token: "ctlPanel" } }
                Text { font.family: Config.fontFamily; anchors.centerIn: parent; text: I18n.tr("Turn on"); color: Config.s2; font.pixelSize: 12; font.bold: true }
                MouseArea { id: offTap; anchors.fill: parent; onClicked: offState.turnOn() }
            }
        }
    }

    onCurrentTabChanged: {
        if (currentTab === "network") scanWifi()
        if (currentTab === "profile") profileGetProc.running = true
        if (currentTab === "bluetooth" && Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.enabled) Bluetooth.defaultAdapter.discovering = true
        else if (Bluetooth.defaultAdapter) Bluetooth.defaultAdapter.discovering = false
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.closeRequested()
    }

    Bloom {
        open: root.panelOpen
        ox: safe.x + panel.x + panel.width / 2
        oy: safe.y + panel.y + panel.height / 2
        glow: Config.accent
        dim: Config.ctlLayout === "center" ? 0.55 : 0.28
    }

    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: !Config.fxCfg.bloom && Config.ctlLayout === "center" && root.panelOpen ? 0.4 : 0
        visible: opacity > 0.01
        Behavior on opacity { SpringAnim { token: "effectsDefault" } }
    }

    Item {
        id: safe
        x: root.insL
        y: root.insT
        width: parent.width - root.insL - root.insR
        height: parent.height - root.insT - root.insB
    Rectangle {
        DepthSheen {}
        DepthShadow { level: 4 }
        id: panel
        readonly property string lay: Config.ctlLayout
        readonly property bool tall: lay === "sidebar" || lay === "dash" || lay === "drawer"
        width: lay === "cards" ? 440 : lay === "drawer" ? 440 : lay === "tabs" ? 760 : (lay === "dash" ? 400 : (lay === "sidebar" ? 380 : (lay === "center" ? 480 : 360)))
        height: tall ? parent.height - 24 : lay === "tabs" ? Math.min(parent.height - 40, 440) : lay === "cards" ? Math.min(parent.height - 60, 700) : Math.min(parent.height - (lay === "center" ? 120 : 90), 740)
        radius: 24
        color: Qt.alpha(Config.s2, 0.902)
        readonly property string pos: Config.ctlPos
        property real slide: root.panelOpen ? 0 : 1
        readonly property bool leftSide: Config.hAlign(pos) === "left"
        x: lay === "tabs" ? (parent.width - width) / 2
         : lay === "drawer" ? 12 - slide * (width + 24)
         : tall ? (leftSide ? 12 - slide * (width + 24) : parent.width - width - 12 + slide * (width + 24))
         : lay === "center" ? (parent.width - width) / 2
         : Config.posX(pos, parent.width, width, 20) + Config.slideX(pos) * slide * 32
        y: lay === "tabs" ? 12 - slide * (height + 24)
         : tall ? 12
         : lay === "center" ? (parent.height - height) / 2
         : Config.posY(pos, parent.height, height, 50) + Config.slideY(pos) * slide * 32
        transformOrigin: (lay === "island" || lay === "cards") ? Config.origin(pos) : Item.Center
        opacity: root.panelOpen ? 1 : 0
        readonly property bool pill: lay === "island"
        property real pop: root.panelOpen ? 1 : 0
        scale: pill ? 1 : (root.panelOpen ? 1 : 0.88)
        transform: Scale {
            origin.x: panel.width * (Config.hAlign(panel.pos) === "left" ? 0 : Config.hAlign(panel.pos) === "right" ? 1 : 0.5)
            origin.y: panel.height * (Config.vAlign(panel.pos) === "top" ? 0 : Config.vAlign(panel.pos) === "bottom" ? 1 : 0.5)
            xScale: panel.pill ? 0.45 + 0.55 * panel.pop : 1
            yScale: panel.pill ? 0.12 + 0.88 * panel.pop : 1
        }
        Behavior on opacity { SpringAnim { token: "effectsDefault" } }
        Behavior on pop { SpringAnim { token: "ctlPanel" } }
        Behavior on scale { SpringAnim { token: "ctlPanel" } }
        Behavior on slide { SpringAnim { token: "ctlPanel" } }
        MouseArea { anchors.fill: parent }

        HoverHandler {
            onHoveredChanged: {
                if (hovered) {
                    root.seen = true
                    leaveTimer.stop()
                } else if (root.hoverClose && root.seen) {
                    leaveTimer.restart()
                }
            }
        }

        Shimmer { open: root.panelOpen; tone: Config.accent; radius: 24 }

        Loader {
            anchors.fill: parent
            anchors.margins: 14
            active: panel.lay === "dash"
            sourceComponent: Component { ControlDash { anchors.fill: parent; cp: root } }
        }

        Loader {
            anchors.fill: parent
            anchors.margins: 16
            active: panel.lay === "tabs"
            sourceComponent: Component { ControlTabs { anchors.fill: parent; cp: root } }
        }

        Loader {
            anchors.fill: parent
            anchors.margins: 14
            active: panel.lay === "cards"
            sourceComponent: Component { ControlCards { anchors.fill: parent; cp: root } }
        }

        Loader {
            anchors.fill: parent
            anchors.margins: 14
            active: panel.lay === "drawer"
            sourceComponent: Component { ControlDrawer { anchors.fill: parent; cp: root } }
        }

        Loader {
            anchors.fill: parent
            anchors.margins: 14
            active: panel.lay !== "dash" && panel.lay !== "tabs" && panel.lay !== "drawer" && panel.lay !== "cards"
            sourceComponent: Component { ColumnLayout {
            anchors.fill: parent
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 34
                spacing: 8
                opacity: root.revealT(0)
                transform: Translate { y: (1 - root.revealT(0)) * 22 }

                Text {
                    font.family: Config.fontFamily
                    text: Qt.formatTime(new Date(), Config.timeFmt)
                    color: "#ffffff"
                    font.pixelSize: 17
                    font.bold: true
                    Layout.fillWidth: true
                }
                Repeater {
                    model: [
                        { icon: "\uf023", tab: "", cmd: [], act: "lock" },
                        { icon: "\uf013", tab: "profile", cmd: [] },
                        { icon: "\u23FB", tab: "session", cmd: [] }
                    ]
                    Rectangle {
                        id: quickBtn
                        required property var modelData
                        property bool hovered: false
                        Layout.preferredWidth: 32
                        Layout.preferredHeight: 32
                        radius: 11
                        color: hovered ? Config.s5 : Config.s3
                        scale: quickTap.pressed ? 0.9 : 1
                        Behavior on color { ColorAnimation { duration: Config.ms(140); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects } }
                        Behavior on scale { SpringAnim { token: "ctlPanel" } }
                        Text {
                            anchors.centerIn: parent
                            text: quickBtn.modelData.icon
                            font.family: "JetBrainsMono Nerd Font"
                            color: "#ffffff"
                            font.pixelSize: 13
                        }
                        MouseArea {
                            id: quickTap
                            anchors.fill: parent
                            hoverEnabled: true
                            onEntered: quickBtn.hovered = true
                            onExited: quickBtn.hovered = false
                            onClicked: {
                                if (quickBtn.modelData.act === "lock") { Compositor.lock(); root.closeRequested() }
                                else if (quickBtn.modelData.cmd.length > 0) root.runAction(quickBtn.modelData.cmd)
                                else root.currentTab = quickBtn.modelData.tab
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8
                opacity: root.revealT(1)
                transform: Translate { y: (1 - root.revealT(1)) * 22 }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Text {
                        text: "\uf028"
                        font.family: "JetBrainsMono Nerd Font"
                        color: Config.accent
                        font.pixelSize: 14
                        Layout.preferredWidth: 18
                    }
                    Slider {
                        id: homeOutSlider
                        Layout.fillWidth: true
                        implicitHeight: 22
                        from: 0; to: 1.0
                        background: Rectangle {
                            x: homeOutSlider.leftPadding
                            y: homeOutSlider.topPadding + homeOutSlider.availableHeight / 2 - height / 2
                            width: homeOutSlider.availableWidth
                            height: 6
                            radius: 3
                            color: Config.s4
                            Rectangle {
                                width: homeOutSlider.visualPosition * parent.width
                                height: parent.height
                                radius: parent.radius
                                color: Config.accent
                            }
                        }
                        handle: Rectangle {
                            x: homeOutSlider.leftPadding + homeOutSlider.visualPosition * (homeOutSlider.availableWidth - width)
                            y: homeOutSlider.topPadding + homeOutSlider.availableHeight / 2 - height / 2
                            width: 18
                            height: 18
                            radius: 9
                            color: Config.accent
                        }
                        Component.onCompleted: {
                            if (Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio)
                                value = Pipewire.defaultAudioSink.audio.volume
                        }
                        onMoved: {
                            if (Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio)
                                Pipewire.defaultAudioSink.audio.volume = value
                        }
                        Connections {
                            target: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null
                            function onVolumeChanged() {
                                if (!homeOutSlider.pressed)
                                    homeOutSlider.value = Pipewire.defaultAudioSink.audio.volume
                            }
                        }
                    }
                    Text {
                        font.family: Config.fontFamily
                        text: Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio
                            ? Math.round(Pipewire.defaultAudioSink.audio.volume * 100) + "" : "--"
                        color: "#9e9e9e"
                        font.pixelSize: 11
                        Layout.preferredWidth: 26
                        horizontalAlignment: Text.AlignRight
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Text {
                        text: "\uf130"
                        font.family: "JetBrainsMono Nerd Font"
                        color: Config.accent
                        font.pixelSize: 14
                        Layout.preferredWidth: 18
                    }
                    Slider {
                        id: homeInSlider
                        Layout.fillWidth: true
                        implicitHeight: 22
                        from: 0; to: 1.0
                        background: Rectangle {
                            x: homeInSlider.leftPadding
                            y: homeInSlider.topPadding + homeInSlider.availableHeight / 2 - height / 2
                            width: homeInSlider.availableWidth
                            height: 6
                            radius: 3
                            color: Config.s4
                            Rectangle {
                                width: homeInSlider.visualPosition * parent.width
                                height: parent.height
                                radius: parent.radius
                                color: Config.accent
                            }
                        }
                        handle: Rectangle {
                            x: homeInSlider.leftPadding + homeInSlider.visualPosition * (homeInSlider.availableWidth - width)
                            y: homeInSlider.topPadding + homeInSlider.availableHeight / 2 - height / 2
                            width: 18
                            height: 18
                            radius: 9
                            color: Config.accent
                        }
                        Component.onCompleted: {
                            if (Pipewire.defaultAudioSource && Pipewire.defaultAudioSource.audio)
                                value = Pipewire.defaultAudioSource.audio.volume
                        }
                        onMoved: {
                            if (Pipewire.defaultAudioSource && Pipewire.defaultAudioSource.audio)
                                Pipewire.defaultAudioSource.audio.volume = value
                        }
                        Connections {
                            target: Pipewire.defaultAudioSource ? Pipewire.defaultAudioSource.audio : null
                            function onVolumeChanged() {
                                if (!homeInSlider.pressed)
                                    homeInSlider.value = Pipewire.defaultAudioSource.audio.volume
                            }
                        }
                    }
                    Text {
                        font.family: Config.fontFamily
                        text: Pipewire.defaultAudioSource && Pipewire.defaultAudioSource.audio
                            ? Math.round(Pipewire.defaultAudioSource.audio.volume * 100) + "" : "--"
                        color: "#9e9e9e"
                        font.pixelSize: 11
                        Layout.preferredWidth: 26
                        horizontalAlignment: Text.AlignRight
                    }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                rowSpacing: 10
                columnSpacing: 10
                opacity: root.revealT(2)
                transform: Translate { y: (1 - root.revealT(2)) * 22 }

                Repeater {
                    model: [
                        { key: "network", icon: "\uf1eb", label: I18n.tr("Network") },
                        { key: "bluetooth", icon: "\uf293", label: I18n.tr("Bluetooth") },
                        { key: "audio", icon: "\uf028", label: I18n.tr("Sound") },
                        { key: "system", icon: "\uf2db", label: I18n.tr("System") },
                        { key: "power", icon: "\uf240", label: I18n.tr("Battery") }
                    ]
                    Rectangle {
                        DepthSheen {}
                        id: tile
                        required property var modelData
                        property bool hovered: false
                        readonly property bool lit: {
                            if (modelData.key === "network") return root.wifiEnabled
                            if (modelData.key === "bluetooth") return Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.enabled
                            return false
                        }
                        readonly property string sub: {
                            if (modelData.key === "network") return root.activeSsid !== "" ? root.activeSsid : I18n.tr("Off")
                            if (modelData.key === "bluetooth") return lit ? I18n.tr("On") : I18n.tr("Off")
                            if (modelData.key === "audio") return Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio
                                ? Math.round(Pipewire.defaultAudioSink.audio.volume * 100) + "%" : "--"
                            if (modelData.key === "system") return root.cpuPct + "% cpu"
                            if (modelData.key === "display") return I18n.tr("Modes")
                            return root.batPercent + "%"
                        }
                        Layout.fillWidth: true
                        Layout.preferredHeight: 62
                        radius: Config.rLg
                        color: tile.lit ? Config.s4 : (hovered ? Config.s5 : Config.s3)
                        scale: tileTap.pressed ? 0.95 : 1
                        Behavior on color { ColorAnimation { duration: Config.ms(160); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects } }
                        Behavior on scale { SpringAnim { token: "ctlPanel" } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10
                            Text {
                                text: tile.modelData.icon
                                font.family: "JetBrainsMono Nerd Font"
                                color: tile.lit ? Config.accent : "#d2d2d2"
                                font.pixelSize: 16
                            }
                            ColumnLayout {
                                spacing: 1
                                Layout.fillWidth: true
                                Text {
                                    font.family: Config.fontFamily
                                    text: tile.modelData.label
                                    color: "#ffffff"
                                    font.pixelSize: 12
                                    font.bold: true
                                }
                                Text {
                                    font.family: Config.fontFamily
                                    text: tile.sub
                                    color: "#989898"
                                    font.pixelSize: 9
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }
                        }
                        MouseArea {
                            id: tileTap
                            anchors.fill: parent
                            hoverEnabled: true
                            onEntered: tile.hovered = true
                            onExited: tile.hovered = false
                            onClicked: root.currentTab = tile.modelData.key
                        }
                    }
                }
            }

            Rectangle {
                DepthSheen {}
                Layout.fillWidth: true
                Layout.preferredHeight: 74
                radius: Config.rLg
                color: Config.s4
                opacity: root.revealT(3)
                transform: Translate { y: (1 - root.revealT(3)) * 22 }
                readonly property var player: Mpris.players.values[0]

                RowLayout {
                    id: mediaRow
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 12

                    Rectangle {
                        DepthSheen {}
                        Layout.preferredWidth: 48
                        Layout.preferredHeight: 48
                        radius: Config.rMd
                        color: Config.s2
                        clip: true
                        Image {
                            sourceSize: Qt.size(width * 2, height * 2)
                            anchors.fill: parent
                            source: mediaRow.parent.player && mediaRow.parent.player.trackArtUrl
                                ? mediaRow.parent.player.trackArtUrl : ""
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            visible: source != ""
                        }
                        Text {
                            anchors.centerIn: parent
                            text: "\uf001"
                            font.family: "JetBrainsMono Nerd Font"
                            color: "#5f5f5f"
                            font.pixelSize: 18
                            visible: !(mediaRow.parent.player && mediaRow.parent.player.trackArtUrl)
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text {
                            font.family: Config.fontFamily
                            text: mediaRow.parent.player && mediaRow.parent.player.trackTitle
                                ? mediaRow.parent.player.trackTitle : I18n.tr("Nothing playing")
                            color: "#ffffff"
                            font.pixelSize: 12
                            font.bold: true
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                        Text {
                            font.family: Config.fontFamily
                            text: mediaRow.parent.player && mediaRow.parent.player.trackArtist
                                ? mediaRow.parent.player.trackArtist : ""
                            color: "#8f8f8f"
                            font.pixelSize: 10
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                    }

                    Repeater {
                        model: [
                            { icon: "\uf048", act: "prev" },
                            { icon: "\uf04b", act: "toggle" },
                            { icon: "\uf051", act: "next" }
                        ]
                        Rectangle {
                            DepthSheen {}
                            id: mediaBtn
                            required property var modelData
                            Layout.preferredWidth: 28
                            Layout.preferredHeight: 28
                            radius: Config.rLg
                            color: mediaBtn.modelData.act === "toggle" ? Config.accent : Config.s4
                            scale: mediaTap.pressed ? 0.88 : 1
                            Behavior on scale { SpringAnim { token: "ctlPanel" } }
                            Text {
                                anchors.centerIn: parent
                                text: mediaBtn.modelData.act === "toggle"
                                    ? ((mediaRow.parent.player && mediaRow.parent.player.isPlaying) ? "\uf04c" : "\uf04b")
                                    : mediaBtn.modelData.icon
                                font.family: "JetBrainsMono Nerd Font"
                                color: mediaBtn.modelData.act === "toggle" ? Config.s2 : "#ffffff"
                                font.pixelSize: 11
                            }
                            MouseArea {
                                id: mediaTap
                                anchors.fill: parent
                                onClicked: {
                                    const p = Mpris.players.values[0]
                                    if (!p) return
                                    if (mediaBtn.modelData.act === "prev") p.previous()
                                    else if (mediaBtn.modelData.act === "next") p.next()
                                    else p.togglePlaying()
                                }
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                opacity: root.revealT(4)
                transform: Translate { y: (1 - root.revealT(4)) * 22 }

                Rectangle {
                    DepthSheen {}
                    Layout.fillWidth: true
                    Layout.preferredHeight: 56
                    radius: Config.rLg
                    color: Config.s3
                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 10
                        Text {
                            text: root.weatherIcon(root.weatherCode)
                            font.family: "JetBrainsMono Nerd Font"
                            color: Config.accent
                            font.pixelSize: 18
                        }
                        ColumnLayout {
                            spacing: 1
                            Text { font.family: Config.fontFamily; text: root.weatherTemp; color: "#ffffff"; font.pixelSize: 15; font.bold: true }
                            Text { font.family: Config.fontFamily; text: I18n.tr("Weather"); color: "#8f8f8f"; font.pixelSize: 9 }
                        }
                    }
                    MouseArea { anchors.fill: parent; onClicked: root.fetchWeather() }
                }

                Rectangle {
                    DepthSheen {}
                    Layout.fillWidth: true
                    Layout.preferredHeight: 56
                    radius: Config.rLg
                    color: root.updateCount !== "0" && root.updateCount !== "..." ? Config.s4 : Config.s3
                    Behavior on color { ColorAnimation { duration: Config.ms(200); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects } }
                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 10
                        Text {
                            text: "\uf021"
                            font.family: "JetBrainsMono Nerd Font"
                            color: Config.accent
                            font.pixelSize: 16
                        }
                        ColumnLayout {
                            spacing: 1
                            Text { font.family: Config.fontFamily; text: root.updateCount; color: "#ffffff"; font.pixelSize: 15; font.bold: true }
                            Text { font.family: Config.fontFamily; text: I18n.tr("Updates"); color: "#8f8f8f"; font.pixelSize: 9 }
                        }
                    }
                    MouseArea { anchors.fill: parent; onClicked: updateProc.running = true }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 6
                opacity: root.revealT(5)
                transform: Translate { y: (1 - root.revealT(5)) * 22 }

                RowLayout {
                    Layout.fillWidth: true
                    Text { font.family: Config.fontFamily; text: I18n.tr("NOTIFICATIONS"); color: "#8f8f8f"; font.pixelSize: 9; font.bold: true; Layout.fillWidth: true }
                    Text {
                        font.family: Config.fontFamily
                        text: Notifs.tracked.values.length
                        color: "#8f8f8f"; font.pixelSize: 9
                    }
                    Rectangle {
                        Layout.preferredWidth: dndLabel.implicitWidth + 14
                        Layout.preferredHeight: 18
                        radius: 9
                        color: Notifs.dnd ? Config.accent : Config.s3
                        Behavior on color { ColorAnimation { duration: Config.ms(140); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects } }
                        Text { id: dndLabel; anchors.centerIn: parent; text: I18n.tr("DND"); color: Notifs.dnd ? Config.s2 : "#8f8f8f"; font.family: Config.fontFamily; font.pixelSize: 9; font.bold: true }
                        MouseArea { anchors.fill: parent; onClicked: Notifs.setDnd(!Notifs.dnd) }
                    }
                    Rectangle {
                        Layout.preferredWidth: clearLabel.implicitWidth + 14
                        Layout.preferredHeight: 18
                        radius: 9
                        color: clearMa.containsMouse ? "#ff6b6b" : Config.s3
                        Behavior on color { ColorAnimation { duration: Config.ms(140); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects } }
                        Text { id: clearLabel; anchors.centerIn: parent; text: I18n.tr("Clear"); color: clearMa.containsMouse ? Config.s2 : "#8f8f8f"; font.family: Config.fontFamily; font.pixelSize: 9; font.bold: true }
                        MouseArea { id: clearMa; anchors.fill: parent; hoverEnabled: true; onClicked: Notifs.clearAll() }
                    }
                }

                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 6
                    model: Notifs.tracked.values

                    delegate: Rectangle {
     DepthSheen {}
                        id: notifCell
                        required property var modelData
                        width: ListView.view.width
                        height: 52
                        radius: Config.rMd
                        color: Config.s3
                        scale: notifTap.pressed ? 0.97 : 1
                        Behavior on scale { SpringAnim { token: "ctlPanel" } }
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 1
                            Text {
                                font.family: Config.fontFamily
                                text: notifCell.modelData.summary
                                color: "#ffffff"; font.pixelSize: 11; font.bold: true
                                elide: Text.ElideRight; Layout.fillWidth: true
                            }
                            Text {
                                font.family: Config.fontFamily
                                text: notifCell.modelData.body
                                color: "#8f8f8f"; font.pixelSize: 9
                                elide: Text.ElideRight; Layout.fillWidth: true
                            }
                        }
                        MouseArea {
                            id: notifTap
                            anchors.fill: parent
                            onClicked: notifCell.modelData.dismiss()
                        }
                    }
                }

                Text {
                    font.family: Config.fontFamily
                    text: I18n.tr("No notifications")
                    color: "#5f5f5f"
                    font.pixelSize: 10
                    Layout.alignment: Qt.AlignHCenter
                    visible: Notifs.tracked.values.length === 0
                }
            }
        } }
        }

        Rectangle {
            width: panel.width
            height: panel.height
            radius: panel.radius
            color: Qt.alpha(Config.s2, 0.949)
            opacity: root.currentTab !== "" ? 1 : 0
            visible: opacity > 0.01
            transformOrigin: Item.Center
            scale: root.currentTab !== "" ? 1 : 0.94
            Behavior on opacity { SpringAnim { token: "effectsDefault" } }
            Behavior on scale { SpringAnim { token: "ctlPanel" } }
            MouseArea { anchors.fill: parent }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Rectangle {
                        id: backBtn
                        property bool hovered: false
                        Layout.preferredWidth: 32
                        Layout.preferredHeight: 32
                        radius: 11
                        color: hovered ? Config.s5 : Config.s3
                        scale: backTap.pressed ? 0.9 : 1
                        Behavior on color { ColorAnimation { duration: Config.ms(140); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects } }
                        Behavior on scale { SpringAnim { token: "ctlPanel" } }
                        Text {
                            anchors.centerIn: parent
                            text: "\uf053"
                            font.family: "JetBrainsMono Nerd Font"
                            color: "#ffffff"; font.pixelSize: 12
                        }
                        MouseArea {
                            id: backTap
                            anchors.fill: parent
                            hoverEnabled: true
                            onEntered: backBtn.hovered = true
                            onExited: backBtn.hovered = false
                            onClicked: root.currentTab = ""
                        }
                    }
                    Text {
                        font.family: Config.fontFamily
                        text: {
                            const map = {
                                network: "NETWORK", bluetooth: "BLUETOOTH", audio: "SOUND",
                                profile: "POWER PROFILES", system: "SYSTEM",
                                power: "ENERGY", session: "SESSION"
                            }
                            return map[root.currentTab] || ""
                        }
                        color: "#ffffff"; font.pixelSize: 13; font.bold: true
                        Layout.fillWidth: true
                    }
                }

                StackLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    currentIndex: ["network","bluetooth","audio","profile","system","power","session"].indexOf(root.currentTab)

                    Item {
                        ColumnLayout {
                            anchors.fill: parent
                            spacing: 8
                            RowLayout {
                                Layout.fillWidth: true
                                Rectangle {
                                    id: wifiToggle
                                    property bool hovered: false
                                    width: 60; height: 26; radius: 8
                                    color: root.wifiEnabled ? Config.accent : Config.s4
                                    border.width: hovered ? 1.5 : 0
                                    border.color: "#ffffff"
                                    Behavior on border.width { SpringAnim { token: "spatialFast" } }
                                    Text { font.family: Config.fontFamily; anchors.centerIn: parent; text: root.wifiEnabled ? I18n.tr("On") : I18n.tr("Off"); color: '#504e4e'; font.pixelSize: 11 }
                                    MouseArea {
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onEntered: wifiToggle.hovered = true
                                        onExited: wifiToggle.hovered = false
                                        onClicked: root.toggleWifiRadio()
                                    }
                                }
                                Item { Layout.fillWidth: true }
                                Rectangle {
                                    id: refreshBtn
                                    property bool hovered: false
                                    width: 30; height: 26; radius: 8
                                    color: hovered ? Config.s4 : Config.s4
                                    border.width: hovered ? 1.5 : 0
                                    border.color: Config.accent
                                    Behavior on border.width { SpringAnim { token: "spatialFast" } }
                                    Text { anchors.centerIn: parent; text: "\uf021"; font.family: "JetBrainsMono Nerd Font"; color: "#ffffff"; font.pixelSize: 12 }
                                    MouseArea {
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onEntered: refreshBtn.hovered = true
                                        onExited: refreshBtn.hovered = false
                                        onClicked: root.scanWifi()
                                    }
                                }
                            }
                            OffState {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                visible: !root.wifiEnabled
                                icon: "\uf1eb"
                                title: I18n.tr("Wi-Fi is off")
                                hint: I18n.tr("Turn it on to see available networks")
                                onTurnOn: root.toggleWifiRadio()
                            }
                            ListView {
                                visible: root.wifiEnabled
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                clip: true
                                model: root.wifiNetworks
                                spacing: 6
                                delegate: Rectangle {
     DepthSheen {}
                                    id: netCell
                                    required property var modelData
                                    property bool hovered: false
                                    property bool expanded: root.selectedSsid === modelData.ssid && (modelData.active || modelData.security !== "")
                                    width: ListView.view.width
                                    height: expanded ? 88 : 44
                                    clip: true
                                    radius: Config.rMd - 2
                                    color: netTapArea.pressed ? Config.s5 : (modelData.active ? "#4dffffff" : (hovered ? Config.s4 : Config.s3))
                                    Behavior on color { ColorAnimation { duration: Config.ms(100); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects } }
                                    border.width: hovered ? 1.5 : 0
                                    border.color: Config.accent
                                    Behavior on height { SpringAnim { token: "spatialDefault" } }
                                    Behavior on border.width { SpringAnim { token: "spatialFast" } }
                                    scale: netTapArea.pressed ? 0.96 : 1
                                    Behavior on scale { SpringAnim { token: "ctlPanel" } }

                                    ColumnLayout {
                                        anchors.fill: parent
                                        anchors.margins: 10
                                        spacing: 6

                                        RowLayout {
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 24
                                            spacing: 8
                                            Text { text: netCell.modelData.security !== "" ? "\uf023" : "\uf1eb"; font.family: "JetBrainsMono Nerd Font"; color: '#ffffff'; font.pixelSize: 12 }
                                            Text { font.family: Config.fontFamily; text: netCell.modelData.ssid; color: "#ffffff"; font.pixelSize: 13; Layout.fillWidth: true }
                                            Text { font.family: Config.fontFamily; text: netCell.modelData.signal + "%"; color: "#7a7a7a"; font.pixelSize: 11 }

                                            MouseArea {
                                                id: netTapArea
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                onEntered: netCell.hovered = true
                                                onExited: netCell.hovered = false
                                                onClicked: {
                                                    if (netCell.modelData.active) {
                                                        root.selectedSsid = (root.selectedSsid === netCell.modelData.ssid) ? "" : netCell.modelData.ssid
                                                    } else if (netCell.modelData.security !== "") {
                                                        root.selectedSsid = (root.selectedSsid === netCell.modelData.ssid) ? "" : netCell.modelData.ssid
                                                        root.wifiPassword = ""
                                                    } else {
                                                        root.selectedSsid = netCell.modelData.ssid
                                                        root.connectWifi(netCell.modelData.ssid, false)
                                                    }
                                                }
                                            }
                                        }

                                        RowLayout {
                                            visible: netCell.expanded
                                            Layout.fillWidth: true
                                            spacing: 6

                                            Item {
                                                Layout.fillWidth: true
                                                Layout.preferredHeight: 30

                                                Rectangle {
                                                    anchors.fill: parent
                                                    radius: 8
                                                    color: disconnectTapArea.pressed ? Config.s3 : Config.s4
                                                    opacity: netCell.modelData.active ? 1 : 0
                                                    visible: opacity > 0
                                                    scale: disconnectTapArea.pressed ? 0.94 : 1
                                                    Behavior on opacity { SpringAnim { token: "effectsFast" } }
                                                    Behavior on color { ColorAnimation { duration: Config.ms(100); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects } }
                                                    Behavior on scale { SpringAnim { token: "ctlPanel" } }
                                                    Text { font.family: Config.fontFamily; anchors.centerIn: parent; text: I18n.tr("Disconnect"); color: "#ffffff"; font.pixelSize: 12 }
                                                    MouseArea {
                                                        id: disconnectTapArea
                                                        anchors.fill: parent
                                                        onClicked: root.disconnectWifi(netCell.modelData.ssid)
                                                    }
                                                }

                                                RowLayout {
                                                    anchors.fill: parent
                                                    spacing: 6
                                                    opacity: netCell.modelData.active ? 0 : 1
                                                    visible: opacity > 0
                                                    Behavior on opacity { SpringAnim { token: "effectsFast" } }

                                                    TextField {
                                                        font.family: Config.fontFamily
                                                        Layout.fillWidth: true
                                                        Layout.fillHeight: true
                                                        placeholderText: I18n.tr("Password")
                                                        echoMode: TextInput.Password
                                                        text: root.wifiPassword
                                                        onTextChanged: root.wifiPassword = text
                                                        Keys.onReturnPressed: root.connectWifi(netCell.modelData.ssid, true)
                                                    }
                                                    Rectangle {
                                                        width: 50
                                                        Layout.fillHeight: true
                                                        radius: 8
                                                        color: enterTapArea.pressed ? Qt.darker(Config.accent, 1.3) : Config.accent
                                                        scale: enterTapArea.pressed ? 0.94 : 1
                                                        Behavior on color { ColorAnimation { duration: Config.ms(100); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects } }
                                                        Behavior on scale { SpringAnim { token: "ctlPanel" } }
                                                        Text { font.family: Config.fontFamily; anchors.centerIn: parent; text: I18n.tr("Enter"); color: Config.s2; font.pixelSize: 11 }
                                                        MouseArea { id: enterTapArea; anchors.fill: parent; onClicked: root.connectWifi(netCell.modelData.ssid, true) }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Item {
                        ColumnLayout {
                            anchors.fill: parent
                            spacing: 8
                            RowLayout {
                                Layout.fillWidth: true
                                Rectangle {
                                    id: btToggle
                                    property bool hovered: false
                                    width: 60; height: 26; radius: 8
                                    color: Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.enabled ? Config.accent : Config.s4
                                    border.width: hovered ? 1.5 : 0
                                    border.color: "#ffffff"
                                    Behavior on border.width { SpringAnim { token: "spatialFast" } }
                                    Text {
                                        font.family: Config.fontFamily
                                        anchors.centerIn: parent
                                        text: Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.enabled ? I18n.tr("On") : I18n.tr("Off")
                                        color: '#7c7c7c'; font.pixelSize: 11
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onEntered: btToggle.hovered = true
                                        onExited: btToggle.hovered = false
                                        onClicked: root.toggleBluetooth()
                                    }
                                }
                                Item { Layout.fillWidth: true }
                            }
                            OffState {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                visible: !root.btOn
                                icon: "\uf293"
                                title: Bluetooth.defaultAdapter ? I18n.tr("Bluetooth is off") : I18n.tr("No Bluetooth adapter")
                                hint: Bluetooth.defaultAdapter ? I18n.tr("Turn it on to see your devices") : I18n.tr("Plug in or enable a Bluetooth controller")
                                canTurnOn: !!Bluetooth.defaultAdapter
                                onTurnOn: root.toggleBluetooth()
                            }
                            ListView {
                                visible: root.btOn
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                clip: true
                                spacing: 6
                                model: Bluetooth.defaultAdapter ? Bluetooth.defaultAdapter.devices.values : []
                                delegate: Rectangle {
     DepthSheen {}
                                    id: btCell
                                    required property var modelData
                                    property bool hovered: false
                                    width: ListView.view.width
                                    height: 44
                                    radius: Config.rMd - 2
                                    color: btCell.modelData.connected ? "#4dffffff" : (hovered ? Config.s4 : Config.s3)
                                    border.width: hovered ? 1.5 : 0
                                    border.color: Config.accent
                                    Behavior on border.width { SpringAnim { token: "spatialFast" } }
                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.margins: 10
                                        spacing: 8
                                        Text { text: "\uf293"; font.family: "JetBrainsMono Nerd Font"; color: '#ffffff'; font.pixelSize: 12 }
                                        Text { font.family: Config.fontFamily; text: btCell.modelData.name; color: "#ffffff"; font.pixelSize: 13; Layout.fillWidth: true }
                                        Text {
                                            font.family: Config.fontFamily
                                            text: btCell.modelData.connected ? I18n.tr("Connected") : (btCell.modelData.paired ? I18n.tr("Paired") : "")
                                            color: "#7a7a7a"; font.pixelSize: 10
                                        }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onEntered: btCell.hovered = true
                                        onExited: btCell.hovered = false
                                        onClicked: {
                                            if (btCell.modelData.connected) btCell.modelData.disconnect()
                                            else if (btCell.modelData.paired) btCell.modelData.connect()
                                            else btCell.modelData.pair()
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Item {
                        ColumnLayout {
                            anchors.fill: parent
                            spacing: 18
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                Text { font.family: Config.fontFamily; text: I18n.tr("OUTPUT"); color: '#ffffff'; font.pixelSize: 11 }
                                Text {
                                    font.family: Config.fontFamily
                                    text: Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio
                                        ? Math.round(Pipewire.defaultAudioSink.audio.volume * 100) + "%" : "--"
                                    color: "#ffffff"; font.pixelSize: 22; font.bold: true
                                }
                                Slider {
                                    id: outSlider
                                    Layout.fillWidth: true
                                    implicitHeight: 24
                                    from: 0; to: 1.0
                                    background: Rectangle {
                                        x: outSlider.leftPadding
                                        y: outSlider.topPadding + outSlider.availableHeight / 2 - height / 2
                                        width: outSlider.availableWidth
                                        height: 6
                                        radius: 3
                                        color: Config.s4
                                        Rectangle {
                                            width: outSlider.visualPosition * parent.width
                                            height: parent.height
                                            radius: parent.radius
                                            color: Config.accent
                                        }
                                    }
                                    handle: Rectangle {
                                        x: outSlider.leftPadding + outSlider.visualPosition * (outSlider.availableWidth - width)
                                        y: outSlider.topPadding + outSlider.availableHeight / 2 - height / 2
                                        width: 20
                                        height: 20
                                        radius: 10
                                        color: Config.accent
                                    }
                                    Component.onCompleted: {
                                        if (Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio)
                                            value = Pipewire.defaultAudioSink.audio.volume
                                    }
                                    onMoved: {
                                        if (Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio)
                                            Pipewire.defaultAudioSink.audio.volume = value
                                    }
                                    Connections {
                                        target: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null
                                        function onVolumeChanged() {
                                            if (!outSlider.pressed)
                                                outSlider.value = Pipewire.defaultAudioSink.audio.volume
                                        }
                                    }
                                }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                Text { font.family: Config.fontFamily; text: I18n.tr("INPUT"); color: '#ffffff'; font.pixelSize: 11 }
                                Text {
                                    font.family: Config.fontFamily
                                    text: Pipewire.defaultAudioSource && Pipewire.defaultAudioSource.audio
                                        ? Math.round(Pipewire.defaultAudioSource.audio.volume * 100) + "%" : "--"
                                    color: "#ffffff"; font.pixelSize: 22; font.bold: true
                                }
                                Slider {
                                    id: inSlider
                                    Layout.fillWidth: true
                                    implicitHeight: 24
                                    from: 0; to: 1.0
                                    background: Rectangle {
                                        x: inSlider.leftPadding
                                        y: inSlider.topPadding + inSlider.availableHeight / 2 - height / 2
                                        width: inSlider.availableWidth
                                        height: 6
                                        radius: 3
                                        color: Config.s4
                                        Rectangle {
                                            width: inSlider.visualPosition * parent.width
                                            height: parent.height
                                            radius: parent.radius
                                            color: Config.accent
                                        }
                                    }
                                    handle: Rectangle {
                                        x: inSlider.leftPadding + inSlider.visualPosition * (inSlider.availableWidth - width)
                                        y: inSlider.topPadding + inSlider.availableHeight / 2 - height / 2
                                        width: 20
                                        height: 20
                                        radius: 10
                                        color: Config.accent
                                    }
                                    Component.onCompleted: {
                                        if (Pipewire.defaultAudioSource && Pipewire.defaultAudioSource.audio)
                                            value = Pipewire.defaultAudioSource.audio.volume
                                    }
                                    onMoved: {
                                        if (Pipewire.defaultAudioSource && Pipewire.defaultAudioSource.audio)
                                            Pipewire.defaultAudioSource.audio.volume = value
                                    }
                                    Connections {
                                        target: Pipewire.defaultAudioSource ? Pipewire.defaultAudioSource.audio : null
                                        function onVolumeChanged() {
                                            if (!inSlider.pressed)
                                                inSlider.value = Pipewire.defaultAudioSource.audio.volume
                                        }
                                    }
                                }
                            }
                            Item { Layout.fillHeight: true }
                        }
                    }

                    Item {
                        ColumnLayout {
                            anchors.fill: parent
                            spacing: 10
                            Repeater {
                                model: [
                                    { key: "performance", label: I18n.tr("Performance"), icon: "\uf0e7" },
                                    { key: "balanced", label: I18n.tr("Balanced"), icon: "\uf013" },
                                    { key: "power-saver", label: I18n.tr("Power Saver"), icon: "\uf06c" }
                                ]
                                Rectangle {
                                    DepthSheen {}
                                    id: profCard
                                    required property var modelData
                                    property bool hovered: false
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 60
                                    radius: Config.rMd
                                    color: root.currentProfile === profCard.modelData.key ? Config.accent : (hovered ? Config.s4 : Config.s3)
                                    border.width: hovered && root.currentProfile !== profCard.modelData.key ? 1.5 : 0
                                    border.color: Config.accent
                                    Behavior on color { ColorAnimation { duration: Config.ms(150); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects } }
                                    Behavior on border.width { SpringAnim { token: "spatialFast" } }
                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.margins: 12
                                        spacing: 10
                                        Text { text: profCard.modelData.icon; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 16; color: root.currentProfile === profCard.modelData.key ? Config.s2 : "#ffffff" }
                                        Text {
                                            font.family: Config.fontFamily
                                            text: profCard.modelData.label
                                            color: root.currentProfile === profCard.modelData.key ? Config.s2 : "#ffffff"
                                            font.pixelSize: 13
                                        }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onEntered: profCard.hovered = true
                                        onExited: profCard.hovered = false
                                        onClicked: root.setProfile(profCard.modelData.key)
                                    }
                                }
                            }
                            Item { Layout.fillHeight: true }
                        }
                    }

                    Item {
                        ColumnLayout {
                            anchors.fill: parent
                            spacing: 10
                            GridLayout {
                                Layout.fillWidth: true
                                columns: 2
                                rowSpacing: 10
                                columnSpacing: 10
                                Repeater {
                                    model: [
                                        { label: I18n.tr("PROCESSOR"), value: root.cpuPct + "%", icon: "\uf2db" },
                                        { label: I18n.tr("MEMORY"), value: root.memPct + "%", icon: "\uf538" },
                                        { label: I18n.tr("THERMAL"), value: root.thermalC + "°C", icon: "\uf2c9" },
                                        { label: I18n.tr("STORAGE"), value: root.storagePct + "%", icon: "\uf0a0" }
                                    ]
                                    Rectangle {
                                        DepthSheen {}
                                        id: sysCard
                                        required property var modelData
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 70
                                        radius: Config.rMd
                                        color: Config.s3
                                        ColumnLayout {
                                            anchors.fill: parent
                                            anchors.margins: 10
                                            spacing: 4
                                            RowLayout {
                                                spacing: 6
                                                Text { text: sysCard.modelData.icon; font.family: "JetBrainsMono Nerd Font"; color: Config.accent; font.pixelSize: 13 }
                                                Text { font.family: Config.fontFamily; text: sysCard.modelData.label; color: '#ffffff'; font.pixelSize: 10 }
                                            }
                                            Text { font.family: Config.fontFamily; text: sysCard.modelData.value; color: "#ffffff"; font.pixelSize: 18; font.bold: true }
                                        }
                                    }
                                }
                            }
                            Text { font.family: Config.fontFamily; text: I18n.tr("LOGICAL CORES"); color: '#ffffff'; font.pixelSize: 11; Layout.topMargin: 6 }
                            GridLayout {
                                Layout.fillWidth: true
                                columns: 4
                                rowSpacing: 8
                                columnSpacing: 8
                                Repeater {
                                    model: root.corePcts
                                    Rectangle {
                                        required property int modelData
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 30
                                        radius: 8
                                        color: Config.s3
                                        Text { font.family: Config.fontFamily; anchors.centerIn: parent; text: modelData + "%"; color: "#ffffff"; font.pixelSize: 11 }
                                    }
                                }
                            }
                            Item { Layout.fillHeight: true }
                        }
                    }

                    Item {
                        ColumnLayout {
                            anchors.fill: parent
                            spacing: 12
                            Rectangle {
                                DepthSheen {}
                                Layout.fillWidth: true
                                Layout.preferredHeight: 90
                                radius: Config.rLg
                                color: Config.s3
                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 14
                                    Text { text: "\uf0e7"; font.family: "JetBrainsMono Nerd Font"; color: Config.accent; font.pixelSize: 26 }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 4
                                        RowLayout {
                                            spacing: 8
                                            Text { font.family: Config.fontFamily; text: root.batPercent + "%"; color: "#ffffff"; font.pixelSize: 22; font.bold: true }
                                            Rectangle {
                                                width: 70; height: 22; radius: 8
                                                color: root.batStatus === "Charging" ? Config.accent : Qt.alpha(Config.s4, 0.553)
                                                Text { font.family: Config.fontFamily; anchors.centerIn: parent; text: root.batStatus; color: "#ffffff"; font.pixelSize: 9 }
                                            }
                                        }
                                        Rectangle {
                                            Layout.fillWidth: true
                                            height: 6
                                            radius: 3
                                            color: Config.s2
                                            Rectangle {
                                                width: parent.width * (parseInt(root.batPercent) || 0) / 100
                                                height: parent.height
                                                radius: 3
                                                color: Config.accent
                                                Behavior on width { SpringAnim { token: "spatialDefault" } }
                                            }
                                        }
                                    }
                                }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10
                                Rectangle {
                                    DepthSheen {}
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 60
                                    radius: Config.rMd
                                    color: Config.s3
                                    ColumnLayout {
                                        anchors.centerIn: parent
                                        spacing: 2
                                        Text { font.family: Config.fontFamily; Layout.alignment: Qt.AlignHCenter; text: root.batCycles; color: "#ffffff"; font.pixelSize: 16; font.bold: true }
                                        Text { font.family: Config.fontFamily; Layout.alignment: Qt.AlignHCenter; text: I18n.tr("CYCLES"); color: '#ffffff'; font.pixelSize: 9 }
                                    }
                                }
                                Rectangle {
                                    DepthSheen {}
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 60
                                    radius: Config.rMd
                                    color: Config.s3
                                    ColumnLayout {
                                        anchors.centerIn: parent
                                        spacing: 2
                                        Text { font.family: Config.fontFamily; Layout.alignment: Qt.AlignHCenter; text: root.batHealth + "%"; color: "#ffffff"; font.pixelSize: 16; font.bold: true }
                                        Text { font.family: Config.fontFamily; Layout.alignment: Qt.AlignHCenter; text: I18n.tr("HEALTH"); color: '#ffffff'; font.pixelSize: 9 }
                                    }
                                }
                            }
                            Rectangle {
                                DepthSheen {}
                                Layout.fillWidth: true
                                Layout.preferredHeight: 40
                                radius: Config.rMd - 2
                                color: Config.s3
                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 14
                                    Text { font.family: Config.fontFamily; text: root.batVoltage + "V"; color: '#ffffff'; font.pixelSize: 11 }
                                    Text { font.family: Config.fontFamily; text: root.batWattage + "W"; color: '#ffffff'; font.pixelSize: 11 }
                                    Text { font.family: Config.fontFamily; text: root.batTemp + "°C"; color: '#ffffff'; font.pixelSize: 11 }
                                }
                            }
                            Item { Layout.fillHeight: true }
                        }
                    }

                    Item {
                        GridLayout {
                            anchors.fill: parent
                            columns: 2
                            rowSpacing: 10
                            columnSpacing: 10
                            Repeater {
                                model: [
                                    { label: I18n.tr("Lock"), icon: "\uf023", cmd: [], act: "lock" },
                                    { label: I18n.tr("Log Out"), icon: "\u23CF", cmd: [], act: "logout" },
                                    { label: I18n.tr("Suspend"), icon: "\u23FE", cmd: Compositor.powerCmd("suspend") },
                                    { label: I18n.tr("Reboot"), icon: "\u21BB", cmd: Compositor.powerCmd("reboot") },
                                    { label: I18n.tr("Shut Down"), icon: "\u23FB", cmd: Compositor.powerCmd("poweroff") }
                                ]
                                Rectangle {
                                    DepthSheen {}
                                    id: actionCard
                                    required property var modelData
                                    property bool hovered: false
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 56
                                    radius: Config.rMd
                                    color: hovered ? Qt.alpha(Config.s4, 0.757) : Qt.alpha(Config.s3, 0.784)
                                    border.width: hovered ? 1.5 : 0
                                    border.color: Config.accent
                                    scale: actionTap.pressed ? 0.95 : 1
                                    Behavior on color { ColorAnimation { duration: Config.ms(150); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects } }
                                    Behavior on border.width { SpringAnim { token: "spatialFast" } }
                                    Behavior on scale { SpringAnim { token: "ctlPanel" } }
                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.margins: 12
                                        spacing: 10
                                        Text { text: actionCard.modelData.icon; font.family: "JetBrainsMono Nerd Font"; color: '#d6d6d6'; font.pixelSize: 18 }
                                        Text { text: actionCard.modelData.label; font.family: "JetBrainsMono Nerd Font"; color: '#d6d6d6'; font.pixelSize: 13 }
                                    }
                                    MouseArea {
                                        id: actionTap
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onEntered: actionCard.hovered = true
                                        onExited: actionCard.hovered = false
                                        onClicked: {
                                            const a = actionCard.modelData
                                            if (a.act === "lock") { Compositor.lock(); root.closeRequested() }
                                            else if (a.act === "logout") { Compositor.logout(); root.closeRequested() }
                                            else root.runAction(a.cmd)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    }

}
