import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire

Item {
    id: root

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    Layout.alignment: Qt.AlignVCenter
    Layout.preferredWidth: implicitWidth
    Layout.preferredHeight: implicitHeight

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink ? sink.audio : null
    readonly property real volume: audio ? audio.volume : 0
    readonly property bool muted: audio ? audio.muted : false

    function iconFor(value, isMuted) {
        if (isMuted || value <= 0.001)
            return "󰖁";
        if (value < 0.34)
            return "󰕿";
        if (value < 0.67)
            return "󰖀";
        return "󰕾";
    }

    PwObjectTracker {
        objects: root.sink ? [root.sink] : []
    }

    RowLayout {
        id: row
        anchors.fill: parent
        spacing: 4

        Text {
            text: root.iconFor(root.volume, root.muted)
            color: root.muted ? Theme.muted : Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.iconSize
        }

        Text {
            visible: hover.hovered
            text: Math.round(root.volume * 100) + "%"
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
            if (root.audio)
                root.audio.muted = !root.audio.muted;
        }

        onWheel: function(wheel) {
            if (!root.audio)
                return;

            const step = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
            root.audio.volume = Math.max(0, Math.min(1, root.audio.volume + step));
        }
    }
}
