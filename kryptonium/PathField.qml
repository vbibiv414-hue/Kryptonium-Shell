import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

RowLayout {
    id: pf
    property string value
    property bool dir: false
    property string title
    property string filter
    property string placeholder
    signal picked(string path)

    spacing: 8

    Process {
        id: chooser
        command: ["sh", "-c", `p="$3"; case "$p" in "~"*) p="$HOME\${p#"~"}";; esac; [ -z "$p" ] && p="$HOME"; [ -d "$p" ] && p="$p/"
if command -v zenity >/dev/null; then
  if [ "$1" = dir ]; then zenity --file-selection --directory --title="$2" --filename="$p"
  else zenity --file-selection --title="$2" --filename="$p" \${4:+--file-filter="$4"}; fi
elif command -v kdialog >/dev/null; then
  if [ "$1" = dir ]; then kdialog --title "$2" --getexistingdirectory "$p"
  else kdialog --title "$2" --getopenfilename "$p" "\${4#*| }"; fi
else notify-send "Kryptonium" "Install zenity or kdialog"; fi`,
            "sh", pf.dir ? "dir" : "file", pf.title, pf.value, pf.filter]
        stdout: StdioCollector {
            onStreamFinished: { const t = text.trim(); if (t !== "") pf.picked(t) }
        }
    }

    TextField {
        Layout.fillWidth: true
        font.family: Config.fontFamily
        text: pf.value
        placeholderText: pf.placeholder
        color: "#e4e4e8"
        font.pixelSize: 13
        leftPadding: 10
        background: Rectangle { radius: 8; color: Config.s3; border.width: 1; border.color: Config.s4 }
        onEditingFinished: pf.picked(text.trim())
    }
    Rectangle {
        implicitWidth: lbl.implicitWidth + 28
        implicitHeight: 34
        radius: 8
        color: ma.containsMouse ? Config.s4 : Config.s3
        Text { id: lbl; anchors.centerIn: parent; text: I18n.tr("Browse"); color: "#e4e4e8"; font.family: Config.fontFamily; font.pixelSize: 13 }
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (!chooser.running) chooser.running = true }
    }
}
