import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth

Item {
    id: root

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    Layout.alignment: Qt.AlignVCenter
    Layout.preferredWidth: implicitWidth
    Layout.preferredHeight: implicitHeight

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool enabled: adapter ? adapter.enabled : false
    readonly property bool connected: enabled && Bluetooth.devices.values.length > 0

    RowLayout {
        id: row
        anchors.fill: parent
        spacing: 4

        Text {
            text: root.enabled ? "󰂯" : "󰂲"
            color: root.connected ? Theme.accent : (root.enabled ? Theme.text : Theme.muted)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.iconSize
        }

        Text {
            visible: hover.hovered && root.connected
            text: Bluetooth.devices.values.length
            color: Theme.muted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize - 1
        }
    }

    HoverHandler {
        id: hover
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        onClicked: {
            if (root.adapter)
                root.adapter.enabled = !root.adapter.enabled;
        }
    }
}
