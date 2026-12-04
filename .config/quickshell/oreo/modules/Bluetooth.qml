import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland

Item {
    id: root

    required property var panelWindow

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    Layout.alignment: Qt.AlignVCenter
    Layout.preferredWidth: implicitWidth
    Layout.preferredHeight: implicitHeight

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool enabled: adapter ? adapter.enabled : false
    readonly property bool connected: enabled && (function() {
        const devs = Bluetooth.devices.values;
        for (let i = 0; i < devs.length; ++i) {
            if (devs[i].connected) return true;
        }
        return false;
    })()

    // Bluetooth Popup
    BluetoothPopup {
        id: bluetoothPopup
        panelWindow: root.panelWindow
    }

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
            visible: hover.hovered && root.enabled
            text: (function() {
                let connected = 0;
                const devs = Bluetooth.devices.values;
                for (let i = 0; i < devs.length; ++i) {
                    if (devs[i].connected) ++connected;
                }
                return connected + "/" + devs.length;
            })()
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
            if (root.adapter) {
                bluetoothPopup.visible = !bluetoothPopup.visible;
            }
        }
    }
}
