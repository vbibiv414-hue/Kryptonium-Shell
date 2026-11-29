import QtQuick

Item {
    id: pv
    property bool interactive: false
    property bool editing: false
    readonly property real k: Math.min(width / 1920, height / 1080)
    implicitHeight: width * 9 / 16
    clip: true
    function replay() { lcView.replayIntro() }

    Rectangle { anchors.fill: parent; color: Config.s1 }
    Item {
        x: (pv.width - 1920 * pv.k) / 2
        y: (pv.height - 1080 * pv.k) / 2
        width: 1920 * pv.k
        height: 1080 * pv.k
        clip: true
        Item {
            width: 1920
            height: 1080
            scale: pv.k
            transformOrigin: Item.TopLeft
            LockContent {
                id: lcView
                anchors.fill: parent
                preview: true
                interactive: pv.interactive
                editing: pv.editing
            }
        }
    }
}
