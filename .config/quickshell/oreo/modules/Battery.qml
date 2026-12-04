import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import Quickshell.Hyprland

Item {
    id: root

    required property var panelWindow

    Layout.alignment: Qt.AlignVCenter

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    Layout.preferredWidth: implicitWidth
    Layout.preferredHeight: implicitHeight

    // Battery Popup
    BatteryPopup {
        id: batteryPopup
        panelWindow: root.panelWindow
    }

    readonly property var device: UPower.displayDevice
    readonly property bool ready: device && device.ready
    readonly property int percent: ready ? Math.round(device.percentage * 100) : 0
    readonly property bool charging: ready
        && (device.state === UPowerDeviceState.Charging
            || device.state === UPowerDeviceState.PendingCharge)
    readonly property bool fullyCharged: ready
        && device.state === UPowerDeviceState.FullyCharged
    readonly property bool low: ready && !charging && !fullyCharged && percent <= 15

    function iconFor(value) {
        if (value >= 95) return "󰁹";
        if (value >= 85) return "󰂂";
        if (value >= 75) return "󰂁";
        if (value >= 65) return "󰂀";
        if (value >= 55) return "󰁿";
        if (value >= 45) return "󰁾";
        if (value >= 35) return "󰁽";
        if (value >= 25) return "󰁼";
        if (value >= 15) return "󰁻";
        if (value >= 5) return "󰁺";
        return "󰂎";
    }

    RowLayout {
        id: row
        anchors.fill: parent
        spacing: 4

        Text {
            text: root.fullyCharged ? "󰁹" : (root.charging ? "󰂄" : root.iconFor(root.percent))
            color: root.low ? Theme.warning : (root.charging ? Theme.accent : Theme.text)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.iconSize
        }

        Text {
            text: root.ready ? root.percent + "%" : "--"
            color: root.low ? Theme.warning : (root.charging ? Theme.accent : Theme.text)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize - 1
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        onClicked: {
            if (root.ready) {
                batteryPopup.visible = !batteryPopup.visible;
            }
        }
    }
}
