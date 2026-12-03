import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Networking

RowLayout {
    id: root

    required property var panelWindow

    Layout.alignment: Qt.AlignVCenter
    spacing: 4

    function findDevice(kind) {
        const list = Networking.devices.values;
        for (let i = 0; i < list.length; ++i) {
            if (list[i].type === kind)
                return list[i];
        }
        return null;
    }

    readonly property var wifiDevice: findDevice(DeviceType.Wifi)
    readonly property var wiredDevice: findDevice(DeviceType.Wired)
    readonly property bool wifiConnected: wifiDevice !== null && wifiDevice.connected
    readonly property bool wiredConnected: wiredDevice !== null && wiredDevice.connected
    readonly property bool online: wifiConnected || wiredConnected

    readonly property string label: wifiConnected
        ? (() => {
            const nets = wifiDevice.networks.values;
            for (let i = 0; i < nets.length; ++i) {
                if (nets[i].connected) return nets[i].name;
            }
            return wifiDevice.activeAccessPoint ? wifiDevice.activeAccessPoint.name : (wifiDevice.connectedNetwork ? wifiDevice.connectedNetwork.name : wifiDevice.name);
        })()
        : (wiredConnected ? wiredDevice.name : "offline")

    // WiFi Popup
    WifiPopup {
        id: wifiPopup
        panelWindow: root.panelWindow
        wifiDevice: root.wifiDevice
    }

    // Clickable area wrapping icon + label
    Item {
        id: wifiClickArea
        Layout.preferredWidth: iconText.implicitWidth + (hover.hovered ? labelText.implicitWidth + 4 : 0)
        Layout.preferredHeight: Math.max(iconText.implicitHeight, labelText.implicitHeight)
        Layout.alignment: Qt.AlignVCenter

        Text {
            id: iconText
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: root.wifiDevice ? (root.wifiConnected ? "󰤨" : "󰤮") : (root.wiredDevice ? "󰈀" : "󰤮")
            color: root.wifiConnected ? Theme.text : (root.wiredConnected ? Theme.text : Theme.muted)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.iconSize
        }

        Text {
            id: labelText
            anchors.left: iconText.right
            anchors.leftMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            visible: hover.hovered
            text: root.label
            color: Theme.muted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize - 1
        }

        HoverHandler {
            id: hover
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: root.wifiDevice ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: {
                if (root.wifiDevice) {
                    wifiPopup.visible = !wifiPopup.visible;
                }
            }
        }
    }
}