import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland._WlrLayerShell

PanelWindow {
    id: root

    property var screen

    // Fixed width, max height for the panel
    property int panelWidth: 480
    property int maxPanelHeight: 350
    implicitWidth: panelWidth
    implicitHeight: maxPanelHeight

    // PanelWindow configuration for bottom center
    exclusiveZone: 0
    exclusionMode: ExclusionMode.Ignore
    anchors.bottom: true
    margins.bottom: 8
    margins.left: root.screen ? (root.screen.width - panelWidth) / 2 : 0
    margins.right: root.screen ? (root.screen.width - panelWidth) / 2 : 0

    visible: false
    color: "transparent"

    // Layer shell configuration - Overlay so the panel is above normal windows
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-clipboard"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.focusable: true
    WlrLayershell.anchors.bottom: true
    WlrLayershell.margins.bottom: 8
    WlrLayershell.margins.left: root.screen ? (root.screen.width - panelWidth) / 2 : 0
    WlrLayershell.margins.right: root.screen ? (root.screen.width - panelWidth) / 2 : 0

    // IPC handler for external toggle (via qs ipc call)
    IpcHandler {
        id: ipcHandler
        target: "clipboardBottom"
        enabled: true
        Component.onCompleted: {
            console.log("ClipboardBottom: IpcHandler registered, target=clipboardBottom");
        }

        function toggle() {
            console.log("ClipboardBottom: IPC toggle() called");
            root.visible = !root.visible;
        }

        function show() {
            console.log("ClipboardBottom: IPC show() called, current visible:", root.visible);
            root.visible = true;
            console.log("ClipboardBottom: after set visible:", root.visible);
        }

        function hide() {
            console.log("ClipboardBottom: IPC hide() called");
            root.visible = false;
        }
    }

    // Focus grab to close on click outside
    HyprlandFocusGrab {
        id: focusGrab
        windows: [root]
        onCleared: {
            root.visible = false;
        }
    }

    // Close on Escape while the panel has focus
    Shortcut {
        sequence: "Escape"
        context: Qt.ApplicationShortcut
        onActivated: root.visible = false
    }

    // Process for loading clipboard history from cliphist
    Process {
        id: cliphistProcess
        command: ["cliphist", "list"]
        workingDirectory: "/home/oreo"

        stdout: StdioCollector {
            id: cliphistCollector
            waitForEnd: true
        }

        onStarted: {
            console.log("ClipboardBottom: cliphist process started");
        }

        onExited: function(exitCode) {
            console.log("ClipboardBottom: cliphist process exited, exit code:", exitCode);
            console.log("ClipboardBottom: cliphist output length:", cliphistCollector.text ? cliphistCollector.text.length : 0);
            if (cliphistCollector.text && cliphistCollector.text.length > 0) {
                const lines = cliphistCollector.text.trim().split('\n');
                const items = [];
                for (let i = 0; i < lines.length && i < 10; ++i) {
                    const line = lines[i].trim();
                    if (!line) continue;
                    // cliphist format: "ID\tcontent"
                    const parts = line.split('\t');
                    if (parts.length >= 2) {
                        const id = parts[0];
                        let content = parts.slice(1).join('\t');
                        // Truncate long content
                        if (content.length > 100) {
                            content = content.substring(0, 100) + "...";
                        }
                        // Replace newlines for display
                        content = content.replace(/\n/g, " ↵ ");
                        items.push({ id: id, content: content, fullContent: parts.slice(1).join('\t') });
                    }
                }
                console.log("ClipboardBottom: loaded", items.length, "items");
                root.historyItems = items;
            } else {
                console.log("ClipboardBottom: no output from cliphist");
            }
        }
    }

    // Reusable processes for item actions
    Process {
        id: pasteProcess
        workingDirectory: "/home/oreo"
    }

    Process {
        id: deleteProcess
        workingDirectory: "/home/oreo"
        onExited: function(exitCode) {
            root.loadClipboardHistory();
        }
    }

    Process {
        id: wipeProcess
        workingDirectory: "/home/oreo"
        onExited: function(exitCode) {
            root.loadClipboardHistory();
        }
    }

    onVisibleChanged: {
        console.log("ClipboardBottom: visible changed to", visible, "screen:", root.screen);
        if (visible) {
            focusGrab.active = true;
            loadClipboardHistory();
            Qt.callLater(function() { listView.forceActiveFocus(); });
        } else {
            focusGrab.active = false;
        }
    }

    // Clipboard history model
    property var historyItems: []

    // Load clipboard history from cliphist
    function loadClipboardHistory() {
        console.log("ClipboardBottom: loadClipboardHistory called");
        if (cliphistProcess) {
            console.log("ClipboardBottom: starting cliphist process");
            cliphistProcess.running = true;
        } else {
            console.log("ClipboardBottom: cliphistProcess not available");
        }
    }

    function pasteItem(item) {
        if (!item) return;
        // Restore the item's original content from cliphist and put it on the clipboard.
        // Using the item id avoids re-encoding preview text and preserves binary content.
        pasteProcess.command = ["sh", "-c", "cliphist decode " + item.id + " | wl-copy"];
        pasteProcess.running = true;
        root.visible = false;
    }

    function deleteItem(item) {
        if (!item) return;
        // `cliphist delete` reads the id from stdin, not from argv.
        deleteProcess.command = ["sh", "-c", "printf '%s' " + item.id + " | cliphist delete"];
        deleteProcess.running = true;
    }

    function clearHistory() {
        wipeProcess.running = true;
    }

    Rectangle {
        id: bg
        anchors.fill: parent
        // Mixed corners: bottom convex (screen edge), top concave (facing center)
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

                // Top-right: concave (facing center)
                PathArc {
                    x: root.width
                    y: Theme.panelRadius
                    radiusX: Theme.panelRadius
                    radiusY: Theme.panelRadius
                    direction: PathArc.Counterclockwise
                }

                // Right edge down
                PathLine { x: root.width; y: root.height - Theme.panelRadius }

                // Bottom-right: convex (screen bottom edge)
                PathArc {
                    x: root.width - Theme.panelRadius
                    y: root.height
                    radiusX: Theme.panelRadius
                    radiusY: Theme.panelRadius
                    direction: PathArc.Clockwise
                }

                // Bottom edge to bottom-left area
                PathLine { x: Theme.panelRadius; y: root.height }

                // Bottom-left: convex (screen bottom edge)
                PathArc {
                    x: 0
                    y: root.height - Theme.panelRadius
                    radiusX: Theme.panelRadius
                    radiusY: Theme.panelRadius
                    direction: PathArc.Clockwise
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
        id: content
        anchors.fill: parent
        anchors.margins: 12
        spacing: 6

        // Header
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 36

            Text {
                text: "Clipboard History"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize + 2
                font.bold: true
                color: Theme.text
            }

            Item { Layout.fillWidth: true }

            Button {
                flat: true
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                contentItem: Text {
                    text: "󰁯"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.iconSize
                    color: Theme.muted
                }
                onClicked: root.clearHistory()
                ToolTip { text: "Clear all history" }
            }
        }

        // Items list
        ListView {
            id: listView
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 4
            model: root.historyItems
            delegate: itemDelegate
        }

        // Empty state
        Text {
            visible: root.historyItems.length === 0
            Layout.alignment: Qt.AlignHCenter
            Layout.fillWidth: true
            text: "Clipboard history is empty"
            color: Theme.muted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
        }
    }

    // Delegate for each clipboard item
    Component {
        id: itemDelegate

        Item {
            id: delegateRoot
            width: ListView.view ? ListView.view.width : 456
            height: 56

            property var itemData: modelData

            Rectangle {
                id: itemBg
                anchors.fill: parent
                anchors.topMargin: 2
                anchors.bottomMargin: 2
                radius: Theme.itemRadius
                color: mouseArea.containsMouse ? Theme.surface : "transparent"
                border.width: 1
                border.color: Theme.border
            }

            MouseArea {
                id: mouseArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.pasteItem(itemData)
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                anchors.topMargin: 8
                anchors.bottomMargin: 8
                spacing: 10

                // Clipboard icon
                Text {
                    text: "󰅍"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.iconSize + 4
                    color: Theme.accent
                    Layout.preferredWidth: 24
                    Layout.alignment: Qt.AlignVCenter
                }

                // Content text
                Text {
                    Layout.fillWidth: true
                    text: itemData.content
                    elide: Text.ElideRight
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                    Layout.alignment: Qt.AlignVCenter
                }

                // Delete button
                Button {
                    flat: true
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    enabled: true
                    contentItem: Text {
                        text: "󰆴"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.iconSize
                        color: Theme.muted
                    }
                    onClicked: root.deleteItem(itemData)
                    ToolTip { text: "Delete from history" }
                }
            }
        }
    }
}