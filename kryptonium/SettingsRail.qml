import QtQuick
import QtQuick.Layouts

Item {
    id: rail
    property var win
    property bool pinned: false
    readonly property bool wide: pinned || (win && win.width >= 1000)

    Spring { id: wSp; target: rail.wide ? 220 : 72; token: "spatialDefault"; eps: 0.1 }
    Layout.preferredWidth: wSp.value
    Layout.fillHeight: true
    readonly property real e: Math.max(0, Math.min(1, (wSp.value - 72) / 148))

    readonly property var groups: [
        { t: I18n.tr("Style"), pages: ["home", "g_style", "g_wall"] },
        { t: I18n.tr("Shell"), pages: ["g_bar", "g_dock", "g_display", "notifs"] },
        { t: I18n.tr("System"), pages: ["g_tools", "about"] }
    ]
    readonly property var entries: {
        const out = []
        if (!win) return out
        for (let g = 0; g < groups.length; g++) {
            out.push({ head: groups[g].t })
            for (let p = 0; p < groups[g].pages.length; p++) {
                const nav = win.navList.find(n => n.page === groups[g].pages[p])
                if (!nav) continue
                out.push({ page: nav.page, icon: nav.icon, label: nav.label })
                if (win.openGroup === nav.page) for (const k of win.groups[nav.page]) { const x = win.subList.find(y => y.page === k); out.push({ page: x.page, icon: x.icon, label: x.label, sub: true }) }
            }
        }
        return out
    }
    function on(e) { return e.head === undefined && win && (e.sub ? win.activePage === e.page : (win.topOf(win.activePage) === e.page && win.openGroup !== e.page)) }
    readonly property real headH: 16 + 16 * e
    readonly property real rowH: 40
    function entryH(i) { return entries[i].head !== undefined ? headH : rowH + 2 }
    function entryY(i) { let y = 0; for (let k = 0; k < i; k++) y += entryH(k); return y }
    readonly property int selIdx: {
        if (!win) return -1
        for (let i = 0; i < entries.length; i++) if (rail.on(entries[i])) return i
        return -1
    }
    readonly property real listH: entryY(entries.length)

    Spring { id: indY; target: rail.selIdx >= 0 ? rail.entryY(rail.selIdx) : 0; token: "spatialFast"; eps: 0.05 }

    Item {
        id: head
        width: parent.width
        height: 64
        Rectangle {
            x: 18; y: 16; width: 36; height: 36
            radius: Config.rLg
            color: Qt.alpha(Config.accent, 0.2)
            Text { anchors.centerIn: parent; text: "K"; color: Config.accent; font.family: Config.fontFamily; font.pixelSize: 17; font.bold: true }
        }
        Text {
            x: 64; anchors.verticalCenter: parent.verticalCenter
            opacity: rail.e
            visible: opacity > 0.02
            text: I18n.tr("Settings")
            color: "white"; font.family: Config.fontFamily; font.pixelSize: 16; font.bold: true
        }
    }

    Flickable {
        anchors.top: head.bottom
        anchors.bottom: foot.top
        anchors.left: parent.left
        anchors.right: parent.right
        contentWidth: width
        contentHeight: rail.listH + 12
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Rectangle {
            x: 10
            y: indY.value
            width: rail.width - 20
            height: rail.rowH
            radius: Config.rXl
            color: Qt.alpha(Config.accent, 0.18)
            visible: rail.selIdx >= 0
            DepthSheen {}
        }

        Column {
            Repeater {
                model: rail.entries
                delegate: Item {
                    id: ent
                    required property var modelData
                    required property int index
                    readonly property bool isHead: modelData.head !== undefined
                    readonly property bool sel: rail.on(modelData)
                    width: rail.width
                    height: isHead ? rail.headH : rail.rowH + 2

                    Text {
                        visible: ent.isHead && rail.e > 0.02
                        opacity: rail.e
                        x: 22; anchors.bottom: parent.bottom; anchors.bottomMargin: 4
                        text: ent.isHead ? ent.modelData.head : ""
                        color: "#8a8a95"; font.family: Config.fontFamily; font.pixelSize: 11; font.bold: true
                    }
                    Rectangle {
                        visible: ent.isHead && ent.index > 0
                        opacity: 1 - rail.e
                        x: 26; y: 6; width: rail.width - 52; height: 1
                        color: Config.s3
                    }

                    Rectangle {
                        visible: !ent.isHead
                        x: 10; width: rail.width - 20; height: rail.rowH
                        radius: Config.rXl
                        color: "white"
                        opacity: ent.isHead ? 0 : (rowMa.pressed ? 0.1 : (rowMa.containsMouse && !ent.sel ? 0.05 : 0))
                        Behavior on opacity { SpringAnim { token: "effectsFast" } }
                    }
                    Text {
                        visible: !ent.isHead
                        x: ent.modelData.sub ? 28 : 20; width: 32; height: rail.rowH
                        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                        text: ent.isHead ? "" : ent.modelData.icon
                        color: ent.sel ? Config.accent : "#9a9aa6"
                        font.pixelSize: 17
                        Behavior on color { CAnim {} }
                    }
                    Text {
                        visible: !ent.isHead && rail.e > 0.02
                        opacity: rail.e
                        x: ent.modelData.sub ? 68 : 60; width: rail.width - 78; height: rail.rowH
                        verticalAlignment: Text.AlignVCenter
                        elide: Text.ElideRight
                        text: ent.isHead ? "" : ent.modelData.label
                        color: ent.sel ? "white" : "#b8b8c2"
                        font.family: Config.fontFamily; font.pixelSize: 13; font.bold: ent.sel
                    }
                    MouseArea {
                        id: rowMa
                        visible: !ent.isHead
                        x: 10; width: rail.width - 20; height: rail.rowH
                        hoverEnabled: true
                        preventStealing: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (rail.win) rail.win.navGo(ent.modelData.page)
                    }
                }
            }
        }
    }

    Item {
        id: foot
        anchors.bottom: parent.bottom
        width: parent.width
        height: 48
        Rectangle {
            x: 18; y: 6; width: 36; height: 36
            radius: footMa.pressed ? Config.rSm : Config.rLg
            Behavior on radius { SpringAnim { token: "spatialFast" } }
            color: footMa.containsMouse ? Config.s3 : Config.s2
            Text { anchors.centerIn: parent; text: rail.pinned || rail.wide ? "‹" : "›"; color: "#c8c8d0"; font.pixelSize: 20 }
            MouseArea { id: footMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: rail.pinned = !rail.pinned }
        }
        Rectangle {
            DepthSheen {}
            visible: rail.e > 0.02
            opacity: rail.e
            x: 64; y: 10; width: layTxt.implicitWidth + 20; height: 28
            radius: Config.rMd
            color: layMa.containsMouse ? Config.s4 : Config.s2
            Text { id: layTxt; anchors.centerIn: parent; text: "↻ " + (rail.win ? rail.win.sl : ""); color: "#c8c8d0"; font.family: Config.fontFamily; font.pixelSize: 12 }
            MouseArea { id: layMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (rail.win) rail.win.cycleLayout() }
        }
    }
}
