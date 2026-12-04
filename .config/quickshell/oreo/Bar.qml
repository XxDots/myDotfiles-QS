import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Hyprland
import "modules"

PanelWindow {
    id: root

    required property var modelData

    screen: modelData
    readonly property var hyprMonitor: Hyprland.monitorFor(root.screen)
    readonly property var activeWorkspace: hyprMonitor ? hyprMonitor.activeWorkspace : null
    readonly property bool fullscreen: activeWorkspace ? activeWorkspace.hasFullscreen : false

    anchors {
        top: true
        left: true
        right: true
    }

    margins {
        top: Theme.gap
        left: Theme.gap
        right: Theme.gap
    }

    implicitHeight: Theme.barHeight
    exclusiveZone: fullscreen ? 0 : Theme.exclusiveZone
    visible: !fullscreen
    color: "transparent"
    focusable: false

    Timer {
        id: collapseTimer
        interval: Theme.collapseDelay
        onTriggered: island.expanded = false
    }

    Pill {
        id: island

        property bool expanded: false
        property real reveal: expanded ? 1 : 0

        readonly property real timeHalf: clock.implicitWidth / 2
        readonly property real leftExtent: horizontalPadding + leftContent.implicitWidth
                                            + Theme.islandGap + timeHalf
        readonly property real rightExtent: horizontalPadding + rightContent.implicitWidth
                                            + Theme.dateGap + clock.dateWidth
                                            + Theme.islandGap + timeHalf
        readonly property real collapsedHalf: timeHalf + horizontalPadding
        readonly property real expandedHalf: Math.max(leftExtent, rightExtent)
        readonly property real currentHalf: collapsedHalf
                                            + reveal * (expandedHalf - collapsedHalf)

        width: currentHalf * 2
        height: Theme.pillHeight
        x: (root.width - width) / 2
        y: 0

        Behavior on reveal {
            NumberAnimation {
                duration: Theme.expandDuration
                easing.type: Easing.OutCubic
            }
        }

        onHoveredChanged: {
            if (hovered) {
                collapseTimer.stop();
                expanded = true;
            } else {
                collapseTimer.restart();
            }
        }

        RowLayout {
            id: leftContent

            anchors.right: clock.left
            anchors.rightMargin: Theme.islandGap
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.itemSpacing
            opacity: island.reveal
            enabled: island.expanded

            Workspaces {
                monitor: root.hyprMonitor
            }

            ActiveWindow {}
        }

        Clock {
            id: clock

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            reveal: island.reveal
        }

        RowLayout {
            id: rightContent

            anchors.left: clock.right
            anchors.leftMargin: Theme.dateGap + clock.dateWidth + Theme.islandGap
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.itemSpacing
            opacity: island.reveal
            enabled: island.expanded

            Tray {}
            Volume { panelWindow: root }
            Network { panelWindow: root }
            Bluetooth { panelWindow: root }
            Battery { panelWindow: root }

            // App Launcher toggle button
            Button {
                flat: true
                contentItem: Text {
                    text: "󰣆"
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.iconSize
                }
                onClicked: appLauncherLeft.visible = !appLauncherLeft.visible
            }

            // App Launcher Left Side Panel
            AppLauncherLeft {
                id: appLauncherLeft
                panelWindow: root
            }
        }
    }
}
