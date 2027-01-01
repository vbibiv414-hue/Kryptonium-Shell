pragma Singleton
import QtQuick

QtObject {
    readonly property string iconFont: "JetBrainsMono Nerd Font"
    readonly property color accent: Config.accent
    readonly property color surface: Config.glassOn ? Qt.rgba(0.04, 0.06, 0.09, 0.5) : Qt.tint(Config.s2, Qt.rgba(accent.r, accent.g, accent.b, 0.16))
    readonly property color surfaceHi: Config.glassOn ? Qt.rgba(0.04, 0.06, 0.09, 0.62) : Qt.tint(Config.s3, Qt.rgba(accent.r, accent.g, accent.b, 0.22))
    readonly property color track: Qt.rgba(1, 1, 1, 0.12)
    readonly property color fill: Qt.lighter(accent, 1.2)
    readonly property color ink: Config.s2
    readonly property color text: "#ececf2"
    readonly property color sub: "#a4a4b0"
}
