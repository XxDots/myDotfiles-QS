import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Services.UPower
import Quickshell.Hyprland

PopupWindow {
    id: root

    property var panelWindow
    property var device: UPower.displayDevice

    implicitWidth: 260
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

    readonly property bool ready: device && device.ready
    readonly property int percent: ready ? Math.round(device.percentage * 100) : 0
    readonly property bool charging: ready
        && (device.state === UPowerDeviceState.Charging
            || device.state === UPowerDeviceState.PendingCharge)
    readonly property bool fullyCharged: ready && device.state === UPowerDeviceState.FullyCharged
    readonly property bool discharging: ready && device.state === UPowerDeviceState.Discharging
    readonly property bool low: ready && !charging && !fullyCharged && percent <= 15

    function stateText() {
        if (fullyCharged) return "Fully Charged";
        if (charging) return "Charging";
        if (discharging) return "Discharging";
        return "Unknown";
    }

    function timeRemaining() {
        if (!ready) return "";
        if (charging && device.timeToFull > 0) {
            const m = Math.round(device.timeToFull / 60);
            const h = Math.floor(m / 60);
            const min = m % 60;
            return h > 0 ? (h + "h " + min + "m to full") : (min + "m to full");
        }
        if (discharging && device.timeToEmpty > 0) {
            const m = Math.round(device.timeToEmpty / 60);
            const h = Math.floor(m / 60);
            const min = m % 60;
            return h > 0 ? (h + "h " + min + "m remaining") : (min + "m remaining");
        }
        return "";
    }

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
        spacing: 12

        // Header
        RowLayout {
            Layout.fillWidth: true

            Text {
                text: "Battery"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize + 2
                font.bold: true
                color: Theme.text
            }

            Item { Layout.fillWidth: true }

            Text {
                text: percent + "%"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                font.bold: true
                color: low ? Theme.warning : (charging ? Theme.accent : Theme.text)
            }
        }

        // Icon + state
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Text {
                text: fullyCharged ? "󰁹" : (charging ? "󰂄" : iconFor(percent))
                font.family: Theme.fontFamily
                font.pixelSize: Theme.iconSize + 4
                color: low ? Theme.warning : (charging ? Theme.accent : Theme.text)
            }

            Text {
                Layout.fillWidth: true
                text: stateText()
                color: Theme.muted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
            }
        }

        // Time remaining
        RowLayout {
            visible: timeRemaining().length > 0
            Layout.fillWidth: true

            Text {
                text: "󰔴 " + timeRemaining()
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize - 1
                color: Theme.muted
            }
        }

        // Model / native path
        RowLayout {
            visible: ready && device.nativePath && device.nativePath.length > 0
            Layout.fillWidth: true

            Text {
                text: device.nativePath
                elide: Text.ElideRight
                color: Theme.muted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize - 1
                wrapMode: Text.NoWrap
            }
        }

        // Footer
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Button {
                Layout.fillWidth: true
                text: "Open Power Settings"
                flat: true
                onClicked: Quickshell.execDetached(["kitty", "-e", "nmtui"])
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize - 1
            }
        }
    }
}
