import QtQuick

SpringAnimation {
    property string token: "spatialDefault"
    spring: Config.springQs(token)
    damping: Config.springQd(token)
    epsilon: 0.003
}
