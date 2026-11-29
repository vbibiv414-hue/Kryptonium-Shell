import QtQuick
import QtQuick.Controls

Slider {
    id: sl
    property color acc: "white"
    implicitHeight: 22
    from: 0; to: 1
    background: Rectangle {
        x: sl.leftPadding; y: sl.topPadding + sl.availableHeight / 2 - height / 2
        width: sl.availableWidth; height: 6; radius: 3; color: Qt.rgba(1, 1, 1, 0.14)
        Rectangle { width: sl.visualPosition * parent.width; height: parent.height; radius: 3; color: sl.acc }
    }
    handle: Rectangle {
        x: sl.leftPadding + sl.visualPosition * (sl.availableWidth - width)
        y: sl.topPadding + sl.availableHeight / 2 - height / 2
        width: 16; height: 16; radius: 8; color: sl.acc
    }
}
