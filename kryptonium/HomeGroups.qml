import QtQuick
import Quickshell
import QtQuick.Layouts

ColumnLayout {
    id: hg
    property var win
    spacing: 18

    function summary(p) {
        switch (p) {
        case "home": return I18n.tr("Style overview")
        case "appearance": return Config.fontFamily + "  ·  " + (Config.useWallpaperColors ? I18n.tr("wallpaper colors") : I18n.tr("manual accent")) + "  ·  " + I18n.tr("motion") + " " + Config.styleCfg.speed + "%"
        case "motion": return (Config.styleCfg.motion === "standard" ? I18n.tr("Standard") : I18n.tr("Expressive")) + "  ·  " + I18n.tr("speed") + " " + Config.styleCfg.speed + "%  ·  " + I18n.tr("bounce") + " " + Config.styleCfg.bounce + "%"
        case "components": return (Config.styleCfg.wavy ? I18n.tr("Wavy progress") : I18n.tr("Flat progress")) + "  ·  " + I18n.tr("sliders") + " " + Config.styleCfg.sliderK + "%"
        case "wallpaper": return Wallpaper.path === "" ? I18n.tr("Default wallpaper") : Wallpaper.path.split("/").pop()
        case "templates": return I18n.tr("Presets and app themes")
        case "bar": return Config.barPosition + "  ·  " + Config.barHeight + " px"
        case "widgets": return Object.keys(Config.barWidgets).filter(k => Config.barWidgets[k]).length + " " + I18n.tr("on the bar")
        case "dock": return Config.dockEnabled ? Config.dockPosition + "  ·  " + Config.dockIconSize + " px " + I18n.tr("icons") : I18n.tr("Off")
        case "layout": return Config.controlLayout + " " + I18n.tr("control panel")
        case "display": return Quickshell.screens.length + " " + I18n.tr(Quickshell.screens.length === 1 ? "screen" : "screens")
        case "lock": return I18n.tr("Lock screen and intro")
        case "effects": return I18n.tr("Blur, bloom and intro effects")
        case "notifs": return (Config.notifCfg.dnd ? I18n.tr("Do not disturb") : I18n.tr("Popups on")) + "  ·  " + Config.notifCfg.pos
        case "compositor": return I18n.tr("Gaps, borders and window animations")
        case "tools": return I18n.tr("Night light, capture, clipboard")
        case "fastfetch": return I18n.tr("Logo, modules, preview")
        case "presets": return Presets.items.length + " " + I18n.tr("saved")
        case "keybinds": return Object.values(Keybinds.keys).filter(v => v).length + " / " + Keybinds.actions.length
        case "corners": return I18n.tr("Rest the pointer in a corner to run an action")
        case "about": return I18n.tr("Version and system info")
        }
        return ""
    }

    readonly property var groups: [
        { t: I18n.tr("Style"), d: I18n.tr("How everything looks and moves"), big: false, pages: ["appearance", "presets", "motion", "components", "templates", "wallpaper", "lock"] },
        { t: I18n.tr("Shell"), d: I18n.tr("What lives on your screen"), big: false, pages: ["bar", "widgets", "dock", "layout", "corners", "display", "effects", "compositor", "notifs"] },
        { t: I18n.tr("System"), d: I18n.tr("Behind the scenes"), big: false, pages: ["tools", "keybinds", "cursor", "terminal", "fastfetch", "about"] }
    ]
    readonly property var shapeFor: ({ appearance: "cookie9", shapes: "flower", motion: "clover4", components: "squircle", wallpaper: "sunny", templates: "cookie6" })

    Repeater {
        model: hg.groups
        delegate: ColumnLayout {
            id: grp
            required property var modelData
            required property int index
            Layout.fillWidth: true
            spacing: 10

            ColumnLayout {
                spacing: 1
                Layout.leftMargin: 4
                Text { text: grp.modelData.t; color: "white"; font.family: Config.fontFamily; font.pixelSize: 17; font.bold: true }
                Text { text: grp.modelData.d; color: "#8a8a95"; font.family: Config.fontFamily; font.pixelSize: 12 }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: width > 640 ? 3 : 2
                columnSpacing: 12
                rowSpacing: 12
                Repeater {
                    model: grp.modelData.pages
                    delegate: Rectangle {
                        id: card
                        required property string modelData
                        required property int index
                        readonly property var nav: hg.win ? (hg.win.navList.find(n => n.page === modelData) || hg.win.subList.find(n => n.page === modelData)) : null
                        visible: nav !== null && nav !== undefined
                        Layout.fillWidth: true
                        Layout.preferredWidth: 10
                        Layout.preferredHeight: grp.modelData.big ? 112 : 84
                        radius: cma.pressed ? Config.rSm + 2 : Config.rLg + 2
                        Behavior on radius { SpringAnim { token: "spatialFast" } }
                        color: cma.containsMouse ? Config.s3 : Config.s2
                        Behavior on color { CAnim {} }
                        border.width: 1
                        border.color: cma.containsMouse ? Qt.alpha(Config.accent, 0.5) : Config.s3
                        Behavior on border.color { CAnim {} }
                        scale: cma.pressed ? 0.97 : 1
                        Behavior on scale { SpringAnim { token: "spatialFast" } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 14
                            spacing: 12
                            Item {
                                Layout.alignment: Qt.AlignTop
                                Layout.preferredWidth: grp.modelData.big ? 46 : 38
                                Layout.preferredHeight: grp.modelData.big ? 46 : 38
                                ShapeBadge {
                                    anchors.fill: parent
                                    shape: cma.containsMouse ? (hg.shapeFor[card.modelData] || "cookie9") : "circle"
                                    fill: Qt.alpha(Config.accent, cma.containsMouse ? 0.34 : 0.2)
                                }
                                Text {
                                    anchors.centerIn: parent
                                    text: card.nav ? card.nav.icon : ""
                                    color: Config.accent
                                    font.pixelSize: grp.modelData.big ? 20 : 17
                                }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignTop
                                spacing: 3
                                Text { text: card.nav ? card.nav.label : ""; color: "white"; font.family: Config.fontFamily; font.pixelSize: grp.modelData.big ? 15 : 14; font.bold: true; Layout.fillWidth: true; elide: Text.ElideRight }
                                Text {
                                    text: hg.summary(card.modelData)
                                    color: "#8a8a95"; font.family: Config.fontFamily; font.pixelSize: 12
                                    Layout.fillWidth: true
                                    wrapMode: Text.WordWrap
                                    maximumLineCount: grp.modelData.big ? 3 : 2
                                    elide: Text.ElideRight
                                }
                            }
                        }
                        MouseArea { id: cma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (hg.win) hg.win.activePage = card.modelData }
                    }
                }
            }
        }
    }
}
