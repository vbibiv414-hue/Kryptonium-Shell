import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Scope {
    id: root
    property bool open: false
    property int idx: 0
    property var mru: []
    property var list: []

    Connections {
        target: ToplevelManager
        function onActiveToplevelChanged() {
            const a = ToplevelManager.activeToplevel
            if (a) root.mru = [a].concat(root.mru.filter(t => t !== a)).slice(0, 60)
        }
    }

    function build() {
        const all = ToplevelManager.toplevels.values
        const m = root.mru.filter(t => all.indexOf(t) >= 0)
        return m.concat(all.filter(t => m.indexOf(t) < 0))
    }

    function step(d) {
        if (!root.open) {
            root.list = root.build()
            if (root.list.length < 1) return
            root.idx = d > 0 ? Math.min(1, root.list.length - 1) : root.list.length - 1
            root.open = true
        } else {
            root.idx = (root.idx + d + root.list.length) % root.list.length
        }
    }

    function commit() {
        const t = root.list[root.idx]
        root.open = false
        if (t) t.activate()
    }

    IpcHandler {
        target: "switcher"
        function next(): void { root.step(1) }
        function prev(): void { root.step(-1) }
    }

    PanelWindow {
        screen: Config.primary
        visible: root.open
        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "kryptonium-switcher"
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        MouseArea {
            anchors.fill: parent
            onClicked: root.open = false
        }

        Item {
            anchors.fill: parent
            focus: true
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Tab || event.key === Qt.Key_Right) root.step(1)
                else if (event.key === Qt.Key_Backtab || event.key === Qt.Key_Left) root.step(-1)
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) root.commit()
                else if (event.key === Qt.Key_Escape) root.open = false
            }
            Keys.onReleased: event => {
                if (event.key === Qt.Key_Alt || event.key === Qt.Key_Super_L || event.key === Qt.Key_Super_R || event.key === Qt.Key_Control) root.commit()
            }

            Rectangle {
                anchors.centerIn: parent
                width: Math.min(parent.width - 80, row.implicitWidth + 40)
                height: 170
                radius: Config.radius + 6
                color: Qt.rgba(0.09, 0.09, 0.11, 0.94)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.12)

                Row {
                    id: row
                    anchors.centerIn: parent
                    spacing: 10

                    Repeater {
                        model: root.list.slice(0, 9)
                        Rectangle {
                            required property var modelData
                            required property int index
                            width: 130
                            height: 130
                            radius: Config.radius
                            color: index === root.idx ? Qt.rgba(1, 1, 1, 0.12) : "transparent"
                            border.width: index === root.idx ? 2 : 0
                            border.color: Config.accent

                            Column {
                                anchors.centerIn: parent
                                spacing: 8
                                Image {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: 56
                                    height: 56
                                    sourceSize: Qt.size(56, 56)
                                    source: Config.isSelf(modelData.appId) ? Qt.resolvedUrl("logo-icon.svg") : Quickshell.iconPath(modelData.appId, "application-x-executable")
                                }
                                Text {
                                    width: 116
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                    text: modelData.title || modelData.appId
                                    color: "white"
                                    font.pixelSize: 11
                                    font.family: Config.fontFamily
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: { root.idx = index; root.commit() }
                            }
                        }
                    }
                }
            }
        }
    }
}
