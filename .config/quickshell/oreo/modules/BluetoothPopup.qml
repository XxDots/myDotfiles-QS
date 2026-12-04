import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland

PopupWindow {
    id: root

    property var panelWindow
    property var adapter: Bluetooth.defaultAdapter

    implicitWidth: 320
    implicitHeight: content.implicitHeight + 24

    // Modern anchor-based positioning (centered below panel window)
    anchor.window: root.panelWindow
    anchor.item: root.panelWindow ? root.panelWindow.contentItem : undefined
    anchor.rect: root.panelWindow ? Qt.rect(
        (root.panelWindow.width - width) / 2,
        root.panelWindow.height,
        width,
        height
    ) : Qt.rect(0, 0, 1, 1)
    anchor.edges: Edges.HorizontalCenter | Edges.Top
    anchor.gravity: Edges.Bottom

    grabFocus: true
    visible: false
    color: "transparent"

    onVisibleChanged: {
        if (visible) {
            if (adapter) adapter.discovering = true;
        } else {
            if (adapter) adapter.discovering = false;
        }
    }

    function toggleAdapter() {
        if (adapter) adapter.enabled = !adapter.enabled;
    }

    function toggleDevice(device) {
        if (!device) return;
        if (device.connected) {
            device.disconnect();
        } else {
            device.connect();
        }
    }

    function deviceIcon(state) {
        switch (state) {
        case BluetoothDeviceState.Connected: return "󰂯";
        case BluetoothDeviceState.Connecting: return "󰂱";
        case BluetoothDeviceState.Disconnecting: return "󰂲";
        default: return "󰂯";
        }
    }

    function deviceColor(device) {
        if (device.connected) return Theme.accent;
        if (device.state === BluetoothDeviceState.Connecting) return Theme.accent;
        if (device.state === BluetoothDeviceState.Disconnecting) return Theme.muted;
        return Theme.text;
    }

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: Theme.panelRadius
        color: Theme.surface
        border.width: 1
        border.color: Theme.border
    }

    ColumnLayout {
        id: content
        anchors.fill: parent
        anchors.margins: 12
        spacing: 10

        // Header Card: Bluetooth title + toggle
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 48
            radius: Theme.cardRadius
            color: Theme.bg
            border.width: 1
            border.color: Theme.border

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.topMargin: 8
                anchors.rightMargin: 12
                anchors.bottomMargin: 8

                Text {
                    text: "Bluetooth"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize + 2
                    font.bold: true
                    color: Theme.text
                }

                Item { Layout.fillWidth: true }

                RoundedSwitch {
                    checked: adapter ? adapter.enabled : false
                    onClicked: root.toggleAdapter()
                }
            }
        }

        // Devices Card
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: devicesCard.implicitHeight
            visible: root.adapter && adapter.enabled
            radius: Theme.cardRadius
            color: Theme.bg
            border.width: 1
            border.color: Theme.border

            ColumnLayout {
                id: devicesCard
                anchors.fill: parent
                anchors.margins: 8
                spacing: 6

                // Scan header row
                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        text: adapter && adapter.discovering ? "󰡰 Scanning..." : "󰂯 Available Devices"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize
                        font.bold: true
                        color: adapter && adapter.discovering ? Theme.accent : Theme.text
                    }

                    Item { Layout.fillWidth: true }

                    // Rescan button
                    Button {
                        visible: root.adapter
                        text: "󰑓 Rescan"
                        flat: true
                        onClicked: {
                            if (root.adapter) {
                                root.adapter.discovering = false;
                                root.adapter.discovering = true;
                            }
                        }
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 1
                    }
                }

                // No devices found
                Text {
                    visible: root.adapter && adapter.enabled && adapter.devices.values.length === 0
                    Layout.alignment: Qt.AlignHCenter
                    text: "No devices found"
                    color: Theme.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                }

                // Devices list
                ListView {
                    id: deviceListView
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(
                        Math.min((adapter ? adapter.devices.values.length : 0) * 52 + 20, Theme.maxPopupHeight - 200),
                        Theme.maxPopupHeight - 200
                    )
                    clip: true
                    spacing: 2
                    model: root.adapter ? adapter.devices : null
                    delegate: bluetoothDeviceDelegate
                }
            }
        }

        // Disabled state card
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 60
            visible: !(root.adapter && adapter.enabled)
            radius: Theme.cardRadius
            color: Theme.bg
            border.width: 1
            border.color: Theme.border

            RowLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 8

                Text {
                    text: "󰂲"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.iconSize + 4
                    color: Theme.muted
                }

                Text {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    text: "Bluetooth is disabled"
                    color: Theme.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                }

                RoundedSwitch {
                    checked: false
                    onClicked: root.toggleAdapter()
                }
            }
        }

        // Footer actions
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Button {
                Layout.fillWidth: true
                text: "Open Bluetooth Settings"
                flat: true
                onClicked: Quickshell.execDetached(["kitty", "-e", "bluetoothctl"])
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize - 1
            }
        }
    }

    // Delegate for each Bluetooth device
    Component {
        id: bluetoothDeviceDelegate

        Item {
            id: delegateRoot
            width: ListView.view ? ListView.view.width : 320
            height: 52

            property var device: modelData
            signal toggleDevice(var device)
            onToggleDevice: root.toggleDevice(device)

            readonly property bool isConnected: device && device.connected
            readonly property bool isConnecting: device && device.state === BluetoothDeviceState.Connecting
            readonly property string icon: device ? root.deviceIcon(device.state) : "󰂯"
            readonly property string color: device ? root.deviceColor(device) : Theme.text

            // Device card background
            Rectangle {
                id: devCard
                anchors.fill: parent
                anchors.topMargin: 1
                anchors.bottomMargin: 1
                radius: Theme.itemRadius
                color: isConnected ? Theme.accent : Theme.surface
                border.width: isConnected ? 0 : 1
                border.color: Theme.border
                opacity: isConnecting ? 0.7 : 1

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.topMargin: 8
                    anchors.rightMargin: 12
                    anchors.bottomMargin: 8
                    spacing: 10

                    // Device icon
                    Text {
                        text: icon
                        color: isConnected ? Theme.accentText : color
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.iconSize
                    }

                    // Device name
                    Text {
                        Layout.fillWidth: true
                        text: device ? device.name : ""
                        elide: Text.ElideRight
                        color: isConnected ? Theme.accentText : color
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize
                        font.bold: isConnected
                    }

                    // Paired badge
                    Text {
                        visible: device && device.paired && !isConnected
                        text: "Paired"
                        color: Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 1
                        font.bold: true
                    }

                    // Connected badge
                    Text {
                        visible: isConnected
                        text: "Connected"
                        color: Theme.accentText
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 1
                        font.bold: true
                    }

                    // Connecting spinner
                    BusyIndicator {
                        visible: isConnecting && !isConnected
                        running: true
                    }

                    // Connect/Disconnect button
                    Button {
                        visible: !isConnecting
                        text: isConnected ? "Disconnect" : (device.paired ? "Connect" : "Pair")
                        flat: !isConnected
                        highlighted: !isConnected
                        enabled: !isConnected
                        onClicked: toggleDevice(device)
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 1
                        padding: 6
                        background: Rectangle {
                            radius: Theme.buttonRadius
                            color: isConnected ? "transparent" : (parent.highlighted ? Theme.accent : Theme.bg)
                            border.width: isConnected ? 1 : 0
                            border.color: Theme.border
                        }
                        contentItem: Text {
                            text: parent.text
                            color: isConnected ? Theme.muted : (parent.highlighted ? Theme.accentText : Theme.text)
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize - 1
                            font.bold: !isConnected
                        }
                    }
                }
            }
        }
    }
}
