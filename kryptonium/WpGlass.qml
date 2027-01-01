import QtQuick

Item {
    id: w
    property real radius: 24
    readonly property bool on: Config.glassOn && !Config.sysBlur
    anchors.fill: parent
    z: -1
    visible: on

    FrameAnimation {
        running: w.visible
        onTriggered: {
            const p = h.mapToItem(null, 0, 0)
            if (p.x !== 0 || p.y !== 0) { h.x -= p.x; h.y -= p.y }
        }
    }

    Item {
        id: h
        width: Window.width
        height: Window.height
        visible: false
        property alias bgTex: tex
        Image {
            id: img
            anchors.fill: parent
            source: w.on ? "file://" + Config.currentWallpaper : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            sourceSize: Qt.size(h.width / 2, h.height / 2)
            onStatusChanged: if (status === Image.Ready) tex.scheduleUpdate()
        }
        ShaderEffectSource { id: tex; sourceItem: img; live: false; visible: false; width: h.width; height: h.height }
    }

    LockGlass {
        anchors.fill: parent
        host: h
        force: true
        radius: w.radius
        strengthO: 7
        blurO: Config.glassBlur / 20
        tintO: 0.16
    }
}
