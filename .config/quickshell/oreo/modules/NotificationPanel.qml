import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland._WlrLayerShell

// Bottom-right notification history panel.
// The D-Bus server itself lives in the NotificationService singleton; this file
// only renders the collected list and handles dismissal / activation.
PanelWindow {
    id: root

    property var screen

    readonly property int panelWidth: 360
    readonly property int rowHeight: 74
    readonly property int rowSpacing: 6
    readonly property int listHeight: 320

    implicitWidth: panelWidth
    // Fixed height (header + list + footer) so the layer surface never resizes;
    // resizing a mapped layer surface leaves stale rows on screen.
    implicitHeight: 12 + 36 + 6 + listHeight + 6 + 32 + 12

    // Bottom-right corner, clear of the top bar.
    exclusiveZone: 0
    exclusionMode: ExclusionMode.Ignore
    anchors.right: true
    anchors.bottom: true
    margins.right: Theme.gap
    margins.bottom: Theme.gap

    visible: false
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-notifications"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.focusable: true
    WlrLayershell.anchors.right: true
    WlrLayershell.anchors.bottom: true
    WlrLayershell.margins.right: Theme.gap
    WlrLayershell.margins.bottom: Theme.gap

    // Ticks every 30s so relative timestamps stay fresh.
    property double nowTick: Date.now()

    Timer {
        interval: 30000
        repeat: true
        running: root.visible
        onTriggered: root.nowTick = Date.now()
    }

    IpcHandler {
        id: ipcHandler
        target: "notificationPanel"
        enabled: true

        function toggle() { root.visible = !root.visible; }
        function show() { root.visible = true; }
        function hide() { root.visible = false; }
        function markAllRead() { NotificationService.markAllRead(); }
        function clear() { NotificationService.clearAll(); }
    }

    HyprlandFocusGrab {
        id: focusGrab
        windows: [root]
        onCleared: root.visible = false
    }

    Shortcut {
        sequence: "Escape"
        context: Qt.ApplicationShortcut
        onActivated: root.visible = false
    }

    onVisibleChanged: {
        if (visible) {
            focusGrab.active = true;
            nowTick = Date.now();
            Qt.callLater(function() { listView.forceActiveFocus(); });
        } else {
            focusGrab.active = false;
        }
    }

    function formatTime(timestamp) {
        if (!timestamp) return "";
        // Touch nowTick so the binding re-evaluates on the timer tick.
        const now = root.nowTick;
        const diff = Math.max(0, now - timestamp);
        if (diff < 60000) return "now";
        if (diff < 3600000) return Math.floor(diff / 60000) + "m";
        if (diff < 86400000) return Math.floor(diff / 3600000) + "h";
        const d = new Date(timestamp);
        const pad = function(n) { return n < 10 ? "0" + n : "" + n; };
        return pad(d.getDate()) + "/" + pad(d.getMonth() + 1)
            + " " + pad(d.getHours()) + ":" + pad(d.getMinutes());
    }

    function handleClick(entry) {
        if (!entry || !entry.notification) return;
        NotificationService.markRead(entry.notification);
        NotificationService.activate(entry.notification);
    }

    Rectangle {
        id: bg
        anchors.fill: parent
        // Mixed corners: right+bottom convex (screen edge), left+top concave (facing center)
        clip: true
        color: Theme.bg
        border.width: 1
        border.color: Theme.border
        layer.enabled: true
        layer.effect: Shape {
            width: root.width
            height: root.height
            ShapePath {
                strokeWidth: 0
                strokeColor: "transparent"
                fillColor: "white"

                startX: Theme.panelRadius
                startY: 0

                // Top edge to top-right area
                PathLine { x: root.width - Theme.panelRadius; y: 0 }

                // Top-right: convex (screen right edge)
                PathArc {
                    x: root.width
                    y: Theme.panelRadius
                    radiusX: Theme.panelRadius
                    radiusY: Theme.panelRadius
                    direction: PathArc.Clockwise
                }

                // Right edge down
                PathLine { x: root.width; y: root.height - Theme.panelRadius }

                // Bottom-right: convex (screen bottom-right corner)
                PathArc {
                    x: root.width - Theme.panelRadius
                    y: root.height
                    radiusX: Theme.panelRadius
                    radiusY: Theme.panelRadius
                    direction: PathArc.Clockwise
                }

                // Bottom edge to bottom-left area
                PathLine { x: Theme.panelRadius; y: root.height }

                // Bottom-left: concave (facing center)
                PathArc {
                    x: 0
                    y: root.height - Theme.panelRadius
                    radiusX: Theme.panelRadius
                    radiusY: Theme.panelRadius
                    direction: PathArc.Counterclockwise
                }

                // Left edge up
                PathLine { x: 0; y: Theme.panelRadius }

                // Top-left: concave (facing center)
                PathArc {
                    x: Theme.panelRadius
                    y: 0
                    radiusX: Theme.panelRadius
                    radiusY: Theme.panelRadius
                    direction: PathArc.Counterclockwise
                }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 6

        // Header -----------------------------------------------------------
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 36
            spacing: 8

            Text {
                text: "Notifications"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize + 2
                font.bold: true
                color: Theme.text
            }

            Rectangle {
                visible: NotificationService.unreadCount > 0
                Layout.preferredWidth: unreadLabel.implicitWidth + 10
                Layout.preferredHeight: 16
                radius: Theme.itemRadius
                color: Theme.accent

                Text {
                    id: unreadLabel
                    anchors.centerIn: parent
                    text: NotificationService.unreadCount
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize - 1
                    font.bold: true
                    color: Theme.accentText
                }
            }

            Item { Layout.fillWidth: true }

            Button {
                flat: true
                Layout.preferredWidth: 26
                Layout.preferredHeight: 26
                enabled: NotificationService.unreadCount > 0
                contentItem: Text {
                    text: "󰄬"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.iconSize
                    color: parent.enabled ? Theme.muted : Theme.border
                }
                onClicked: NotificationService.markAllRead()
                ToolTip { text: "Mark all as read" }
            }
        }

        // Notification list ------------------------------------------------
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ListView {
                id: listView
                anchors.fill: parent
                visible: NotificationService.count > 0
                clip: true
                spacing: root.rowSpacing
                model: NotificationService.items
                delegate: notificationDelegate
            }

            Column {
                anchors.centerIn: parent
                visible: NotificationService.count === 0
                spacing: 2

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "󰂛"
                    font.family: Theme.fontFamily
                    font.pixelSize: 26
                    color: Theme.muted
                    opacity: 0.55
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "No notifications"
                    color: Theme.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                }
            }
        }

        // Footer -----------------------------------------------------------
        Button {
            Layout.fillWidth: true
            Layout.preferredHeight: 32
            enabled: NotificationService.count > 0
            onClicked: NotificationService.clearAll()

            background: Rectangle {
                radius: Theme.cardRadius
                color: parent.hovered ? Theme.surface : "transparent"
                border.width: 1
                border.color: Theme.border
            }

            contentItem: Text {
                text: "Clear all"
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                color: parent.enabled ? Theme.muted : Theme.border
            }
        }
    }

    Component {
        id: notificationDelegate

        Item {
            id: delegateRoot
            width: ListView.view ? ListView.view.width : root.panelWidth - 24
            height: root.rowHeight

            readonly property var entry: modelData
            readonly property var notification: entry ? entry.notification : null
            readonly property string iconSource:
                NotificationService.iconSource(notification)
            readonly property bool unread: entry ? !entry.read : false

            Rectangle {
                id: card
                anchors.fill: parent
                radius: Theme.itemRadius
                color: mouseArea.containsMouse ? Theme.border : Theme.surface
                border.width: 1
                border.color: delegateRoot.unread ? Theme.muted : Theme.border
                opacity: delegateRoot.unread ? 1.0 : 0.78
            }

            MouseArea {
                id: mouseArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.handleClick(delegateRoot.entry)
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 8
                anchors.topMargin: 8
                anchors.bottomMargin: 8
                spacing: 10

                // App icon, with a generic bell fallback.
                Item {
                    Layout.preferredWidth: 24
                    Layout.preferredHeight: 24
                    Layout.alignment: Qt.AlignTop

                    Image {
                        anchors.fill: parent
                        visible: delegateRoot.iconSource !== ""
                        source: delegateRoot.iconSource
                        sourceSize.width: 24
                        sourceSize.height: 24
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: delegateRoot.iconSource === ""
                        text: "󰂚"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.iconSize + 4
                        color: Theme.muted
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 1

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Text {
                            Layout.fillWidth: true
                            text: delegateRoot.notification
                                ? delegateRoot.notification.summary : ""
                            elide: Text.ElideRight
                            color: Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize
                            font.bold: delegateRoot.unread
                        }

                        Rectangle {
                            visible: delegateRoot.unread
                            Layout.preferredWidth: 6
                            Layout.preferredHeight: 6
                            radius: 3
                            color: Theme.accent
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        text: delegateRoot.notification
                            ? delegateRoot.notification.body : ""
                        visible: text !== ""
                        elide: Text.ElideRight
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        color: Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 1
                    }

                    Text {
                        Layout.fillWidth: true
                        text: {
                            const n = delegateRoot.notification;
                            const app = n && n.appName ? n.appName : "Notification";
                            return app + " · " + root.formatTime(delegateRoot.entry
                                ? delegateRoot.entry.receivedAt : 0);
                        }
                        elide: Text.ElideRight
                        color: Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 2
                        opacity: 0.8
                    }
                }

                Button {
                    flat: true
                    Layout.preferredWidth: 24
                    Layout.preferredHeight: 24
                    Layout.alignment: Qt.AlignTop
                    contentItem: Text {
                        text: "󰅖"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.iconSize - 1
                        color: Theme.muted
                    }
                    onClicked: NotificationService.dismiss(delegateRoot.notification)
                    ToolTip { text: "Dismiss" }
                }
            }
        }
    }
}
