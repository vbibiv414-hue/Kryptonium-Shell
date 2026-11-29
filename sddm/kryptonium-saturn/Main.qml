import QtQuick 2.15
import QtQuick.Controls 2.15

Item {
    id: root
    width: 1920
    height: 1080

    readonly property real u: Math.min(width / 1920, height / 1080)
    property string mode: ["dark", "light", "black"].indexOf(String(config.mode)) >= 0 ? String(config.mode) : "dark"
    property date now: new Date()
    property bool menuOpen: false
    property bool busy: false
    property string error: ""
    property real px: 0
    property real py: 0
    property real phase: 0
    property real breath: 1
    readonly property real ex: px + Math.sin(phase) * 0.3
    readonly property real ey: py + Math.cos(phase) * 0.2

    readonly property var palettes: ({
        dark: { bg: "#06070b", fg: "#f5f5f5", dim: "#8b8d97", line: "#2effffff", acc: "#e9b872", onAcc: "#0a0a0a", panel: "#e0101218", glass: "#14ffffff", edge: "#47ffffff", hi: 0.14, planet: "assets/planet.png", stars: 1.0, glow: 0.5, dust: 1.0 },
        light: { bg: "#ecebe6", fg: "#14141a", dim: "#6f6e76", line: "#33000000", acc: "#a8631a", onAcc: "#ffffff", panel: "#f2fbfaf6", glass: "#59ffffff", edge: "#b3ffffff", hi: 0.38, planet: "assets/planet-inv.png", stars: 0.0, glow: 0.0, dust: 0.0 },
        black: { bg: "#000000", fg: "#ffffff", dim: "#808080", line: "#2effffff", acc: "#ffffff", onAcc: "#000000", panel: "#ea000000", glass: "#0fffffff", edge: "#33ffffff", hi: 0.10, planet: "assets/planet.png", stars: 0.0, glow: 0.0, dust: 0.0 }
    })
    readonly property var pal: palettes[mode]

    readonly property real satPhase: ((now.getTime() / 1000) % 38018) / 38018
    readonly property real dayFrac: (now.getHours() * 3600 + now.getMinutes() * 60 + now.getSeconds()) / 86400
    readonly property real yearFrac: {
        var y = now.getFullYear()
        var total = ((y % 4 === 0 && y % 100 !== 0) || y % 400 === 0) ? 366 : 365
        return Math.floor((now - new Date(y, 0, 0)) / 86400000) / total
    }

    function two(n) { return n < 10 ? "0" + n : "" + n }
    function zone(off) {
        var d = new Date(now.getTime() + now.getTimezoneOffset() * 60000 + off * 3600000)
        return two(d.getHours()) + ":" + two(d.getMinutes())
    }
    function kbName() {
        try { return keyboard.layouts[keyboard.currentLayout].shortName.toUpperCase() } catch (e) { return "" }
    }
    function greeting() {
        var h = now.getHours()
        return h < 5 ? "Still up" : h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening"
    }
    function nextMode() {
        mode = mode === "dark" ? "light" : mode === "light" ? "black" : "dark"
    }
    function doLogin() {
        if (busy || pw.text === "") return
        busy = true
        error = ""
        sddm.login(userBox.currentText, pw.text, sessBox.currentIndex)
    }
    function cycle(box) {
        box.currentIndex = (box.currentIndex + 1) % Math.max(1, box.count)
        pw.forceActiveFocus()
    }

    FontLoader { id: light; source: "fonts/InterDisplay-Light.otf" }
    FontLoader { id: semi; source: "fonts/Inter-SemiBold.otf" }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }
    NumberAnimation on phase { from: 0; to: Math.PI * 2; duration: 70000; loops: Animation.Infinite }
    SequentialAnimation on breath {
        loops: Animation.Infinite
        NumberAnimation { to: 1.018; duration: 9000; easing.type: Easing.InOutSine }
        NumberAnimation { to: 1.0; duration: 9000; easing.type: Easing.InOutSine }
    }
    Behavior on px { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
    Behavior on py { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }

    ComboBox {
        id: userBox
        visible: false
        model: userModel
        textRole: "name"
        Component.onCompleted: currentIndex = Math.max(0, userModel.lastIndex)
    }
    ComboBox {
        id: sessBox
        visible: false
        model: sessionModel
        textRole: "name"
        Component.onCompleted: currentIndex = Math.max(0, sessionModel.lastIndex)
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.busy = false
            root.error = "Wrong password"
            pw.text = ""
            shake.restart()
            pw.forceActiveFocus()
        }
    }

    Item {
    id: bgScene
    anchors.fill: parent

    Rectangle {
        anchors.fill: parent
        color: root.pal.bg
        Behavior on color { ColorAnimation { duration: 500 } }
    }

    Image {
        source: "assets/stars.jpg"
        width: parent.width * 1.06
        height: parent.height * 1.06
        x: -width * 0.03 - root.ex * 5 * root.u
        y: -height * 0.03 - root.ey * 3 * root.u
        fillMode: Image.PreserveAspectCrop
        opacity: root.pal.stars
        Behavior on opacity { NumberAnimation { duration: 500 } }
    }

    Image {
        source: "assets/glow.png"
        width: 1500 * root.u
        height: width
        x: root.width * 0.70 - width / 2 + root.ex * 10 * root.u
        y: root.height * 0.5 - height / 2 + root.ey * 7 * root.u
        opacity: root.pal.glow
        Behavior on opacity { NumberAnimation { duration: 500 } }
    }

    Item {
        id: clock
        x: 96 * root.u
        y: root.height * 0.13
        width: clockRow.width
        height: clockRow.height + 30 * root.u

        Row {
            id: clockRow
            spacing: -18 * root.u
            Text { text: root.two(root.now.getHours()); font.family: light.name; font.pixelSize: 400 * root.u; color: root.pal.fg }
            Text {
                id: colon
                text: ":"
                font.family: light.name
                font.pixelSize: 400 * root.u
                color: root.pal.fg
                SequentialAnimation on opacity {
                    loops: Animation.Infinite
                    NumberAnimation { to: 0.2; duration: 900; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1.0; duration: 900; easing.type: Easing.InOutSine }
                }
            }
            Text { text: root.two(root.now.getMinutes()); font.family: light.name; font.pixelSize: 400 * root.u; color: root.pal.fg }
        }
        Rectangle {
            y: clockRow.height + 8 * root.u
            width: clockRow.width
            height: 1
            color: root.pal.line
        }
        Rectangle {
            y: clockRow.height + 8 * root.u - 1
            height: 3 * root.u
            width: clockRow.width * (root.now.getSeconds() + 1) / 60
            color: root.pal.acc
            Behavior on width { enabled: root.now.getSeconds() > 0; NumberAnimation { duration: 950 } }
        }
    }

    Image {
        id: planet
        source: root.pal.planet
        width: root.width * 1.2 * root.breath
        height: width * 1435 / 2560
        x: root.width * 0.70 - width * 0.51 - root.ex * 22 * root.u
        y: root.height * 0.50 - height * 0.49 - root.ey * 14 * root.u
        smooth: true
        mipmap: true
    }

    Image {
        source: "assets/dust.png"
        width: parent.width * 1.12
        height: parent.height * 1.12
        x: -width * 0.05 - root.ex * 60 * root.u
        y: -height * 0.05 - root.ey * 40 * root.u
        fillMode: Image.PreserveAspectCrop
        opacity: root.pal.dust
        Behavior on opacity { NumberAnimation { duration: 500 } }
    }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onPositionChanged: {
            root.px = (mouse.x / width - 0.5) * 2
            root.py = (mouse.y / height - 0.5) * 2
        }
        onClicked: {
            root.menuOpen = false
            pw.forceActiveFocus()
        }
    }

    Item {
        id: ui
        anchors.fill: parent
        opacity: 0
        Component.onCompleted: fadeIn.start()
        NumberAnimation { id: fadeIn; target: ui; property: "opacity"; from: 0; to: 1; duration: 1000; easing.type: Easing.OutCubic }

        Column {
            x: 96 * root.u
            y: root.height * 0.075
            spacing: 4 * root.u
            Text { text: Qt.formatDate(root.now, "dddd, d MMMM"); font.family: semi.name; font.pixelSize: 24 * root.u; color: root.pal.fg }
            Text { text: root.greeting(); font.family: semi.name; font.pixelSize: 16 * root.u; color: root.pal.dim }
        }

        Column {
            id: login
            x: 96 * root.u
            y: root.height * 0.655
            spacing: 6 * root.u

            Text {
                text: userBox.currentText
                font.family: semi.name
                font.pixelSize: 40 * root.u
                color: root.pal.fg
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.cycle(userBox) }
            }
            Row {
                spacing: 8 * root.u
                Icon { anchors.verticalCenter: parent.verticalCenter; name: "session"; size: 16 * root.u; color: root.pal.dim }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: sessBox.currentText
                    font.family: semi.name
                    font.pixelSize: 15 * root.u
                    color: root.pal.dim
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.cycle(sessBox) }
                }
            }
            Item { width: 1; height: 14 * root.u }
            Item {
                id: field
                width: 420 * root.u
                height: 56 * root.u
                property real shiftX: 0
                transform: Translate { x: field.shiftX }
                Glass { anchors.fill: parent; radius: height / 2; backdrop: bgScene; tint: root.pal.glass; edge: pw.activeFocus ? root.pal.acc : root.pal.edge; hi: root.pal.hi }
                SequentialAnimation {
                    id: shake
                    NumberAnimation { target: field; property: "shiftX"; to: -14 * root.u; duration: 60 }
                    NumberAnimation { target: field; property: "shiftX"; to: 14 * root.u; duration: 90 }
                    NumberAnimation { target: field; property: "shiftX"; to: -9 * root.u; duration: 80 }
                    NumberAnimation { target: field; property: "shiftX"; to: 0; duration: 70 }
                }
                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 26 * root.u
                    anchors.verticalCenter: parent.verticalCenter
                    visible: pw.text === "" && !root.busy
                    text: "Password"
                    font.family: semi.name
                    font.pixelSize: 22 * root.u
                    color: root.pal.dim
                }
                TextInput {
                    id: pw
                    anchors.left: parent.left
                    anchors.leftMargin: 26 * root.u
                    anchors.right: go.left
                    anchors.rightMargin: 12 * root.u
                    anchors.verticalCenter: parent.verticalCenter
                    echoMode: TextInput.Password
                    passwordCharacter: "•"
                    font.family: semi.name
                    font.pixelSize: 24 * root.u
                    color: root.pal.fg
                    clip: true
                    focus: true
                    enabled: !root.busy
                    onAccepted: root.doLogin()
                    onTextChanged: if (text !== "") root.error = ""
                    Keys.onEscapePressed: root.menuOpen = false
                }
                Rectangle {
                    id: go
                    anchors.right: parent.right
                    anchors.rightMargin: 6 * root.u
                    anchors.verticalCenter: parent.verticalCenter
                    width: 44 * root.u
                    height: width
                    radius: width / 2
                    color: root.pal.acc
                    opacity: root.busy ? 0.4 : 1
                    Icon { anchors.centerIn: parent; name: "arrow"; size: 24 * root.u; color: root.pal.onAcc }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.doLogin() }
                }
            }
            Row {
                spacing: 16 * root.u
                height: 24 * root.u
                Text { visible: root.error !== ""; text: root.error; font.family: semi.name; font.pixelSize: 14 * root.u; color: "#ff7a7a" }
                Text { visible: root.kbName() !== ""; text: root.kbName(); font.family: semi.name; font.pixelSize: 14 * root.u; color: root.pal.dim }
                Row {
                    visible: keyboard.capsLock
                    spacing: 6 * root.u
                    Icon { anchors.verticalCenter: parent.verticalCenter; name: "caps"; size: 14 * root.u; color: "#ff7a7a" }
                    Text { anchors.verticalCenter: parent.verticalCenter; text: "Caps Lock is on"; font.family: semi.name; font.pixelSize: 14 * root.u; color: "#ff7a7a" }
                }
            }
        }

        Item {
            id: strip
            x: 96 * root.u
            y: root.height - 160 * root.u
            width: root.width - 192 * root.u
            height: 96 * root.u

            Glass { x: -28 * root.u; y: -10 * root.u; width: parent.width + 56 * root.u; height: parent.height + 28 * root.u; radius: 30 * root.u; backdrop: bgScene; tint: root.pal.glass; edge: root.pal.edge; hi: root.pal.hi }

            Item {
                x: 0
                y: 22 * root.u
                width: 330 * root.u
                height: 74 * root.u
                Canvas {
                    id: ring
                    width: 64 * root.u
                    height: width
                    property real v: root.satPhase
                    property color c1: root.pal.acc
                    property color c2: root.pal.line
                    onVChanged: requestPaint()
                    onC1Changed: requestPaint()
                    onC2Changed: requestPaint()
                    onPaint: {
                        var ctx = getContext("2d")
                        var r = width / 2 - 4 * root.u
                        ctx.reset()
                        ctx.lineWidth = 4 * root.u
                        ctx.lineCap = "round"
                        ctx.strokeStyle = c2
                        ctx.beginPath()
                        ctx.arc(width / 2, height / 2, r, 0, Math.PI * 2)
                        ctx.stroke()
                        ctx.strokeStyle = c1
                        ctx.beginPath()
                        ctx.arc(width / 2, height / 2, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.max(0.01, v))
                        ctx.stroke()
                    }
                    Text { anchors.centerIn: parent; text: Math.floor(root.satPhase * 100); font.family: semi.name; font.pixelSize: 17 * root.u; color: root.pal.fg }
                }
                Column {
                    x: 84 * root.u
                    anchors.verticalCenter: ring.verticalCenter
                    spacing: 3 * root.u
                    Text { text: "Saturn day"; font.family: semi.name; font.pixelSize: 16 * root.u; color: root.pal.fg }
                    Text { text: "10h 34m, right now"; font.family: semi.name; font.pixelSize: 13 * root.u; color: root.pal.dim }
                }
            }

            Item {
                x: 380 * root.u
                y: 22 * root.u
                width: 360 * root.u
                height: 74 * root.u
                Grid {
                    columns: 2
                    columnSpacing: 36 * root.u
                    rowSpacing: 8 * root.u
                    Repeater {
                        model: [
                            { name: "Tokyo", off: 9 },
                            { name: "Dubai", off: 4 },
                            { name: "UTC", off: 0 },
                            { name: "Sao Paulo", off: -3 }
                        ]
                        Row {
                            spacing: 10 * root.u
                            Text { width: 74 * root.u; text: modelData.name; font.family: semi.name; font.pixelSize: 13 * root.u; color: root.pal.dim }
                            Text { text: root.zone(modelData.off); font.family: semi.name; font.pixelSize: 16 * root.u; color: root.pal.fg }
                        }
                    }
                }
            }

            Item {
                x: 800 * root.u
                y: 22 * root.u
                width: 520 * root.u
                height: 74 * root.u
                Row {
                    spacing: 6 * root.u
                    Repeater {
                        model: 7
                        Item {
                            width: 62 * root.u
                            height: 62 * root.u
                            property date d: new Date(root.now.getFullYear(), root.now.getMonth(), root.now.getDate() - ((root.now.getDay() + 6) % 7) + index)
                            property bool today: d.getDate() === root.now.getDate() && d.getMonth() === root.now.getMonth()
                            Rectangle {
                                anchors.fill: parent
                                radius: 14 * root.u
                                color: parent.today ? root.pal.acc : "transparent"
                                border.width: parent.today ? 0 : 1
                                border.color: root.pal.line
                            }
                            Column {
                                anchors.centerIn: parent
                                spacing: 2 * root.u
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: Qt.formatDate(parent.parent.d, "ddd")
                                    font.family: semi.name
                                    font.pixelSize: 12 * root.u
                                    color: parent.parent.today ? root.pal.onAcc : root.pal.dim
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: parent.parent.d.getDate()
                                    font.family: semi.name
                                    font.pixelSize: 20 * root.u
                                    color: parent.parent.today ? root.pal.onAcc : root.pal.fg
                                }
                            }
                        }
                    }
                }
            }

            Item {
                x: 1380 * root.u
                y: 22 * root.u
                width: 240 * root.u
                height: 74 * root.u
                Column {
                    spacing: 14 * root.u
                    Repeater {
                        model: 2
                        Item {
                            id: bar
                            width: 240 * root.u
                            height: 28 * root.u
                            property real v: index === 0 ? root.dayFrac : root.yearFrac
                            Text { text: index === 0 ? "Today" : "This year"; font.family: semi.name; font.pixelSize: 13 * root.u; color: root.pal.dim }
                            Text { anchors.right: parent.right; text: Math.floor(bar.v * 100) + "%"; font.family: semi.name; font.pixelSize: 13 * root.u; color: root.pal.fg }
                            Rectangle { y: 22 * root.u; width: parent.width; height: 2 * root.u; color: root.pal.line }
                            Rectangle { y: 22 * root.u; width: parent.width * bar.v; height: 2 * root.u; color: root.pal.acc }
                        }
                    }
                }
            }
        }

        Row {
            x: root.width - 96 * root.u - width
            y: 64 * root.u
            spacing: 10 * root.u
            Item {
                width: 44 * root.u
                height: width
                Glass { anchors.fill: parent; radius: width / 2; backdrop: bgScene; tint: modeMa.containsMouse ? root.pal.edge : root.pal.glass; edge: root.pal.edge; hi: root.pal.hi }
                Icon {
                    anchors.centerIn: parent
                    name: root.mode === "dark" ? "moon" : root.mode === "light" ? "sun" : "contrast"
                    size: 22 * root.u
                    color: root.pal.fg
                }
                MouseArea { id: modeMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.nextMode() }
            }
            Item {
                width: 44 * root.u
                height: width
                Glass { anchors.fill: parent; radius: width / 2; backdrop: bgScene; tint: pwrMa.containsMouse || root.menuOpen ? root.pal.edge : root.pal.glass; edge: root.pal.edge; hi: root.pal.hi }
                Icon { anchors.centerIn: parent; name: "power"; size: 22 * root.u; color: "#ff7a7a" }
                MouseArea { id: pwrMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.menuOpen = !root.menuOpen }
            }
        }

        Item {
            id: menu
            width: 200 * root.u
            height: menuCol.height + 20 * root.u
            x: root.width - 96 * root.u - width
            y: 64 * root.u + 44 * root.u + 12 * root.u
            visible: opacity > 0
            opacity: root.menuOpen ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 160 } }
            Glass { anchors.fill: parent; radius: 18 * root.u; backdrop: bgScene; tint: root.pal.glass; edge: root.pal.edge; hi: root.pal.hi }
            Column {
                id: menuCol
                x: 10 * root.u
                y: 10 * root.u
                spacing: 2 * root.u
                Repeater {
                    model: 3
                    Rectangle {
                        id: mi
                        property bool ok: index === 0 ? sddm.canSuspend : index === 1 ? sddm.canReboot : sddm.canPowerOff
                        property bool red: index === 2
                        visible: ok
                        width: 180 * root.u
                        height: ok ? 40 * root.u : 0
                        radius: 10 * root.u
                        color: itemMa.containsMouse ? root.pal.line : "transparent"
                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            x: 14 * root.u
                            spacing: 12 * root.u
                            Icon { anchors.verticalCenter: parent.verticalCenter; name: index === 0 ? "suspend" : index === 1 ? "reboot" : "power"; size: 18 * root.u; color: mi.red ? "#ff7a7a" : root.pal.fg }
                            Text { anchors.verticalCenter: parent.verticalCenter; text: index === 0 ? "Suspend" : index === 1 ? "Reboot" : "Power off"; font.family: semi.name; font.pixelSize: 15 * root.u; color: mi.red ? "#ff7a7a" : root.pal.fg }
                        }
                        MouseArea {
                            id: itemMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.menuOpen = false
                                if (index === 0) sddm.suspend()
                                else if (index === 1) sddm.reboot()
                                else sddm.powerOff()
                            }
                        }
                    }
                }
            }
        }
    }

    Component.onCompleted: pw.forceActiveFocus()
}
