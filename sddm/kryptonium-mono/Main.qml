import QtQuick 2.15
import QtQuick.Controls 2.15

Item {
    id: root
    width: 1920
    height: 1080

    readonly property real u: Math.min(width / 1920, height / 1080)
    property bool dark: String(config.mode) !== "white"
    property date now: new Date()
    property bool busy: false
    property string error: ""

    property color bg: dark ? "#000000" : "#ffffff"
    property color fg: dark ? "#ffffff" : "#000000"
    property color dim: dark ? "#7a7a7a" : "#8a8a8a"
    property color line: dark ? "#33ffffff" : "#33000000"

    property bool prevDark: true
    property bool ripOn: false
    property real rip: 0
    property real ripX: 0
    property real ripY: 0
    readonly property real ripMax: Math.sqrt(width * width + height * height)

    function pal(d, k) {
        if (k === "bg") return d ? "#000000" : "#ffffff"
        if (k === "fg") return d ? "#ffffff" : "#000000"
        if (k === "dim") return d ? "#7a7a7a" : "#8a8a8a"
        return d ? "#33ffffff" : "#33000000"
    }
    function c(it, k) {
        var d = dark
        if (ripOn) {
            var p = it.mapToItem(root, it.width / 2, it.height / 2)
            if (Math.sqrt((p.x - ripX) * (p.x - ripX) + (p.y - ripY) * (p.y - ripY)) >= rip) d = prevDark
        }
        return pal(d, k)
    }
    function toggleMode() {
        if (ripOn) return
        var p = modeBtn.mapToItem(root, modeBtn.width / 2, modeBtn.height / 2)
        ripX = p.x
        ripY = p.y
        rip = 0
        prevDark = dark
        ripOn = true
        dark = !dark
        ripAnim.restart()
        pw.forceActiveFocus()
    }
    NumberAnimation {
        id: ripAnim
        target: root
        property: "rip"
        from: 0
        to: root.ripMax
        duration: 700
        easing.type: Easing.InOutCubic
        onFinished: { root.ripOn = false; root.prevDark = root.dark }
    }

    property string holdLabel: ""
    property real holdX: width - 60 * u
    property real holdY: height - 60 * u
    property real hold: 0
    property var holdAction: null

    function two(n) { return n < 10 ? "0" + n : "" + n }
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
    function pressHold(item, label, action) {
        var p = item.mapToItem(root, item.width / 2, item.height / 2)
        holdX = p.x
        holdY = p.y
        holdLabel = label
        holdAction = action
        holdOut.stop()
        holdIn.duration = 900 * (1 - hold)
        holdIn.start()
    }
    function releaseHold() {
        if (!holdIn.running) return
        holdIn.stop()
        holdOut.duration = 300 * hold
        holdOut.start()
    }

    FontLoader { id: light; source: "fonts/InterDisplay-Light.otf" }
    FontLoader { id: semi; source: "fonts/Inter-SemiBold.otf" }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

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

    Rectangle { anchors.fill: parent; color: root.pal(root.ripOn ? root.prevDark : root.dark, "bg") }
    Rectangle {
        visible: root.ripOn
        width: 2 * root.rip
        height: width
        radius: width / 2
        x: root.ripX - width / 2
        y: root.ripY - width / 2
        color: root.pal(root.dark, "bg")
    }

    Column {
        id: clock
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.5 - height * 0.86
        spacing: -64 * root.u

        Text {
            id: hh
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.two(root.now.getHours())
            font.family: light.name
            font.pixelSize: 240 * root.u
            color: root.c(hh, "fg")
        }
        Text {
            id: mm
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.two(root.now.getMinutes())
            font.family: light.name
            font.pixelSize: 240 * root.u
            color: root.c(mm, "dim")
        }
        Item { width: 1; height: 120 * root.u }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(root.now, "dddd, d MMMM")
            font.family: semi.name
            font.pixelSize: 20 * root.u
            font.letterSpacing: 1 * root.u
            color: root.c(parent, "dim")
        }
    }

    Item {
        id: form
        width: 380 * root.u
        height: 56 * root.u
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.5 + 330 * root.u

        SequentialAnimation {
            id: shake
            NumberAnimation { target: form; property: "x"; to: form.x + 14 * root.u; duration: 55 }
            NumberAnimation { target: form; property: "x"; to: form.x - 14 * root.u; duration: 90 }
            NumberAnimation { target: form; property: "x"; to: form.x + 8 * root.u; duration: 80 }
            NumberAnimation { target: form; property: "x"; to: form.x; duration: 60 }
        }

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: "transparent"
            border.width: 1
            border.color: root.c(parent, pw.activeFocus ? "fg" : "line")
            Behavior on border.color { ColorAnimation { duration: 200 } }
        }
        Icon {
            x: 20 * root.u
            anchors.verticalCenter: parent.verticalCenter
            name: "lock"
            size: 20 * root.u
            color: root.c(parent, "dim")
        }
        TextInput {
            id: pw
            anchors { left: parent.left; right: go.left; leftMargin: 54 * root.u; rightMargin: 10 * root.u; verticalCenter: parent.verticalCenter }
            echoMode: TextInput.Password
            passwordCharacter: "•"
            font.family: semi.name
            font.pixelSize: 20 * root.u
            color: root.c(parent, "fg")
            clip: true
            enabled: !root.busy
            focus: true
            selectByMouse: true
            onAccepted: root.doLogin()
            onTextChanged: root.error = ""
            Keys.onEscapePressed: text = ""
        }
        Rectangle {
            id: go
            width: parent.height - 12 * root.u
            height: width
            radius: width / 2
            anchors { right: parent.right; rightMargin: 6 * root.u; verticalCenter: parent.verticalCenter }
            color: root.c(parent, "fg")
            opacity: pw.text === "" || root.busy ? 0.35 : 1
            Behavior on opacity { NumberAnimation { duration: 150 } }
            Icon { anchors.centerIn: parent; name: "arrow"; size: 22 * root.u; color: root.c(parent, "bg") }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.doLogin() }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: form.y + form.height + 14 * root.u
        text: root.error !== "" ? root.error : keyboard.capsLock ? "Caps Lock is on" : ""
        font.family: semi.name
        font.pixelSize: 15 * root.u
        color: root.error !== "" ? "#ff6b6b" : root.c(parent, "dim")
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        y: form.y + form.height + 54 * root.u
        spacing: 18 * root.u

        Text {
            text: userBox.currentText
            font.family: semi.name
            font.pixelSize: 16 * root.u
            color: root.c(parent, userHit.containsMouse ? "fg" : "dim")
            MouseArea { id: userHit; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.cycle(userBox) }
        }
        Rectangle { width: 1; height: 16 * root.u; anchors.verticalCenter: parent.verticalCenter; color: root.c(parent, "line") }
        Text {
            text: sessBox.currentText
            font.family: semi.name
            font.pixelSize: 16 * root.u
            color: root.c(parent, sessHit.containsMouse ? "fg" : "dim")
            MouseArea { id: sessHit; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.cycle(sessBox) }
        }
    }

    Rectangle {
        id: modeBtn
        width: 44 * root.u
        height: width
        radius: width / 2
        x: 32 * root.u
        y: root.height - height - 32 * root.u
        color: "transparent"
        border.width: 1
        border.color: root.c(parent, "line")
        Icon { anchors.centerIn: parent; name: root.dark ? "moon" : "sun"; size: 20 * root.u; color: root.c(parent, "fg") }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggleMode() }
    }

    Row {
        anchors { right: parent.right; rightMargin: 32 * root.u; bottom: parent.bottom; bottomMargin: 32 * root.u }
        spacing: 12 * root.u

        Repeater {
            model: [
                { icon: "suspend", label: "Hold to sleep", ok: sddm.canSuspend },
                { icon: "reboot", label: "Hold to restart", ok: sddm.canReboot },
                { icon: "power", label: "Hold to power off", ok: sddm.canPowerOff }
            ]
            delegate: Rectangle {
                id: pb
                visible: modelData.ok
                width: 44 * root.u
                height: width
                radius: width / 2
                color: "transparent"
                border.width: 1
                border.color: root.c(parent, "line")
                Icon { anchors.centerIn: parent; name: modelData.icon; size: 20 * root.u; color: root.c(parent, "fg") }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onPressed: root.pressHold(pb, modelData.label, function () {
                        if (index === 0) sddm.suspend()
                        else if (index === 1) sddm.reboot()
                        else sddm.powerOff()
                    })
                    onReleased: root.releaseHold()
                    onCanceled: root.releaseHold()
                }
            }
        }
    }

    Rectangle {
        id: wipe
        readonly property real maxR: Math.sqrt(root.width * root.width + root.height * root.height)
        width: 2 * maxR * root.hold
        height: width
        radius: width / 2
        x: root.holdX - width / 2
        y: root.holdY - width / 2
        color: root.fg
        visible: root.hold > 0
    }
    Text {
        anchors.centerIn: parent
        text: root.holdLabel
        font.family: semi.name
        font.pixelSize: 26 * root.u
        color: root.bg
        opacity: Math.max(0, (root.hold - 0.35) / 0.65)
        visible: root.hold > 0
    }

    NumberAnimation {
        id: holdIn
        target: root
        property: "hold"
        to: 1
        easing.type: Easing.InOutQuad
        onFinished: {
            if (root.hold >= 1 && root.holdAction) {
                var a = root.holdAction
                root.holdAction = null
                a()
                holdReset.start()
            }
        }
    }
    NumberAnimation { id: holdOut; target: root; property: "hold"; to: 0; easing.type: Easing.OutQuad }
    Timer { id: holdReset; interval: 2500; onTriggered: root.hold = 0 }

    Component.onCompleted: pw.forceActiveFocus()
}
