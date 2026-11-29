import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Polkit
import QtQuick
import QtQuick.Layouts

Scope {
    id: root
    property string error: ""
    readonly property var flow: agent.flow

    PolkitAgent {
        id: agent
        onAuthenticationRequestStarted: { root.error = ""; field.text = "" }
    }

    Connections {
        target: agent.flow
        function onAuthenticationFailed() {
            root.error = agent.flow && agent.flow.supplementaryMessage ? agent.flow.supplementaryMessage : I18n.tr("Wrong password, try again")
            field.text = ""
        }
    }

    function submit() {
        if (agent.flow && field.text.length > 0) agent.flow.submit(field.text)
        field.text = ""
    }
    function cancel() { if (agent.flow) agent.flow.cancelAuthenticationRequest() }

    PanelWindow {
        id: win
        screen: Config.primary
        property real k: agent.isActive ? 1 : 0
        Behavior on k { SpringAnim { token: "spatialDefault" } }
        visible: agent.isActive || k > 0.01
        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: agent.isActive ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        WlrLayershell.namespace: "kryptonium-polkit"
        onVisibleChanged: if (visible) field.forceActiveFocus()

        Rectangle {
            anchors.fill: parent
            color: "black"
            opacity: 0.55 * Math.min(1, win.k)
        }

        FocusScope {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: root.cancel()

            Rectangle {
                DepthSheen {}
                DepthShadow { level: 4 }
                anchors.centerIn: parent
                width: Math.min(420, parent.width - 48)
                height: col.implicitHeight + 48
                radius: Config.rXl
                color: Qt.alpha(Config.s2, 0.941)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.1)
                opacity: Math.min(1, win.k)
                scale: 0.92 + 0.08 * win.k

                ColumnLayout {
                    id: col
                    anchors.fill: parent
                    anchors.margins: 24
                    spacing: 12

                    Text { text: I18n.tr("Authentication required"); font.family: Config.fontFamily; font.pixelSize: 18; font.bold: true; color: "white" }
                    Text {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        text: agent.flow ? agent.flow.message : ""
                        font.family: Config.fontFamily
                        font.pixelSize: 13
                        color: "#d0d0d8"
                    }
                    Text {
                        Layout.fillWidth: true
                        elide: Text.ElideMiddle
                        text: agent.flow ? agent.flow.actionId : ""
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        color: "#8a8a96"
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 40
                        radius: Config.rMd
                        color: Qt.rgba(1, 1, 1, 0.07)
                        border.width: 1
                        border.color: field.activeFocus ? Config.accent : Qt.rgba(1, 1, 1, 0.1)
                        visible: !agent.flow || agent.flow.isResponseRequired
                        TextInput {
                            id: field
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            verticalAlignment: Text.AlignVCenter
                            echoMode: agent.flow && agent.flow.responseVisible ? TextInput.Normal : TextInput.Password
                            font.family: Config.fontFamily
                            font.pixelSize: 14
                            color: "white"
                            selectionColor: Config.accent
                            clip: true
                            onAccepted: root.submit()
                            Text {
                                visible: !field.text
                                anchors.verticalCenter: parent.verticalCenter
                                text: agent.flow && agent.flow.inputPrompt ? agent.flow.inputPrompt.replace(/:\s*$/, "") : I18n.tr("Password")
                                font: field.font
                                color: "#8a8a96"
                            }
                        }
                    }

                    Text { visible: root.error !== ""; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: root.error; font.family: Config.fontFamily; font.pixelSize: 12; color: "#ff8a8a" }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        Item { Layout.fillWidth: true }
                        Rectangle {
                            Layout.preferredHeight: 36
                            Layout.preferredWidth: 84
                            radius: 18
                            color: cMa.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.07)
                            Text { anchors.centerIn: parent; text: I18n.tr("Cancel"); font.family: Config.fontFamily; font.pixelSize: 13; color: "white" }
                            MouseArea { id: cMa; anchors.fill: parent; hoverEnabled: true; onClicked: root.cancel() }
                        }
                        Rectangle {
                            Layout.preferredHeight: 36
                            Layout.preferredWidth: 104
                            radius: 18
                            color: Config.accent
                            scale: aMa.pressed ? 0.95 : 1
                            Behavior on scale { SpringAnim { token: "spatialFast" } }
                            Text { anchors.centerIn: parent; text: I18n.tr("Authenticate"); font.family: Config.fontFamily; font.pixelSize: 13; font.bold: true; color: Config.s2 }
                            MouseArea { id: aMa; anchors.fill: parent; onClicked: root.submit() }
                        }
                    }
                }
            }
        }
    }
}
