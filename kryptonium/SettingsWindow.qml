import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQml.Models
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import QtQuick.Shapes
import Qt.labs.folderlistmodel

FloatingWindow {
    id: root
    title: I18n.tr("Kryptonium Settings")
    implicitWidth: 760
    implicitHeight: 520
    minimumSize: Qt.size(520, 380)
    color: term ? Config.s0 : (sl === "serp" ? Config.s2 : Config.s1)

    property string activePage: "home"
    property bool railCompact: false
    function islandBtns(k, on) {
        const all = ["launcher", "wallpaper", "weather", "control", "settings", "lock"]
        return all.filter(x => x === k ? on : Config.islandCfg.btns.indexOf(x) >= 0)
    }
    readonly property var groups: ({
        g_style: ["appearance", "motion", "components", "templates"],
        g_wall: ["wallpaper", "lock"],
        g_bar: ["bar", "widgets"],
        g_dock: ["dock", "layout", "corners"],
        g_display: ["display", "compositor", "effects"],
        g_tools: ["tools", "keybinds", "cursor", "terminal", "fastfetch"]
    })
    property string openGroup: ""
    function navGo(p) {
        if (!groups[p]) { activePage = p; return }
        if (openGroup === p) { openGroup = ""; return }
        openGroup = p
        if (topOf(activePage) !== p) activePage = groups[p][0]
    }
    function navOn(n) { return n.sub ? activePage === n.page : topOf(activePage) === n.page && openGroup !== n.page }
    readonly property var navRows: {
        const out = []
        const base = navQuery.trim() === "" ? navList : navShown
        for (const n of base) {
            out.push(n)
            if (navQuery.trim() === "" && openGroup === n.page) for (const k of groups[n.page]) { const x = subList.find(y => y.page === k); out.push({ icon: x.icon, label: x.label, page: x.page, sub: true }) }
        }
        return out
    }
    function topOf(p) { for (const k in groups) if (groups[k].includes(p)) return k; return p }
    readonly property string pageLabel: { const f = navList.find(n => n.page === activePage) || subList.find(n => n.page === activePage); return f ? f.label : "" }
    property string shapeTarget: "badge"
    function curShape() { return shapeTarget === "badge" ? Config.styleCfg.shape : Config.widgetShape(shapeTarget) }
    function setShape(v) { if (shapeTarget === "badge") Config.setStyle("shape", v); else Config.setWidgetShape(shapeTarget, v) }
    readonly property string sl: Config.settingsLayout
    readonly property bool term: sl === "terminal"
    readonly property bool tabsL: sl === "tabs"
    readonly property int pm: sl === "rail" ? 26 : tabsL ? Math.max(24, Math.round((scroll.availableWidth - 760) / 2)) : 24
    readonly property var layoutList: ["sidebar", "rail", "terminal", "tabs", "serp"]
    property string navQuery: ""
    readonly property var navKeys: ({
        home: "home overview summary style welcome",
        motion: "motion spring bounce speed expressive standard curves easing animation overshoot",
        components: "components sliders switches icons wavy progress thickness",
        appearance: "theme color accent font palette radius dark light animations lite off performance clock 24 hour 12 time",
        bar: "bar position height opacity pill transparency island solid float surround layout popouts right click widgets workspace",
        widgets: "shapes shape corners radius round icon badge cookie squircle flower heart accent widgets clock battery volume cpu ram network temperature calendar tray cava media",
        dock: "dock icons size position autohide pill magnify running expand reveal slide",
        layout: "layout launcher control panel wallpaper position hover style",
        display: "display screens monitor resolution refresh rate arrangement main scale dock size bar size auto-fit",
        templates: "templates presets themes",
        wallpaper: "wallpaper carousel strip grid skew focus transition folder",
        lock: "lock screen password intro clock",
        effects: "effects bloom backdrop shimmer ripple cascade intro panel",
        compositor: "compositor niri mangowc animation speed bounce opacity blur corner radius gaps border title bars overview backdrop apply",
        notifs: "notifications toasts popups dnd timeout position",
        tools: "tools night light screenshot ocr recording clipboard keep awake",
        fastfetch: "fastfetch neofetch logo ascii modules terminal info config",
        cursor: "cursor pointer mouse theme size bibata",
        terminal: "terminal kitty foot opacity transparency padding font size cursor trail beam block prompt starship",
        corners: "hot corners alt tab window switcher shortcut",
        presets: "presets preset layout look theme save import share",
        keybinds: "keybinds keys shortcuts hotkeys bind super launcher",
        about: "about system info version kernel"
    })
    function pageMatch(q, n) {
        const t = q.trim().toLowerCase()
        if (t === "") return true
        return n.label.toLowerCase().includes(t) || (groups[n.page] || [n.page]).some(k => (navKeys[k] || "").includes(t))
    }
    readonly property var navShown: navList.filter(n => pageMatch(navQuery, n))
    readonly property var subList: [
        { icon: "paintbrush", label: I18n.tr("Appearance"), page: "appearance" },
        { icon: "activity", label: I18n.tr("Motion"), page: "motion" },
        { icon: "layout-grid", label: I18n.tr("Components"), page: "components" },
        { icon: "layers", label: I18n.tr("Templates"), page: "templates" },
        { icon: "image", label: I18n.tr("Wallpaper"), page: "wallpaper" },
        { icon: "lock", label: I18n.tr("Lock screen"), page: "lock" },
        { icon: "panel-top", label: I18n.tr("Bar"), page: "bar" },
        { icon: "shapes", label: I18n.tr("Widgets"), page: "widgets" },
        { icon: "panel-bottom", label: I18n.tr("Dock"), page: "dock" },
        { icon: "layout-template", label: I18n.tr("Layout"), page: "layout" },
        { icon: "square-dashed", label: I18n.tr("Hot corners"), page: "corners" },
        { icon: "monitor", label: I18n.tr("Display"), page: "display" },
        { icon: "app-window", label: I18n.tr("Compositor"), page: "compositor" },
        { icon: "sparkles", label: I18n.tr("Effects"), page: "effects" },
        { icon: "wrench", label: I18n.tr("Tools"), page: "tools" },
        { icon: "command", label: I18n.tr("Keybinds"), page: "keybinds" },
        { icon: "mouse-pointer-2", label: I18n.tr("Cursor"), page: "cursor" },
        { icon: "terminal", label: I18n.tr("Terminal"), page: "terminal" },
        { icon: "cpu", label: I18n.tr("Fastfetch"), page: "fastfetch" }
    ]
    readonly property var navList: [
        { icon: "house", label: I18n.tr("Home"), page: "home" },
        { icon: "wand-sparkles", label: I18n.tr("Presets"), page: "presets" },
        { icon: "paintbrush", label: I18n.tr("Style"), page: "g_style" },
        { icon: "image", label: I18n.tr("Wallpaper"), page: "g_wall" },
        { icon: "panel-top", label: I18n.tr("Bar"), page: "g_bar" },
        { icon: "panel-bottom", label: I18n.tr("Dock"), page: "g_dock" },
        { icon: "monitor", label: I18n.tr("Display"), page: "g_display" },
        { icon: "bell", label: I18n.tr("Notifications"), page: "notifs" },
        { icon: "wrench", label: I18n.tr("Tools"), page: "g_tools" },
        { icon: "info", label: I18n.tr("About"), page: "about" }
    ]
    readonly property string host: hostFile.text().trim()
    property bool blink: true
    function cycleLayout() {
        const i = layoutList.indexOf(sl)
        Config.setSettingsLayout(layoutList[(i + 1) % layoutList.length])
    }
    FileView { id: hostFile; path: "/etc/hostname"; blockLoading: true; printErrors: false }
    Timer { interval: 530; running: root.term; repeat: true; onTriggered: root.blink = !root.blink }
    Instantiator {
        model: root.navList
        delegate: Shortcut {
            required property var modelData
            required property int index
            sequence: index < 10 ? "Alt+" + ((index + 1) % 10) : ""
            onActivated: root.navGo(modelData.page)
        }
    }
    Process { id: testNotif; command: ["sh", "-c", 'notify-send -a Kryptonium -A "ok=Got it" -A "later=Later" "Test notification" "Swipe me sideways, hover to expand, right-click to dismiss." || notify-send -a Kryptonium "Test notification" "Swipe me sideways, hover to expand, right-click to dismiss."'] }
    Spring { id: pgSpring; token: "spatialDefault"; eps: 0.05 }
    property bool lockPreviewOpen: false
    property bool lockEditing: false
    LazyLoader {
        active: lockPreviewOpen
        LockPreviewWindow { onVisibleChanged: if (!visible) lockPreviewOpen = false }
    }
    onActivePageChanged: { if (topOf(activePage) !== activePage) openGroup = topOf(activePage); if (activePage === "templates") Config.rescanTemplates(); pgSpring.snap(40); pgSpring.target = 0 }

    readonly property string osReleaseText: osReleaseFile.text()
    readonly property string distroName: {
        const m = osReleaseText.match(/^PRETTY_NAME="?([^"\n]*)"?/m)
        return m ? m[1] : "Kryptonium"
    }
    readonly property string osLogoName: {
        const m = osReleaseText.match(/^LOGO="?([^"\n]*)"?/m)
        return m ? m[1] : ""
    }
    readonly property string logoSource: {
        for (const n of [osLogoName, "distributor-logo", "start-here"]) {
            if (!n) continue
            const p = Quickshell.iconPath(n, true)
            if (p) return p
        }
        return ""
    }

    FileView {
        id: osReleaseFile
        path: "/etc/os-release"
    }

    property string kernelVersion: "..."
    Process {
        running: true
        command: ["uname", "-r"]
        stdout: StdioCollector {
            onStreamFinished: root.kernelVersion = text.trim()
        }
    }

    component InfoProc: Process {
        id: ip
        property string result: "..."
        running: true
        stdout: StdioCollector {
            onStreamFinished: ip.result = text.trim() || "Unknown"
        }
    }

    InfoProc {
        id: cpuInfo
        command: ["sh", "-c", "echo \"$(nproc) × $(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2 | sed 's/^ //')\""]
    }
    InfoProc {
        id: memInfo
        command: ["sh", "-c", "awk '/MemTotal/ {printf \"%.1f GiB\", $2/1048576}' /proc/meminfo"]
    }
    InfoProc {
        id: gpuInfo
        command: ["sh", "-c", "lspci 2>/dev/null | grep -Ei 'vga|3d|display' | head -n1 | sed 's/.*: //'"]
    }
    InfoProc {
        id: compInfo
        command: ["sh", "-c", Compositor.versionCmd]
    }

    Process { }

    property var schemeOptions: [
        { label: I18n.tr("Tonal Spot"), value: "scheme-tonal-spot" },
        { label: I18n.tr("Content"), value: "scheme-content" },
        { label: I18n.tr("Expressive"), value: "scheme-expressive" },
        { label: I18n.tr("Fidelity"), value: "scheme-fidelity" },
        { label: I18n.tr("Vibrant"), value: "scheme-vibrant" },
        { label: I18n.tr("Neutral"), value: "scheme-neutral" },
        { label: I18n.tr("Monochrome"), value: "scheme-monochrome" },
        { label: I18n.tr("Rainbow"), value: "scheme-rainbow" },
        { label: I18n.tr("Fruit Salad"), value: "scheme-fruit-salad" }
    ]

    component SegmentedButton: Item {
        id: seg
        property var options: []
        property string value: ""
        signal edited(string v)
        implicitWidth: 0
        implicitHeight: segRow.childrenRect.height
        Layout.fillWidth: true

        SlidePill { id: segPill }

        Flow {
            id: segRow
            width: seg.width
            spacing: 4
            Repeater {
                model: seg.options
                Rectangle {
                    id: sb
                    required property string modelData
                    readonly property bool sel: seg.value === modelData
                    onSelChanged: if (sel) segPill.moveTo(sb)
                    Component.onCompleted: if (sel) segPill.moveTo(sb)
                    implicitHeight: 30
                    implicitWidth: label.implicitWidth + 22
                    radius: root.term ? 0 : 8
                    color: sel ? "transparent" : (ma.containsMouse ? Config.s4 : Config.s2)
                    Behavior on color { ColorAnimation { duration: Config.ms(120) } }
                    Text {
                        font.family: Config.fontFamily
                        id: label
                        anchors.centerIn: parent
                        text: modelData
                        color: sb.sel ? Config.s2 : "#c8c8d0"
                        Behavior on color { ColorAnimation { duration: Config.ms(160) } }
                        font.pixelSize: 13
                    }
                    MouseArea {
                        id: ma
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: seg.edited(parent.modelData)
                    }
                }
            }
        }
    }

    component ChipGrid: Item {
        id: grid
        property var options: []
        property bool optionsAreObjects: true
        property string value: ""
        property bool useFontPreview: false
        signal edited(var v)
        implicitWidth: 0
        implicitHeight: chipFlow.childrenRect.height

        SlidePill { id: chipPill }

        Flow {
            id: chipFlow
            width: grid.width
            spacing: 6
            Repeater {
                model: grid.options
                Rectangle {
                    id: chip
                    required property var modelData
                    property string optLabel: grid.optionsAreObjects ? modelData.label : modelData
                    property var optValue: grid.optionsAreObjects ? modelData.value : modelData
                    property bool selected: grid.value === optValue
                    onSelectedChanged: if (selected) chipPill.moveTo(chip)
                    Component.onCompleted: if (selected) chipPill.moveTo(chip)
                    implicitWidth: chipLabel.implicitWidth + 22
                    implicitHeight: 32
                    radius: root.term ? 0 : 8
                    color: selected ? "transparent" : (chipMa.containsMouse ? Config.s4 : Config.s2)
                    border.width: selected ? 0 : 1
                    border.color: Config.s3
                    Behavior on color { ColorAnimation { duration: Config.ms(120) } }
                    scale: chipMa.pressed ? 0.97 : 1.0
                    Behavior on scale { SpringAnim { token: "spatialFast" } }

                    Text {
                        id: chipLabel
                        anchors.centerIn: parent
                        text: chip.optLabel
                        color: chip.selected ? Config.s2 : "#c8c8d0"
                        Behavior on color { ColorAnimation { duration: Config.ms(160) } }
                        font.pixelSize: 13
                        font.family: grid.useFontPreview ? chip.optLabel : Config.fontFamily
                    }

                    MouseArea {
                        id: chipMa
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: grid.edited(chip.optValue)
                    }
                }
            }
        }
    }

    component FontPickerField: Item {
        id: fp
        property string value: ""
        signal edited(string v)
        implicitHeight: 36
        implicitWidth: 220

        Rectangle {
            id: box
            anchors.fill: parent
            radius: 10
            color: fpMa.pressed ? Config.s4 : Config.s2
            border.width: 1
            border.color: Config.s3
            scale: fpMa.pressed ? 0.98 : 1.0
            Behavior on scale { SpringAnim { token: "spatialFast" } }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 14
                anchors.right: arrow.left
                anchors.verticalCenter: parent.verticalCenter
                text: fp.value
                color: "#c8c8d0"
                font.pixelSize: 13
                font.family: fp.value
                elide: Text.ElideRight
            }
            Text {
                id: arrow
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: "\u25BE"
                color: "#9a9aa5"
                font.pixelSize: 11
            }
            MouseArea {
                id: fpMa
                anchors.fill: parent
                onClicked: { searchField.text = ""; fontPopup.open() }
            }
        }

        Popup {
            id: fontPopup
            parent: Overlay.overlay
            x: Math.round((parent.width - width) / 2)
            y: Math.round((parent.height - height) / 2)
            width: 320
            height: 400
            padding: 14
            modal: true
            focus: true
            closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

            background: Rectangle {
     DepthSheen {}
                color: Config.s2
                radius: 14
                border.width: 1
                border.color: Config.s3
            }

            contentItem: ColumnLayout {
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    Text { font.family: Config.fontFamily; text: I18n.tr("Font Family"); color: "white"; font.pixelSize: 15; font.bold: true; Layout.fillWidth: true }
                    Rectangle {
                        width: 24; height: 24; radius: 12
                        color: closeMa.containsMouse ? Config.s4 : "transparent"
                        scale: closeMa.pressed ? 0.85 : 1.0
                        Behavior on scale { SpringAnim { token: "spatialFast" } }
                        Text { anchors.centerIn: parent; text: "\u2715"; color: "#9a9aa5"; font.pixelSize: 11 }
                        MouseArea { id: closeMa; anchors.fill: parent; hoverEnabled: true; onClicked: fontPopup.close() }
                    }
                }

                TextField {
                    font.family: Config.fontFamily
                    id: searchField
                    Layout.fillWidth: true
                    placeholderText: I18n.tr("Search fonts...")
                    color: "#e4e4e8"
                    font.pixelSize: 13
                    leftPadding: 10
                    background: Rectangle {
                        radius: 8
                        color: Config.s3
                        border.width: 1
                        border.color: Config.s4
                    }
                }

                ListView {
                    id: fontListView
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    model: Qt.fontFamilies().filter(f => f.toLowerCase().includes(searchField.text.toLowerCase()))
                    ScrollBar.vertical: ScrollBar {}

                    delegate: ItemDelegate {
                        id: fontItem
                        required property string modelData
                        width: fontListView.width
                        implicitHeight: 34
                        highlighted: fontItem.modelData === fp.value

                        background: Rectangle {
                            color: fontItem.highlighted ? Config.accent : (fontItem.hovered ? Config.s4 : "transparent")
                            radius: 6
                        }
                        contentItem: Text {
                            text: fontItem.modelData
                            font.family: fontItem.modelData
                            font.pixelSize: 13
                            color: fontItem.highlighted ? Config.s2 : "#c8c8d0"
                            verticalAlignment: Text.AlignVCenter
                            leftPadding: 10
                            elide: Text.ElideRight
                        }
                        onClicked: {
                            fp.edited(fontItem.modelData)
                            fontPopup.close()
                        }
                    }
                }
            }

            onOpened: searchField.forceActiveFocus()
        }
    }

    component SettingRow: RowLayout {
        id: row
        property string label
        property string description: ""
        property string illus: ""
        default property alias trailing: trail.data
        Layout.fillWidth: true
        spacing: 16

        ColumnLayout {
            spacing: 2
            Layout.fillWidth: true
            Text { font.family: Config.fontFamily; text: row.label; color: "white"; font.pixelSize: 14; font.bold: true }
            Text {
                font.family: Config.fontFamily
                text: row.description
                color: "#8a8a95"
                font.pixelSize: 12
                visible: text.length > 0
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
                Layout.maximumWidth: 460
            }
        }
        Illus { visible: row.illus !== ""; kind: row.illus; Layout.alignment: Qt.AlignVCenter }
        Row { id: trail; Layout.alignment: Qt.AlignVCenter; spacing: 8 }
    }

    component ActionButton: Rectangle {
        id: btn
        property string label
        property color bg: Config.accent
        property color fg: Config.s2
        signal clicked()
        implicitWidth: btnLabel.implicitWidth + 24
        implicitHeight: 32
        radius: root.term ? 0 : (btnSl.pressed ? 6 : 10)
        Behavior on radius { SpringAnim { token: "spatialFast" } }
        color: btn.bg
        opacity: btn.enabled ? 1 : 0.35
        scale: btnSl.pressed ? 0.95 : 1
        Behavior on scale { Anim { kind: "spring" } }
        Behavior on color { CAnim {} }
        Text { font.family: Config.fontFamily; id: btnLabel; anchors.centerIn: parent; text: btn.label; color: btn.fg; font.pixelSize: 13; font.bold: true }
        StateLayer { id: btnSl; tint: btn.fg; onClicked: btn.clicked() }
    }

    component SliderControl: RowLayout {
        id: sc
        property real value
        property real from: 0
        property real to: 100
        property string unit: ""
        signal edited(real v)
        Layout.fillWidth: true
        spacing: 12

        Item {
            Layout.fillWidth: true
            implicitHeight: 24

            Slider {
                id: slider
                anchors.fill: parent
                from: sc.from
                to: sc.to
                stepSize: 1
                value: sc.value
                onMoved: sc.edited(value)

                background: Rectangle {
                    x: slider.leftPadding
                    y: slider.topPadding + slider.availableHeight / 2 - height / 2
                    width: slider.availableWidth
                    height: Math.round(10 * Config.sliderK)
                    radius: height / 2
                    color: Config.s1
                    border.width: 1
                    border.color: Config.s3

                    Rectangle {
                        width: slider.visualPosition * parent.width
                        height: parent.height
                        radius: parent.radius
                        color: Config.accent
                    }
                }

                handle: Rectangle {
                    x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
                    y: slider.topPadding + slider.availableHeight / 2 - height / 2
                    width: Math.round((slider.pressed ? 28 : 24) * Math.max(0.9, Config.sliderK))
                    height: width
                    radius: width / 2
                    color: "white"
                    border.width: 5
                    border.color: Config.accent
                    Behavior on width { SpringAnim { token: "spatialFast" } }
                }
            }

            MouseArea {
                anchors.fill: parent
                z: 10
                function setFromX(mx) {
                    const ratio = Math.max(0, Math.min(1, (mx - slider.leftPadding) / slider.availableWidth))
                    const v = slider.from + ratio * (slider.to - slider.from)
                    slider.value = v
                    sc.edited(v)
                }
                onPressed: (mouse) => setFromX(mouse.x)
                onPositionChanged: (mouse) => { if (pressed) setFromX(mouse.x) }
            }
        }

        Rectangle {
            implicitWidth: Math.max(48, valueText.implicitWidth + 20)
            implicitHeight: 30
            radius: 15
            color: Qt.alpha(Config.accent, 0.16)
            border.width: 0
            Text {
                font.family: Config.fontFamily
                id: valueText
                anchors.centerIn: parent
                text: Math.round(sc.value) + sc.unit
                color: Config.accent
                font.bold: true
                font.pixelSize: 13
            }
        }
    }

    component SettingComboBox: ComboBox {
        font.family: Config.fontFamily
        id: box
        implicitHeight: 36
        leftPadding: 14
        rightPadding: 36

        background: Rectangle {
            implicitHeight: 36
            radius: 10
            color: box.pressed ? Config.s4 : Config.s2
            border.width: 1
            border.color: Config.s3
        }

        contentItem: Text {
            font.family: Config.fontFamily
            text: box.displayText
            color: "#c8c8d0"
            font.pixelSize: 13
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }

        indicator: Text {
            x: box.width - width - 12
            y: box.topPadding + (box.availableHeight - height) / 2
            text: "\u25BE"
            color: "#9a9aa5"
            font.pixelSize: 11
        }
    }

    component SettingSwitch: Switch {
        id: sw
        implicitWidth: 52
        implicitHeight: 32
        indicator: Rectangle {
            implicitWidth: 52
            implicitHeight: 30
            x: sw.leftPadding
            y: sw.topPadding + (sw.availableHeight - height) / 2
            radius: root.term ? 3 : height / 2
            color: sw.checked ? Config.accent : Config.s3
            border.width: sw.checked ? 0 : 1
            border.color: Qt.rgba(1, 1, 1, 0.12)
            Behavior on color { ColorAnimation { duration: Config.ms(160) } }

            Rectangle {
                id: thumb
                width: sw.pressed ? 30 : (sw.checked ? 24 : 20)
                height: sw.pressed ? 24 : (sw.checked ? 24 : 20)
                radius: root.term ? 2 : height / 2
                anchors.verticalCenter: parent.verticalCenter
                x: sw.checked ? parent.width - width - 3 : 4
                color: sw.checked ? Config.s2 : "#d8d8e0"
                Behavior on x { SpringAnim { token: "spatialFast" } }
                Behavior on width { SpringAnim { token: "spatialFast" } }
                Behavior on height { SpringAnim { token: "spatialFast" } }
                Behavior on color { ColorAnimation { duration: Config.ms(160) } }
                Text {
                    anchors.centerIn: parent
                    visible: sw.checked
                    text: "\u2713"
                    color: Config.accent
                    font.pixelSize: 13
                    font.bold: true
                }
            }
        }
    }

    component Card: ColumnLayout {
        id: card
        default property alias content: inner.data
        Layout.fillWidth: true
        spacing: 0
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: inner.implicitHeight + 28
            radius: root.term ? 0 : 14
            color: root.term ? Config.s1 : Config.s2
            border.width: 1
            border.color: root.term ? Config.s4 : Config.s3

            ColumnLayout {
                id: inner
                anchors.fill: parent
                anchors.margins: 14
                spacing: 14
            }
        }
    }

    component PosPicker: Item {
        id: pp
        property string value: "top"
        property var allowed: []
        signal edited(string v)

        readonly property var positions: ["top-left", "top", "top-right", "left", "center", "right", "bottom-left", "bottom", "bottom-right"]
        readonly property int cellW: 52
        readonly property int cellH: 32
        readonly property int gap: 4
        property int hoverIndex: -1

        implicitWidth: cellW * 3 + gap * 2
        implicitHeight: cellH * 3 + gap * 2
        Layout.preferredWidth: implicitWidth
        Layout.preferredHeight: implicitHeight
        Layout.minimumHeight: implicitHeight

        Repeater {
            model: pp.positions
            Rectangle {
                id: cellBox
                required property string modelData
                required property int index
                x: (index % 3) * (pp.cellW + pp.gap)
                y: Math.floor(index / 3) * (pp.cellH + pp.gap)
                width: pp.cellW
                height: pp.cellH
                radius: 7
                readonly property bool ok: pp.allowed.length === 0 || pp.allowed.indexOf(modelData) >= 0
                opacity: ok ? 1 : 0.22
                color: pp.value === modelData ? Config.accent : (pp.hoverIndex === index && ok ? Config.s4 : Config.s2)
                border.width: 1
                border.color: Config.s3
                Behavior on color { ColorAnimation { duration: Config.ms(120) } }

                Rectangle {
                    width: 14
                    height: 8
                    radius: 2
                    color: pp.value === cellBox.modelData ? Config.s2 : "#8a8a95"
                    x: Config.posX(cellBox.modelData, cellBox.width, width, 6)
                    y: Config.posY(cellBox.modelData, cellBox.height, height, 6)
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            function idxAt(mx, my) {
                const c = Math.floor(mx / (pp.cellW + pp.gap))
                const r = Math.floor(my / (pp.cellH + pp.gap))
                return (c < 0 || c > 2 || r < 0 || r > 2) ? -1 : r * 3 + c
            }
            onPositionChanged: mouse => {
                const i = idxAt(mouse.x, mouse.y)
                pp.hoverIndex = i >= 0 && (pp.allowed.length === 0 || pp.allowed.indexOf(pp.positions[i]) >= 0) ? i : -1
            }
            onExited: pp.hoverIndex = -1
            onClicked: mouse => {
                const i = idxAt(mouse.x, mouse.y)
                if (i >= 0 && (pp.allowed.length === 0 || pp.allowed.indexOf(pp.positions[i]) >= 0)) pp.edited(pp.positions[i])
            }
        }
    }

    component TemplateTile: Rectangle {
        id: tile
        property string name
        property string category
        property bool checked: false
        signal toggled(bool v)

        implicitWidth: 172
        implicitHeight: 52
        radius: 10
        color: checked ? "#2a2438" : (tileMa.containsMouse ? Config.s3 : Config.s2)
        border.width: 1
        border.color: checked ? Config.accent : Config.s3
        Behavior on color { ColorAnimation { duration: Config.ms(120) } }
        Behavior on border.color { ColorAnimation { duration: Config.ms(120) } }
        scale: tileMa.pressed ? 0.96 : 1.0
        Behavior on scale { SpringAnim { token: "spatialFast" } }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 10

            Rectangle {
                implicitWidth: 18
                implicitHeight: 18
                radius: 5
                color: tile.checked ? Config.accent : "transparent"
                border.width: tile.checked ? 0 : 1
                border.color: "#4a4a55"
                Behavior on color { ColorAnimation { duration: Config.ms(120) } }
                Text {
                    anchors.centerIn: parent
                    visible: tile.checked
                    text: "\u2713"
                    color: Config.s2
                    font.pixelSize: 12
                    font.bold: true
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Text {
                    font.family: Config.fontFamily
                    Layout.fillWidth: true
                    text: tile.name
                    color: "white"
                    font.pixelSize: 13
                    font.bold: true
                    elide: Text.ElideRight
                }
                Text {
                    font.family: Config.fontFamily
                    text: tile.category
                    color: "#8a8a95"
                    font.pixelSize: 11
                }
            }
        }
        MouseArea {
            id: tileMa
            anchors.fill: parent
            hoverEnabled: true
            onClicked: tile.toggled(!tile.checked)
        }
    }

    component Divider: Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: Config.s3
    }

    component InfoRow: RowLayout {
        property string label
        property string value
        Layout.fillWidth: true
        spacing: 16
        Text { font.family: Config.fontFamily; text: parent.label; color: "#8a8a95"; font.pixelSize: 13; Layout.preferredWidth: 150 }
        Text {
            font.family: Config.fontFamily
            text: parent.value
            color: "#c8c8d0"; font.pixelSize: 13
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
        }
    }

    component NavItem: Rectangle {
        id: nav
        property string icon
        property string label
        property string page
        property bool sub: false
        readonly property bool on: root.navOn({ page: page, sub: sub })
        readonly property bool compact: root.railCompact && root.sl === "sidebar"
        Layout.fillWidth: true
        implicitHeight: sub ? 32 : 38
        radius: 10
        color: on ? Qt.alpha(Config.accent, 0.16) : (navMa.containsMouse ? Config.s3 : "transparent")
        Behavior on color { ColorAnimation { duration: Config.ms(140) } }
        scale: navMa.pressed ? 0.985 : 1.0
        Behavior on scale { SpringAnim { token: "spatialFast" } }

        Rectangle {
            width: 3
            height: nav.on && !nav.sub ? 18 : 0
            radius: 2
            x: 0
            anchors.verticalCenter: parent.verticalCenter
            color: Config.accent
            Behavior on height { SpringAnim { token: "spatialFast" } }
        }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: nav.compact ? 0 : (nav.sub ? 30 : 14)
            anchors.rightMargin: nav.compact ? 0 : 10
            spacing: nav.compact ? 0 : 12
            Ico {
                name: nav.icon
                color: nav.on ? Config.accent : "#8a8a95"
                size: nav.sub ? 15 : 18
                Layout.preferredWidth: 18
                Layout.fillWidth: nav.compact
                Layout.alignment: Qt.AlignVCenter | (nav.compact ? Qt.AlignHCenter : Qt.AlignLeft)
            }
            Text { visible: !nav.compact; font.family: Config.fontFamily; text: nav.label; elide: Text.ElideRight; color: nav.on ? "white" : (nav.sub ? "#9a9aa6" : "#b8b8c2"); font.pixelSize: nav.sub ? 12 : 13; font.bold: nav.on && !nav.sub; Layout.fillWidth: true }
            Text { visible: !nav.compact && !nav.sub && root.groups[nav.page] !== undefined; text: root.openGroup === nav.page ? "\u25BE" : "\u25B8"; color: "#8a8a95"; font.pixelSize: 12 }
        }
        StateLayer { id: navMa; tint: "white"; onClicked: root.navGo(nav.page) }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        Rectangle {
            visible: root.term
            Layout.fillWidth: true
            Layout.preferredHeight: 32
            color: Config.s1

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 0
                Text { text: Quickshell.env("USER") + "@" + root.host; color: Config.accent; font.family: Config.fontFamily; font.pixelSize: 13; font.bold: true }
                Text { text: ":"; color: "#8a8a95"; font.family: Config.fontFamily; font.pixelSize: 13 }
                Text { text: "~/.config/quickshell/kryptonium"; color: "#6c9ef8"; font.family: Config.fontFamily; font.pixelSize: 13 }
                Text { text: " $ settings --page=" + root.activePage; color: "white"; font.family: Config.fontFamily; font.pixelSize: 13 }
                Rectangle { Layout.leftMargin: 4; width: 8; height: 15; color: Config.accent; opacity: root.blink ? 1 : 0 }
                Item { Layout.fillWidth: true }
            }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Config.s3 }
        }

        Rectangle {
            visible: root.term
            Layout.fillWidth: true
            Layout.preferredHeight: termFlow.implicitHeight + 14
            color: Config.s1

            Flow {
                id: termFlow
                x: 10
                y: 7
                width: parent.width - 20
                spacing: 2
                Repeater {
                    model: root.navRows
                    Rectangle {
                        id: tt
                        required property var modelData
                        required property int index
                        readonly property bool on: root.navOn(modelData)
                        implicitHeight: 24
                        implicitWidth: ttText.implicitWidth + 16
                        color: on ? Config.accent : (ttMa.containsMouse ? Config.s3 : "transparent")
                        Text {
                            id: ttText
                            anchors.centerIn: parent
                            text: (tt.modelData.sub ? "  " : ((root.navList.indexOf(tt.modelData) + 1) % 10) + ":") + tt.modelData.label.toLowerCase().replace(" ", "-")
                            color: tt.on ? Config.s0 : "#9a9aa5"
                            font.family: Config.fontFamily
                            font.pixelSize: 12
                            font.bold: tt.on
                        }
                        MouseArea { id: ttMa; anchors.fill: parent; hoverEnabled: true; onClicked: root.navGo(tt.modelData.page) }
                    }
                }
            }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Config.s3 }
        }

        Rectangle {
            visible: root.tabsL
            Layout.fillWidth: true
            Layout.preferredHeight: tabHead.implicitHeight + 24
            color: Config.s2

            ColumnLayout {
                id: tabHead
                x: 16
                y: 12
                width: parent.width - 32
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Image {
                        source: Qt.resolvedUrl("logo.svg")
                        sourceSize: Qt.size(88, 88)
                        fillMode: Image.PreserveAspectFit
                        Layout.preferredWidth: 22
                        Layout.preferredHeight: 22
                    }
                    Text { text: "Kryptonium"; color: "white"; font.family: Config.fontFamily; font.pixelSize: 16; font.bold: true }
                    Item { Layout.fillWidth: true }
                    Rectangle {
                        implicitHeight: 28
                        implicitWidth: lbText1.implicitWidth + 20
                        radius: root.term ? 0 : 8
                        color: lbMa1.containsMouse ? Config.s4 : Config.s2
                        border.width: 1
                        border.color: Config.s4
                        Text {
                            id: lbText1
                            anchors.centerIn: parent
                            text: "\u21BB " + root.sl
                            color: "#c8c8d0"
                            font.family: Config.fontFamily
                            font.pixelSize: 12
                        }
                        MouseArea { id: lbMa1; anchors.fill: parent; hoverEnabled: true; onClicked: root.cycleLayout() }
                    }
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater {
                        model: root.navRows
                        Rectangle {
                            DepthSheen {}
                            id: tp
                            required property var modelData
                            readonly property bool on: root.navOn(modelData)
                            implicitHeight: 32
                            implicitWidth: tpRow.implicitWidth + 24
                            radius: 16
                            color: on ? Config.accent : (tpMa.containsMouse ? Config.s4 : Config.s3)
                            Behavior on color { ColorAnimation { duration: Config.ms(140) } }
                            scale: tpMa.pressed ? 0.94 : 1
                            Behavior on scale { SpringAnim { token: "spatialFast" } }
                            Row {
                                id: tpRow
                                anchors.centerIn: parent
                                spacing: 7
                                Ico { name: tp.modelData.icon; color: tp.on ? Config.s2 : "#8a8a95"; size: 15; anchors.verticalCenter: parent.verticalCenter }
                                Text { text: tp.modelData.label; color: tp.on ? Config.s2 : "#c8c8d0"; font.family: Config.fontFamily; font.pixelSize: 12; font.bold: tp.on; anchors.verticalCenter: parent.verticalCenter }
                            }
                            MouseArea { id: tpMa; anchors.fill: parent; hoverEnabled: true; onClicked: root.navGo(tp.modelData.page) }
                        }
                    }
                }
            }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Config.s3 }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            SettingsRail { win: root; visible: root.sl === "rail" }

            Rectangle {
                visible: root.sl === "sidebar"
                Layout.preferredWidth: root.railCompact ? 68 : 210
                Behavior on Layout.preferredWidth { SpringAnim { token: "spatialDefault" } }
                clip: true
                Layout.fillHeight: true
                color: Config.s2

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    anchors.topMargin: 18
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 6
                        Layout.bottomMargin: 14
                        spacing: 10
                        Image {
                            source: Qt.resolvedUrl("logo.svg")
                            sourceSize: Qt.size(120, 120)
                            fillMode: Image.PreserveAspectFit
                            Layout.preferredWidth: 30
                            Layout.preferredHeight: 30
                        }
                        ColumnLayout {
                            visible: !root.railCompact
                            spacing: 0
                            Text { text: "Kryptonium"; color: "white"; font.family: Config.fontFamily; font.pixelSize: 16; font.bold: true }
                            Text { text: root.distroName; color: "#8a8a95"; font.family: Config.fontFamily; font.pixelSize: 11; elide: Text.ElideRight; Layout.maximumWidth: 140 }
                        }
                    }

                    Flickable {
                        id: navScroll
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        contentWidth: width
                        contentHeight: navCol.implicitHeight
                        boundsBehavior: Flickable.StopAtBounds
                        flickableDirection: Flickable.VerticalFlick
                        clip: true
                        ColumnLayout {
                            id: navCol
                            width: navScroll.width
                            spacing: 4
                            Repeater {
                                model: root.navRows
                                NavItem {
                            required property var modelData
                            icon: modelData.icon
                            label: modelData.label
                            page: modelData.page
                            sub: modelData.sub === true
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: 28
                        implicitHeight: 28
                        radius: 14
                        color: cpMa.containsMouse ? Config.s4 : Config.s3
                        Text { anchors.centerIn: parent; text: root.railCompact ? "\u203A" : "\u2039"; color: "#c8c8d0"; font.family: Config.fontFamily; font.pixelSize: 16; font.bold: true }
                        MouseArea { id: cpMa; anchors.fill: parent; hoverEnabled: true; onClicked: root.railCompact = !root.railCompact }
                    }

                    Rectangle {
                        visible: !root.railCompact
                        Layout.alignment: Qt.AlignHCenter
                        Layout.bottomMargin: 4
                        implicitHeight: 28
                        implicitWidth: lbText2.implicitWidth + 20
                        radius: root.term ? 0 : 8
                        color: lbMa2.containsMouse ? Config.s4 : Config.s2
                        border.width: 1
                        border.color: Config.s4
                        Text {
                            id: lbText2
                            anchors.centerIn: parent
                            text: "\u21BB " + root.sl
                            color: "#c8c8d0"
                            font.family: Config.fontFamily
                            font.pixelSize: 12
                        }
                        MouseArea { id: lbMa2; anchors.fill: parent; hoverEnabled: true; onClicked: root.cycleLayout() }
                    }
                }
            }

            Rectangle {
                id: serpSide
                visible: root.sl === "serp"
                Layout.preferredWidth: 224
                Layout.fillHeight: true
                color: Config.s2
                z: 5

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    anchors.topMargin: 16
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 6
                        Layout.bottomMargin: 8
                        spacing: 10
                        Image {
                            source: Qt.resolvedUrl("logo.svg")
                            sourceSize: Qt.size(112, 112)
                            fillMode: Image.PreserveAspectFit
                            Layout.preferredWidth: 28
                            Layout.preferredHeight: 28
                        }
                        Text { text: "Kryptonium"; color: "white"; font.family: Config.fontFamily; font.pixelSize: 16; font.bold: true }
                    }

                    Rectangle {
                        DepthSheen {}
                        Layout.fillWidth: true
                        Layout.bottomMargin: 8
                        implicitHeight: 34
                        radius: 17
                        color: Config.s3
                        border.width: serpSearch.activeFocus ? 1 : 0
                        border.color: Config.accent
                        Ico {
                            x: 12
                            anchors.verticalCenter: parent.verticalCenter
                            name: "\uf002"
                            
                            size: 12
                            color: "#7a7a85"
                        }
                        TextField {
                            id: serpSearch
                            anchors.fill: parent
                            anchors.leftMargin: 32
                            anchors.rightMargin: 10
                            placeholderText: I18n.tr("Search settings")
                            placeholderTextColor: "#6a6a75"
                            color: "white"
                            font.family: Config.fontFamily
                            font.pixelSize: 12
                            background: null
                            verticalAlignment: TextInput.AlignVCenter
                            text: root.navQuery
                            onTextChanged: root.navQuery = text
                            Keys.onEscapePressed: { text = ""; focus = false }
                            Keys.onReturnPressed: if (root.navShown.length > 0) { const g = root.groups[root.navShown[0].page]; if (g) root.activePage = g[0]; else root.activePage = root.navShown[0].page }
                        }
                    }

                    Flickable {
                        id: serpNav
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        contentWidth: width
                        contentHeight: serpCol.implicitHeight
                        boundsBehavior: Flickable.StopAtBounds
                        flickableDirection: Flickable.VerticalFlick
                        clip: true
                        ColumnLayout {
                            id: serpCol
                            width: serpNav.width
                            spacing: 4
                            Repeater {
                                model: root.navRows
                                NavItem {
                                    required property var modelData
                                    icon: modelData.icon
                                    label: modelData.label
                                    page: modelData.page
                                    sub: modelData.sub === true
                                }
                            }
                        }
                    }

                    Text {
                        visible: root.navShown.length === 0
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: 12
                        text: I18n.tr("Nothing found")
                        color: "#6a6a75"
                        font.family: Config.fontFamily
                        font.pixelSize: 12
                    }

                    Rectangle {
                        DepthSheen {}
                        Layout.alignment: Qt.AlignHCenter
                        Layout.bottomMargin: 4
                        implicitHeight: 28
                        implicitWidth: lbSerp.implicitWidth + 20
                        radius: 14
                        color: lbSerpMa.containsMouse ? Config.s4 : Config.s2
                        border.width: 1
                        border.color: Config.s4
                        Text { id: lbSerp; anchors.centerIn: parent; text: "\u21BB " + root.sl; color: "#c8c8d0"; font.family: Config.fontFamily; font.pixelSize: 12 }
                        MouseArea { id: lbSerpMa; anchors.fill: parent; hoverEnabled: true; onClicked: root.cycleLayout() }
                    }
                }

                Shape {
                    x: serpSide.width
                    y: 0
                    width: 22
                    height: 22
                    visible: root.sl === "serp"
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeWidth: 0
                        strokeColor: "transparent"
                        fillColor: Config.s2
                        startX: 0; startY: 0
                        PathLine { x: 22; y: 0 }
                        PathArc { x: 0; y: 22; radiusX: 22; radiusY: 22; direction: PathArc.Counterclockwise }
                        PathLine { x: 0; y: 0 }
                    }
                }
                Shape {
                    x: serpSide.width
                    y: serpSide.height - 22
                    width: 22
                    height: 22
                    visible: root.sl === "serp"
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeWidth: 0
                        strokeColor: "transparent"
                        fillColor: Config.s2
                        startX: 0; startY: 22
                        PathLine { x: 22; y: 22 }
                        PathArc { x: 0; y: 0; radiusX: 22; radiusY: 22; direction: PathArc.Clockwise }
                        PathLine { x: 0; y: 22 }
                    }
                }
            }

            Rectangle { visible: root.sl === "sidebar"; Layout.preferredWidth: 1; Layout.fillHeight: true; color: Config.s3 }

        ScrollView {
            id: scroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: availableWidth
            clip: true
            topPadding: root.sl === "rail" ? 10 : 0
            bottomPadding: root.sl === "rail" ? 10 : 0
            rightPadding: root.sl === "rail" ? 10 : 0
            background: Item {
                Rectangle {
                    DepthSheen {}
                    visible: root.sl === "rail"; anchors.fill: parent; anchors.topMargin: 10; anchors.bottomMargin: 10; anchors.rightMargin: 10; radius: Config.rXl + 14; color: Config.s2; border.width: 1; border.color: Config.s3 }
                Rectangle { visible: root.sl !== "rail"; anchors.fill: parent; color: root.sl === "serp" ? Config.s1 : "transparent" }
            }

            ColumnLayout {
                width: scroll.availableWidth
                spacing: 20
                transform: Translate { y: pgSpring.value }

                Row {
                    Layout.leftMargin: root.pm
                    spacing: 8
                    visible: root.pageLabel !== "" && root.activePage !== "home"
                    Text {
                        visible: root.topOf(root.activePage) !== root.activePage
                        text: { const f = root.navList.find(n => n.page === root.topOf(root.activePage)); return f ? f.label : "" }
                        color: bcMa.containsMouse ? "white" : "#8a8a95"; font.family: Config.fontFamily; font.pixelSize: 11
                        MouseArea { id: bcMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.navGo(root.topOf(root.activePage)) }
                    }
                    Text { visible: root.topOf(root.activePage) !== root.activePage; text: "\u203A"; color: "#5a5a64"; font.family: Config.fontFamily; font.pixelSize: 11 }
                    Text { text: root.pageLabel; color: Config.accent; font.family: Config.fontFamily; font.pixelSize: 11; font.bold: true }
                }
                Item { Layout.preferredHeight: 6 }

                ColumnLayout {
                    visible: activePage === "appearance"
                    id: pg_appearance
                    onVisibleChanged: if (visible) pgIn_appearance.restart()
                    NumberAnimation { id: pgIn_appearance; target: pg_appearance; property: "opacity"; from: 0; to: 1; duration: Config.ms(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects }
                    Layout.fillWidth: true
                    Layout.leftMargin: root.pm
                    Layout.rightMargin: root.pm
                    spacing: 14

                    Text { font.family: Config.fontFamily; text: I18n.tr("Appearance"); color: "white"; font.pixelSize: 20; font.bold: true }


                    Card {
                        SettingRow { label: I18n.tr("24-hour clock"); description: I18n.tr("Bar, lock screen, control panel and desktop clocks. Off: 12-hour with AM/PM"); SettingSwitch { checked: Config.clock24; onToggled: Config.clock24 = checked } }
                    }

                    Card {
                        SettingRow { label: I18n.tr("Settings layout") }
                        ChipGrid {
                            Layout.fillWidth: true
                            options: [{ value: "sidebar", label: I18n.tr("Sidebar") }, { value: "terminal", label: I18n.tr("Terminal") }, { value: "tabs", label: I18n.tr("Tabs") }, { value: "serp", label: I18n.tr("Float") }]
                            value: Config.settingsLayout
                            onEdited: v => Config.setSettingsLayout(v)
                        }
                    }

                    Card {
                        SettingRow {
                            label: I18n.tr("Palette source")
                        }
                        RowLayout {
                            spacing: 10
                            SegmentedButton {
                                options: ["Manual", "Wallpaper"]
                                value: Config.useWallpaperColors ? "Wallpaper" : "Manual"
                                onEdited: v => Config.useWallpaperColors = (v === "Wallpaper")
                            }
                        }
                        Divider { visible: Config.useWallpaperColors }
                        SettingRow {
                            visible: Config.useWallpaperColors
                            label: I18n.tr("Wallpaper generation scheme")
                        }
                        ChipGrid {
                            visible: Config.useWallpaperColors
                            Layout.fillWidth: true
                            options: schemeOptions
                            optionsAreObjects: true
                            value: Config.paletteScheme
                            onEdited: v => Config.paletteScheme = v
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Accent color") }
                        RowLayout {
                            spacing: 8
                            enabled: !Config.useWallpaperColors
                            opacity: enabled ? 1 : 0.4
                            Repeater {
                                model: ["#818181", "#89b4fa", "#f38ba8", "#a6e3a1", "#f9e2af", Config.accent, "#fab387"]
                                Rectangle {
                                    required property string modelData
                                    width: 28
                                    height: 28
                                    radius: 14
                                    color: modelData
                                    border.width: Config.accent === modelData ? 3 : 0
                                    border.color: "white"
                                    scale: swatchMa.pressed ? 0.85 : 1.0
                                    Behavior on scale { SpringAnim { token: "spatialFast" } }
                                    MouseArea { id: swatchMa; anchors.fill: parent; onClicked: Config.accent = parent.modelData }
                                }
                            }
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Corner radius"); description: I18n.tr("How round the corners of windows and cards are"); illus: "radius" }
                        SliderControl {
                            value: Config.radius; from: 0; to: 24; unit: " px"
                            onEdited: v => Config.radius = v
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Font family") }
                        FontPickerField {
                            value: Config.fontFamily
                            onEdited: v => Config.fontFamily = v
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Font size") }
                        SliderControl {
                            value: Config.fontSize; from: 10; to: 20; unit: " pt"
                            onEdited: v => Config.fontSize = v
                        }
                    }

                    Card {
                        SettingRow { label: I18n.tr("Animations") }
                        SegmentedButton {
                            options: ["Full", "Lite", "Off"]
                            value: Config.animLevel === "off" ? "Off" : (Config.animLevel === "lite" ? "Lite" : "Full")
                            onEdited: v => Config.setAnimLevel(v.toLowerCase())
                        }
                    }
                }

                ColumnLayout {
                    visible: activePage === "home"
                    id: pg_home
                    onVisibleChanged: if (visible) pgIn_home.restart()
                    NumberAnimation { id: pgIn_home; target: pg_home; property: "opacity"; from: 0; to: 1; duration: Config.ms(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects }
                    Layout.fillWidth: true
                    Layout.leftMargin: root.pm
                    Layout.rightMargin: root.pm
                    spacing: 14

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: heroCol.implicitHeight + 44
                        radius: Config.rXl
                        color: Qt.alpha(Config.accent, 0.2)
                        border.width: 1
                        border.color: Qt.alpha(Config.accent, 0.35)
                        clip: true

                        ShapeBadge {
                            width: 150
                            height: 150
                            anchors.right: parent.right
                            anchors.rightMargin: -10
                            anchors.verticalCenter: parent.verticalCenter
                            shape: Config.styleCfg.shape === "default" ? "cookie9" : Config.styleCfg.shape
                            fill: Qt.alpha(Config.accent, 0.4)
                            NumberAnimation on spin { from: 0; to: 360; duration: 40000; loops: Animation.Infinite; running: activePage === "home" && root.visible }
                        }
                        ColumnLayout {
                            id: heroCol
                            x: 22
                            y: 22
                            width: parent.width - 200
                            spacing: 6
                            Text { font.family: Config.fontFamily; text: "KRYPTONIUM  \u00B7  STYLE"; color: Config.accent; font.pixelSize: 11; font.bold: true; font.letterSpacing: 2 }
                            Text { font.family: Config.fontFamily; text: I18n.tr("Shape it, tune it, make it yours"); color: "white"; font.pixelSize: 24; font.bold: true; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                            Text { font.family: Config.fontFamily; text: I18n.tr("Corners, shapes, spring motion and components apply to the whole shell, live."); color: "#c8c8d0"; font.pixelSize: 13; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                            Item { Layout.preferredHeight: 8 }
                            Flow {
                                Layout.fillWidth: true
                                spacing: 8
                                ActionButton { label: I18n.tr("Wallpapers"); bg: Config.s4; fg: "white"; onClicked: root.activePage = "wallpaper" }
                                ActionButton { label: I18n.tr("Motion"); bg: Config.s4; fg: "white"; onClicked: root.activePage = "motion" }
                                SegmentedButton {
                                    options: ["Expressive", "Standard"]
                                    value: Config.styleCfg.motion === "standard" ? "Standard" : "Expressive"
                                    onEdited: v => Config.setMotionStyle(v.toLowerCase())
                                }
                            }
                        }
                    }

                    HomeGroups { win: root; Layout.fillWidth: true }

                    GridLayout {
                        visible: false
                        Layout.fillWidth: true
                        columns: 3
                        columnSpacing: 12
                        rowSpacing: 12

                        HomeCard {
                            title: I18n.tr("Color")
                            sub: Config.useWallpaperColors ? "From wallpaper" : "Manual accent"
                            onActivated: root.activePage = "appearance"
                            Row {
                                spacing: 5
                                Repeater {
                                    model: [Config.accent, Qt.lighter(Config.accent, 1.5), Qt.darker(Config.accent, 1.6), Config.s4]
                                    Rectangle { required property color modelData; width: 18; height: 18; radius: 9; color: modelData }
                                }
                            }
                        }
                        HomeCard {
                            title: I18n.tr("Shapes")
                            sub: (Config.styleCfg.shape === "default" ? "Default" : Config.styleCfg.shape) + "  \u00B7  corners " + Config.radius + " px"
                            onActivated: root.activePage = "widgets"
                            ShapeBadge { width: 26; height: 26; shape: Config.styleCfg.shape === "default" ? "circle" : Config.styleCfg.shape; fill: Config.accent }
                        }
                        HomeCard {
                            title: I18n.tr("Motion")
                            sub: (Config.styleCfg.motion === "standard" ? "Standard" : I18n.tr("Expressive")) + "  \u00B7  speed " + Config.styleCfg.speed + "%  \u00B7  bounce " + Config.styleCfg.bounce + "%"
                            onActivated: root.activePage = "motion"
                            WaveBar { width: parent.width; height: 14; value: 0.62; thick: 3; fill: Config.accent; track: Config.s4; wavy: true; run: activePage === "home" }
                        }
                        HomeCard {
                            title: I18n.tr("Typography")
                            sub: Config.fontFamily + "  \u00B7  " + Config.fontSize + " pt"
                            onActivated: root.activePage = "appearance"
                            Text { font.family: Config.fontFamily; text: "Aa Bb Cc"; color: Config.accent; font.pixelSize: 18; font.bold: true }
                        }
                        HomeCard {
                            title: I18n.tr("Components")
                            sub: (Config.styleCfg.wavy ? "Wavy" : "Flat") + " progress  \u00B7  sliders " + Config.styleCfg.sliderK + "%"
                            onActivated: root.activePage = "components"
                            Rectangle { width: 54; height: Math.round(8 * Config.sliderK); radius: height / 2; color: Config.accent }
                        }
                        HomeCard {
                            title: I18n.tr("Wallpaper")
                            sub: Wallpaper.path === "" ? "Default" : Wallpaper.path.split("/").pop()
                            onActivated: root.activePage = "wallpaper"
                        }
                    }
                }

                ColumnLayout {
                    visible: activePage === "motion"
                    id: pg_motion
                    onVisibleChanged: if (visible) pgIn_motion.restart()
                    NumberAnimation { id: pgIn_motion; target: pg_motion; property: "opacity"; from: 0; to: 1; duration: Config.ms(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects }
                    Layout.fillWidth: true
                    Layout.leftMargin: root.pm
                    Layout.rightMargin: root.pm
                    spacing: 14

                    Text { font.family: Config.fontFamily; text: I18n.tr("Motion"); color: "white"; font.pixelSize: 20; font.bold: true }

                    Card {
                        RowLayout {
                            Layout.fillWidth: true
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Text { font.family: Config.fontFamily; text: I18n.tr("Spring physics"); color: "white"; font.pixelSize: 15; font.bold: true }
                                Text { font.family: Config.fontFamily; text: I18n.tr("Position and size use springy curves that may overshoot. Colour and opacity never do."); color: "#8a8a95"; font.pixelSize: 12; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                            }
                            ActionButton { label: I18n.tr("Reset"); bg: Config.s4; fg: "white"; onClicked: Config.resetMotion() }
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Motion") }
                        SegmentedButton {
                            options: ["Expressive", "Standard"]
                            value: Config.styleCfg.motion === "standard" ? "Standard" : "Expressive"
                            onEdited: v => Config.setMotionStyle(v.toLowerCase())
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Speed") }
                        SliderControl {
                            value: Config.styleCfg.speed; from: 40; to: 200; unit: " %"
                            onEdited: v => Config.setStyle("speed", Math.round(v))
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Bounce") }
                        SliderControl {
                            value: Config.styleCfg.bounce; from: 0; to: 150; unit: " %"
                            onEdited: v => Config.setStyle("bounce", Math.round(v))
                        }
                    }

                    Card {
                        Text { font.family: Config.fontFamily; text: I18n.tr("Motion tokens"); color: "white"; font.pixelSize: 15; font.bold: true }
                        Text { font.family: Config.fontFamily; text: I18n.tr("Live response of each curve with your settings. Click a card to play it."); color: "#8a8a95"; font.pixelSize: 12 }
                        GridLayout {
                            Layout.fillWidth: true
                            columns: 3
                            columnSpacing: 10
                            rowSpacing: 10
                            CurveCell { name: "spatial"; curve: Config.curSpatial; dur: 500 }
                            CurveCell { name: "spring"; curve: Config.curSpring; dur: 380 }
                            CurveCell { name: "effects"; curve: Config.curEffects; dur: 200 }
                            CurveCell { name: "out"; curve: Config.curOut; dur: 320 }
                            CurveCell { name: "in"; curve: Config.curIn; dur: 200 }
                            CurveCell { name: "slow"; curve: Config.curSpatial; dur: 540 }
                        }
                    }
                }

                ColumnLayout {
                    visible: activePage === "components"
                    id: pg_components
                    onVisibleChanged: if (visible) pgIn_components.restart()
                    NumberAnimation { id: pgIn_components; target: pg_components; property: "opacity"; from: 0; to: 1; duration: Config.ms(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects }
                    Layout.fillWidth: true
                    Layout.leftMargin: root.pm
                    Layout.rightMargin: root.pm
                    spacing: 14
                    property real demoA: 0.6
                    property real demoB: 0.35
                    property bool demoOn: true

                    Text { font.family: Config.fontFamily; text: I18n.tr("Components"); color: "white"; font.pixelSize: 20; font.bold: true }

                    Card {
                        RowLayout {
                            Layout.fillWidth: true
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Text { font.family: Config.fontFamily; text: I18n.tr("Selection and sliders"); color: "white"; font.pixelSize: 15; font.bold: true }
                                Text { font.family: Config.fontFamily; text: I18n.tr("Switches and sliders as used across the shell."); color: "#8a8a95"; font.pixelSize: 12 }
                            }
                            ActionButton { label: I18n.tr("Reset"); bg: Config.s4; fg: "white"; onClicked: Config.resetComponents() }
                        }
                        Divider {}
                        RowLayout {
                            SettingRow { label: I18n.tr("Icons in switches"); SettingSwitch { checked: Config.styleCfg.switchIcons; onToggled: Config.setStyle("switchIcons", checked) } }
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Slider thickness") }
                        SliderControl {
                            value: Config.styleCfg.sliderK; from: 60; to: 160; unit: " %"
                            onEdited: v => Config.setStyle("sliderK", Math.round(v))
                        }
                        Divider {}
                        RowLayout {
                            spacing: 14
                            SettingSwitch { checked: true }
                            SettingSwitch { checked: false }
                        }
                        SliderControl { value: 62; from: 0; to: 100; unit: " %" }
                    }

                    Card {
                        RowLayout {
                            Layout.fillWidth: true
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Text { font.family: Config.fontFamily; text: I18n.tr("Progress indicators"); color: "white"; font.pixelSize: 15; font.bold: true }
                                Text { font.family: Config.fontFamily; text: I18n.tr("Used by the volume OSD. The wave flattens near 0 % and 100 %."); color: "#8a8a95"; font.pixelSize: 12 }
                            }
                        }
                        Divider {}
                        RowLayout {
                            SettingRow { label: I18n.tr("Wavy progress"); SettingSwitch { checked: Config.styleCfg.wavy; onToggled: Config.setStyle("wavy", checked) } }
                        }
                        Divider {}
                        RowLayout {
                            SettingRow { label: I18n.tr("Depth effects"); SettingSwitch { checked: Config.depthFx; onToggled: Config.setStyle("depth", checked) } }
                        }
                        Divider {}
                        RowLayout {
                            SettingRow { label: I18n.tr("Music card"); SettingSwitch { checked: Config.styleCfg.cornerLyrics !== false; onToggled: Config.setStyle("cornerLyrics", checked) } }
                        }
                        Divider {}
                        RowLayout {
                            SettingRow { label: I18n.tr("Status pill"); SettingSwitch { checked: Config.styleCfg.cornerStatus !== false; onToggled: Config.setStyle("cornerStatus", checked) } }
                        }
                        Divider {}
                        RowLayout {
                            SettingRow { label: I18n.tr("Music card position") }
                            SegmentedButton {
                                options: ["Bottom left", "Bottom right", "Top left", "Top right"]
                                value: { const p = Config.styleCfg.cornerMusicPos || "bottom-left"; return p.split("-").map(w => w.charAt(0).toUpperCase() + w.slice(1)).join(" ") }
                                onEdited: v => { Config.setStyle("cornerMusicPos", v.toLowerCase().replace(" ", "-")); Config.setStyle("cornerMusicX", -1); Config.setStyle("cornerMusicY", -1) }
                            }
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Music card size") }
                        SliderControl {
                            value: Config.styleCfg.cornerMusicK || 100; from: 60; to: 160; unit: " %"
                            onEdited: v => Config.setStyle("cornerMusicK", Math.round(v))
                        }
                        Divider {}
                        SettingRow { label: "Lyrics offset" }
                        SliderControl {
                            value: Config.styleCfg.cornerLyricOffset || 0; from: -1000; to: 1000; unit: " ms"
                            onEdited: v => Config.setStyle("cornerLyricOffset", Math.round(v / 50) * 50)
                        }
                        Divider {}
                        RowLayout {
                            SettingRow { label: I18n.tr("Status pill position") }
                            SegmentedButton {
                                options: ["Bottom left", "Bottom right", "Top left", "Top right"]
                                value: { const p = Config.styleCfg.cornerStatusPos || "bottom-right"; return p.split("-").map(w => w.charAt(0).toUpperCase() + w.slice(1)).join(" ") }
                                onEdited: v => { Config.setStyle("cornerStatusPos", v.toLowerCase().replace(" ", "-")); Config.setStyle("cornerStatusX", -1); Config.setStyle("cornerStatusY", -1) }
                            }
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Status pill size") }
                        SliderControl {
                            value: Config.styleCfg.cornerStatusK || 100; from: 60; to: 160; unit: " %"
                            onEdited: v => Config.setStyle("cornerStatusK", Math.round(v))
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Thickness") }
                        SliderControl {
                            value: Config.styleCfg.waveThick; from: 2; to: 8; unit: " px"
                            onEdited: v => Config.setStyle("waveThick", Math.round(v))
                        }
                        Repeater {
                            model: [0.18, 0.55, 0.92]
                            WaveBar {
                                required property real modelData
                                Layout.fillWidth: true
                                value: modelData
                                thick: Config.styleCfg.waveThick
                                wavy: Config.styleCfg.wavy
                                fill: Config.accent
                                track: Config.s4
                                run: activePage === "components"
                            }
                        }
                    }
                }

                ColumnLayout {
                    visible: activePage === "bar"
                    id: pg_bar
                    onVisibleChanged: if (visible) pgIn_bar.restart()
                    NumberAnimation { id: pgIn_bar; target: pg_bar; property: "opacity"; from: 0; to: 1; duration: Config.ms(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects }
                    Layout.fillWidth: true
                    Layout.leftMargin: root.pm
                    Layout.rightMargin: root.pm
                    spacing: 14

                    Text { font.family: Config.fontFamily; text: I18n.tr("Bar"); color: "white"; font.pixelSize: 20; font.bold: true }
                    Text { text: I18n.tr("STYLE"); color: Config.accent; font.family: Config.fontFamily; font.pixelSize: 11; font.bold: true; font.letterSpacing: 1.2; Layout.topMargin: 6 }
                    Card {
                        SettingRow { label: I18n.tr("Bar style") }
                        StylePicker {
                            Layout.fillWidth: true
                            value: Config.barVariant
                            options: [
                                { value: "island",   label: I18n.tr("Islands"),  kind: "bar-island" },
                                { value: "solid",    label: I18n.tr("Solid"),    kind: "bar-solid" },
                                { value: "noctalia", label: I18n.tr("Float"), kind: "bar-noctalia" },
                                { value: "rail",     label: I18n.tr("Side rail"), kind: "bar-rail" },
                                { value: "dynamic",  label: I18n.tr("Dynamic Island"), kind: "bar-dynamic" }
                            ]
                            onEdited: v => Config.setBarVariant(v)
                        }
                    }
                    Card {
                        visible: Config.barVariant === "dynamic"
                        SettingRow { label: I18n.tr("Expand on") }
                        SegmentedButton {
                            options: [I18n.tr("Hover"), I18n.tr("Click")]
                            value: Config.islandCfg.openOn === "click" ? I18n.tr("Click") : I18n.tr("Hover")
                            onEdited: v => Config.setIsland("openOn", v === I18n.tr("Click") ? "click" : "hover")
                        }
                        Divider { visible: Config.islandCfg.openOn === "hover" }
                        SettingRow { visible: Config.islandCfg.openOn === "hover"; label: I18n.tr("Hover delay") }
                        SliderControl {
                            visible: Config.islandCfg.openOn === "hover"
                            value: Config.islandCfg.delay; from: 0; to: 600; unit: " ms"
                            onEdited: v => Config.setIsland("delay", Math.round(v))
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Hover grow"); SettingSwitch { checked: Config.islandCfg.grow; onToggled: Config.setIsland("grow", checked) } }
                        Divider {}
                        SettingRow { label: I18n.tr("Weather in the pill"); SettingSwitch { checked: Config.islandCfg.weatherCompact; onToggled: Config.setIsland("weatherCompact", checked) } }
                        Divider {}
                        SettingRow { label: I18n.tr("Weather row"); SettingSwitch { checked: Config.islandCfg.weatherRow; onToggled: Config.setIsland("weatherRow", checked) } }
                    }
                    Card {
                        visible: Config.barVariant === "dynamic"
                        SettingRow { label: I18n.tr("Pill color") }
                        ChipGrid {
                            Layout.fillWidth: true
                            options: [ { label: I18n.tr("Black"), value: "black" }, { label: I18n.tr("Surface"), value: "surface" }, { label: I18n.tr("Accent"), value: "accent" } ]
                            optionsAreObjects: true
                            value: Config.islandCfg.style
                            onEdited: v => Config.setIsland("style", v)
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Opacity") }
                        SliderControl {
                            value: Config.islandCfg.opacity * 100; from: 30; to: 100; unit: "%"
                            onEdited: v => Config.setIsland("opacity", Math.round(v) / 100)
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Top gap") }
                        SliderControl {
                            value: Config.islandCfg.top; from: 0; to: 24; unit: " px"
                            onEdited: v => Config.setIsland("top", Math.round(v))
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Border"); SettingSwitch { checked: Config.islandCfg.border; onToggled: Config.setIsland("border", checked) } }
                        Divider {}
                        SettingRow { label: I18n.tr("Workspace indicator"); SettingSwitch { checked: Config.islandCfg.flash; onToggled: Config.setIsland("flash", checked) } }
                        Divider {}
                        SettingRow { label: I18n.tr("Music peek"); SettingSwitch { checked: Config.islandCfg.peek; onToggled: Config.setIsland("peek", checked) } }
                    }
                    Card {
                        visible: Config.barVariant === "dynamic"
                        SettingRow { label: I18n.tr("Shortcut buttons") }
                        SettingRow { label: I18n.tr("Launcher"); SettingSwitch { checked: Config.islandCfg.btns.indexOf("launcher") >= 0; onToggled: Config.setIsland("btns", root.islandBtns("launcher", checked)) } }
                        Divider {}
                        SettingRow { label: I18n.tr("Wallpaper"); SettingSwitch { checked: Config.islandCfg.btns.indexOf("wallpaper") >= 0; onToggled: Config.setIsland("btns", root.islandBtns("wallpaper", checked)) } }
                        Divider {}
                        SettingRow { label: I18n.tr("Weather"); SettingSwitch { checked: Config.islandCfg.btns.indexOf("weather") >= 0; onToggled: Config.setIsland("btns", root.islandBtns("weather", checked)) } }
                        Divider {}
                        SettingRow { label: I18n.tr("Control panel"); SettingSwitch { checked: Config.islandCfg.btns.indexOf("control") >= 0; onToggled: Config.setIsland("btns", root.islandBtns("control", checked)) } }
                        Divider {}
                        SettingRow { label: I18n.tr("Settings"); SettingSwitch { checked: Config.islandCfg.btns.indexOf("settings") >= 0; onToggled: Config.setIsland("btns", root.islandBtns("settings", checked)) } }
                        Divider {}
                        SettingRow { label: I18n.tr("Lock"); SettingSwitch { checked: Config.islandCfg.btns.indexOf("lock") >= 0; onToggled: Config.setIsland("btns", root.islandBtns("lock", checked)) } }
                    }
                    Card {
                        visible: Config.barVariant !== "dynamic"
                        SettingRow { label: I18n.tr("Bar layout") }
                        ChipGrid {
                            Layout.fillWidth: true
                            options: [ { label: I18n.tr("Classic"), value: "classic" }, { label: I18n.tr("Triple"), value: "triple" } ]
                            optionsAreObjects: true
                            value: Config.barLayout
                            onEdited: v => Config.setBarLayout(v)
                        }
                    }
                    Text { visible: Config.barVariant !== "dynamic"; text: I18n.tr("POSITION AND SIZE"); color: Config.accent; font.family: Config.fontFamily; font.pixelSize: 11; font.bold: true; font.letterSpacing: 1.2; Layout.topMargin: 6 }
                    Card {
                        visible: Config.barVariant !== "dynamic"
                        SettingRow { label: I18n.tr("Position"); illus: "barpos" }
                        SegmentedButton {
                            options: ["Top", "Bottom", "Left", "Right"]
                            value: Config.barPosition.charAt(0).toUpperCase() + Config.barPosition.slice(1)
                            onEdited: v => Config.barPosition = v.toLowerCase()
                        }
                        Divider { visible: styleRow.visible }
                        SettingRow { id: styleRow; visible: Config.barLayout !== "triple" && (Config.barVariant === "island" || Config.barVariant === "rail"); label: I18n.tr("Style") }
                        SegmentedButton {
                            visible: styleRow.visible
                            options: ["Split", "Joined"]
                            value: Config.barStyle === "joined" ? "Joined" : "Split"
                            onEdited: v => Config.barStyle = v.toLowerCase()
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Height") }
                        SliderControl {
                            value: Config.barHeight; from: 36; to: 60; unit: " px"
                            onEdited: v => Config.barHeight = v
                        }
                    }
                    Card {
                        visible: Config.barSolid
                        SettingRow { label: I18n.tr("Length") }
                        SliderControl {
                            value: Config.solidEff.len; from: 20; to: 100; unit: "%"
                            onEdited: v => Config.setSolidEff("len", v)
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Placement") }
                        SegmentedButton {
                            options: ["Start", "Center", "End"]
                            value: Config.solidEff.pos === 0 ? "Start" : (Config.solidEff.pos === 50 ? "Center" : (Config.solidEff.pos === 100 ? "End" : ""))
                            onEdited: v => Config.setSolidEff("pos", v === "Start" ? 0 : (v === "End" ? 100 : 50))
                        }
                        SliderControl {
                            value: Config.solidEff.pos; from: 0; to: 100; unit: "%"
                            onEdited: v => Config.setSolidEff("pos", v)
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Gap from edge") }
                        SliderControl {
                            value: Config.solidEff.gap; from: 0; to: 24; unit: " px"
                            onEdited: v => Config.setSolidEff("gap", v)
                        }
                    }
                    Text { text: I18n.tr("TRANSPARENCY"); color: Config.accent; font.family: Config.fontFamily; font.pixelSize: 11; font.bold: true; font.letterSpacing: 1.2; Layout.topMargin: 6 }
                    Card {
                        SettingRow { label: I18n.tr("Bar opacity") }
                        SliderControl {
                            value: Config.barOpacity; from: 30; to: 100; unit: "%"
                            onEdited: v => Config.barOpacity = v
                        }
                        SettingRow {
                            label: I18n.tr("Liquid glass")
                            SettingSwitch { checked: Config.barGlass; onToggled: Config.barGlass = checked }
                        }
                        SettingRow { visible: Config.barGlass; label: I18n.tr("Glass blur") }
                        SliderControl {
                            visible: Config.barGlass
                            value: Config.glassBlur; from: 0; to: 100; unit: "%"
                            onEdited: v => Config.glassBlur = v
                        }
                        SettingRow { visible: Config.barGlass; label: I18n.tr("Panel opacity") }
                        SliderControl {
                            visible: Config.barGlass
                            value: Config.panelOpacity; from: 20; to: 100; unit: "%"
                            onEdited: v => Config.panelOpacity = v
                        }
                        SettingRow { visible: Config.barGlass; label: I18n.tr("Card opacity") }
                        SliderControl {
                            visible: Config.barGlass
                            value: Config.cardOpacity; from: 0; to: 100; unit: "%"
                            onEdited: v => Config.cardOpacity = v
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Pill opacity") }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10
                            SliderControl {
                                Layout.fillWidth: true
                                value: Config.pillCfg.widget >= 0 ? Config.pillCfg.widget : (Config.barSolid ? 0 : 100)
                                from: 0; to: 100; unit: "%"
                                onEdited: v => Config.setPill("widget", Math.round(v))
                            }
                            ActionButton {
                                label: I18n.tr("Auto")
                                bg: Config.s4
                                fg: "white"
                                enabled: Config.pillCfg.widget >= 0
                                onClicked: Config.setPill("widget", -1)
                            }
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Workspace pill opacity") }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10
                            SliderControl {
                                Layout.fillWidth: true
                                value: Config.pillCfg.ws >= 0 ? Config.pillCfg.ws : (Config.barSolid ? 0 : 100)
                                from: 0; to: 100; unit: "%"
                                onEdited: v => Config.setPill("ws", Math.round(v))
                            }
                            ActionButton {
                                label: I18n.tr("Auto")
                                bg: Config.s4
                                fg: "white"
                                enabled: Config.pillCfg.ws >= 0
                                onClicked: Config.setPill("ws", -1)
                            }
                        }
                    }
                    Text { text: I18n.tr("WORKSPACES"); color: Config.accent; font.family: Config.fontFamily; font.pixelSize: 11; font.bold: true; font.letterSpacing: 1.2; Layout.topMargin: 6 }
                    Card {
                        SettingRow { label: I18n.tr("Workspace style") }
                        SegmentedButton {
                            options: ["Numbers", "Dots"]
                            value: Config.wsCfg.style === "dots" ? "Dots" : "Numbers"
                            onEdited: v => Config.setWs("style", v.toLowerCase())
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Hover preview") }
                        SettingSwitch {
                            checked: Config.wsCfg.preview
                            onToggled: Config.setWs("preview", checked)
                        }
                        SettingRow { label: I18n.tr("Live thumbnails"); description: I18n.tr("Show real window screenshots in the preview. Off = icon and title only (use this if quickshell crashes)") }
                        SettingSwitch {
                            checked: Config.wsCfg.thumbs
                            onToggled: Config.setWs("thumbs", checked)
                        }
                    }
                    Text { text: I18n.tr("BEHAVIOUR"); color: Config.accent; font.family: Config.fontFamily; font.pixelSize: 11; font.bold: true; font.letterSpacing: 1.2; Layout.topMargin: 6 }
                    Card {
                        SettingRow { label: I18n.tr("Bar popouts"); SettingSwitch { checked: Config.barPopouts; onToggled: Config.setBarPopouts(checked) } }
                    }
                    Card {
                        SettingRow { label: I18n.tr("Right-click the bar") }
                        SegmentedButton {
                            options: ["Control panel", "Edit widgets", "Off"]
                            value: Config.barRightClick === "edit" ? "Edit widgets" : (Config.barRightClick === "none" ? "Off" : "Control panel")
                            onEdited: v => Config.setBarRightClick(v === "Edit widgets" ? "edit" : (v === "Off" ? "none" : "panel"))
                        }
                    }

                }

                ColumnLayout {
                    visible: activePage === "widgets"
                    id: pg_widgets
                    onVisibleChanged: if (visible) pgIn_widgets.restart()
                    NumberAnimation { id: pgIn_widgets; target: pg_widgets; property: "opacity"; from: 0; to: 1; duration: Config.ms(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects }
                    Layout.fillWidth: true
                    Layout.leftMargin: root.pm
                    Layout.rightMargin: root.pm
                    spacing: 14

                    Text { font.family: Config.fontFamily; text: I18n.tr("Widgets"); color: "white"; font.pixelSize: 20; font.bold: true }
                    Card {
                        SettingRow { label: I18n.tr("Arrange bar widgets"); description: I18n.tr("Drag a badge to reorder it. On its corner: \u2212 / + resize (mouse wheel works too), \u21C4 cycles left, center, right. Right-clicking the bar also toggles this") }
                        ActionButton {
                            label: Config.barEdit ? I18n.tr("Done") : "Edit"
                            bg: Config.barEdit ? "#a6e3a1" : Config.accent
                            onClicked: Config.barEdit = !Config.barEdit
                        }
                    }
                    Text { text: I18n.tr("ON THE BAR"); color: Config.accent; font.family: Config.fontFamily; font.pixelSize: 11; font.bold: true; font.letterSpacing: 1.2; Layout.topMargin: 6 }
                    Card {
                        GridLayout {
                            Layout.fillWidth: true
                            columns: 4
                            rowSpacing: 8
                            columnSpacing: 8
                            ToggleTile { icon: "\uf009"; label: I18n.tr("Workspaces"); on: Config.showWorkspaces; onToggled: v => Config.showWorkspaces = v }
                            ToggleTile { icon: "\uf0c2"; label: I18n.tr("Weather"); on: Config.showWeather; onToggled: v => Config.showWeather = v }
                            ToggleTile { icon: "\uf001"; label: I18n.tr("Media player"); on: Config.showMedia; onToggled: v => Config.showMedia = v }
                            ToggleTile { icon: "\uf2d0"; label: I18n.tr("System tray"); on: Config.showTray; onToggled: v => Config.showTray = v }
                            ToggleTile { icon: "\uf080"; label: I18n.tr("Visualizer"); on: Config.showCava; onToggled: v => Config.showCava = v }
                            ToggleTile { icon: "\uf2db"; label: I18n.tr("CPU"); on: Config.barWidgets.cpu; onToggled: v => Config.setBarWidget("cpu", v) }
                            ToggleTile { icon: "\uf1c0"; label: I18n.tr("RAM"); on: Config.barWidgets.ram; onToggled: v => Config.setBarWidget("ram", v) }
                            ToggleTile { icon: "\uf2c9"; label: I18n.tr("Temp"); on: Config.barWidgets.temp; onToggled: v => Config.setBarWidget("temp", v) }
                            ToggleTile { icon: "\uf1eb"; label: I18n.tr("Network"); on: Config.barWidgets.net; onToggled: v => Config.setBarWidget("net", v) }
                            ToggleTile { icon: "\uf240"; label: I18n.tr("Battery"); on: Config.barWidgets.battery; onToggled: v => Config.setBarWidget("battery", v) }
                            ToggleTile { icon: "\uf028"; label: I18n.tr("Volume"); on: Config.barWidgets.volume; onToggled: v => Config.setBarWidget("volume", v) }
                            ToggleTile { icon: "\uf073"; label: I18n.tr("Calendar"); on: Config.barWidgets.calendar; onToggled: v => Config.setBarWidget("calendar", v) }
                            ToggleTile { icon: "\uf120"; label: I18n.tr("Script"); on: Config.barWidgets.script; onToggled: v => Config.setBarWidget("script", v) }
                            ToggleTile { icon: "\uf017"; label: I18n.tr("Date in clock"); on: Config.showDate; onToggled: v => Config.showDate = v }
                        }
                    }
                    Card {
                        visible: Config.barWidgets.script
                        SettingRow { label: I18n.tr("Script output"); description: I18n.tr("Shows the first line printed by your command") }
                        TextField {
                            Layout.fillWidth: true
                            placeholderText: I18n.tr("Shell command")
                            text: ScriptWidget.cmd
                            color: "white"; font.family: Config.fontFamily
                            background: Rectangle { radius: 8; color: Qt.rgba(1, 1, 1, 0.06) }
                            onEditingFinished: ScriptWidget.set(text, ScriptWidget.every)
                        }
                        SettingRow { label: I18n.tr("Run on click"); description: I18n.tr("Shell command started when you click the script widget") }
                        TextField {
                            Layout.fillWidth: true
                            placeholderText: I18n.tr("Shell command")
                            text: ScriptWidget.click
                            color: "white"; font.family: Config.fontFamily
                            background: Rectangle { radius: 8; color: Qt.rgba(1, 1, 1, 0.06) }
                            onEditingFinished: ScriptWidget.setClick(text)
                        }
                        SettingRow { label: I18n.tr("Refresh every") }
                        SliderControl {
                            value: ScriptWidget.every; from: 1; to: 60; unit: " s"
                            onEdited: v => ScriptWidget.set(ScriptWidget.cmd, Math.round(v))
                        }
                    }
                    Text { text: I18n.tr("ON THE DESKTOP"); color: Config.accent; font.family: Config.fontFamily; font.pixelSize: 11; font.bold: true; font.letterSpacing: 1.2; Layout.topMargin: 6 }
                    Card {
                        SettingRow { label: I18n.tr("Desktop widgets"); description: I18n.tr("Pick widgets from the bar that appears at the top of the desktop, then drag them where you want") }
                        ActionButton {
                            label: Config.desktopEditMode ? "Editing..." : "Edit Mode"
                            bg: Config.desktopEditMode ? "#a6e3a1" : Config.accent
                            onClicked: Config.desktopEditMode = !Config.desktopEditMode
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Bento layout") }
                        ActionButton {
                            label: I18n.tr("Apply bento")
                            bg: Config.accent
                            onClicked: {
                                if (Config.setWidgetShape) ["clock", "cpu", "ram", "disk", "media", "weather"].forEach(s => Config.setWidgetShape(s, "square"))
                                Config.desktopPresetName = "bento"
                                Config.desktopPresetTick++
                            }
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Desktop label text"); description: I18n.tr("Text shown by the Label desktop widget") }
                        TextField {
                            Layout.fillWidth: true
                            placeholderText: I18n.tr("Label")
                            text: Config.styleCfg.deskLabel || ""
                            color: "white"; font.family: Config.fontFamily
                            background: Rectangle { radius: 8; color: Qt.rgba(1, 1, 1, 0.06) }
                            onEditingFinished: Config.setStyle("deskLabel", text)
                        }
                    }

                    Text { text: "SHAPES"; color: Config.accent; font.family: Config.fontFamily; font.pixelSize: 11; font.bold: true; font.letterSpacing: 1.2; Layout.topMargin: 6 }

                    Card {
                        RowLayout {
                            spacing: 18
                            Rectangle {
                                DepthSheen {}
                                Layout.preferredWidth: 110
                                Layout.preferredHeight: 110
                                radius: Config.rLg
                                color: Config.s3
                                ShapeBadge {
                                    anchors.centerIn: parent
                                    width: 82
                                    height: 82
                                    shape: Config.styleCfg.shape === "default" ? "circle" : Config.styleCfg.shape
                                    fill: Config.accent
                                }
                            }
                            ColumnLayout {
                                spacing: 4
                                Layout.fillWidth: true
                                Text { font.family: Config.fontFamily; text: Config.styleCfg.shape === "default" ? "Default" : Config.styleCfg.shape; color: "white"; font.pixelSize: 18; font.bold: true }
                                Text { font.family: Config.fontFamily; text: I18n.tr("Used for icon badges in the volume OSD and input-method popup."); color: "#8a8a95"; font.pixelSize: 12; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                                ActionButton { label: I18n.tr("Reset"); bg: Config.s4; fg: "white"; onClicked: Config.setStyle("shape", "default") }
                            }
                        }
                    }

                    Card {
                        SettingRow { label: I18n.tr("Apply to") }
                        SegmentedButton {
                            options: ["Badges", "Clock", "CPU", "RAM", "Disk", "Temp", "Label", "Button", "Media", "Weather"]
                            value: root.shapeTarget === "badge" ? "Badges" : (root.shapeTarget === "cpu" || root.shapeTarget === "ram" ? root.shapeTarget.toUpperCase() : root.shapeTarget.charAt(0).toUpperCase() + root.shapeTarget.slice(1))
                            onEdited: v => root.shapeTarget = v === "Badges" ? "badge" : v.toLowerCase()
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Shape library"); description: (root.shapeTarget === "badge" ? "Badges in the OSD" : "Desktop widget: " + root.shapeTarget) + ". Pick a shape, it morphs live" }
                        Flow {
                            Layout.fillWidth: true
                            spacing: 8
                            Repeater {
                                model: ["default", "circle", "square", "squircle", "diamond", "pill", "hexagon", "pentagon", "triangle", "gem", "sunny", "verysunny", "cookie6", "cookie9", "cookie12", "clover4", "flower", "heart"]
                                Rectangle {
                                    DepthSheen {}
                                    required property string modelData
                                    width: 56
                                    height: 62
                                    radius: Config.rLg
                                    color: root.curShape() === modelData ? Qt.alpha(Config.accent, 0.22) : (shMa.containsMouse ? Config.s3 : Config.s2)
                                    border.width: root.curShape() === modelData ? 1 : 0
                                    border.color: Config.accent
                                    scale: shMa.pressed ? 0.93 : 1
                                    Behavior on scale { SpringAnim { token: "spatialFast" } }
                                    Behavior on color { ColorAnimation { duration: Config.ms(150); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects } }
                                    ShapeBadge {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        y: 8
                                        width: 30
                                        height: 30
                                        shape: parent.modelData === "default" ? "circle" : parent.modelData
                                        fill: root.curShape() === parent.modelData ? Config.accent : "#9a9aa6"
                                    }
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        y: 44
                                        text: parent.modelData
                                        color: "#8a8a95"
                                        font.family: Config.fontFamily
                                        font.pixelSize: 9
                                    }
                                    MouseArea { id: shMa; anchors.fill: parent; hoverEnabled: true; onClicked: root.setShape(parent.modelData) }
                                }
                            }
                        }
                    }

                    Card {
                        SettingRow { label: I18n.tr("Corners") }
                        SliderControl {
                            value: Config.radius; from: 0; to: 24; unit: " px"
                            onEdited: v => Config.radius = v
                        }
                        RowLayout {
                            spacing: 12
                            Rectangle {
                                DepthSheen {}
                                Layout.preferredWidth: 150
                                Layout.preferredHeight: 80
                                radius: Config.rLg
                                color: Config.s3
                                Column {
                                    anchors.centerIn: parent
                                    spacing: 3
                                    Text { font.family: Config.fontFamily; text: "Card"; color: "white"; font.pixelSize: 13; font.bold: true }
                                    Text { font.family: Config.fontFamily; text: "radius " + Config.rLg + " px"; color: "#8a8a95"; font.pixelSize: 11 }
                                }
                            }
                            Rectangle { Layout.preferredWidth: 100; Layout.preferredHeight: 48; radius: Config.rMd; color: Config.accent
                                Behavior on radius { SpringAnim { token: "spatialDefault" } }
                                Column { anchors.centerIn: parent
                                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Button"; color: Config.s2; font.family: Config.fontFamily; font.pixelSize: 13; font.bold: true }
                                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: Config.rMd + " px"; color: Config.s2; opacity: 0.7; font.family: Config.fontFamily; font.pixelSize: 10 } } }
                            Rectangle { Layout.preferredWidth: 80; Layout.preferredHeight: 48; radius: Config.rSm; color: Config.s4
                                Behavior on radius { SpringAnim { token: "spatialDefault" } }
                                Column { anchors.centerIn: parent
                                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Chip"; color: "white"; font.family: Config.fontFamily; font.pixelSize: 13 }
                                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: Config.rSm + " px"; color: "#8a8a95"; font.family: Config.fontFamily; font.pixelSize: 10 } } }
                            Item { Layout.fillWidth: true }
                        }
                    }
                }

                ColumnLayout {
                    visible: activePage === "dock"
                    id: pg_dock
                    onVisibleChanged: if (visible) pgIn_dock.restart()
                    NumberAnimation { id: pgIn_dock; target: pg_dock; property: "opacity"; from: 0; to: 1; duration: Config.ms(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects }
                    Layout.fillWidth: true
                    Layout.leftMargin: root.pm
                    Layout.rightMargin: root.pm
                    spacing: 14

                    Text { font.family: Config.fontFamily; text: I18n.tr("Dock"); color: "white"; font.pixelSize: 20; font.bold: true }
                    Text { text: I18n.tr("GENERAL"); color: Config.accent; font.family: Config.fontFamily; font.pixelSize: 11; font.bold: true; font.letterSpacing: 1.2; Layout.topMargin: 6 }
                    Card {
                        SettingRow {
                            label: I18n.tr("Enable dock")
                        }
                        SettingSwitch {
                            checked: Config.dockEnabled
                            onToggled: Config.dockEnabled = checked
                        }
                        Divider {}
                        SettingRow {
                            label: I18n.tr("Position")
                            illus: "dockpos"
                            description: I18n.tr("Can't be the same edge as the bar (") + Config.barPosition + ")"
                        }
                        SegmentedButton {
                            options: ["Top", "Bottom", "Left", "Right"].filter(
                                o => o.toLowerCase() !== Config.barPosition
                            )
                            value: Config.dockPosition.charAt(0).toUpperCase() + Config.dockPosition.slice(1)
                            onEdited: v => Config.dockPosition = v.toLowerCase()
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Icon size") }
                        SliderControl {
                            value: Config.dockIconSize; from: 32; to: 72; unit: " px"
                            onEdited: v => Config.dockIconSize = v
                        }
                        Divider {}
                        SettingRow {
                            label: I18n.tr("Always show dock")
                        }
                        SettingSwitch {
                            checked: !Config.dockAutoHide
                            onToggled: Config.dockAutoHide = !checked
                        }
                    }
                    Text { text: I18n.tr("BEHAVIOUR"); color: Config.accent; font.family: Config.fontFamily; font.pixelSize: 11; font.bold: true; font.letterSpacing: 1.2; Layout.topMargin: 6 }
                    Card {
                        SettingRow { label: I18n.tr("Reveal animation") }
                        SegmentedButton {
                            options: ["Expand", "Slide"]
                            value: Config.dockCfg.reveal === "slide" ? "Slide" : "Expand"
                            onEdited: v => Config.setDock("reveal", v.toLowerCase())
                        }
                    }
                    Text { text: I18n.tr("STYLE"); color: Config.accent; font.family: Config.fontFamily; font.pixelSize: 11; font.bold: true; font.letterSpacing: 1.2; Layout.topMargin: 6 }
                    Card {
                        SettingRow { label: I18n.tr("Dock style") }
                        SegmentedButton {
                            options: ["Classic", "Pill"]
                            value: Config.dockCfg.style === "pill" ? "Pill" : "Classic"
                            onEdited: v => Config.setDock("style", v.toLowerCase())
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Magnify icons") }
                        SettingSwitch {
                            checked: Config.dockCfg.magnify
                            onToggled: Config.setDock("magnify", checked)
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Magnify strength") }
                        SliderControl {
                            value: Config.dockCfg.strength; from: 20; to: 120; unit: "%"
                            onEdited: v => Config.setDock("strength", Math.round(v))
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Running dots") }
                        SettingSwitch {
                            checked: Config.dockCfg.dots
                            onToggled: Config.setDock("dots", checked)
                        }
                    }

                }

                ColumnLayout {
                    visible: activePage === "display"
                    id: pg_display
                    onVisibleChanged: if (visible) pgIn_display.restart()
                    NumberAnimation { id: pgIn_display; target: pg_display; property: "opacity"; from: 0; to: 1; duration: Config.ms(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects }
                    Layout.fillWidth: true
                    Layout.leftMargin: root.pm
                    Layout.rightMargin: root.pm
                    spacing: 14

                    Text { font.family: Config.fontFamily; text: I18n.tr("Display"); color: "white"; font.pixelSize: 20; font.bold: true }

                    Card {
                        SettingRow { label: I18n.tr("Screen arrangement"); description: I18n.tr("Drag the screens to match where they sit on your desk, like in Windows. The star marks the main screen") }
                        DisplayArrange {}
                    }

                    Text {
                        font.family: Config.fontFamily
                        text: I18n.tr("Per screen")
                        color: "white"
                        font.pixelSize: 16
                        font.bold: true
                        Layout.topMargin: 6
                    }

                    Repeater {
                        model: Quickshell.screens
                        Card {
                            id: screenCard
                            required property var modelData
                            readonly property string sName: modelData.name

                            SettingRow {
                                label: screenCard.sName
                                description: screenCard.modelData.width + " x " + screenCard.modelData.height
                            }
                            Divider {}
                            SettingRow { label: I18n.tr("Main screen") }
                            SettingSwitch {
                                checked: Config.primary && Config.primary.name === screenCard.sName
                                onToggled: if (checked) Config.setPrimaryScreen(screenCard.sName)
                            }
                            Divider {}
                            DisplayModes { sName: screenCard.sName }
                            Divider {}
                            SettingRow { label: I18n.tr("Bar size") }
                            SliderControl {
                                value: Config.barScale(screenCard.sName); from: 50; to: 150; unit: "%"
                                onEdited: v => Config.setScreen(screenCard.sName, "barScale", Math.round(v))
                            }
                            Divider {}
                            SettingRow { label: I18n.tr("Dock size") }
                            SliderControl {
                                value: Config.dockScale(screenCard.sName); from: 50; to: 150; unit: "%"
                                onEdited: v => Config.setScreen(screenCard.sName, "dockScale", Math.round(v))
                            }
                            Divider {}
                            SettingRow {
                                label: I18n.tr("Auto-fit")
                            }
                            SettingSwitch {
                                checked: Config.autoFit(screenCard.sName)
                                onToggled: Config.setScreen(screenCard.sName, "autoFit", checked)
                            }
                        }
                    }

                }

                ColumnLayout {
                    visible: activePage === "templates"
                    id: pg_templates
                    onVisibleChanged: if (visible) pgIn_templates.restart()
                    NumberAnimation { id: pgIn_templates; target: pg_templates; property: "opacity"; from: 0; to: 1; duration: Config.ms(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects }
                    Layout.fillWidth: true
                    Layout.leftMargin: root.pm
                    Layout.rightMargin: root.pm
                    spacing: 14

                    Text { font.family: Config.fontFamily; text: I18n.tr("Templates"); color: "white"; font.pixelSize: 20; font.bold: true }

                    Card {
                        SettingRow {
                            label: I18n.tr("Sync colors to apps")
                        }
                        SettingSwitch {
                            checked: Config.tplMaster
                            onToggled: Config.setTplMaster(checked)
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Mode") }
                        SegmentedButton {
                            options: ["Dark", "Light"]
                            value: Config.themeMode === "light" ? "Light" : "Dark"
                            onEdited: v => Config.setThemeMode(v.toLowerCase())
                        }
                        Divider {}
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 14
                            ActionButton {
                                label: I18n.tr("Apply now")
                                onClicked: Config.applyThemes(true)
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Text {
                                    font.family: Config.fontFamily
                                    text: Config.tplStatus
                                    visible: text.length > 0
                                    color: "#c8c8d0"
                                    font.pixelSize: 12
                                }
                                Text {
                                    font.family: Config.fontFamily
                                    text: Config.tplInfo
                                    visible: text.length > 0
                                    color: "#8a8a95"
                                    font.pixelSize: 11
                                    wrapMode: Text.WordWrap
                                    Layout.fillWidth: true
                                }
                                Text {
                                    font.family: Config.fontFamily
                                    text: Config.tplError
                                    visible: text.length > 0
                                    color: "#f7768e"
                                    font.pixelSize: 11
                                    wrapMode: Text.WordWrap
                                    Layout.fillWidth: true
                                    maximumLineCount: 3
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }

                    Card {
                        SettingRow {
                            label: I18n.tr("Apps")
                            description: Config.tplScanning
                                ? "Scanning for installed apps..."
                                : "Apps found on this system are listed automatically (" + Config.tplVisible.length + " shown). Pick the ones to sync"
                        }
                        Flow {
                            Layout.fillWidth: true
                            spacing: 8
                            Repeater {
                                model: Config.tplVisible
                                TemplateTile {
                                    required property var modelData
                                    name: modelData.name
                                    category: modelData.category + (modelData.installed ? "" : " \u00B7 not installed")
                                    checked: Config.tplIsOn(modelData.id)
                                    onToggled: v => Config.setTpl(modelData.id, v)
                                }
                            }
                        }
                        Text {
                            font.family: Config.fontFamily
                            visible: !Config.tplScanning && Config.tplVisible.length === 0
                            text: I18n.tr("No supported app found yet. Turn on \"Show apps that aren't installed\" below, or add your own template.")
                            color: "#8a8a95"
                            font.pixelSize: 12
                            wrapMode: Text.WordWrap
                            Layout.fillWidth: true
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Show apps that aren't installed") }
                        SettingSwitch {
                            checked: Config.tplShowAll
                            onToggled: Config.setTplShowAll(checked)
                        }
                        Divider {}
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 14
                            ActionButton {
                                label: I18n.tr("Rescan apps")
                                onClicked: Config.rescanTemplates()
                            }
                            ActionButton {
                                label: I18n.tr("Select all installed")
                                onClicked: Config.selectInstalled()
                            }
                            Text {
                                font.family: Config.fontFamily
                                Layout.fillWidth: true
                                text: I18n.tr("Your own apps: drop a .json file in ~/.config/kryptonium/user-templates/ with id, name, out, tpl (or tpl_path), and optional bins, hook, hint")
                                color: "#8a8a95"
                                font.pixelSize: 11
                                wrapMode: Text.WordWrap
                            }
                        }
                    }

                    Card {
                        SettingRow {
                            label: I18n.tr("One-time setup")
                            description: I18n.tr("An app only reads its generated file if you include it once in its own config. Shown for the apps you picked. Select the text to copy it")
                        }
                        Text {
                            font.family: Config.fontFamily
                            visible: Config.tplVisible.filter(t => Config.tplIsOn(t.id)).length === 0
                            text: I18n.tr("Pick an app above to see what to add to its config.")
                            color: "#8a8a95"
                            font.pixelSize: 12
                        }
                        Repeater {
                            model: Config.tplVisible.filter(t => Config.tplIsOn(t.id))
                            ColumnLayout {
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: 4
                                Divider {}
                                Text {
                                    font.family: Config.fontFamily
                                    text: modelData.name
                                    color: "white"
                                    font.pixelSize: 13
                                    font.bold: true
                                    Layout.topMargin: 4
                                }
                                TextEdit {
                                    Layout.fillWidth: true
                                    readOnly: true
                                    selectByMouse: true
                                    text: modelData.hint
                                    color: "#c8c8d0"
                                    selectionColor: Config.accent
                                    selectedTextColor: Config.s2
                                    font.family: "monospace"
                                    font.pixelSize: 12
                                    wrapMode: TextEdit.WrapAnywhere
                                }
                            }
                        }
                    }
                }

                ColumnLayout {
                    visible: activePage === "layout"
                    id: pg_layout
                    onVisibleChanged: if (visible) pgIn_layout.restart()
                    NumberAnimation { id: pgIn_layout; target: pg_layout; property: "opacity"; from: 0; to: 1; duration: Config.ms(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects }
                    Layout.fillWidth: true
                    Layout.leftMargin: root.pm
                    Layout.rightMargin: root.pm
                    spacing: 14

                    Text { font.family: Config.fontFamily; text: I18n.tr("Layout"); color: "white"; font.pixelSize: 20; font.bold: true }

                    Card {
                        SettingRow { label: I18n.tr("Launcher size"); description: I18n.tr("Scales the launcher width") }
                        SliderControl {
                            value: Config.launcherScale; from: 80; to: 140; unit: " %"
                            onEdited: v => Config.launcherScale = Math.round(v / 5) * 5
                        }
                    }

                    Card {
                        SettingRow { label: I18n.tr("Control panel style") }
                        StylePicker {
                            Layout.fillWidth: true
                            value: Config.controlLayout
                            options: [
                                { value: "island",  label: I18n.tr("Island"),  kind: "ctl-island" },
                                { value: "sidebar", label: I18n.tr("Sidebar"), kind: "ctl-sidebar" },
                                { value: "center",  label: I18n.tr("Center"),  kind: "ctl-center" },
                                { value: "dash",    label: I18n.tr("Dash"),    kind: "ctl-dash" },
                                { value: "tabs",    label: I18n.tr("Tabs"),    kind: "ctl-tabs" },
                                { value: "drawer",  label: I18n.tr("Drawer"),  kind: "ctl-drawer" },
                                { value: "cards",   label: I18n.tr("Cards"),   kind: "ctl-cards" }
                            ]
                            onEdited: v => Config.setControlLayout(v)
                        }
                        Divider { visible: Config.controlLayout !== "center" }
                        SettingRow { visible: Config.controlLayout !== "center"; label: I18n.tr("Open on hover") }
                        SettingSwitch {
                            visible: Config.controlLayout !== "center"
                            checked: Config.controlHover
                            onToggled: Config.setControlHover(checked)
                        }
                    }

                    Card {
                        SettingRow { label: I18n.tr("App launcher style") }
                        ChipGrid {
                            Layout.fillWidth: true
                            options: [ { label: I18n.tr("Island"), value: "island" }, { label: I18n.tr("List"), value: "list" }, { label: I18n.tr("Grid"), value: "grid" } ]
                            optionsAreObjects: true
                            value: Config.launcherLayout
                            onEdited: v => Config.setLauncherLayout(v)
                        }
                        Divider {}
                        SettingRow {
                            label: I18n.tr("App launcher position")
                            description: Config.launcherLayout === "island" ? "Where the island launcher opens on screen" : "Fixed for this style: " + (Config.launcherLayout === "list" ? "bottom centre" : "screen centre")
                        }
                        PosPicker {
                            visible: Config.launcherLayout === "island"
                            value: Config.launcherPos
                            onEdited: v => Config.setPanelPos("launcher", v)
                        }
                        Divider {}
                        SettingRow {
                            label: I18n.tr("Control panel position")
                            description: {
                                const l = Config.controlLayout
                                if (l === "island" || l === "cards") return "Where the control panel opens on screen"
                                if (l === "sidebar" || l === "dash") return "Left or right edge of the screen"
                                if (l === "tabs") return "Fixed for this style: drops from the top centre"
                                if (l === "drawer") return "Fixed for this style: left edge"
                                return "Fixed for this style: screen centre"
                            }
                        }
                        PosPicker {
                            visible: Config.controlLayout === "island" || Config.controlLayout === "cards" || Config.controlLayout === "sidebar" || Config.controlLayout === "dash"
                            allowed: (Config.controlLayout === "island" || Config.controlLayout === "cards") ? [] : ["left", "right"]
                            value: (Config.controlLayout === "island" || Config.controlLayout === "cards") ? Config.controlPos : (Config.hAlign(Config.controlPos) === "left" ? "left" : "right")
                            onEdited: v => Config.setPanelPos("control", v)
                        }
                    }

                }

                ColumnLayout {
                    visible: activePage === "wallpaper"
                    id: pg_wallpaper
                    onVisibleChanged: if (visible) pgIn_wallpaper.restart()
                    NumberAnimation { id: pgIn_wallpaper; target: pg_wallpaper; property: "opacity"; from: 0; to: 1; duration: Config.ms(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects }
                    Layout.fillWidth: true
                    Layout.leftMargin: root.pm
                    Layout.rightMargin: root.pm
                    spacing: 14

                    Text { font.family: Config.fontFamily; text: I18n.tr("Wallpaper"); color: "white"; font.pixelSize: 20; font.bold: true }

                    Card {
                        SettingRow { label: I18n.tr("Live wallpaper"); description: I18n.tr("Play a video or GIF as the desktop wallpaper (video needs qt6-multimedia)"); SettingSwitch { checked: Config.liveCfg.on; onToggled: Config.setLive("on", checked) } }
                        Divider { visible: Config.liveCfg.on }
                        SettingRow { visible: Config.liveCfg.on; label: I18n.tr("File"); description: I18n.tr("Pick from ~/Videos/Wallpapers or type a path") }
                        FolderListModel {
                            id: liveDir
                            folder: "file://" + Quickshell.env("HOME") + "/Videos/Wallpapers"
                            nameFilters: ["*.mp4", "*.webm", "*.mkv", "*.mov", "*.gif", "*.webp"]
                            showDirs: false
                        }
                        ChipGrid {
                            visible: Config.liveCfg.on && liveDir.count > 0
                            Layout.fillWidth: true
                            options: { const a = []; for (let i = 0; i < liveDir.count; i++) a.push({ label: liveDir.get(i, "fileName"), value: liveDir.get(i, "filePath") }); return a }
                            optionsAreObjects: true
                            value: Config.liveCfg.path
                            onEdited: v => Config.setLive("path", v)
                        }
                        PathField {
                            visible: Config.liveCfg.on
                            Layout.fillWidth: true
                            value: Config.liveCfg.path
                            title: I18n.tr("Choose file")
                            filter: I18n.tr("Videos and GIFs") + " | *.mp4 *.webm *.mkv *.mov *.gif *.webp *.apng"
                            placeholder: "/path/to/video.mp4"
                            onPicked: p => Config.setLive("path", p)
                        }
                        Divider { visible: Config.liveCfg.on }
                        SettingRow { visible: Config.liveCfg.on; label: I18n.tr("Pause on battery"); SettingSwitch { visible: Config.liveCfg.on; checked: Config.liveCfg.pauseBat; onToggled: Config.setLive("pauseBat", checked) } }
                        SettingRow { visible: Config.liveCfg.on; label: I18n.tr("Speed") }
                        SliderControl {
                            visible: Config.liveCfg.on
                            value: Config.liveCfg.speed * 100; from: 25; to: 200; unit: "%"
                            onEdited: v => Config.setLive("speed", Math.round(v) / 100)
                        }
                        SettingRow { visible: Config.liveCfg.on; label: I18n.tr("Fit") }
                        ChipGrid {
                            visible: Config.liveCfg.on
                            Layout.fillWidth: true
                            options: [ { label: I18n.tr("Fill"), value: "fill" }, { label: I18n.tr("Fit"), value: "fit" } ]
                            optionsAreObjects: true
                            value: Config.liveCfg.fit
                            onEdited: v => Config.setLive("fit", v)
                        }
                    }

                    Card {
                        SettingRow { label: I18n.tr("Panel style") }
                        StylePicker {
                            Layout.fillWidth: true
                            value: Config.wallpaperLayout
                            options: [
                                { value: "carousel", label: I18n.tr("Carousel"), kind: "wp-carousel" },
                                { value: "grid",     label: I18n.tr("Grid"),     kind: "wp-grid" },
                                { value: "skew",     label: I18n.tr("Skew"),     kind: "wp-skew" },
                                { value: "focus",    label: I18n.tr("Focus"),    kind: "wp-focus" }
                            ]
                            onEdited: v => Config.setWallpaperLayout(v)
                        }
                        Divider {}
                        SettingRow {
                            label: I18n.tr("Wallpaper panel position")
                            description: {
                                const l = Config.wallpaperLayout
                                if (l === "carousel") return "Where the wallpaper panel opens on screen"
                                if (l === "skew") return "Left or right edge of the screen"
                                if (l === "grid") return "Fixed for this style: screen centre"
                                return "Fixed for this style: full screen"
                            }
                        }
                        PosPicker {
                            visible: Config.wallpaperLayout === "carousel" || Config.wallpaperLayout === "skew"
                            allowed: Config.wallpaperLayout === "carousel" ? [] : ["left", "right"]
                            value: Config.wallpaperLayout === "carousel" ? Config.wallpaperPos : (Config.hAlign(Config.wallpaperPos) === "right" ? "right" : "left")
                            onEdited: v => Config.setPanelPos("wallpaper", v)
                        }
                    }

                    Card {
                        SettingRow { label: I18n.tr("Open animation") }
                        ChipGrid {
                            Layout.fillWidth: true
                            options: [
                                { label: I18n.tr("Cascade"), value: "cascade" },
                                { label: I18n.tr("Slide"), value: "slide" },
                                { label: I18n.tr("Pop"), value: "pop" },
                                { label: I18n.tr("Fade"), value: "fade" }
                            ]
                            optionsAreObjects: true
                            value: Config.wallpaperAnim
                            onEdited: v => Config.setWallpaperAnim(v)
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Focus: blur the real screen"); description: I18n.tr("Captures your screen to blur it (screencopy). Experimental, may crash quickshell. Off = blurred wallpaper instead"); SettingSwitch { checked: Config.wallpaperRealBlur; onToggled: Config.setWallpaperRealBlur(checked) } }
                        Divider {}
                        SettingRow { label: I18n.tr("Change effect") }
                        ChipGrid {
                            Layout.fillWidth: true
                            options: Wallpaper.transitions.concat(["random"])
                            optionsAreObjects: false
                            value: Wallpaper.transition
                            onEdited: v => Wallpaper.setTransition(v)
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Scroll speed") }
                        SliderControl {
                            value: Config.wallpaperWheel; from: 1; to: 10; unit: "x"
                            onEdited: v => Config.setWallpaperWheel(Math.round(v))
                        }
                    }

                    Card {
                        SettingRow { label: I18n.tr("Wallpaper folder"); description: I18n.tr("Wallpapers are read from this folder. Empty = ~/wallpaper") }
                        PathField {
                            Layout.fillWidth: true
                            dir: true
                            value: Wallpaper.dir
                            title: I18n.tr("Choose folder")
                            placeholder: "~/wallpaper"
                            onPicked: p => Wallpaper.setDir(p)
                        }
                        ActionButton { label: I18n.tr("Open folder"); onClicked: Wallpaper.openFolder() }
                        Divider {}
                        SettingRow { label: I18n.tr("Slideshow"); description: I18n.tr("Pick a random wallpaper every few minutes. 0 = off") }
                        SliderControl {
                            value: Wallpaper.slideMin; from: 0; to: 120; unit: " min"
                            onEdited: v => Wallpaper.setSlide(Math.round(v))
                        }
                    }
                }

                ColumnLayout {
                    visible: activePage === "lock"
                    id: pg_lock
                    onVisibleChanged: if (visible) pgIn_lock.restart()
                    NumberAnimation { id: pgIn_lock; target: pg_lock; property: "opacity"; from: 0; to: 1; duration: Config.ms(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects }
                    Layout.fillWidth: true
                    Layout.leftMargin: root.pm
                    Layout.rightMargin: root.pm
                    spacing: 14

                    Text { font.family: Config.fontFamily; text: I18n.tr("Lock screen"); color: "white"; font.pixelSize: 20; font.bold: true }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: (width - 2) * 9 / 16 + 2
                        radius: 12
                        color: "black"
                        border.width: 1
                        border.color: Config.s3
                        Loader {
                            active: activePage === "lock"
                            x: 1; y: 1; width: parent.width - 2; height: parent.height - 2
                            sourceComponent: LockPreview { width: parent ? parent.width : 0; editing: lockEditing }
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Text { Layout.fillWidth: true; text: I18n.tr("Live preview. Open it in its own window to keep it visible while you scroll and to try typing effects."); color: "#8a8a95"; font.family: Config.fontFamily; font.pixelSize: 12; wrapMode: Text.WordWrap }
                        ActionButton { label: lockPreviewOpen ? "Close window" : "Preview window"; onClicked: lockPreviewOpen = !lockPreviewOpen }
                    }

                    Card {
                        SettingRow { label: I18n.tr("Use Kryptonium lock screen"); description: I18n.tr("Off: lock key still runs hyprlock / swaylock like before. On: the lock button, Mod+L binds and idle locks must call: qs ipc call lock lock"); SettingSwitch { checked: Config.lockCfg.custom; onToggled: Config.setLock("custom", checked) } }
                        Divider {}
                        SettingRow { label: I18n.tr("Test lock"); description: I18n.tr("Locks for 15 seconds then unlocks by itself, so you can try the look without risk. You can also type your password to unlock early") }
                        ActionButton { label: I18n.tr("Test (15 s)"); onClicked: Lock.lock(true) }
                        Divider {}
                        SettingRow { label: I18n.tr("Auto lock when idle") }
                        SliderControl {
                            objectName: "idle-lock"
                            value: Config.styleCfg.idleLock !== undefined ? Config.styleCfg.idleLock : 30; from: 0; to: 300; unit: "s"
                            onEdited: v => Config.setStyle("idleLock", Math.round(v))
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Turn off screen when idle"); description: I18n.tr("In minutes, 0 means never. Uses wlopm if installed, else the compositor") }
                        SliderControl {
                            objectName: "idle-screenoff"
                            value: Config.lockCfg.screenOff !== undefined ? Config.lockCfg.screenOff : 0; from: 0; to: 30; unit: " min"
                            onEdited: v => Config.setLock("screenOff", Math.round(v))
                        }
                    }

                    Card {
                        SettingRow { label: I18n.tr("Background") }
                        SettingRow { label: I18n.tr("Blur") }
                        SliderControl {
                            value: Config.lockCfg.blur; from: 0; to: 100; unit: "%"
                            onEdited: v => Config.setLock("blur", v)
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Darken") }
                        SliderControl {
                            value: Config.lockCfg.dim; from: 0; to: 80; unit: "%"
                            onEdited: v => Config.setLock("dim", v)
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("White frost") }
                        SliderControl {
                            value: Config.lockCfg.frost; from: 0; to: 50; unit: "%"
                            onEdited: v => Config.setLock("frost", v)
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Card opacity") }
                        SliderControl {
                            value: Config.lockCfg.card; from: 10; to: 100; unit: "%"
                            onEdited: v => Config.setLock("card", v)
                        }
                    }

                    Card {
                        SettingRow { label: I18n.tr("Color") }
                        SettingRow { label: I18n.tr("Sync with wallpaper"); SettingSwitch { checked: Config.lockCfg.sync; onToggled: Config.setLock("sync", checked) } }
                        SettingRow { label: I18n.tr("Custom color") }
                        TextField {
                            Layout.fillWidth: true
                            font.family: Config.fontFamily
                            text: Config.lockCfg.color
                            color: "#e4e4e8"
                            font.pixelSize: 13
                            leftPadding: 10
                            enabled: !Config.lockCfg.sync
                            opacity: enabled ? 1 : 0.4
                            background: Rectangle { radius: 8; color: Config.s3; border.width: 1; border.color: Config.s4 }
                            onEditingFinished: if (/^#[0-9a-fA-F]{6}$/.test(text)) Config.setLock("color", text)
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Greeting name"); description: I18n.tr("Empty = your username") }
                        TextField {
                            Layout.fillWidth: true
                            font.family: Config.fontFamily
                            text: Config.lockCfg.name
                            placeholderText: I18n.tr("username")
                            color: "#e4e4e8"
                            font.pixelSize: 13
                            leftPadding: 10
                            background: Rectangle { radius: 8; color: Config.s3; border.width: 1; border.color: Config.s4 }
                            onEditingFinished: Config.setLock("name", text)
                        }
                    }

                    Card {
                        SettingRow { label: I18n.tr("Appear animation") }
                        ChipGrid {
                            Layout.fillWidth: true
                            options: [
                                { label: I18n.tr("Rise"), value: "rise" },
                                { label: I18n.tr("Zoom"), value: "zoom" },
                                { label: I18n.tr("Fade"), value: "fade" }
                            ]
                            optionsAreObjects: true
                            value: Config.lockCfg.anim
                            onEdited: v => Config.setLock("anim", v)
                        }
                    }

                    Card {
                        SettingRow { label: I18n.tr("Layout") }
                        ChipGrid {
                            Layout.fillWidth: true
                            options: [ { label: I18n.tr("Liquid"), value: "iphone" }, { label: I18n.tr("Stack"), value: "stack" } ]
                            optionsAreObjects: true
                            value: Config.lockCfg.layout
                            onEdited: v => Config.setLock("layout", v)
                        }
                        Divider { visible: Config.lockCfg.layout === "floating" }
                        SettingRow { visible: Config.lockCfg.layout === "floating"; label: I18n.tr("Blurred desktop behind"); description: I18n.tr("Take a screenshot of your current screen when locking and blur it as the background (needs grim). Off = blurred wallpaper") }
                        SettingSwitch {
                            visible: Config.lockCfg.layout === "floating"
                            checked: Config.lockCfg.shotBg
                            onToggled: Config.setLock("shotBg", checked)
                        }
                        SettingRow { visible: Config.lockCfg.layout === "floating"; label: I18n.tr("Panel width") }
                        SliderControl {
                            visible: Config.lockCfg.layout === "floating"
                            value: Config.lockCfg.floatW; from: 50; to: 95; unit: "%"
                            onEdited: v => Config.setLock("floatW", v)
                        }
                        SettingRow { visible: Config.lockCfg.layout === "floating"; label: I18n.tr("Panel height") }
                        SliderControl {
                            visible: Config.lockCfg.layout === "floating"
                            value: Config.lockCfg.floatH; from: 50; to: 92; unit: "%"
                            onEdited: v => Config.setLock("floatH", v)
                        }
                        SettingRow { visible: Config.lockCfg.layout === "floating"; label: I18n.tr("Panel opacity") }
                        SliderControl {
                            visible: Config.lockCfg.layout === "floating"
                            value: Config.lockCfg.panelOp; from: 0; to: 90; unit: "%"
                            onEdited: v => Config.setLock("panelOp", v)
                        }
                    }

                    Card {
                        SettingRow { label: I18n.tr("Widget layout"); description: I18n.tr("Show or hide each widget. To move them, press Edit layout and drag widgets in the preview (works in the preview window too)") }
                        Repeater {
                            model: Config.lockCfg.order
                            RowLayout {
                                id: wr
                                required property string modelData
                                visible: Config.lockCfg.layout !== "iphone" || ["clock", "weather", "media"].indexOf(modelData) >= 0
                                Layout.fillWidth: true
                                spacing: 8
                                Text {
                                    Layout.fillWidth: true
                                    font.family: Config.fontFamily; color: "white"; font.pixelSize: 13
                                    text: ({ clock: I18n.tr("Clock"), weather: I18n.tr("Weather"), system: "System info", stats: "CPU / RAM / Disk bars",
                                             controls: "Volume + brightness", media: I18n.tr("Media player"), power: "Power buttons" })[wr.modelData]
                                }
                                SettingSwitch {
                                    checked: Config.lockCfg.sides[wr.modelData] !== "off"
                                    onToggled: Config.setLockSide(wr.modelData, checked ? "on" : "off")
                                }
                            }
                        }
                        RowLayout {
                            visible: Config.lockCfg.layout === "iphone"
                            Layout.fillWidth: true
                            spacing: 8
                            Text { Layout.fillWidth: true; font.family: Config.fontFamily; color: "white"; font.pixelSize: 13; text: I18n.tr("Notifications") }
                            SettingSwitch {
                                checked: Config.lockCfg.sides.notifs !== "off"
                                onToggled: Config.setLockSide("notifs", checked ? "on" : "off")
                            }
                        }
                        Divider {}
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            ActionButton { label: lockEditing ? I18n.tr("Done editing") : I18n.tr("Edit layout (drag)"); onClicked: lockEditing = !lockEditing }
                            ActionButton { label: I18n.tr("Reset layout"); bg: Config.s3; fg: "white"; onClicked: Config.resetLockLayout() }
                        }
                    }

                    Card {
                        visible: Config.lockCfg.layout === "iphone"
                        SettingRow { label: I18n.tr("Liquid glass"); description: I18n.tr("Frosted, light-bending glass on cards and the password field"); SettingSwitch { checked: Config.lockCfg.glass; onToggled: Config.setLock("glass", checked) } }
                        Divider {}
                        SettingRow { label: I18n.tr("Liquid glass clock text"); description: I18n.tr("The big clock digits become see-through glass that bends the wallpaper"); SettingSwitch { checked: Config.lockCfg.clockLiquid !== false; onToggled: Config.setLock("clockLiquid", checked) } }
                        Divider {}
                        SettingRow { label: I18n.tr("Glass clock panel"); description: I18n.tr("Liquid glass panel behind the clock. Use Edit layout to stretch it by its handles"); SettingSwitch { checked: !!Config.lockCfg.clockGlass; onToggled: Config.setLock("clockGlass", checked) } }
                        Divider {}
                        SettingRow { label: I18n.tr("Refraction"); description: I18n.tr("How much the glass bends what is behind it, plus blur and tint below"); illus: "glass" }
                        SliderControl { value: Config.lockCfg.glassRefract; from: 0; to: 100; unit: "%"; onEdited: v => Config.setLock("glassRefract", Math.round(v)) }
                        SettingRow { label: I18n.tr("Glass blur") }
                        SliderControl { value: Config.lockCfg.glassBlur; from: 0; to: 100; unit: "%"; onEdited: v => Config.setLock("glassBlur", Math.round(v)) }
                        SettingRow { label: I18n.tr("Glass tint") }
                        SliderControl { value: Config.lockCfg.glassTint; from: 0; to: 60; unit: "%"; onEdited: v => Config.setLock("glassTint", Math.round(v)) }
                        Divider {}
                        SettingRow { label: I18n.tr("Clock font"); description: I18n.tr("Empty = the shell font") }
                        TextField {
                            Layout.fillWidth: true
                            font.family: Config.fontFamily
                            text: Config.lockCfg.pFont
                            placeholderText: I18n.tr("font family")
                            color: "#e4e4e8"
                            font.pixelSize: 13
                            leftPadding: 10
                            background: Rectangle { radius: 8; color: Config.s3; border.width: 1; border.color: Config.s4 }
                            onEditingFinished: Config.setLock("pFont", text.trim())
                        }
                        SettingRow { label: I18n.tr("Clock style"); illus: "clock" }
                        ChipGrid {
                            Layout.fillWidth: true
                            options: [ { label: I18n.tr("Single line"), value: "line" }, { label: I18n.tr("Stacked, two colors"), value: "stack" } ]
                            optionsAreObjects: true
                            value: Config.lockCfg.clockStyle || "line"
                            onEdited: v => Config.setLock("clockStyle", v)
                        }
                        SettingRow { label: I18n.tr("Clock weight") }
                        ChipGrid {
                            Layout.fillWidth: true
                            options: [ { label: I18n.tr("Light"), value: "light" }, { label: I18n.tr("Regular"), value: "regular" }, { label: I18n.tr("Bold"), value: "bold" } ]
                            optionsAreObjects: true
                            value: Config.lockCfg.pWeight
                            onEdited: v => Config.setLock("pWeight", v)
                        }
                        SettingRow { label: I18n.tr("Clock size") }
                        SliderControl { value: Config.lockCfg.pScale; from: 60; to: 140; unit: "%"; onEdited: v => Config.setLock("pScale", Math.round(v)) }
                        Divider {}
                        SettingRow { label: I18n.tr("Depth cutout"); description: I18n.tr("PNG of the wallpaper subject with a transparent background. The clock goes behind it") }
                        PathField {
                            Layout.fillWidth: true
                            value: Config.lockCfg.depth
                            title: I18n.tr("Choose file")
                            filter: I18n.tr("Images") + " | *.png *.webp"
                            placeholder: "/path/to/cutout.png"
                            onPicked: p => Config.setLock("depth", p)
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            ActionButton { label: I18n.tr("Generate from wallpaper"); enabled: !Config.depthBusy; onClicked: Config.genDepth() }
                            ActionButton { label: I18n.tr("Clear"); bg: Config.s3; fg: "white"; onClicked: Config.setLock("depth", "") }
                            Text { Layout.fillWidth: true; font.family: Config.fontFamily; color: "#8a8a95"; font.pixelSize: 12; wrapMode: Text.WordWrap; text: I18n.tr(Config.depthStatus) }
                        }
                        SettingRow { label: I18n.tr("Auto depth"); description: I18n.tr("Cut out the subject for every new wallpaper. Needs rembg: pipx install \"rembg[cli,cpu]\""); SettingSwitch { checked: !!Config.lockCfg.depthAuto; onToggled: Config.setLock("depthAuto", checked) } }
                    }

                    Card {
                        SettingRow { label: I18n.tr("Password input") }
                        SettingRow { label: I18n.tr("Typed characters") }
                        ChipGrid {
                            Layout.fillWidth: true
                            options: [ { label: I18n.tr("Dots"), value: "dots" }, { label: I18n.tr("Stars"), value: "stars" }, { label: I18n.tr("Bars"), value: "bars" }, { label: I18n.tr("Shapes"), value: "shapes" }, { label: I18n.tr("Hidden"), value: "hidden" } ]
                            optionsAreObjects: true
                            value: Config.lockCfg.indicator
                            onEdited: v => { Config.setLock("indicator", v); Config.lockFxDemo() }
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Typing effect") }
                        ChipGrid {
                            Layout.fillWidth: true
                            options: [ { label: I18n.tr("None"), value: "none" }, { label: I18n.tr("Pop"), value: "pop" }, { label: I18n.tr("Glow"), value: "glow" } ]
                            optionsAreObjects: true
                            value: Config.lockCfg.typeFx
                            onEdited: v => { Config.setLock("typeFx", v); Config.lockFxDemo() }
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Wrong password effect") }
                        ChipGrid {
                            Layout.fillWidth: true
                            options: [ { label: I18n.tr("Shake"), value: "shake" }, { label: I18n.tr("Red flash"), value: "flash" }, { label: I18n.tr("None"), value: "none" } ]
                            optionsAreObjects: true
                            value: Config.lockCfg.errorFx
                            onEdited: v => { Config.setLock("errorFx", v); Config.lockFxDemo() }
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Intro animation") }
                        ChipGrid {
                            Layout.fillWidth: true
                            options: [ { label: I18n.tr("Curtain"), value: "curtain" }, { label: I18n.tr("Iris"), value: "iris" }, { label: I18n.tr("Blinds"), value: "blinds" }, { label: I18n.tr("Fade"), value: "fade" }, { label: I18n.tr("None"), value: "none" } ]
                            optionsAreObjects: true
                            value: Config.introCfg.lock
                            onEdited: v => Config.setIntro("lock", v)
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Unlock effect") }
                        ChipGrid {
                            Layout.fillWidth: true
                            options: [ { label: I18n.tr("Fade"), value: "fade" }, { label: I18n.tr("Zoom out"), value: "zoom" }, { label: I18n.tr("None"), value: "none" } ]
                            optionsAreObjects: true
                            value: Config.lockCfg.unlockFx
                            onEdited: v => Config.setLock("unlockFx", v)
                        }
                    }
                }

                ColumnLayout {
                    visible: activePage === "effects"
                    id: pg_effects
                    onVisibleChanged: if (visible) pgIn_effects.restart()
                    NumberAnimation { id: pgIn_effects; target: pg_effects; property: "opacity"; from: 0; to: 1; duration: Config.ms(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects }
                    Layout.fillWidth: true
                    Layout.leftMargin: root.pm
                    Layout.rightMargin: root.pm
                    spacing: 14

                    Text { font.family: Config.fontFamily; text: I18n.tr("Effects"); color: "white"; font.pixelSize: 20; font.bold: true }

                    Card {
                        SettingRow { label: I18n.tr("Panel effects") }
                        Divider {}
                        SettingRow { label: I18n.tr("Bloom backdrop"); SettingSwitch { checked: Config.fxCfg.bloom; onToggled: Config.setFx("bloom", checked) } }
                        Divider {}
                        SettingRow { label: I18n.tr("Edge shimmer"); SettingSwitch { checked: Config.fxCfg.shimmer; onToggled: Config.setFx("shimmer", checked) } }
                        Divider {}
                        SettingRow { label: I18n.tr("Launcher cascade"); SettingSwitch { checked: Config.fxCfg.cascade; onToggled: Config.setFx("cascade", checked) } }
                        Divider {}
                        SettingRow { label: I18n.tr("Hover lift"); SettingSwitch { checked: Config.fxCfg.lift; onToggled: Config.setFx("lift", checked) } }
                        Divider {}
                        SettingRow { label: I18n.tr("Click ripple"); SettingSwitch { checked: Config.fxCfg.ripple; onToggled: Config.setFx("ripple", checked) } }
                        Divider {}
                        SettingRow { label: I18n.tr("Bar spotlight"); SettingSwitch { checked: Config.fxCfg.spot; onToggled: Config.setFx("spot", checked) } }
                    }

                    Card {
                        SettingRow { label: I18n.tr("Bar intro") }
                        ChipGrid {
                            Layout.fillWidth: true
                            options: [ { label: I18n.tr("Pop"), value: "pop" }, { label: I18n.tr("Slide"), value: "slide" }, { label: I18n.tr("Grow"), value: "grow" }, { label: I18n.tr("None"), value: "none" } ]
                            optionsAreObjects: true
                            value: Config.introCfg.bar
                            onEdited: v => Config.setIntro("bar", v)
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Lock intro") }
                        ChipGrid {
                            Layout.fillWidth: true
                            options: [ { label: I18n.tr("Curtain"), value: "curtain" }, { label: I18n.tr("Iris"), value: "iris" }, { label: I18n.tr("Blinds"), value: "blinds" }, { label: I18n.tr("Fade"), value: "fade" }, { label: I18n.tr("None"), value: "none" } ]
                            optionsAreObjects: true
                            value: Config.introCfg.lock
                            onEdited: v => Config.setIntro("lock", v)
                        }
                    }

                }

                ColumnLayout {
                    visible: activePage === "compositor"
                    id: pg_compositor
                    onVisibleChanged: if (visible) pgIn_compositor.restart()
                    NumberAnimation { id: pgIn_compositor; target: pg_compositor; property: "opacity"; from: 0; to: 1; duration: Config.ms(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects }
                    Layout.fillWidth: true
                    Layout.leftMargin: root.pm
                    Layout.rightMargin: root.pm
                    spacing: 14

                    Text { font.family: Config.fontFamily; text: I18n.tr("Compositor"); color: "white"; font.pixelSize: 20; font.bold: true }

                    Text {
                        font.family: Config.fontFamily
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        color: "#8a8a95"
                        font.pixelSize: 12
                        text: Effects.supported
                            ? "Animations, blur, opacity and corners for " + (Compositor.name === "niri" ? "Niri" : "MangoWC")
                              + ". Changes are written to a small include file and applied live."
                            : "Effects here control Niri and MangoWC. This session is " + Compositor.name
                              + ", where you keep using the compositor's own config."
                    }

                    Card {
                        visible: Compositor.name === "hyprland"
                        SettingRow { label: I18n.tr("Hyprland animations"); description: I18n.tr("Smooth: expressive material style curves, applied live. Default: back to your own hyprland config") }
                        SegmentedButton {
                            options: ["Default", "Smooth"]
                            value: Config.styleCfg.hyprAnim === "smooth" ? "Smooth" : "Default"
                            onEdited: v => Config.setHyprAnim(v.toLowerCase(), Config.styleCfg.hyprSpeed || 100)
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Smooth speed") }
                        SliderControl {
                            value: Config.styleCfg.hyprSpeed || 100; from: 50; to: 300; unit: "%"
                            onEdited: v => Config.setHyprAnim("smooth", Math.round(v))
                        }
                    }
                    Card {
                        SettingRow { label: I18n.tr("Enable effects"); description: I18n.tr("Off: the generated file is emptied and the compositor goes back to its own settings"); SettingSwitch { checked: Effects.enabled; onToggled: Effects.enabled = checked } }
                    }

                    Card {
                        SettingRow { label: I18n.tr("Animation speed") }
                        SliderControl {
                            value: Effects.speed; from: 50; to: 300; unit: "%"
                            onEdited: v => Effects.speed = v
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Bounce") }
                        SliderControl {
                            value: Effects.bounce; from: 0; to: 100; unit: ""
                            onEdited: v => Effects.bounce = v
                        }
                    }

                    Card {
                        SettingRow { label: I18n.tr("Window opacity") }
                        SliderControl {
                            value: Effects.opacity; from: 50; to: 100; unit: "%"
                            onEdited: v => Effects.opacity = v
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Blur"); description: I18n.tr("Frosted glass behind see-through windows. Niri 26.04+, or MangoWC built with scenefx"); SettingSwitch { checked: Effects.blur; onToggled: Effects.blur = checked } }
                        Divider {}
                        SettingRow { label: I18n.tr("Apply opacity and blur to") }
                        SegmentedButton {
                            options: ["Terminals", "All windows"]
                            value: Effects.scope === "all" ? "All windows" : "Terminals"
                            onEdited: v => Effects.scope = (v === "All windows" ? "all" : "terminals")
                        }
                    }

                    Card {
                        SettingRow { label: I18n.tr("Corner radius"); description: I18n.tr("How round the corners of windows and cards are"); illus: "radius" }
                        SliderControl {
                            value: Effects.radius; from: 0; to: 24; unit: " px"
                            onEdited: v => Effects.radius = v
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Gaps") }
                        SliderControl {
                            value: Effects.gaps; from: 0; to: 32; unit: " px"
                            onEdited: v => Effects.gaps = v
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Border width") }
                        SliderControl {
                            value: Effects.ring; from: 0; to: 6; unit: " px"
                            onEdited: v => Effects.ring = v
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Hide title bars"); description: I18n.tr("Removes the bar with the close/maximize buttons on top of windows (Niri). New windows only, reopen the terminal"); SettingSwitch { checked: Effects.noCsd; onToggled: Effects.noCsd = checked } }
                        Divider {}
                        SettingRow { label: I18n.tr("Border glow"); SettingSwitch { checked: Effects.glow; onToggled: Effects.glow = checked } }
                    }

                    Card {
                        visible: Compositor.name === "niri"
                        SettingRow { label: I18n.tr("Overview background (niri)") }
                        SettingSwitch {
                            checked: Config.backdropCfg.on
                            onToggled: { Config.setBackdrop("on", checked); Config.checkBackdropRule() }
                        }
                        Divider {}
                        SettingRow {
                            label: Config.backdropRuleOk ? "niri rule: installed" : "niri rule: missing"
                            description: Config.backdropRuleOk ? "layer-rule place-within-backdrop found in your niri config"
                                : "Needed or the background would cover your normal wallpaper. The button writes ~/.config/niri/kryptonium.kdl and adds an include line to config.kdl (backup: config.kdl.kryptonium-bak)"
                        }
                        ActionButton { visible: !Config.backdropRuleOk; label: I18n.tr("Install rule"); onClicked: Config.installBackdropRule() }
                        Divider {}
                        SettingRow { label: I18n.tr("Style") }
                        ChipGrid {
                            Layout.fillWidth: true
                            options: [ { label: I18n.tr("Blurred wallpaper"), value: "wallpaper" }, { label: I18n.tr("Solid color"), value: "color" } ]
                            optionsAreObjects: true
                            value: Config.backdropCfg.mode
                            onEdited: v => Config.setBackdrop("mode", v)
                        }
                        SettingRow { visible: Config.backdropCfg.mode === "wallpaper"; label: I18n.tr("Blur") }
                        SliderControl {
                            visible: Config.backdropCfg.mode === "wallpaper"
                            value: Config.backdropCfg.blur; from: 0; to: 100; unit: ""
                            onEdited: v => Config.setBackdrop("blur", Math.round(v))
                        }
                        SettingRow { visible: Config.backdropCfg.mode === "wallpaper"; label: I18n.tr("Darken") }
                        SliderControl {
                            visible: Config.backdropCfg.mode === "wallpaper"
                            value: Config.backdropCfg.dim; from: 0; to: 90; unit: "%"
                            onEdited: v => Config.setBackdrop("dim", Math.round(v))
                        }
                        SettingRow { visible: Config.backdropCfg.mode === "color"; label: I18n.tr("Color"); description: I18n.tr("Hex, e.g. #14141c") }
                        TextField {
                            visible: Config.backdropCfg.mode === "color"
                            Layout.fillWidth: true
                            text: Config.backdropCfg.color
                            color: "white"; font.family: Config.fontFamily
                            background: Rectangle { radius: 8; color: Qt.rgba(1, 1, 1, 0.06) }
                            onEditingFinished: { if (/^#[0-9a-fA-F]{6}$/.test(text)) Config.setBackdrop("color", text) }
                        }
                    }

                    RowLayout {
                        spacing: 12
                        ActionButton { label: I18n.tr("Apply now"); onClicked: Effects.apply() }
                        Text {
                            font.family: Config.fontFamily
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            text: Effects.status
                            color: "#8a8a95"
                            font.pixelSize: 12
                        }
                    }

                }

                ColumnLayout {
                    visible: activePage === "notifs"
                    id: pg_notifs
                    onVisibleChanged: if (visible) pgIn_notifs.restart()
                    NumberAnimation { id: pgIn_notifs; target: pg_notifs; property: "opacity"; from: 0; to: 1; duration: Config.ms(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects }
                    Layout.fillWidth: true
                    Layout.leftMargin: root.pm
                    Layout.rightMargin: root.pm
                    spacing: 14

                    Text { font.family: Config.fontFamily; text: I18n.tr("Notifications"); color: "white"; font.pixelSize: 20; font.bold: true }

                    Card {
                        SettingRow { label: I18n.tr("Popups"); SettingSwitch { checked: Config.notifCfg.toasts; onToggled: Config.setNotif("toasts", checked) } }
                        Divider {}
                        SettingRow { label: I18n.tr("Muted apps"); description: I18n.tr("App names separated by commas. Their popups are hidden") }
                        TextField {
                            Layout.fillWidth: true
                            placeholderText: I18n.tr("Slack, Discord")
                            text: Config.notifCfg.muted || ""
                            color: "white"; font.family: Config.fontFamily
                            background: Rectangle { radius: 8; color: Qt.rgba(1, 1, 1, 0.06) }
                            onEditingFinished: Config.setNotif("muted", text)
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Do not disturb"); description: I18n.tr("Silences popups. Critical notifications still get through"); SettingSwitch { checked: Config.notifCfg.dnd; onToggled: Config.setNotif("dnd", checked) } }
                        Divider {}
                        SettingRow { label: I18n.tr("Message preview"); SettingSwitch { checked: Config.notifCfg.body; onToggled: Config.setNotif("body", checked) } }
                        Divider {}
                        SettingRow { label: I18n.tr("Action buttons"); SettingSwitch { checked: Config.notifCfg.actions; onToggled: Config.setNotif("actions", checked) } }
                    }

                    Card {
                        SettingRow { label: I18n.tr("Position") }
                        PosPicker {
                            value: Config.notifCfg.pos
                            onEdited: v => Config.setNotif("pos", v)
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Time on screen") }
                        SliderControl {
                            value: Config.notifCfg.timeout; from: 2; to: 20; unit: " s"
                            onEdited: v => Config.setNotif("timeout", Math.round(v))
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Max popups at once") }
                        SliderControl {
                            value: Config.notifCfg.max; from: 1; to: 8; unit: ""
                            onEdited: v => Config.setNotif("max", Math.round(v))
                        }
                    }

                    Card {
                        SettingRow { label: I18n.tr("Try it"); description: I18n.tr("Sends a test notification with two buttons. Swipe a popup sideways to dismiss, hover to expand, right-click to remove") }
                        ActionButton { label: I18n.tr("Send test"); onClicked: testNotif.running = true }
                        Divider {}
                        SettingRow { label: I18n.tr("Keybinds"); description: I18n.tr("qs ipc call notifs dnd | clear | test  (add -c kryptonium if needed)") }
                    }
                }

                ColumnLayout {
                    visible: activePage === "tools"
                    id: pg_tools
                    onVisibleChanged: if (visible) pgIn_tools.restart()
                    NumberAnimation { id: pgIn_tools; target: pg_tools; property: "opacity"; from: 0; to: 1; duration: Config.ms(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects }
                    Layout.fillWidth: true
                    Layout.leftMargin: root.pm
                    Layout.rightMargin: root.pm
                    spacing: 14

                    Text { font.family: Config.fontFamily; text: I18n.tr("Tools"); color: "white"; font.pixelSize: 20; font.bold: true }
                    Text {
                        visible: Tools.note !== ""
                        text: Tools.note
                        color: "#ff6b6b"
                        font.family: Config.fontFamily
                        font.pixelSize: 12
                    }

                    Card {
                        SettingRow { label: I18n.tr("Night light"); SettingSwitch { checked: Tools.nightOn; onToggled: Tools.setNight(checked) } }
                        Divider {}
                        SettingRow { label: I18n.tr("Color temperature") }
                        SliderControl {
                            value: Tools.nightTemp; from: 2000; to: 6000; unit: " K"
                            onEdited: v => Tools.setTemp(v)
                        }
                    }
                    Card {
                        SettingRow { label: I18n.tr("Night light schedule"); description: I18n.tr("Warms the screen only between the two hours below"); SettingSwitch { checked: Tools.nightSched; onToggled: Tools.setSched(checked, Tools.nightFrom, Tools.nightTo) } }
                        SettingRow { label: I18n.tr("From") }
                        SliderControl {
                            value: Tools.nightFrom; from: 0; to: 23; unit: " h"
                            onEdited: v => Tools.setSched(Tools.nightSched, Math.round(v), Tools.nightTo)
                        }
                        SettingRow { label: I18n.tr("To") }
                        SliderControl {
                            value: Tools.nightTo; from: 0; to: 23; unit: " h"
                            onEdited: v => Tools.setSched(Tools.nightSched, Tools.nightFrom, Math.round(v))
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Paste after picking"); description: I18n.tr("Types Ctrl+V into the app after you pick a clipboard item. Needs wtype"); SettingSwitch { checked: Tools.autoPaste; onToggled: Tools.setAutoPaste(checked) } }
                    }
                    Card {
                        SettingRow { label: I18n.tr("Sunrise and sunset by location"); description: I18n.tr("Fill both to follow the sun. Empty uses the hours above") }
                        TextField {
                            Layout.fillWidth: true
                            placeholderText: I18n.tr("Latitude")
                            text: Config.styleCfg.nightLat || ""
                            color: "white"; font.family: Config.fontFamily
                            background: Rectangle { radius: 8; color: Qt.rgba(1, 1, 1, 0.06) }
                            onEditingFinished: { Config.setStyle("nightLat", text.trim()); Tools.applyNight() }
                        }
                        TextField {
                            Layout.fillWidth: true
                            placeholderText: I18n.tr("Longitude")
                            text: Config.styleCfg.nightLon || ""
                            color: "white"; font.family: Config.fontFamily
                            background: Rectangle { radius: 8; color: Qt.rgba(1, 1, 1, 0.06) }
                            onEditingFinished: { Config.setStyle("nightLon", text.trim()); Tools.applyNight() }
                        }
                    }
                    Card {
                        objectName: "privacy-dot"
                        SettingRow { label: I18n.tr("Privacy indicators"); description: I18n.tr("Shows a dot while the microphone, camera or screen sharing is in use"); SettingSwitch { checked: Config.styleCfg.privacy !== false; onToggled: Config.setStyle("privacy", checked) } }
                    }



                    Card {
                        SettingRow { label: I18n.tr("Keep awake"); SettingSwitch { checked: Tools.keepAwake; onToggled: Tools.setAwake(checked) } }
                    }

                    Card {
                        SettingRow { label: I18n.tr("Screenshot"); description: Tools.canShot ? "Freezes the screen, then drag to pick an area. Saved to ~/Pictures/Screenshots and copied" : "Needs grim and wl-clipboard (" + Tools.missing(["grim", "wl-copy"]).toLowerCase() + ")" }
                        RowLayout {
                            spacing: 10
                            ActionButton { label: I18n.tr("Region"); enabled: Tools.canShot; onClicked: Tools.shot(false) }
                            ActionButton { label: I18n.tr("Full screen"); enabled: Tools.canShot; bg: Config.s4; fg: "white"; onClicked: Tools.shot(true) }
                            ActionButton { label: I18n.tr("Read text (OCR)"); enabled: Tools.canOcr; bg: Config.s4; fg: "white"; onClicked: Tools.capture("ocr") }
                        }
                        Divider {}
                        SettingRow { label: Tools.recording ? "Recording  " + Tools.recText : "Screen recording"; description: Tools.canRec ? "Saved to ~/Videos/Recordings" : "Needs wf-recorder" }
                        RowLayout {
                            spacing: 10
                            ActionButton {
                                label: Tools.recording ? "Stop" : "Record region"
                                enabled: Tools.canRec || Tools.recording
                                bg: Tools.recording ? "#ff6b6b" : Config.accent
                                onClicked: Tools.record(false)
                            }
                            ActionButton {
                                visible: !Tools.recording
                                label: I18n.tr("Record screen")
                                enabled: Tools.canRec
                                bg: Config.s4
                                fg: "white"
                                onClicked: Tools.record(true)
                            }
                        }
                    }

                    Card {
                        SettingRow { label: I18n.tr("Clipboard history"); description: Tools.canClip ? "History of copied text and images" : "Needs cliphist and wl-clipboard (" + Tools.missing(["cliphist", "wl-copy", "wl-paste"]).toLowerCase() + ")" }
                        ActionButton { label: I18n.tr("Open"); enabled: Tools.canClip; onClicked: Tools.toggleClip() }
                        Divider {}
                        SettingRow { label: I18n.tr("Record clipboard"); description: I18n.tr("Runs wl-paste --watch cliphist store in the background"); SettingSwitch { checked: Tools.clipWatch; onToggled: Tools.setClipWatch(checked) } }
                        Divider {}
                        SettingRow { label: I18n.tr("Clipboard history limit"); description: I18n.tr("Entries kept. Applies after the shell restarts") }
                        SliderControl {
                            value: Config.clipMax; from: 50; to: 5000; unit: ""
                            onEdited: v => Config.clipMax = Math.round(v / 50) * 50
                        }
                    }

                    Card {
                        SettingRow { label: I18n.tr("Keybinds"); description: I18n.tr("qs ipc call tools clipboard | screenshot | screenshotFull | ocr | record | recordFull | night | awake  (add -c kryptonium if needed)") }
                    }
                    Card {
                        SettingRow { label: I18n.tr("Tux Sleep Reminder"); description: I18n.tr("Stay idle for 15 seconds"); SettingSwitch { checked: Config.styleCfg.tuxsleep !== false; onToggled: Config.setStyle("tuxsleep", checked) } }
                    }
                }

                FastfetchPage {

                    visible: activePage === "fastfetch"

                    Layout.fillWidth: true

                    Layout.leftMargin: root.pm

                    Layout.rightMargin: root.pm

                }

                ColumnLayout {
                    visible: activePage === "cursor"
                    id: pg_cursor
                    onVisibleChanged: if (visible) pgIn_cursor.restart()
                    NumberAnimation { id: pgIn_cursor; target: pg_cursor; property: "opacity"; from: 0; to: 1; duration: Config.ms(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects }
                    Layout.fillWidth: true
                    Layout.leftMargin: root.pm
                    Layout.rightMargin: root.pm
                    spacing: 14

                    Text { font.family: Config.fontFamily; text: I18n.tr("Cursor"); color: "white"; font.pixelSize: 20; font.bold: true }
                    Card {
                        Item {
                            id: curBox
                            objectName: "cursor-themes"
                            visible: false
                            property var themes: []
                            Process {
                                running: true
                                command: ["python3", Quickshell.env("HOME") + "/.config/quickshell/kryptonium/cursorprev.py"]
                                stdout: StdioCollector { onStreamFinished: curBox.themes = text.trim().split("\n").filter(x => x) }
                            }
                        }
                        SettingRow { label: I18n.tr("Cursor theme"); description: I18n.tr("Pick an installed cursor theme. Hyprland and Niri apply it right away, MangoWC after you log in again") }
                        Flow {
                            Layout.fillWidth: true
                            spacing: 8
                            Repeater {
                                model: curBox.themes
                                Rectangle {
                                    id: ct
                                    required property string modelData
                                    readonly property bool sel: (Config.styleCfg.cursor || "") === modelData
                                    width: 132
                                    height: 92
                                    radius: 12
                                    color: sel ? Qt.alpha(Config.accent, 0.18) : (ctMa.containsMouse ? "#2a2a32" : "#1c1c22")
                                    border.width: sel ? 2 : 1
                                    border.color: sel ? Config.accent : "#26262e"
                                    Behavior on color { ColorAnimation { duration: Config.ms(120) } }
                                    Row {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        y: 12
                                        spacing: 10
                                        Repeater {
                                            model: ["left_ptr", "pointer", "text"]
                                            Item {
                                                required property string modelData
                                                width: 32
                                                height: 32
                                                Image {
                                                    anchors.centerIn: parent
                                                    cache: false
                                                    source: "file://" + Quickshell.env("HOME") + "/.cache/kryptonium/cursors/" + ct.modelData + "-" + parent.modelData + ".png"
                                                }
                                            }
                                        }
                                    }
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        anchors.bottom: parent.bottom
                                        anchors.bottomMargin: 10
                                        width: parent.width - 12
                                        horizontalAlignment: Text.AlignHCenter
                                        elide: Text.ElideRight
                                        text: ct.modelData
                                        font.family: Config.fontFamily
                                        font.pixelSize: 12
                                        color: ct.sel ? Config.accent : "#c8c8d0"
                                    }
                                    MouseArea {
                                        id: ctMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onClicked: Config.setCursor(ct.modelData, Config.styleCfg.cursorSize || 24)
                                    }
                                }
                            }
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Cursor size") }
                        SliderControl {
                            value: Config.styleCfg.cursorSize || 24; from: 16; to: 64; unit: " px"
                            onEdited: v => Config.setCursor(Config.styleCfg.cursor || "", Math.round(v))
                        }
                    }
                    Card {
                        objectName: "cursor-help"
                        SettingRow { label: I18n.tr("How to use") }
                        Text {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            font.family: Config.fontFamily
                            font.pixelSize: 13
                            lineHeight: 1.2
                            color: "#c8c8d0"
                            text: I18n.tr("1. Click a theme tile. It applies right away to Hyprland and GTK apps.\n2. Drag the size slider to resize the pointer.\n3. Missing a theme? Install one below, then reopen this page.\nApps that are already open may need a restart to pick it up. On Niri and MangoWC the choice is written to the compositor config; MangoWC needs a re-login.")
                        }
                    }
                    Card {
                        SettingRow { label: I18n.tr("Basic cursor packages") }
                        Text {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            font.family: Config.fontFamily
                            font.pixelSize: 13
                            lineHeight: 1.2
                            color: "#c8c8d0"
                            text: "breeze-cursors  -  " + I18n.tr("Clean modern KDE look. Good default")
                        }
                        Text {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            font.family: Config.fontFamily
                            font.pixelSize: 13
                            lineHeight: 1.2
                            color: "#c8c8d0"
                            text: "oxygen-cursors  -  " + I18n.tr("Older KDE look with soft shadows")
                        }
                        Text {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            font.family: Config.fontFamily
                            font.pixelSize: 13
                            lineHeight: 1.2
                            color: "#c8c8d0"
                            text: "xcursor-premium  -  " + I18n.tr("Glossy Mac-like pointers")
                        }
                        Text {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            font.family: Config.fontFamily
                            font.pixelSize: 13
                            lineHeight: 1.2
                            color: "#c8c8d0"
                            text: "xcursor-vanilla-dmz  -  " + I18n.tr("Classic black and white")
                        }
                        Text {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            font.family: Config.fontFamily
                            font.pixelSize: 12
                            color: "#8a8a96"
                            text: I18n.tr("Package names vary by distro. Search your package manager for \"cursor\".")
                        }
                    }
                }

                ColumnLayout {
                    visible: activePage === "terminal"
                    id: pg_terminal
                    onVisibleChanged: if (visible) pgIn_terminal.restart()
                    NumberAnimation { id: pgIn_terminal; target: pg_terminal; property: "opacity"; from: 0; to: 1; duration: Config.ms(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects }
                    Layout.fillWidth: true
                    Layout.leftMargin: root.pm
                    Layout.rightMargin: root.pm
                    spacing: 14

                    Text { font.family: Config.fontFamily; text: I18n.tr("Terminal"); color: "white"; font.pixelSize: 20; font.bold: true }
                    Text {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        color: "#8a8a95"
                        font.pixelSize: 12
                        font.family: Config.fontFamily
                        text: I18n.tr("Writes to kitty and foot configs. Kitty updates instantly, foot needs a new window. Your original config is backed up once as .kryptonium-bak.")
                    }
                    Card {
                            SettingRow { label: I18n.tr("Opacity") }
                            SliderControl {
                                value: Effects.opacity; from: 30; to: 100; unit: "%"
                                onEdited: v => Effects.opacity = Math.round(v)
                            }
                        Divider {}
                            SettingRow { label: I18n.tr("Padding") }
                            SliderControl {
                                value: (Config.styleCfg.term || {}).pad !== undefined ? Config.styleCfg.term.pad : 12; from: 0; to: 40; unit: " px"
                                onEdited: v => Config.setTerm("pad", Math.round(v))
                            }
                        Divider {}
                            SettingRow { label: I18n.tr("Font size") }
                            SliderControl {
                                value: (Config.styleCfg.term || {}).size !== undefined ? Config.styleCfg.term.size : 11; from: 8; to: 22; unit: " pt"
                                onEdited: v => Config.setTerm("size", Math.round(v))
                            }
                        Divider {}
                        SettingRow { label: I18n.tr("Cursor shape") }
                        ChipGrid {
                            Layout.fillWidth: true
                            optionsAreObjects: false
                            options: ["beam", "block", "underline"]
                            value: (Config.styleCfg.term || {}).cursor || ""
                            onEdited: v => Config.setTerm("cursor", v)
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Cursor trail"); description: I18n.tr("A short glowing trail behind the cursor. Kitty only"); SettingSwitch { checked: !!(Config.styleCfg.term || {}).trail; onToggled: Config.setTerm("trail", checked) } }
                    }
                    Card {
                        SettingRow { label: I18n.tr("Glass look"); description: I18n.tr("Soft transparent terminal with wide padding and a glowing cursor trail") }
                        ActionButton { label: I18n.tr("Apply glass look"); onClicked: Config.applyGlassTerm() }
                        Divider {}
                        SettingRow { label: I18n.tr("Rounded glass frame"); description: I18n.tr("Rounds window corners and adds a thin border and blur. Hyprland only"); SettingSwitch { checked: !!Config.styleCfg.hyprGlass; onToggled: Config.setHyprGlass(checked) } }
                    }
                    Card {
                        SettingRow { label: I18n.tr("Prompt style"); description: I18n.tr("Writes a clean two line starship prompt in your accent color. Needs starship installed and enabled in your shell. Your old starship.toml is backed up") }
                        ActionButton { label: I18n.tr("Apply prompt"); onClicked: Config.applyPrompt() }
                    }
                }

                ColumnLayout {
                    visible: activePage === "keybinds"
                    id: pg_keybinds
                    onVisibleChanged: if (visible) pgIn_keybinds.restart()
                    NumberAnimation { id: pgIn_keybinds; target: pg_keybinds; property: "opacity"; from: 0; to: 1; duration: Config.ms(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects }
                    Layout.fillWidth: true
                    Layout.leftMargin: root.pm
                    Layout.rightMargin: root.pm
                    spacing: 14

                    Text { font.family: Config.fontFamily; text: I18n.tr("Keybinds"); color: "white"; font.pixelSize: 20; font.bold: true }
                    Text {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        color: "#8a8a95"
                        font.pixelSize: 12
                        font.family: Config.fontFamily
                        text: I18n.tr("Type a combo like Super+D. Leave empty to skip. Remove the same bind from your compositor config first, or it fires twice")
                    }
                    Card {
                        Repeater {
                            model: Keybinds.actions
                            delegate: RowLayout {
                                id: kbRow
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: 12
                                Text { text: I18n.tr(kbRow.modelData.label); color: "white"; font.family: Config.fontFamily; font.pixelSize: 13; Layout.fillWidth: true; elide: Text.ElideRight }
                                TextField {
                                    Layout.preferredWidth: 200
                                    placeholderText: "Super+D"
                                    text: Keybinds.keys[kbRow.modelData.id] || ""
                                    color: "white"; font.family: Config.fontFamily
                                    background: Rectangle { radius: 8; color: Qt.rgba(1, 1, 1, 0.06) }
                                    onTextEdited: Keybinds.setKey(kbRow.modelData.id, text)
                                }
                            }
                        }
                    }
                    RowLayout {
                        spacing: 12
                        ActionButton { label: I18n.tr("Apply"); onClicked: Keybinds.apply() }
                        Text {
                            font.family: Config.fontFamily
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            text: Keybinds.status
                            color: "#8a8a95"
                            font.pixelSize: 12
                        }
                    }
                }

                ColumnLayout {
                    visible: activePage === "presets"
                    id: pg_presets
                    onVisibleChanged: if (visible) { pgIn_presets.restart(); Presets.reload() }
                    NumberAnimation { id: pgIn_presets; target: pg_presets; property: "opacity"; from: 0; to: 1; duration: Config.ms(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects }
                    Layout.fillWidth: true
                    Layout.leftMargin: root.pm
                    Layout.rightMargin: root.pm
                    spacing: 14

                    Text { font.family: Config.fontFamily; text: I18n.tr("Presets"); color: "white"; font.pixelSize: 20; font.bold: true }
                    Text {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        color: "#8a8a95"
                        font.pixelSize: 12
                        font.family: Config.fontFamily
                        text: I18n.tr("Click a preset to switch the whole look. Save your own from the current setup")
                    }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 12
                        Repeater {
                            model: Presets.items
                            delegate: Rectangle {
                                id: pc
                                required property var modelData
                                width: 224
                                height: 196
                                radius: Config.rLg
                                color: pcMa.containsMouse ? Config.s3 : Config.s2
                                border.width: 1
                                border.color: pcMa.containsMouse ? Qt.alpha(Config.accent, 0.5) : Config.s3
                                Behavior on color { ColorAnimation { duration: Config.ms(140) } }
                                scale: pcMa.pressed ? 0.98 : 1
                                Behavior on scale { SpringAnim { token: "spatialFast" } }
                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    spacing: 6
                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 108
                                        radius: Config.rMd
                                        color: Config.s1
                                        clip: true
                                        Image {
                                            id: pcImg
                                            anchors.fill: parent
                                            source: "file://" + pc.modelData.thumb
                                            fillMode: Image.PreserveAspectCrop
                                            asynchronous: true
                                            cache: false
                                        }
                                        Text { visible: pcImg.status !== Image.Ready; anchors.centerIn: parent; text: String(pc.modelData.name || "?")[0]; color: Config.accent; font.family: Config.fontFamily; font.pixelSize: 34; font.bold: true }
                                    }
                                    Text { text: I18n.tr(pc.modelData.name || ""); color: "white"; font.family: Config.fontFamily; font.pixelSize: 14; font.bold: true; Layout.fillWidth: true; elide: Text.ElideRight }
                                    Text { text: I18n.tr(pc.modelData.note || ""); color: "#8a8a95"; font.family: Config.fontFamily; font.pixelSize: 11; Layout.fillWidth: true; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight }
                                }
                                StateLayer { id: pcMa; tint: "white"; onClicked: Presets.apply(pc.modelData) }
                                Rectangle {
                                    visible: pc.modelData.user === true
                                    anchors.top: parent.top; anchors.right: parent.right; anchors.margins: 14
                                    width: 24; height: 24; radius: 12
                                    color: delMa.containsMouse ? Qt.rgba(0.9, 0.3, 0.3, 0.9) : Qt.rgba(0, 0, 0, 0.55)
                                    Text { anchors.centerIn: parent; text: "\u2715"; color: "white"; font.pixelSize: 11 }
                                    MouseArea { id: delMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Presets.remove(pc.modelData) }
                                }
                            }
                        }
                    }
                    ActionButton { label: I18n.tr("Import preset"); onClicked: Presets.importPreset() }
                    Card {
                        SettingRow { label: I18n.tr("Save current setup"); description: I18n.tr("Settings closes for a second to take the thumbnail") }
                        TextField {
                            id: presetName
                            Layout.fillWidth: true
                            placeholderText: I18n.tr("Preset name")
                            color: "white"; font.family: Config.fontFamily
                            background: Rectangle { radius: 8; color: Qt.rgba(1, 1, 1, 0.06) }
                        }
                        TextField {
                            id: presetNote
                            Layout.fillWidth: true
                            placeholderText: I18n.tr("Note (optional)")
                            color: "white"; font.family: Config.fontFamily
                            background: Rectangle { radius: 8; color: Qt.rgba(1, 1, 1, 0.06) }
                        }
                        RowLayout {
                            spacing: 12
                            ActionButton { label: I18n.tr("Save"); bg: Config.accent; fg: Config.s1; onClicked: { Presets.save(presetName.text, presetNote.text); presetName.text = ""; presetNote.text = "" } }
                            Text { text: Presets.status; color: "#8a8a95"; font.family: Config.fontFamily; font.pixelSize: 12 }
                        }
                    }
                }

                ColumnLayout {
                    visible: activePage === "corners"
                    id: pg_corners
                    onVisibleChanged: if (visible) pgIn_corners.restart()
                    NumberAnimation { id: pgIn_corners; target: pg_corners; property: "opacity"; from: 0; to: 1; duration: Config.ms(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects }
                    Layout.fillWidth: true
                    Layout.leftMargin: root.pm
                    Layout.rightMargin: root.pm
                    spacing: 14

                    Text { font.family: Config.fontFamily; text: I18n.tr("Hot corners"); color: "white"; font.pixelSize: 20; font.bold: true }
                    Text {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        color: "#8a8a95"
                        font.pixelSize: 12
                        font.family: Config.fontFamily
                        text: I18n.tr("Rest the pointer in a corner to run an action")
                    }
                    Card {
                        SettingRow { label: I18n.tr("Top left") }
                        ChipGrid {
                            Layout.fillWidth: true
                            options: [ { label: I18n.tr("None"), value: "none" }, { label: I18n.tr("Launcher"), value: "launcher" }, { label: I18n.tr("Control panel"), value: "controlpanel" }, { label: I18n.tr("Settings"), value: "settings" }, { label: I18n.tr("Lock"), value: "lock" }, { label: I18n.tr("Wallpapers"), value: "wallpaper" }, { label: I18n.tr("Window switcher"), value: "switcher" } ]
                            optionsAreObjects: true
                            value: (Config.styleCfg.corners || {}).tl || "none"
                            onEdited: v => Config.setStyle("corners", Object.assign({}, Config.styleCfg.corners || {}, { tl: v }))
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Top right") }
                        ChipGrid {
                            Layout.fillWidth: true
                            options: [ { label: I18n.tr("None"), value: "none" }, { label: I18n.tr("Launcher"), value: "launcher" }, { label: I18n.tr("Control panel"), value: "controlpanel" }, { label: I18n.tr("Settings"), value: "settings" }, { label: I18n.tr("Lock"), value: "lock" }, { label: I18n.tr("Wallpapers"), value: "wallpaper" }, { label: I18n.tr("Window switcher"), value: "switcher" } ]
                            optionsAreObjects: true
                            value: (Config.styleCfg.corners || {}).tr || "none"
                            onEdited: v => Config.setStyle("corners", Object.assign({}, Config.styleCfg.corners || {}, { tr: v }))
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Bottom left") }
                        ChipGrid {
                            Layout.fillWidth: true
                            options: [ { label: I18n.tr("None"), value: "none" }, { label: I18n.tr("Launcher"), value: "launcher" }, { label: I18n.tr("Control panel"), value: "controlpanel" }, { label: I18n.tr("Settings"), value: "settings" }, { label: I18n.tr("Lock"), value: "lock" }, { label: I18n.tr("Wallpapers"), value: "wallpaper" }, { label: I18n.tr("Window switcher"), value: "switcher" } ]
                            optionsAreObjects: true
                            value: (Config.styleCfg.corners || {}).bl || "none"
                            onEdited: v => Config.setStyle("corners", Object.assign({}, Config.styleCfg.corners || {}, { bl: v }))
                        }
                        Divider {}
                        SettingRow { label: I18n.tr("Bottom right") }
                        ChipGrid {
                            Layout.fillWidth: true
                            options: [ { label: I18n.tr("None"), value: "none" }, { label: I18n.tr("Launcher"), value: "launcher" }, { label: I18n.tr("Control panel"), value: "controlpanel" }, { label: I18n.tr("Settings"), value: "settings" }, { label: I18n.tr("Lock"), value: "lock" }, { label: I18n.tr("Wallpapers"), value: "wallpaper" }, { label: I18n.tr("Window switcher"), value: "switcher" } ]
                            optionsAreObjects: true
                            value: (Config.styleCfg.corners || {}).br || "none"
                            onEdited: v => Config.setStyle("corners", Object.assign({}, Config.styleCfg.corners || {}, { br: v }))
                        }
                    }
                    Card {
                        SettingRow { label: I18n.tr("Window switcher"); description: I18n.tr("Bind Alt+Tab in your compositor to this command") }
                        Text {
                            Layout.fillWidth: true
                            wrapMode: Text.WrapAnywhere
                            color: "white"
                            font.pixelSize: 12
                            font.family: "monospace"
                            text: "qs -c kryptonium ipc call switcher next"
                        }
                    }
                }

                ColumnLayout {
                    visible: activePage === "about"
                    id: pg_about
                    onVisibleChanged: if (visible) pgIn_about.restart()
                    NumberAnimation { id: pgIn_about; target: pg_about; property: "opacity"; from: 0; to: 1; duration: Config.ms(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects }
                    Layout.fillWidth: true
                    Layout.leftMargin: root.pm
                    Layout.rightMargin: root.pm
                    spacing: 14

                    Text { font.family: Config.fontFamily; text: I18n.tr("About"); color: "white"; font.pixelSize: 20; font.bold: true }
                    Card {
                        objectName: "settings-backup"
                        SettingRow { label: I18n.tr("Back up settings"); description: I18n.tr("Saves your shell settings as a file in Downloads") }
                        ActionButton { label: I18n.tr("Export"); onClicked: Quickshell.execDetached(["sh", "-c", 'mkdir -p "$HOME/Downloads"; f="$HOME/Downloads/kryptonium-backup-$(date +%F_%H-%M-%S).tar.gz"; tar -czf "$f" -C "$HOME" .config/kryptonium .local/state/kryptonium 2>/dev/null; notify-send "$1" "$f"', "sh", I18n.tr("Backup saved")]) }
                        Divider {}
                        SettingRow { label: I18n.tr("Restore settings"); description: I18n.tr("Restores the newest backup from Downloads, then restart the shell") }
                        ActionButton { label: I18n.tr("Import"); onClicked: Quickshell.execDetached(["sh", "-c", 'f=$(ls -t "$HOME"/Downloads/kryptonium-backup-*.tar.gz 2>/dev/null | head -1); if [ -n "$f" ] && tar -xzf "$f" -C "$HOME"; then notify-send "$1" "$f"; else notify-send "$2"; fi', "sh", I18n.tr("Backup restored. Restart the shell"), I18n.tr("No backup found in Downloads")]) }
                    }

                    Card {
                        SettingRow { label: I18n.tr("Language") }
                        Flow {
                            Layout.fillWidth: true
                            spacing: 8
                            Repeater {
                                model: [{ c: "en", n: "English" }, { c: "zh", n: "中文" }, { c: "vi", n: "Tiếng Việt" }, { c: "ru", n: "Русский" }, { c: "es", n: "Español" }, { c: "ja", n: "日本語" }]
                                Rectangle {
                                    DepthSheen {}
                                    id: lgChip
                                    required property var modelData
                                    width: lgText.implicitWidth + 28
                                    height: 34
                                    radius: Config.rMd
                                    color: Config.lang === modelData.c ? Qt.alpha(Config.accent, 0.22) : (lgMa.containsMouse ? Config.s3 : Config.s2)
                                    border.width: Config.lang === modelData.c ? 1 : 0
                                    border.color: Config.accent
                                    scale: lgMa.pressed ? 0.94 : 1
                                    Behavior on scale { SpringAnim { token: "spatialFast" } }
                                    Text { id: lgText; anchors.centerIn: parent; text: lgChip.modelData.n; color: "white"; font.family: Config.fontFamily; font.pixelSize: 13 }
                                    MouseArea { id: lgMa; anchors.fill: parent; hoverEnabled: true; onClicked: Config.setLang(lgChip.modelData.c) }
                                }
                            }
                        }
                    }

                    Card {
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            IconImage {
                                Layout.alignment: Qt.AlignHCenter
                                implicitSize: 96
                                visible: root.logoSource !== ""
                                source: root.logoSource
                            }
                            Rectangle {
                                DepthSheen {}
                                Layout.alignment: Qt.AlignHCenter
                                Layout.preferredWidth: 96
                                Layout.preferredHeight: 96
                                visible: root.logoSource === ""
                                radius: 16
                                color: Config.s2
                                border.width: 1
                                border.color: Config.accent
                                ColumnLayout {
                                    anchors.centerIn: parent
                                    spacing: 0
                                    Text { font.family: Config.fontFamily; text: "36"; color: "#8a8a95"; font.pixelSize: 11; Layout.alignment: Qt.AlignHCenter }
                                    Text { font.family: Config.fontFamily; text: "Kr"; color: Config.accent; font.pixelSize: 34; font.bold: true; Layout.alignment: Qt.AlignHCenter }
                                }
                            }
                            Text {
                                font.family: Config.fontFamily
                                text: root.distroName
                                color: "white"; font.pixelSize: 20; font.bold: true
                                Layout.alignment: Qt.AlignHCenter
                            }
                            Text {
                                font.family: Config.fontFamily
                                text: I18n.tr("Kryptonium shell")
                                color: "#8a8a95"; font.pixelSize: 12
                                Layout.alignment: Qt.AlignHCenter
                            }
                        }

                        Divider {}
                        Text { font.family: Config.fontFamily; text: I18n.tr("Software"); color: "white"; font.pixelSize: 14; font.bold: true }
                        InfoRow { label: I18n.tr("Kernel"); value: root.kernelVersion }
                        InfoRow { label: I18n.tr("Compositor"); value: compInfo.result }
                        InfoRow { label: I18n.tr("Graphics platform"); value: Quickshell.env("XDG_SESSION_TYPE") || "Unknown" }

                        Divider {}
                        Text { font.family: Config.fontFamily; text: I18n.tr("Hardware"); color: "white"; font.pixelSize: 14; font.bold: true }
                        InfoRow { label: I18n.tr("Processor"); value: cpuInfo.result }
                        InfoRow { label: I18n.tr("Memory"); value: memInfo.result }
                        InfoRow { label: I18n.tr("Graphics"); value: gpuInfo.result }
                            }
                        }
                    }
                }

        }

        Rectangle {
            visible: root.term
            Layout.fillWidth: true
            Layout.preferredHeight: 26
            color: Config.s1

            Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: Config.s3 }
            RowLayout {
                anchors.fill: parent
                spacing: 0
                Rectangle {
                    Layout.fillHeight: true
                    implicitWidth: modeText.implicitWidth + 20
                    color: Config.accent
                    Text { id: modeText; anchors.centerIn: parent; text: I18n.tr("SETTINGS"); color: Config.s0; font.family: Config.fontFamily; font.pixelSize: 12; font.bold: true }
                }
                Rectangle {
                    Layout.fillHeight: true
                    implicitWidth: pgText.implicitWidth + 20
                    color: Config.s3
                    Text { id: pgText; anchors.centerIn: parent; text: root.activePage; color: "white"; font.family: Config.fontFamily; font.pixelSize: 12 }
                }
                Text { Layout.leftMargin: 12; text: I18n.tr("Alt+1..0 switch page"); color: "#6a6a75"; font.family: Config.fontFamily; font.pixelSize: 12 }
                Item { Layout.fillWidth: true }
                Text { text: root.kernelVersion; color: "#6a6a75"; font.family: Config.fontFamily; font.pixelSize: 12; Layout.rightMargin: 12 }
                Rectangle {
                    Layout.fillHeight: true
                    implicitWidth: lyText.implicitWidth + 20
                    color: lyMa.containsMouse ? Config.s5 : Config.s3
                    Text { id: lyText; anchors.centerIn: parent; text: "\u21BB layout:" + root.sl; color: "white"; font.family: Config.fontFamily; font.pixelSize: 12 }
                    MouseArea { id: lyMa; anchors.fill: parent; hoverEnabled: true; onClicked: root.cycleLayout() }
                }
            }
        }
    }
}
