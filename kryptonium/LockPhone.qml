import Quickshell
import Quickshell.Services.Mpris
import QtQuick

Item {
    id: ph
    required property var host
    readonly property var cfg: host.cfg
    readonly property real up: host.upP
    readonly property var pl: Mpris.players.values.find(p => p.isPlaying) || Mpris.players.values[0]
    readonly property var notes: Notifs.tracked.values.slice(-3).reverse()
    readonly property string nf: host.nf
    readonly property string fam: cfg.pFont !== "" ? cfg.pFont : Config.fontFamily
    readonly property int fw: ({ light: Font.Light, regular: Font.Normal, bold: Font.Bold })[cfg.pWeight] || Font.Bold
    readonly property real sc: cfg.pScale / 100
    readonly property bool showClock: cfg.sides.clock !== "off"
    readonly property bool showWeather: cfg.sides.weather !== "off"
    readonly property bool showMedia: cfg.sides.media !== "off" && !!pl && !!pl.trackTitle
    readonly property bool showNotes: cfg.sides.notifs !== "off"
    property real drag: 0
    Behavior on drag { enabled: !swipe.pressed; SpringAnim { token: "spatialDefault" } }

    function bpos(id, dx, dy) { const p = (cfg.pos || {})[id]; return p || { x: dx, y: dy } }
    function dateLine() {
        return Qt.formatDate(host.now, "dddd, d MMMM") + (!showWeather || isNaN(Weather.tempC) ? "" : "   " + Weather.icon(Weather.code) + " " + Weather.tempText)
    }

    component Block: Item {
        id: blk
        required property string bid
        property real dx: 0.5
        property real dy: 0.1
        readonly property var bp: ph.bpos(bid, dx, dy)
        x: bp.x * ph.width - width / 2
        y: bp.y * ph.height
        Rectangle {
            anchors.fill: parent
            anchors.margins: -8
            visible: ph.host.editing
            color: Qt.rgba(1, 1, 1, 0.06)
            radius: 20
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.5)
        }
        MouseArea {
            anchors.fill: parent
            anchors.margins: -8
            z: 10
            enabled: ph.host.editing
            visible: ph.host.editing
            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            property real ox: 0
            property real oy: 0
            onPressed: m => { const p = mapToItem(ph, m.x, m.y); ox = p.x - blk.x; oy = p.y - blk.y }
            onPositionChanged: m => {
                if (!pressed) return
                const p = mapToItem(ph, m.x, m.y)
                Config.setLockPos(blk.bid, Math.max(0, Math.min(1, (p.x - ox + blk.width / 2) / ph.width)), Math.max(0, Math.min(1, (p.y - oy) / ph.height)))
            }
        }
    }

    MouseArea {
        id: swipe
        anchors.fill: parent
        enabled: ph.up < 0.5 && !ph.host.editing
        property real sy: 0
        onPressed: mouse => sy = mouse.y
        onPositionChanged: mouse => { if (pressed) ph.drag = Math.max(0, sy - mouse.y) }
        onReleased: { if (ph.drag > 90 || ph.drag < 4) ph.host.unlockPhase = true; ph.drag = 0 }
        onWheel: wheel => { if (wheel.angleDelta.y > 0) ph.host.unlockPhase = true }
    }

    Item {
        id: home
        anchors.fill: parent
        opacity: (1 - ph.up) * Math.max(0, 1 - ph.drag / 320) * host.ent(0)
        visible: opacity > 0.01
        transform: Translate { y: -ph.drag * 0.5 - ph.up * 40 }

        Block {
            id: clockBlk
            bid: "pclock"
            dy: 0.07
            width: Math.max(dateT.implicitWidth, bigT.implicitWidth)
            height: dateT.height + bigT.height
            visible: ph.showClock
            Text {
                id: dateT
                anchors.horizontalCenter: parent.horizontalCenter
                text: ph.dateLine()
                color: Qt.rgba(1, 1, 1, 0.82)
                font.family: ph.nf
                font.pixelSize: Math.max(14, ph.height * 0.026 * ph.sc)
                font.weight: Font.Medium
            }
            Text {
                id: bigT
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: dateT.bottom
                anchors.topMargin: -ph.height * 0.015 * ph.sc
                text: Qt.formatTime(host.now, Config.clock24 ? "HH:mm" : "h:mm")
                color: Qt.rgba(1, 1, 1, 0.92)
                font.family: ph.fam
                font.pixelSize: ph.height * 0.19 * ph.sc
                font.weight: ph.fw
            }
        }

        Image {
            anchors.fill: parent
            visible: cfg.depth !== ""
            source: cfg.depth !== "" ? "file://" + cfg.depth : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }

        Block {
            id: stackBlk
            bid: "pstack"
            dy: 0.5
            width: Math.min(400, ph.width - 48)
            height: stackCol.height
            Column {
                id: stackCol
                width: parent.width
                spacing: 8

                Item {
                    visible: ph.showMedia
                    width: parent.width
                    height: 68
                    LockGlass { anchors.fill: parent; host: ph.host; radius: 24 }
                    Rectangle {
                        x: 12; anchors.verticalCenter: parent.verticalCenter
                        width: 44; height: 44; radius: 12
                        color: Config.s4
                        clip: true
                        Image {
                            anchors.fill: parent
                            source: ph.pl && ph.pl.trackArtUrl ? ph.pl.trackArtUrl : ""
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                    }
                    Column {
                        x: 68; anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 68 - 64
                        Text { width: parent.width; elide: Text.ElideRight; text: ph.pl ? ph.pl.trackTitle : ""; color: "white"; font.family: ph.fam; font.pixelSize: 14; font.bold: true }
                        Text { width: parent.width; elide: Text.ElideRight; text: ph.pl ? ph.pl.trackArtist : ""; color: Qt.rgba(1, 1, 1, 0.65); font.family: ph.fam; font.pixelSize: 12 }
                    }
                    Rectangle {
                        anchors.right: parent.right; anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        width: 40; height: 40; radius: 20
                        color: Qt.rgba(1, 1, 1, pa.containsMouse ? 0.3 : 0.18)
                        Text { anchors.centerIn: parent; text: ph.pl && ph.pl.isPlaying ? "\uf04c" : "\uf04b"; color: "white"; font.family: ph.nf; font.pixelSize: 14 }
                        MouseArea { id: pa; anchors.fill: parent; hoverEnabled: true; enabled: !ph.host.editing; onClicked: if (ph.pl) ph.pl.togglePlaying() }
                    }
                }

                Repeater {
                    model: ph.showNotes ? ph.notes : []
                    Item {
                        required property var modelData
                        width: stackCol.width
                        height: nc.implicitHeight + 24
                        LockGlass { anchors.fill: parent; host: ph.host; radius: 22 }
                        Column {
                            id: nc
                            x: 16; y: 12
                            width: parent.width - 32
                            spacing: 2
                            Text { width: parent.width; elide: Text.ElideRight; text: modelData.appName; color: Qt.rgba(1, 1, 1, 0.6); font.family: ph.fam; font.pixelSize: 11 }
                            Text { width: parent.width; elide: Text.ElideRight; text: modelData.summary; color: "white"; font.family: ph.fam; font.pixelSize: 13; font.bold: true }
                            Text { visible: text !== ""; width: parent.width; maximumLineCount: 2; wrapMode: Text.Wrap; elide: Text.ElideRight; text: modelData.body; color: Qt.rgba(1, 1, 1, 0.78); font.family: ph.fam; font.pixelSize: 12 }
                        }
                    }
                }
            }
        }

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 28
            spacing: 2
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "\uf077"
                color: Qt.rgba(1, 1, 1, 0.7)
                font.family: ph.nf
                font.pixelSize: 14
                SequentialAnimation on y {
                    running: home.visible
                    loops: Animation.Infinite
                    NumberAnimation { to: -5; duration: 900; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 0; duration: 900; easing.type: Easing.InOutSine }
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: I18n.tr("Swipe up to unlock")
                color: Qt.rgba(1, 1, 1, 0.7)
                font.family: ph.fam
                font.pixelSize: 13
            }
        }
    }

    Item {
        id: auth
        anchors.fill: parent
        opacity: ph.up
        visible: opacity > 0.01
        transform: Translate { y: (1 - ph.up) * 60 }

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.34
            spacing: 10
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: ph.dateLine()
                color: Qt.rgba(1, 1, 1, 0.75)
                font.family: ph.nf
                font.pixelSize: 15
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 14
                Rectangle {
                    width: 64; height: 64; radius: 32
                    color: Qt.alpha(host.acc, 0.9)
                    Text { anchors.centerIn: parent; text: host.userName.charAt(0).toUpperCase(); color: "#101014"; font.family: ph.fam; font.pixelSize: 28; font.bold: true }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Text { text: host.greeting; color: Qt.rgba(1, 1, 1, 0.65); font.family: ph.fam; font.pixelSize: 15 }
                    Text { text: host.userName; color: "white"; font.family: ph.fam; font.pixelSize: 30; font.bold: true }
                }
            }
            Item {
                id: field
                anchors.horizontalCenter: parent.horizontalCenter
                width: 380; height: 56
                property real shakeX: 0
                transform: Translate { x: field.shakeX }
                Connections {
                    target: ph.host
                    function onErrTextChanged() { if (ph.host.errText !== "" && ph.cfg.errorFx === "shake") shake.restart() }
                }
                SequentialAnimation {
                    id: shake
                    NumberAnimation { target: field; property: "shakeX"; to: -12; duration: 50 }
                    NumberAnimation { target: field; property: "shakeX"; to: 12; duration: 70 }
                    NumberAnimation { target: field; property: "shakeX"; to: -8; duration: 60 }
                    NumberAnimation { target: field; property: "shakeX"; to: 0; duration: 60 }
                }
                Item {
                    width: parent.width - 64
                    height: parent.height
                    LockGlass { anchors.fill: parent; host: ph.host; radius: 28 }
                    Rectangle {
                        anchors.fill: parent
                        radius: 28
                        color: "transparent"
                        border.width: 1 + host.pulse * 2 + host.flash * 2
                        border.color: host.flash > 0.01 ? Qt.rgba(1, 0.48, 0.48, 0.4 + host.flash * 0.6)
                            : (host.pulse > 0.01 ? Qt.rgba(host.acc.r, host.acc.g, host.acc.b, 0.3 + host.pulse * 0.7) : "transparent")
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: host.bufText.length === 0
                        text: I18n.tr("Password")
                        color: Qt.rgba(1, 1, 1, 0.5)
                        font.family: ph.fam
                        font.pixelSize: 14
                    }
                    Row {
                        id: indRow
                        readonly property int n: Math.min(host.bufText.length, 24)
                        readonly property string kind: ph.cfg.indicator
                        readonly property bool shapesOn: kind === "shapes"
                        readonly property real avail: parent.width - 60
                        readonly property real nat: shapesOn ? 24 : (kind === "bars" || kind === "stars" ? 12 : 9)
                        readonly property real gap: kind === "bars" ? 4 : (shapesOn ? 2 : 6)
                        readonly property real fitT: n > 0 ? Math.min(1, (avail + gap) / (n * (nat + gap))) : 1
                        property real fit: fitT
                        Behavior on fit { SpringAnim { token: "spatialFast" } }
                        property int hi: 10
                        onNChanged: if (n > hi) hi = n
                        x: (parent.width - width) / 2
                        Behavior on x { SpringAnim { token: "spatialFast" } }
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: gap * fit
                        visible: kind !== "hidden"
                        Repeater {
                            model: Math.min(indRow.hi, 24)
                            Item {
                                id: ind
                                required property int index
                                readonly property var shapeNames: ["flower", "cookie6", "squircle", "pill", "sunny", "clover4", "hexagon", "cookie9", "heart", "gem", "diamond", "pentagon", "verysunny", "arch", "cookie12", "triangle"]
                                readonly property string shapeName: shapeNames[(index * 5 + 2 + Math.floor(index / 3)) % shapeNames.length]
                                readonly property bool act: index === Math.min(host.bufText.length, 24) - 1
                                readonly property bool on: index < host.bufText.length
                                readonly property bool anim: ph.cfg.typeFx === "pop" || indRow.shapesOn
                                property real k: on ? 1 : 0
                                Behavior on k { enabled: ind.anim; SpringAnim { token: "spatialDefault" } }
                                readonly property real rot: -70 * (1 - Math.min(1, ind.k))
                                visible: on || k > 0.01
                                width: indRow.nat * indRow.fit * Math.max(0, ind.anim ? ind.k : (ind.on ? 1 : 0))
                                height: indRow.shapesOn ? 24 : 20
                                scale: ind.anim ? Math.max(0, ind.k) : 1
                                Rectangle {
                                    visible: indRow.kind !== "stars" && !indRow.shapesOn
                                    anchors.centerIn: parent
                                    width: (indRow.kind === "bars" ? 12 : 9) * indRow.fit
                                    height: (indRow.kind === "bars" ? 4 : 9) * indRow.fit
                                    radius: indRow.kind === "bars" ? 2 : 4.5
                                    color: "white"
                                }
                                Text {
                                    visible: indRow.kind === "stars" && !indRow.shapesOn
                                    anchors.centerIn: parent
                                    anchors.verticalCenterOffset: 3
                                    text: "*"; color: "white"; font.family: ph.fam; font.pixelSize: Math.max(8, Math.round(22 * indRow.fit)); font.bold: true
                                }
                                ShapeBadge {
                                    visible: indRow.shapesOn
                                    anchors.centerIn: parent
                                    width: 24
                                    height: 24
                                    shape: ind.shapeName
                                    fill: host.acc
                                    spin: ind.rot
                                    scale: (ind.act ? 1 : 0.74) * indRow.fit
                                    Behavior on scale { SpringAnim { token: "spatialFast" } }
                                }
                            }
                        }
                    }
                }
                Rectangle {
                    anchors.right: parent.right
                    width: 56; height: 56; radius: 28
                    color: ga.containsMouse ? Qt.lighter(host.acc, 1.15) : host.acc
                    scale: ga.pressed ? 0.92 : 1
                    Behavior on scale { SpringAnim { token: "spatialFast" } }
                    Text { anchors.centerIn: parent; text: host.busyNow ? "\uf110" : "\uf061"; color: "#101014"; font.family: ph.nf; font.pixelSize: 18 }
                    MouseArea { id: ga; anchors.fill: parent; hoverEnabled: true; enabled: !host.preview; onClicked: Lock.submit() }
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                height: 16
                text: host.errText !== "" ? host.errText : (host.busyNow ? I18n.tr("Checking...") : "")
                color: host.errText !== "" ? "#ff7b7b" : Qt.rgba(1, 1, 1, 0.6)
                font.family: ph.fam
                font.pixelSize: 12
            }
        }

        LockPowerChips {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 36
            acc: host.acc
            nf: ph.nf
            onRun: cmd => Quickshell.execDetached(cmd)
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 12
            text: "Esc"
            color: Qt.rgba(1, 1, 1, 0.4)
            font.family: ph.fam
            font.pixelSize: 11
        }
    }
}
