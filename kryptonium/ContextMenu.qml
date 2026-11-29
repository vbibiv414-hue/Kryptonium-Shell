pragma Singleton
import Quickshell
import Quickshell.Wayland
import QtQuick

Singleton {
    id: root
    property bool open: false
    property var scr: null
    property real mx: 0
    property real my: 0
    property double openedAt: 0
    signal triggered(string id)

    readonly property var items: [
        { id: "wallpaper", label: "Change wallpaper", icon: "\uf03e" },
        { id: "settings",  label: I18n.tr("Settings"),         icon: "\uf013" },
        { id: "launcher",  label: "App launcher",     icon: "\uf002" },
        { id: "clipboard", label: I18n.tr("Clipboard"),       icon: "\uf0ea" },
        { id: "nightlight", label: I18n.tr("Night light") + (Tools.nightOn ? "  \u2022 on" : ""), icon: "\uf186" },
        { id: "lock",      label: I18n.tr("Lock"),             icon: "\uf023" }
    ]

    function openAt(screen, x, y) { scr = screen; mx = x; my = y; openedAt = Date.now(); open = true }
    function close() { open = false }

    PanelWindow {
        id: win
        visible: root.open && root.scr !== null
        screen: root.scr
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "kryptonium-ctxmenu"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

        onVisibleChanged: { if (visible) pop.restart(); else menu.opacity = 0 }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onPressed: { if (Date.now() - root.openedAt > 250) root.close() }
        }

        Rectangle {
            DepthSheen {}
            id: menu
            property real yOff: 0
            opacity: 0
            transformOrigin: Item.TopLeft
            width: 210
            height: col.implicitHeight + 12
            x: Math.max(0, Math.min(root.mx, win.width - width))
            y: Math.max(0, Math.min(root.my, win.height - height)) + yOff
            radius: 12
            color: Config.s2
            border.width: 1
            border.color: Config.s4
            focus: true
            Keys.onEscapePressed: root.close()

            ParallelAnimation {
                id: pop
                NumberAnimation { target: menu; property: "opacity"; from: 0; to: 1; duration: Config.ms(140); easing.type: Easing.OutQuad }
                NumberAnimation { target: menu; property: "scale"; from: 0.8; to: 1; duration: Config.ms(320); easing.type: Easing.OutBack; easing.overshoot: 1.6 }
                NumberAnimation { target: menu; property: "yOff"; from: 10; to: 0; duration: Config.ms(320); easing.type: Easing.OutBack; easing.overshoot: 1.6 }
            }

            Column {
                id: col
                x: 6
                y: 6
                width: parent.width - 12
                spacing: 2

                Repeater {
                    model: root.items

                    Rectangle {
                        required property var modelData
                        width: col.width
                        height: 34
                        radius: 8
                        color: ma.containsMouse ? Qt.alpha(Config.accent, 0.25) : "transparent"

                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            x: 10
                            spacing: 10

                            Text {
                                text: modelData.icon
                                color: Config.accent
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 15
                                width: 18
                            }
                            Text {
                                text: modelData.label
                                color: "white"
                                font.family: Config.fontFamily
                                font.pixelSize: 14
                            }
                        }

                        MouseArea {
                            id: ma
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: { root.close(); root.triggered(modelData.id) }
                        }
                    }
                }
            }
        }
    }
}
