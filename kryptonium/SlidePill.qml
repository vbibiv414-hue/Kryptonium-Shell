import QtQuick

Rectangle {
    id: pill
    property Item tgt: null
    property bool goRight: true
    property bool armed: false
    property real edgeL: tgt ? tgt.x : 0
    property real edgeR: tgt ? tgt.x + tgt.width : 0
    property real edgeY: tgt ? tgt.y : 0
    property real edgeH: tgt ? tgt.height : 0
    visible: tgt !== null && edgeR > edgeL
    x: edgeL
    y: edgeY
    width: Math.max(0, edgeR - edgeL)
    height: edgeH
    radius: tgt && tgt.radius !== undefined ? tgt.radius : 8
    color: Config.accent

    function moveTo(it) {
        if (it === tgt) return
        if (tgt) goRight = it.x + it.width / 2 >= (edgeL + edgeR) / 2
        tgt = it
        if (!armed) settle.restart()
    }

    Timer { id: settle; interval: 80; onTriggered: pill.armed = true }
    Behavior on edgeL { enabled: pill.armed; SpringAnim { token: pill.goRight ? "pillTrail" : "pillLead" } }
    Behavior on edgeR { enabled: pill.armed; SpringAnim { token: pill.goRight ? "pillLead" : "pillTrail" } }
    Behavior on edgeY { enabled: pill.armed; SpringAnim { token: "spatialDefault" } }
    Behavior on edgeH { enabled: pill.armed; SpringAnim { token: "spatialDefault" } }
}
