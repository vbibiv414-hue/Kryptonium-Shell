import Quickshell
import QtQuick
import QtQuick.Layouts

FloatingWindow {
    id: win
    property bool editing: false
    title: I18n.tr("Lock screen preview")
    implicitWidth: 960
    implicitHeight: 560
    color: Config.s1

    ColumnLayout {
        anchors.fill: parent
        spacing: 0
        LockPreview {
            id: pvItem
            Layout.fillWidth: true
            Layout.fillHeight: true
            interactive: true
            editing: win.editing
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 6
            spacing: 8
            Rectangle {
                Layout.preferredWidth: 130; Layout.preferredHeight: 28; radius: 9
                color: editing ? Config.accent : Config.s3
                Text { anchors.centerIn: parent; text: editing ? I18n.tr("Done editing") : I18n.tr("Edit layout (drag)"); color: editing ? Config.s2 : "white"; font.family: Config.fontFamily; font.pixelSize: 12; font.bold: true }
                MouseArea { anchors.fill: parent; onClicked: editing = !editing }
            }
            Rectangle {
                Layout.preferredWidth: 110; Layout.preferredHeight: 28; radius: 9
                color: Config.s3
                Text { anchors.centerIn: parent; text: I18n.tr("Reset layout"); color: "white"; font.family: Config.fontFamily; font.pixelSize: 12 }
                MouseArea { anchors.fill: parent; onClicked: Config.resetLockLayout() }
            }
            Rectangle {
                Layout.preferredWidth: 110; Layout.preferredHeight: 28; radius: 9
                color: Config.s3
                Text { anchors.centerIn: parent; text: I18n.tr("Replay intro"); color: "white"; font.family: Config.fontFamily; font.pixelSize: 12 }
                MouseArea { anchors.fill: parent; onClicked: pvItem.replay() }
            }
            Item { Layout.fillWidth: true }
        }
        Text {
            Layout.fillWidth: true
            Layout.preferredHeight: 26
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: editing ? I18n.tr("Drag any widget to move it. Positions save automatically.") : I18n.tr("Click here, then type to try:  Enter = wrong password  ·  Shift+Enter = unlock effect  ·  Esc = clear")
            color: "#8a8a95"; font.family: Config.fontFamily; font.pixelSize: 11
        }
    }
}
