import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets

Scope {
    id: root

    IpcHandler {
        target: "notifs"
        function dnd(): void { Notifs.setDnd(!Notifs.dnd) }
        function clear(): void { Notifs.clearAll() }
        function test(): void { testProc.running = true }
    }

    Process {
        id: testProc
        command: ["sh", "-c", 'notify-send -a Kryptonium -A "ok=Got it" -A "later=Later" "Test notification" "Swipe me sideways, hover to expand, right-click to dismiss." || notify-send -a Kryptonium "Test notification" "Swipe me sideways, hover to expand, right-click to dismiss."']
    }

    readonly property string toastScreen: {
        const l = Quickshell.screens
        const f = Compositor.focusedOutput
        if (f !== "") for (let i = 0; i < l.length; i++) if (l[i].name === f) return f
        return Config.primary ? Config.primary.name : (l.length ? l[0].name : "")
    }

    Variants {
    model: Quickshell.screens
    PanelWindow {
        id: win
        required property var modelData
        screen: modelData
        readonly property bool active: modelData.name === root.toastScreen
        readonly property string pos: Config.notifCfg.pos
        readonly property bool atBottom: Config.vAlign(pos) === "bottom"
        readonly property string side: Config.hAlign(pos)
        readonly property int dir: side === "left" ? -1 : 1

        anchors.top: !atBottom
        anchors.bottom: atBottom
        anchors.left: side === "left"
        anchors.right: side === "right"
        margins.top: 10
        margins.bottom: 10
        margins.left: 12
        margins.right: 12
        implicitWidth: 400
        implicitHeight: Math.max(1, Math.min((screen ? screen.height : 900) - 80, 760))
        color: "transparent"
        visible: active && (Notifs.toasts.count > 0 || hideTimer.running)
        mask: Region { item: list }
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "kryptonium-notifs"

        Timer { id: hideTimer; interval: 700 }
        Connections {
            target: Notifs.toasts
            function onCountChanged() { if (Notifs.toasts.count === 0) hideTimer.restart() }
        }

        ListView {
            id: list
            width: parent.width
            height: Math.min(parent.height, contentHeight)
            anchors.top: win.atBottom ? undefined : parent.top
            anchors.bottom: win.atBottom ? parent.bottom : undefined
            verticalLayoutDirection: win.atBottom ? ListView.BottomToTop : ListView.TopToBottom
            interactive: false
            spacing: 10
            model: win.active ? Notifs.toasts : null

            add: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Config.ms(220); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects }
                    NumberAnimation { property: "scale"; from: 0.35; to: 1; duration: Config.ms(520); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curSpring }
                }
            }
            remove: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "opacity"; to: 0; duration: Config.ms(200); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects }
                    NumberAnimation { property: "scale"; to: 0.35; duration: Config.ms(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curIn }
                }
            }
            displaced: Transition {
                NumberAnimation { properties: "y"; duration: Config.ms(420); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curSpatial }
            }
            move: Transition {
                NumberAnimation { properties: "y"; duration: Config.ms(420); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curSpatial }
            }

            delegate: Item {
                id: row
                required property int nid
                required property string app
                required property string appIcon
                required property string summary
                required property string body
                required property string image
                required property int urg
                required property string acts
                required property int dur
                required property int index

                width: ListView.view.width
                height: card.height
                transformOrigin: win.atBottom ? Item.Bottom : Item.Top

                readonly property color tone: urg === 2 ? "#ff6b6b" : (urg === 0 ? "#7d7d88" : Config.accent)
                readonly property var actList: JSON.parse(acts)
                property real remain: dur
                property var nref: null
                readonly property bool hot: hov.hovered || drag.active

                Component.onCompleted: nref = Notifs.find(nid)

                Connections {
                    target: row.nref
                    ignoreUnknownSignals: true
                    function onClosed() { Notifs.hideToast(row.nid) }
                }

                NumberAnimation {
                    target: row
                    property: "remain"
                    from: row.dur
                    to: 0
                    duration: row.dur
                    easing.type: Easing.Linear
                    running: row.dur > 0
                    paused: row.hot
                    onFinished: Notifs.hideToast(row.nid)
                }

                NumberAnimation { id: flyOut; target: card; property: "x"; duration: Config.ms(220); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curIn; onFinished: Notifs.hideToast(row.nid) }

                Rectangle {
                    DepthSheen {}
                    id: card
                    width: parent.width
                    height: Math.max(col.implicitHeight, 48) + 28
                    radius: Config.rXl + 2
                    color: Qt.alpha(Config.s1, 0.949)
                    border.width: 1
                    border.color: row.urg === 2 ? "#99ff6b6b" : "#26ffffff"
                    Behavior on height { SpringAnim { token: "spatialDefault" } }
                    Behavior on x { enabled: !drag.active && !flyOut.running; SpringAnim { token: "spatialFast" } }
                    scale: drag.active ? 1.02 : (hov.hovered ? 1.012 : 1)
                    Behavior on scale { SpringAnim { token: "spatialFast" } }
                    opacity: 1 - Math.min(0.6, Math.abs(x) / 400)

                    HoverHandler { id: hov }
                    DragHandler {
                        id: drag
                        yAxis.enabled: false
                        onActiveChanged: {
                            if (active) return
                            if (Math.abs(card.x) > 110) {
                                flyOut.to = (card.x < 0 ? -1 : 1) * 460
                                flyOut.start()
                            } else {
                                card.x = 0
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) Notifs.dismiss(row.nid)
                            else Notifs.hideToast(row.nid)
                        }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 12

                        Item {
                            Layout.alignment: Qt.AlignTop
                            Layout.preferredWidth: 48
                            Layout.preferredHeight: 48

                            Rectangle {
                                DepthSheen {}
                                anchors.centerIn: parent
                                width: 38
                                height: 38
                                radius: 19
                                color: Config.s3
                            }
                            RoundClip {
                                anchors.centerIn: parent
                                width: 38
                                height: 38
                                radius: 19
                                Image {
                                    sourceSize: Qt.size(width * 2, height * 2)
                                    anchors.fill: parent
                                    visible: row.image !== ""
                                    source: row.image
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                }
                                IconImage {
                                    id: appImg
                                    anchors.centerIn: parent
                                    readonly property string path: Quickshell.iconPath(row.appIcon, true) || Quickshell.iconPath("dialog-information", true)
                                    visible: row.image === "" && path !== ""
                                    implicitSize: 24
                                    source: path
                                }
                                Text {
                                    anchors.centerIn: parent
                                    visible: row.image === "" && appImg.path === ""
                                    text: "\uf0f3"
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 17
                                    color: row.tone
                                }
                            }
                            Shape {
                                anchors.fill: parent
                                visible: row.dur > 0
                                preferredRendererType: Shape.CurveRenderer
                                ShapePath {
                                    strokeColor: Qt.rgba(1, 1, 1, 0.08)
                                    strokeWidth: 3
                                    fillColor: "transparent"
                                    PathAngleArc { centerX: 24; centerY: 24; radiusX: 21.5; radiusY: 21.5; startAngle: 0; sweepAngle: 360 }
                                }
                                ShapePath {
                                    strokeColor: row.tone
                                    strokeWidth: 3
                                    fillColor: "transparent"
                                    capStyle: ShapePath.RoundCap
                                    PathAngleArc { centerX: 24; centerY: 24; radiusX: 21.5; radiusY: 21.5; startAngle: -90; sweepAngle: 360 * (row.dur > 0 ? row.remain / row.dur : 1) }
                                }
                            }
                            Rectangle {
                                visible: row.dur === 0
                                anchors.fill: parent
                                radius: 24
                                color: "transparent"
                                border.width: 2
                                border.color: row.tone
                            }
                        }

                        ColumnLayout {
                            id: col
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignTop
                            spacing: 3

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6
                                Text {
                                    Layout.fillWidth: true
                                    text: row.app
                                    elide: Text.ElideRight
                                    color: row.tone
                                    font.family: Config.fontFamily
                                    font.pixelSize: 10
                                    font.bold: true
                                    font.capitalization: Font.AllUppercase
                                    font.letterSpacing: 0.8
                                }
                                Rectangle {
                                    Layout.preferredWidth: 20
                                    Layout.preferredHeight: 20
                                    radius: Config.rSm + 2
                                    opacity: row.hot ? 1 : 0
                                    Behavior on opacity { SpringAnim { token: "effectsFast" } }
                                    color: xMa.containsMouse ? "#ff6b6b" : Config.s4
                                    Text { anchors.centerIn: parent; text: "✕"; color: "white"; font.pixelSize: 9 }
                                    MouseArea { id: xMa; anchors.fill: parent; hoverEnabled: true; onClicked: Notifs.dismiss(row.nid) }
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: row.summary
                                color: "white"
                                font.family: Config.fontFamily
                                font.pixelSize: 14
                                font.bold: true
                                wrapMode: Text.Wrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                visible: Config.notifCfg.body && row.body !== ""
                                text: row.body
                                textFormat: Text.StyledText
                                color: "#b4b4bd"
                                font.family: Config.fontFamily
                                font.pixelSize: 12
                                wrapMode: Text.Wrap
                                maximumLineCount: row.hot ? 9 : 2
                                elide: Text.ElideRight
                                onLinkActivated: link => Qt.openUrlExternally(link)
                            }

                            Flow {
                                Layout.fillWidth: true
                                Layout.topMargin: 4
                                visible: row.actList.length > 0
                                spacing: 8
                                Repeater {
                                    model: row.actList
                                    delegate: Rectangle {
     DepthSheen {}
                                        required property var modelData
                                        height: 28
                                        width: actLabel.implicitWidth + 24
                                        radius: Config.rMd + 5
                                        color: actMa.containsMouse ? row.tone : Config.s4
                                        Behavior on color { ColorAnimation { duration: Config.ms(120); easing.type: Easing.BezierSpline; easing.bezierCurve: Config.curEffects } }
                                        Text {
                                            id: actLabel
                                            anchors.centerIn: parent
                                            text: parent.modelData.text
                                            color: actMa.containsMouse ? Config.s2 : "white"
                                            font.family: Config.fontFamily
                                            font.pixelSize: 12
                                            font.bold: true
                                        }
                                        MouseArea { id: actMa; anchors.fill: parent; hoverEnabled: true; onClicked: Notifs.invoke(row.nid, parent.modelData.id) }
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
