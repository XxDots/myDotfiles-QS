import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Hyprland

PopupWindow {
    id: root

    property var panelWindow
    property var audio: (Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio) ? Pipewire.defaultAudioSink.audio : null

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

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool muted: (audio && audio.muted !== undefined) ? audio.muted : false

    function iconFor(value, isMuted) {
        if (isMuted || value <= 0.001)
            return "󰖁";
        if (value < 0.34)
            return "󰕿";
        if (value < 0.67)
            return "󰖀";
        return "󰕾";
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
                text: "Volume"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize + 2
                font.bold: true
                color: Theme.text
            }

            Item { Layout.fillWidth: true }

            Text {
                text: Math.round((root.audio ? root.audio.volume : 0) * 100) + "%"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                font.bold: true
                color: root.muted ? Theme.muted : Theme.text
            }
        }

        // Icon
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: root.iconFor(root.audio ? root.audio.volume : 0, root.muted)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.iconSize + 8
            color: root.muted ? Theme.muted : Theme.text
        }

        // Volume slider
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Slider {
                id: volumeSlider
                Layout.fillWidth: true
                from: 0
                to: 100
                Component.onCompleted: {
                    if (root.audio) volumeSlider.value = Math.round(root.audio.volume * 100);
                }
                onValueChanged: {
                    if (root.audio) root.audio.volume = value / 100;
                }
            }

            Button {
                text: root.muted ? "Unmute" : "Mute"
                flat: true
                onClicked: {
                    if (root.audio) {
                        root.audio.muted = !root.audio.muted;
                    }
                }
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize - 1
            }
        }

        // Footer
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Button {
                Layout.fillWidth: true
                text: "Open Audio Settings"
                flat: true
                onClicked: Quickshell.execDetached(["kitty", "-e", "pavucontrol"])
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize - 1
            }
        }
    }
}
