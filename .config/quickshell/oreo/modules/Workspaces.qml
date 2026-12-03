import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland

RowLayout {
    id: root

    property var monitor: null

    Layout.alignment: Qt.AlignVCenter
    spacing: 5

    Repeater {
        model: Hyprland.workspaces

        delegate: Rectangle {
            id: chip

            required property var modelData

            visible: modelData.monitor === root.monitor
                     && !modelData.name.startsWith("special")

            Layout.preferredWidth: modelData.focused
                                   ? Theme.workspaceActiveWidth
                                   : Theme.workspaceDotSize
            Layout.preferredHeight: Theme.workspaceDotSize

            radius: height / 2
            color: modelData.focused
                   ? Theme.accent
                   : (mouse.containsMouse ? Theme.muted : Theme.workspaceDot)

            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor

                onClicked: {
                    if (Hyprland.usingLua) {
                        Hyprland.dispatch("hl.dsp.focus({ workspace = "
                                          + JSON.stringify(modelData.name) + " })");
                    } else {
                        modelData.activate();
                    }
                }
            }
        }
    }
}
