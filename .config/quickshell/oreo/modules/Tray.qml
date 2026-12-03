import QtQuick
import QtQuick.Layouts
import Quickshell.Services.SystemTray

RowLayout {
    id: root

    Layout.alignment: Qt.AlignVCenter
    spacing: 4

    Repeater {
        model: SystemTray.items

        delegate: Image {
            id: icon

            required property var modelData

            source: modelData.icon
            sourceSize.width: Theme.iconSize
            sourceSize.height: Theme.iconSize

            Layout.preferredWidth: Theme.iconSize
            Layout.preferredHeight: Theme.iconSize

            fillMode: Image.PreserveAspectFit
            smooth: true

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: icon.modelData.activate()
            }
        }
    }
}
