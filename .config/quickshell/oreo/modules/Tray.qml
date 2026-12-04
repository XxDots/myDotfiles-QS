import QtQuick
import QtQuick.Layouts
import Quickshell.Services.SystemTray

RowLayout {
    id: root

    Layout.alignment: Qt.AlignVCenter
    spacing: 4

    Repeater {
        model: SystemTray.items

        delegate: Item {
            id: trayItem
            required property var modelData

            Layout.preferredWidth: Theme.iconSize + 8
            Layout.preferredHeight: Theme.iconSize + 8

            Rectangle {
                id: bg
                anchors.fill: parent
                radius: Theme.buttonRadius
                color: mouse.containsMouse ? Theme.surface : "transparent"
                border.width: 1
                border.color: "transparent"
            }

            Image {
                id: icon
                anchors.centerIn: parent
                source: modelData.icon
                sourceSize.width: Theme.iconSize
                sourceSize.height: Theme.iconSize
                fillMode: Image.PreserveAspectFit
                smooth: true
            }

            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: icon.modelData.activate()
            }
        }
    }
}
