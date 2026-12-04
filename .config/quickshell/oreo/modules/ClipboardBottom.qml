import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Hyprland
import Quickshell.Hyprland._GlobalShortcuts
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

    // Layer shell configuration - use Background layer like AppLauncherLeft
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "quickshell-clipboard"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.focusable: true
    WlrLayershell.anchors.bottom: true
    WlrLayershell.margins.bottom: 8
    WlrLayershell.margins.left: root.screen ? (root.screen.width - panelWidth) / 2 : 0
    WlrLayershell.margins.right: root.screen ? (root.screen.width - panelWidth) / 2 : 0

    // Global shortcut: Super + V to toggle (bound in Hyprland config)
    GlobalShortcut {
        id: toggleShortcut
        name: "Toggle Clipboard"
        appid: "quickshell-clipboard"
        triggerDescription: "SUPER + V"
        onPressed: {
            console.log("ClipboardBottom: GlobalShortcut fired, toggling visible");
            root.visible = !root.visible;
        }
    }

    // Global shortcut: Super + B to toggle (for testing)
    GlobalShortcut {
        id: toggleShortcutB
        name: "Toggle Clipboard (B)"
        appid: "quickshell-clipboard"
        triggerDescription: "SUPER + B"
        onPressed: {
            console.log("ClipboardBottom: GlobalShortcut B fired, toggling visible");
            root.visible = !root.visible;
        }
    }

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

        onExited: {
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
        // Copy to clipboard using wl-copy via shell
        const shellProcess = Qt.createQmlObject('import Quickshell.Io; Process {}', root);
        if (shellProcess) {
            const escapedContent = item.fullContent.replace(/'/g, "'\\''");
            shellProcess.command = ["sh", "-c", "printf '%s' '" + escapedContent + "' | wl-copy"];
            shellProcess.workingDirectory = "/home/oreo";
            shellProcess.startDetached();
        }
        root.visible = false;
    }

    function deleteItem(item) {
        if (!item) return;
        const process = Qt.createQmlObject('import Quickshell.Io; Process {}', root);
        if (process) {
            process.command = ["cliphist", "delete", item.id];
            process.workingDirectory = "/home/oreo";
            process.startDetached();
        }
        loadClipboardHistory();
    }

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: 16
        clip: true
        color: Theme.bg
        border.width: 1
        border.color: Theme.border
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
                onClicked: {
                    const process = Qt.createQmlObject('import Quickshell.Io; Process {}', root);
                    if (process) {
                        process.command = ["cliphist", "wipe"];
                        process.workingDirectory = "/home/oreo";
                        process.startDetached();
                    }
                    loadClipboardHistory();
                }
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
                radius: 8
                color: mouseArea.containsMouse ? Theme.surface : "transparent"
                border.width: 1
                border.color: Theme.border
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

            MouseArea {
                id: mouseArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.pasteItem(itemData)
            }
        }
    }
}