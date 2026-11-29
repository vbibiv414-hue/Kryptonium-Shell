import QtQuick
import Quickshell
import Quickshell.Wayland
import QtQml

Item {
    id: root

    Component { id: clockComp; WClock {} }
    Component { id: cpuComp; WStat { label: I18n.tr("CPU"); kind: "penta"; value: SysStats.cpu } }
    Component { id: ramComp; WStat { label: I18n.tr("RAM"); kind: "arch"; fillLevel: true; value: SysStats.ram } }
    Component { id: diskComp; WStat { label: I18n.tr("Disk"); kind: "cloud"; fillLevel: true; value: SysStats.disk } }
    Component { id: tempComp; WStat { label: I18n.tr("Temp"); slot: "temp"; kind: "cloud"; fillLevel: true; value: SysStats.temp } }
    Component {
        id: labelComp
        Item {
            WShape { anchors.fill: parent; kind: "pill"; slot: "label"; color: Config.s3 }
            Text {
                anchors.centerIn: parent
                width: parent.width - 24
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: Config.styleCfg.deskLabel || I18n.tr("Set the text in Settings")
                color: "white"
                font.family: Config.fontFamily
                font.pixelSize: 20
                font.bold: true
            }
        }
    }
    Component {
        id: btnComp
        Item {
            WShape { anchors.fill: parent; kind: "pill"; slot: "button"; color: bma.containsMouse ? Config.s5 : Config.s3 }
            Text { anchors.centerIn: parent; text: "\uf120"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 28; color: Config.accent }
            MouseArea { id: bma; anchors.fill: parent; hoverEnabled: true; onClicked: ScriptWidget.runClick() }
        }
    }
    Component { id: mediaComp; WMedia {} }
    Component { id: weatherComp; WWeather {} }
    Component { id: cavaComp; WCava {} }
    Component { id: dclockComp; WDigital {} }
    Component { id: fetchComp; WFetch {} }
    Component { id: cpuCookieComp; WStat { label: I18n.tr("CPU"); slot: "cpu"; kind: "cookie"; fillLevel: true; value: SysStats.cpu } }
    Component { id: ramCloudComp; WStat { label: I18n.tr("RAM"); slot: "ram"; kind: "cloud"; fillLevel: true; value: SysStats.ram } }
    Component { id: calendarComp; WExtra { kind: "calendar" } }
    Component { id: batteryComp; WExtra { kind: "battery" } }
    Component { id: volumeComp; WExtra { kind: "volume" } }
    Component { id: netComp; WExtra { kind: "net" } }

    readonly property var defaultSize: ({
        w_clock: [190, 190], w_cpu: [110, 110], w_temp: [120, 110], w_label: [200, 90], w_button: [90, 90], w_ram: [120, 150], w_disk: [120, 110],
        w_media: [400, 170], w_weather: [190, 190], w_cava: [0, 130],
        w_cpu_cookie: [130, 130], w_ram_cloud: [130, 120], w_calendar: [150, 150],
        w_battery: [80, 170], w_volume: [80, 170], w_net: [220, 90], w_dclock: [230, 100], w_fetch: [330, 200]
    })
    readonly property var galleryItems: [
        { type: "w_clock", label: I18n.tr("Clock") }, { type: "w_cpu", label: I18n.tr("CPU") }, { type: "w_temp", label: "Temp" }, { type: "w_label", label: "Label" }, { type: "w_button", label: "Button" }, { type: "w_ram", label: I18n.tr("RAM") },
        { type: "w_disk", label: I18n.tr("Disk") }, { type: "w_media", label: I18n.tr("Media") }, { type: "w_weather", label: I18n.tr("Weather") },
        { type: "w_cava", label: I18n.tr("Visualizer") },
        { type: "w_cpu_cookie", label: I18n.tr("CPU cookie") }, { type: "w_ram_cloud", label: I18n.tr("RAM cloud") },
        { type: "w_calendar", label: I18n.tr("Calendar") }, { type: "w_battery", label: I18n.tr("Battery") },
        { type: "w_volume", label: I18n.tr("Volume") }, { type: "w_net", label: I18n.tr("Network") }, { type: "w_dclock", label: "Digital clock" }, { type: "w_fetch", label: "System info" }
    ]
    function bentoLayout() {
        const mk = (type, x, y, w, h) => ({ id: Date.now() + Math.random(), type: type, x: x, y: y, width: w, height: h })
        const x0 = 48, y0 = 64, g = 8
        return [
            mk("w_dclock", x0, y0, 230, 100),
            mk("w_weather", x0 + 230 + g, y0, 100, 100),
            mk("w_fetch", x0, y0 + 100 + g, 338, 200),
            mk("w_cava", x0 + 338 + g, y0, 330, 150),
            mk("w_media", x0 + 338 + g, y0 + 150 + g, 330, 150),
            mk("w_cpu", x0, y0 + 308 + g, 110, 110),
            mk("w_ram", x0 + 110 + g, y0 + 308 + g, 110, 110),
            mk("w_disk", x0 + 220 + g * 2, y0 + 308 + g, 118, 110)
        ]
    }
    function defaultLayout(sw, sh) {
        const mk = (type, x, y, w, h) => ({ id: Date.now() + Math.random(), type: type, x: x, y: y, width: w, height: h })
        return [
            mk("w_cava", 0, sh - 130, sw, 130),
            mk("w_clock", sw - 190 - 40, 50, 190, 190),
            mk("w_cpu", 40, sh - 130 - 20 - 170 - 110 - 14, 110, 110),
            mk("w_ram", 40 + 110 + 14, sh - 130 - 20 - 170 - 150 - 14, 120, 150),
            mk("w_disk", 40 + 110 + 14 + 120 + 14, sh - 130 - 20 - 170 - 110 - 14, 120, 110),
            mk("w_media", 40, sh - 130 - 20 - 170, 400, 170),
            mk("w_weather", 40 + 400 + 20, sh - 130 - 20 - 190, 190, 190)
        ]
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: canvasWin
            required property var modelData
            screen: modelData
            WlrLayershell.layer: WlrLayer.Bottom
            exclusiveZone: -1
            anchors.top: true
            anchors.bottom: true
            anchors.left: true
            anchors.right: true
            color: "transparent"
            visible: screenWidgets.length > 0 || Config.desktopEditMode
            mask: Region {
                item: Config.desktopEditMode ? fullMask : emptyMask
                regions: clickRegions.instances
            }
            Variants {
                id: clickRegions
                model: Config.desktopEditMode ? [] : canvasWin.screenWidgets.filter(w => w.type === "w_media")
                Region {
                    required property var modelData
                    x: modelData.x; y: modelData.y; width: modelData.width; height: modelData.height
                }
            }
            Item { id: emptyMask; width: 0; height: 0 }
            Item { id: fullMask; anchors.fill: parent }

            readonly property string screenKey: modelData.name
            readonly property var screenWidgets: Config.desktopWidgets[screenKey] ?? []

            function saveWidgets(arr) {
                const all = JSON.parse(JSON.stringify(Config.desktopWidgets))
                all[screenKey] = arr
                Config.desktopWidgets = all
            }
            function updateWidget(id, patch) {
                const arr = JSON.parse(JSON.stringify(canvasWin.screenWidgets))
                const idx = arr.findIndex(w => w.id === id)
                if (idx >= 0) {
                    Object.assign(arr[idx], patch)
                    saveWidgets(arr)
                }
            }
            function applyBento() { saveWidgets(root.bentoLayout()) }
            Connections {
                target: Config
                function onDesktopPresetTickChanged() { if (Config.desktopPresetName === "bento") canvasWin.applyBento() }
            }
            function resetLayout() { saveWidgets(root.defaultLayout(canvasWin.width > 0 ? canvasWin.width : modelData.width, canvasWin.height > 0 ? canvasWin.height : modelData.height)) }
            Timer {
                interval: 1500; running: true
                onTriggered: {
                    const cur = Config.desktopWidgets[canvasWin.screenKey]
                    if (cur === undefined) canvasWin.saveWidgets([])
                    else if (cur.some(w => String(w.type).indexOf("w_") !== 0)) canvasWin.resetLayout()
                }
            }
            function removeWidget(id) {
                saveWidgets(canvasWin.screenWidgets.filter(w => w.id !== id))
            }
            function addWidget(type) {
                const arr = JSON.parse(JSON.stringify(canvasWin.screenWidgets))
                const sz = root.defaultSize[type] || [200, 130]
                const full = sz[0] === 0
                arr.push({
                    id: Date.now() + Math.random(),
                    type: type,
                    x: full ? 0 : 80 + arr.length * 24,
                    y: full ? canvasWin.height - sz[1] : 80 + arr.length * 24,
                    width: full ? canvasWin.width : sz[0],
                    height: sz[1]
                })
                saveWidgets(arr)
            }

            Repeater {
                model: canvasWin.screenWidgets

                delegate: Rectangle {
                    id: widgetFrame
                    required property var modelData
                    x: modelData.x
                    y: modelData.y
                    width: modelData.width
                    height: modelData.height
                    radius: 20
                    color: "transparent"
                    border.width: Config.desktopEditMode ? 2 : 0
                    border.color: Config.accent
                    property real rotLive: modelData.rot ?? 0
                    rotation: rotLive
                    transformOrigin: Item.Center

                    Loader {
                        anchors.fill: parent
                        sourceComponent: {
                            switch (widgetFrame.modelData.type) {
                                case "w_clock": return clockComp
                                case "w_cpu": return cpuComp
                                case "w_temp": return tempComp
                                case "w_label": return labelComp
                                case "w_button": return btnComp
                                case "w_ram": return ramComp
                                case "w_disk": return diskComp
                                case "w_media": return mediaComp
                                case "w_weather": return weatherComp
                                case "w_cava": return cavaComp
                                case "w_cpu_cookie": return cpuCookieComp
                                case "w_ram_cloud": return ramCloudComp
                                case "w_calendar": return calendarComp
                                case "w_battery": return batteryComp
                                case "w_volume": return volumeComp
                                case "w_net": return netComp
                                case "w_dclock": return dclockComp
                                case "w_fetch": return fetchComp
                            }
                            return null
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: Config.desktopEditMode
                        drag.target: widgetFrame
                        drag.axis: Drag.XAndYAxis
                        drag.minimumX: 0
                        drag.minimumY: 0
                        onReleased: {
                            canvasWin.updateWidget(widgetFrame.modelData.id, { x: widgetFrame.x, y: widgetFrame.y })
                        }
                        onDoubleClicked: canvasWin.updateWidget(widgetFrame.modelData.id, { rot: 0 })
                    }

                    Loader {
                        anchors.fill: parent
                        active: Config.desktopEditMode
                        sourceComponent: Component { Item {
                        anchors.fill: parent
                    Rectangle {
                        visible: Config.desktopEditMode
                        x: parent.width / 2 - 1; y: -30
                        width: 2; height: 30
                        color: Config.accent
                    }
                    Rectangle {
                        visible: Config.desktopEditMode
                        x: parent.width / 2 - 14; y: -44
                        width: 28; height: 28; radius: 14
                        color: rotMa.pressed ? "white" : Config.accent
                        Text { anchors.centerIn: parent; text: "\uf01e"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13; color: Config.s2 }
                        MouseArea {
                            id: rotMa
                            anchors.fill: parent
                            cursorShape: Qt.ClosedHandCursor
                            onPositionChanged: mouse => {
                                if (!pressed) return
                                const p = mapToItem(null, mouse.x, mouse.y)
                                const c = widgetFrame.mapToItem(null, widgetFrame.width / 2, widgetFrame.height / 2)
                                let a = Math.atan2(p.y - c.y, p.x - c.x) * 180 / Math.PI + 90
                                if (a > 180) a -= 360
                                const snap = Math.round(a / 15) * 15
                                if (Math.abs(a - snap) < 4) a = snap
                                widgetFrame.rotLive = a
                            }
                            onReleased: canvasWin.updateWidget(widgetFrame.modelData.id, { rot: Math.round(widgetFrame.rotLive * 10) / 10 })
                        }
                    }

                    Rectangle {
                        visible: Config.desktopEditMode
                        width: 20; height: 20; radius: 10
                        color: "#f7768e"
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: 4
                        Text { anchors.centerIn: parent; text: "\u2715"; color: "white"; font.pixelSize: 10 }
                        MouseArea { anchors.fill: parent; onClicked: canvasWin.removeWidget(widgetFrame.modelData.id) }
                    }

                    Rectangle {
                        visible: Config.desktopEditMode
                        width: 16; height: 16; radius: 4
                        color: Config.accent
                        anchors.bottom: parent.bottom
                        anchors.right: parent.right
                        anchors.margins: 4
                        MouseArea {
                            anchors.fill: parent
                            property real startMouseX: 0
                            property real startMouseY: 0
                            property real startW: 0
                            property real startH: 0
                            onPressed: (mouse) => {
                                const p = mapToItem(widgetFrame, mouse.x, mouse.y)
                                startMouseX = p.x
                                startMouseY = p.y
                                startW = widgetFrame.width
                                startH = widgetFrame.height
                            }
                            onPositionChanged: (mouse) => {
                                if (!pressed) return
                                const p = mapToItem(widgetFrame, mouse.x, mouse.y)
                                widgetFrame.width = Math.max(120, startW + (p.x - startMouseX))
                                widgetFrame.height = Math.max(80, startH + (p.y - startMouseY))
                            }
                            onReleased: {
                                canvasWin.updateWidget(widgetFrame.modelData.id, { width: widgetFrame.width, height: widgetFrame.height })
                            }
                        }
                    }
                    } } }
                }
            }

            Loader {
                anchors.fill: parent
                active: Config.desktopEditMode
                sourceComponent: Component { Item {
                anchors.fill: parent
            Rectangle {
                DepthSheen {}
                visible: Config.desktopEditMode
                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.topMargin: 30
                width: Math.min(parent.width - 80, 1100)
                implicitHeight: galleryRow.implicitHeight + 18
                radius: 16
                color: Config.s2
                border.width: 1
                border.color: Config.s3

                Flow {
                    id: galleryRow
                    x: 12; y: 9
                    width: parent.width - 24
                    spacing: 8

                    Repeater {
                        model: root.galleryItems
                        Rectangle {
                            required property var modelData
                            implicitWidth: galleryLabel.implicitWidth + 20
                            implicitHeight: 34
                            radius: 10
                            color: galleryMa.containsMouse ? Config.s4 : Config.s3
                            Text {
                                font.family: Config.fontFamily
                                id: galleryLabel
                                anchors.centerIn: parent
                                text: "+ " + parent.modelData.label
                                color: "#c8c8d0"
                                font.pixelSize: 13
                            }
                            MouseArea {
                                id: galleryMa
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: canvasWin.addWidget(parent.modelData.type)
                            }
                        }
                    }

                    Rectangle {
                        implicitWidth: resetLabel.implicitWidth + 20
                        implicitHeight: 34
                        radius: 10
                        color: Config.s3
                        Text { font.family: Config.fontFamily; id: resetLabel; anchors.centerIn: parent; text: I18n.tr("Reset layout"); color: "#c8c8d0"; font.pixelSize: 13 }
                        MouseArea { anchors.fill: parent; onClicked: canvasWin.resetLayout() }
                    }

                    Rectangle {
                        implicitWidth: doneLabel.implicitWidth + 20
                        implicitHeight: 34
                        radius: 10
                        color: Config.accent
                        Text { font.family: Config.fontFamily; id: doneLabel; anchors.centerIn: parent; text: I18n.tr("Done"); color: Config.s2; font.pixelSize: 13; font.bold: true }
                        MouseArea { anchors.fill: parent; onClicked: Config.desktopEditMode = false }
                    }
                }
            }
            } } }
        }
    }
}
