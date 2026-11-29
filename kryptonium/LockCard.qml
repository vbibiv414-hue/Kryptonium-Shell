import QtQuick

Rectangle {
    DepthSheen {}
    DepthShadow { level: 2 }
    radius: 22
    color: Qt.alpha(Config.s1, Config.lockCfg.card / 100)
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.10)
}
