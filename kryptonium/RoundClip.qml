import QtQuick
import Qt5Compat.GraphicalEffects

Item {
    id: rc
    property real radius: 12
    property bool active: true
    default property alias content: holder.data

    Item {
        id: holder
        anchors.fill: parent
        layer.enabled: rc.active
        layer.effect: OpacityMask { maskSource: maskRect }
    }
    Rectangle {
        id: maskRect
        anchors.fill: parent
        radius: rc.radius
        visible: false
    }
}
