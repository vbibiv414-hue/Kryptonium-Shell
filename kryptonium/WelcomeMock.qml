import QtQuick

Item {
    id: m
    property string focusId: "hello"
    readonly property bool all: focusId === "hello" || focusId === "start"
    function on(id) { return focusId === id }
    function base(id) { return (on(id) || all) ? 1 : 0.3 }
    implicitWidth: 500
    implicitHeight: 312

    Rectangle {
        anchors.fill: parent
        radius: Config.rLg
        color: Config.s1
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.1)
    }
    RoundClip {
        anchors.fill: parent
        anchors.margins: 1
        radius: Config.rLg - 1
        Image {
            anchors.fill: parent
            source: Wallpaper.path !== "" ? "file://" + Wallpaper.path : ""
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: 640
            sourceSize.height: 400
            asynchronous: true
            cache: false
        }
        Rectangle { anchors.fill: parent; color: "black"; opacity: 0.28 }
    }

    Rectangle {
        x: m.width * 0.03
        y: m.height * 0.04
        width: m.width * 0.94
        height: m.height * 0.08
        radius: height / 2
        color: Qt.alpha(Config.s2, 0.95)
        border.width: 2
        border.color: m.on("bar") ? Config.accent : "transparent"
        opacity: m.base("bar")
        Behavior on opacity { SpringAnim { token: "effectsDefault" } }
        Behavior on border.color { ColorAnimation { duration: Config.ms(180) } }
        Row {
            anchors.left: parent.left
            anchors.leftMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5
            Repeater {
                model: 5
                Rectangle { required property int index; width: index === 1 ? 20 : 8; height: 8; radius: 4; color: index === 1 ? Config.accent : Config.s5 }
            }
        }
        Rectangle { anchors.centerIn: parent; width: 56; height: 8; radius: 4; color: "#c8c8d2" }
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Repeater { model: 3; Rectangle { width: 14; height: 14; radius: 7; color: Config.s5 } }
        }
    }

    Rectangle {
        x: m.width * 0.03
        y: m.height * 0.68
        width: m.width * 0.34
        height: m.height * 0.22
        radius: Config.rMd
        color: Qt.alpha(Config.s2, 0.95)
        border.width: 2
        border.color: m.on("corner") ? Config.accent : "transparent"
        opacity: m.base("corner")
        Behavior on opacity { SpringAnim { token: "effectsDefault" } }
        Behavior on border.color { ColorAnimation { duration: Config.ms(180) } }
        Rectangle { x: 10; anchors.verticalCenter: parent.verticalCenter; width: parent.height - 20; height: width; radius: 8; color: Config.accent }
        Column {
            x: parent.height
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Rectangle { width: 70; height: 7; radius: 3; color: "white" }
            Rectangle { width: 46; height: 6; radius: 3; color: "#8a8a96" }
            Rectangle { width: 86; height: 4; radius: 2; color: Config.s5; Rectangle { width: 34; height: 4; radius: 2; color: Config.accent } }
        }
    }
    Rectangle {
        x: m.width * 0.75
        y: m.height * 0.82
        width: m.width * 0.22
        height: m.height * 0.08
        radius: height / 2
        color: Qt.alpha(Config.s2, 0.95)
        border.width: 2
        border.color: m.on("corner") ? Config.accent : "transparent"
        opacity: m.base("corner")
        Behavior on opacity { SpringAnim { token: "effectsDefault" } }
        Behavior on border.color { ColorAnimation { duration: Config.ms(180) } }
        Row {
            anchors.centerIn: parent
            spacing: 6
            Repeater { model: 3; Rectangle { width: 10; height: 10; radius: 5; color: index === 0 ? Config.accent : Config.s5; required property int index } }
        }
    }

    Rectangle {
        x: m.width * 0.34
        y: m.height * 0.86
        width: m.width * 0.32
        height: m.height * 0.1
        radius: height / 2
        color: Qt.alpha(Config.s2, 0.95)
        border.width: 2
        border.color: m.on("dock") ? Config.accent : "transparent"
        opacity: m.on("dock") ? 1 : (m.all ? 0.3 : 0.15)
        Behavior on opacity { SpringAnim { token: "effectsDefault" } }
        Behavior on border.color { ColorAnimation { duration: Config.ms(180) } }
        Row {
            anchors.centerIn: parent
            spacing: 8
            Repeater { model: 5; Rectangle { width: 14; height: 14; radius: 5; color: Config.s5 } }
        }
    }

    Rectangle {
        id: launcher
        x: m.width * 0.28
        y: m.height * 0.18
        width: m.width * 0.44
        height: m.height * 0.6
        radius: Config.rLg
        color: Qt.alpha(Config.s1, 0.97)
        border.width: 2
        border.color: Config.accent
        opacity: m.on("launcher") ? 1 : 0
        scale: m.on("launcher") ? 1 : 0.9
        Behavior on opacity { SpringAnim { token: "effectsDefault" } }
        Behavior on scale { SpringAnim { token: "spatialDefault" } }
        Rectangle { x: 12; y: 12; width: parent.width - 24; height: 22; radius: 11; color: Config.s3 }
        Column {
            x: 12
            y: 44
            spacing: 8
            Repeater {
                model: 4
                Row {
                    spacing: 10
                    Rectangle { width: 22; height: 22; radius: 7; color: Config.s5 }
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 60 + (index % 3) * 24; height: 7; radius: 3; color: "#c8c8d2"; required property int index }
                }
            }
        }
    }

    Rectangle {
        x: m.width * 0.38
        y: m.height * 0.32
        width: m.width * 0.24
        height: 140
        radius: Config.rMd
        color: Config.s2
        border.width: 2
        border.color: Config.accent
        opacity: m.on("menu") ? 1 : 0
        scale: m.on("menu") ? 1 : 0.85
        transformOrigin: Item.TopLeft
        Behavior on opacity { SpringAnim { token: "effectsDefault" } }
        Behavior on scale { SpringAnim { token: "spatialDefault" } }
        Column {
            anchors.fill: parent
            anchors.margins: 8
            spacing: 6
            Repeater {
                model: 4
                Rectangle { required property int index; width: parent.width; height: 24; radius: 7; color: index === 1 ? Qt.alpha(Config.accent, 0.3) : "transparent"
                    Rectangle { x: 8; anchors.verticalCenter: parent.verticalCenter; width: 12; height: 12; radius: 6; color: Config.accent }
                    Rectangle { x: 28; anchors.verticalCenter: parent.verticalCenter; width: 50; height: 6; radius: 3; color: "#c8c8d2" }
                }
            }
        }
    }

    Rectangle {
        x: m.width * 0.64
        y: m.height * 0.16
        width: m.width * 0.33
        height: m.height * 0.62
        radius: Config.rLg
        color: Qt.alpha(Config.s1, 0.97)
        border.width: 2
        border.color: Config.accent
        opacity: m.on("control") ? 1 : 0
        scale: m.on("control") ? 1 : 0.9
        transformOrigin: Item.TopRight
        Behavior on opacity { SpringAnim { token: "effectsDefault" } }
        Behavior on scale { SpringAnim { token: "spatialDefault" } }
        Grid {
            x: 12
            y: 12
            columns: 2
            spacing: 8
            Repeater { model: 4; Rectangle { required property int index; width: (parent.parent.width - 32) / 2; height: 36; radius: 12; color: index === 0 ? Config.accent : Config.s3 } }
        }
        Column {
            x: 12
            y: parent.height - 70
            spacing: 14
            Repeater { model: 2; Rectangle { width: parent.parent.width - 24; height: 6; radius: 3; color: Config.s5; Rectangle { width: parent.width * 0.6; height: 6; radius: 3; color: Config.accent } } }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: Config.rLg
        color: Qt.rgba(0, 0, 0, 0.62)
        opacity: m.on("lock") ? 1 : 0
        Behavior on opacity { SpringAnim { token: "effectsDefault" } }
        Column {
            anchors.centerIn: parent
            spacing: 14
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 120; height: 22; radius: 8; color: "white" }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 190
                height: 34
                radius: 17
                color: Qt.alpha(Config.s2, 0.95)
                border.width: 2
                border.color: Config.accent
                Row {
                    anchors.centerIn: parent
                    spacing: 5
                    Repeater { model: 5; Rectangle { required property int index; width: index === 4 ? 14 : 10; height: width; radius: width / 2; color: Config.accent } }
                }
            }
        }
    }
}
