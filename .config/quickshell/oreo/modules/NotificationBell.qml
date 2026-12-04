import QtQuick
import QtQuick.Layouts
import Quickshell

// Small bell in the bar that toggles the notification panel.
RowLayout {
    id: root

    required property var panel

    Layout.alignment: Qt.AlignVCenter
    spacing: 4

    readonly property int unread: NotificationService.unreadCount

    Item {
        Layout.preferredWidth: bell.implicitWidth + (badge.visible ? badge.width + 3 : 0)
        Layout.preferredHeight: Math.max(bell.implicitHeight, badge.height)
        Layout.alignment: Qt.AlignVCenter

        Text {
            id: bell
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: root.unread > 0 ? "󰂚" : "󰂜"
            color: root.unread > 0 ? Theme.text : Theme.muted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.iconSize
        }

        Rectangle {
            id: badge
            anchors.left: bell.right
            anchors.leftMargin: 3
            anchors.verticalCenter: parent.verticalCenter
            visible: root.unread > 0
            width: Math.max(13, label.implicitWidth + 6)
            height: 13
            radius: 6.5
            color: Theme.accent

            Text {
                id: label
                anchors.centerIn: parent
                text: root.unread > 99 ? "99+" : root.unread
                color: Theme.accentText
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize - 3
                font.bold: true
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (root.panel) root.panel.visible = !root.panel.visible;
            }
        }
    }
}
