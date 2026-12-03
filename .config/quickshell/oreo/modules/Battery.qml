import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower

RowLayout {
    id: root

    Layout.alignment: Qt.AlignVCenter
    spacing: 4

    readonly property var device: UPower.displayDevice
    readonly property bool ready: device && device.ready
    readonly property int percent: ready ? Math.round(device.percentage * 100) : 0
    readonly property bool charging: ready
        && (device.state === UPowerDeviceState.Charging
            || device.state === UPowerDeviceState.FullyCharged
            || device.state === UPowerDeviceState.PendingCharge)
    readonly property bool low: ready && !charging && percent <= 15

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

    Text {
        text: root.charging ? "󰂄" : root.iconFor(root.percent)
        color: root.low ? Theme.warning : Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.iconSize
    }

    Text {
        text: root.ready ? root.percent + "%" : "--"
        color: root.low ? Theme.warning : Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize - 1
    }
}
