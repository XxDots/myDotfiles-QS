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

    // Fixed width, height fills screen
    property int panelWidth: 240
    implicitWidth: panelWidth
    implicitHeight: root.screen ? root.screen.height : 768

    // PanelWindow configuration for left sidebar - use PanelWindow anchors with negative top margin
    // to compensate for bar's exclusiveZone (10) + bar's margins.top (8) = 18px
    exclusiveZone: 0
    exclusionMode: ExclusionMode.Ignore
    anchors.left: true
    anchors.top: true
    anchors.bottom: true
    margins.top: -18
    margins.left: 0
    margins.bottom: 0
    margins.right: 0
    aboveWindows: true

    visible: false
    color: "transparent"

    // Layer shell configuration - Overlay so the sidebar is above normal windows
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-applauncher"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.focusable: true

    // IPC handler for external toggle (via qs ipc call)
    IpcHandler {
        id: ipcHandler
        target: "appLauncher"
        enabled: true
        Component.onCompleted: {
            console.log("AppLauncherLeft: IpcHandler registered, target=appLauncher");
            console.log("AppLauncherLeft: IpcHandler functions registered: toggle, show, hide");
        }
        
        // Define callable functions
        // Note: toggle uses explicit show/hide to work around layer surface remapping bug
        function toggle() {
            console.log("AppLauncherLeft: IPC toggle() called, current visible=", root.visible);
            if (root.visible) {
                root.visible = false;
            } else {
                root.visible = true;
            }
            console.log("AppLauncherLeft: IPC toggle() new visible=", root.visible);
        }
        
        function show() {
            console.log("AppLauncherLeft: IPC show() called");
            root.visible = true;
        }
        
        function hide() {
            console.log("AppLauncherLeft: IPC hide() called");
            root.visible = false;
        }
    }

    // Process for scanning .desktop files
    Process {
        id: appScanner
        command: ["/home/oreo/.local/bin/scan-desktop-apps"]
        workingDirectory: "/home/oreo"
        
        stdout: StdioCollector {
            id: appScannerCollector
            waitForEnd: true
        }
        
        onStarted: {
            console.log("AppLauncherLeft: scanner process started");
        }
        
        onExited: function(exitCode) {
            console.log("AppLauncherLeft: scanner process exited");
            console.log("AppLauncherLeft: scanner output length:", appScannerCollector.text ? appScannerCollector.text.length : 0);
            if (appScannerCollector.text && appScannerCollector.text.length > 0) {
                console.log("AppLauncherLeft: scanner output preview:", appScannerCollector.text.substring(0, 200));
                try {
                    const parsed = JSON.parse(appScannerCollector.text);
                    const apps = [];
                    for (let i = 0; i < parsed.length; ++i) {
                        const app = parsed[i];
                        apps.push({
                            name: app.name || "Unknown",
                            icon: app.icon || "application-x-executable",
                            exec: app.exec || "",
                            id: app.id || ""
                        });
                    }
                    apps.sort(function(a, b) {
                        return (a.name || "").localeCompare(b.name || "");
                    });
                    console.log("AppLauncherLeft: loaded", apps.length, "applications from script");
                    root.appList = apps;
                } catch (e) {
                    console.log("AppLauncherLeft: failed to parse scanner output:", e);
                    console.log("AppLauncherLeft: raw output:", appScannerCollector.text);
                    root.appList = [];
                }
            } else {
                console.log("AppLauncherLeft: scanner output empty");
                root.appList = [];
            }
        }
    }

    Component.onCompleted: {
        console.log("AppLauncherLeft: component loaded, visible=", visible);
    }

    HyprlandFocusGrab {
        id: focusGrab
        windows: [root]
        onCleared: {
            root.visible = false;
        }
    }

    onVisibleChanged: {
        console.log("AppLauncherLeft: visible changed to", visible);
        if (visible) {
            focusGrab.active = true;
            searchField.text = "";
            root.searchText = "";
            loadApplications();
            Qt.callLater(function() { searchField.forceActiveFocus(); });
        } else {
            focusGrab.active = false;
        }
    }

    // --- Search ---
    property string searchText: ""
    property var appList: []  // loaded app objects: { name, icon, exec, id }

    // Load applications from .desktop files using external script
    function loadApplications() {
        if (appScanner) {
            console.log("AppLauncherLeft: starting scanner process");
            appScanner.running = true;
        } else {
            console.log("AppLauncherLeft: appScanner not available");
            root.appList = [];
        }
    }

    function launchApp(app) {
        if (!app) return;
        if (app.exec) {
            // Parse exec string - remove field codes like %f %u etc
            const cmd = app.exec.replace(/%[fFuUdDnNickvm]/g, "").trim();
            if (cmd) {
                console.log("AppLauncherLeft: launching", cmd);
                Quickshell.execDetached(["sh", "-c", cmd]);
            }
        }
        root.visible = false;
    }

    readonly property var filteredApps: (function() {
        const list = root.appList || [];
        const search = searchText.toLowerCase();
        if (search === "") return list;
        const result = [];
        for (let i = 0; i < list.length; ++i) {
            const a = list[i];
            if (a && a.name && a.name.toLowerCase().includes(search)) {
                result.push(a);
            }
        }
        return result;
    })()

    Rectangle {
        id: bg
        anchors.fill: parent
        // Mixed corners: left side convex (screen edge), right side concave (facing center)
        clip: true
        color: Theme.surface
        border.width: 0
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

                // Bottom-right: concave (facing center)
                PathArc {
                    x: root.width - Theme.panelRadius
                    y: root.height
                    radiusX: Theme.panelRadius
                    radiusY: Theme.panelRadius
                    direction: PathArc.Counterclockwise
                }

                // Bottom edge to bottom-left area
                PathLine { x: Theme.panelRadius; y: root.height }

                // Bottom-left: convex (screen edge)
                PathArc {
                    x: 0
                    y: root.height - Theme.panelRadius
                    radiusX: Theme.panelRadius
                    radiusY: Theme.panelRadius
                    direction: PathArc.Clockwise
                }

                // Left edge up
                PathLine { x: 0; y: Theme.panelRadius }

                // Top-left: convex (screen edge)
                PathArc {
                    x: Theme.panelRadius
                    y: 0
                    radiusX: Theme.panelRadius
                    radiusY: Theme.panelRadius
                    direction: PathArc.Clockwise
                }
            }
        }
    }

    // Right-side rounded edge overlay (top-right & bottom-right)
    Rectangle {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 12
        color: Theme.surface
    }

    ColumnLayout {
        id: content
        anchors.fill: parent
        anchors.margins: 8
        spacing: 6

        // Search bar (compact)
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 44
            spacing: 8

            TextField {
                id: searchField
                Layout.fillWidth: true
                placeholderText: "Search..."
                text: root.searchText
                onTextChanged: {
                    if (text !== root.searchText) root.searchText = text;
                }
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                color: Theme.text
                background: Rectangle {
                    radius: Theme.buttonRadius
                    color: Theme.bg
                    border.width: 1
                    border.color: focus ? Theme.accent : Theme.border
                }
                leftPadding: 10
                rightPadding: 10
                topPadding: 8
                bottomPadding: 8
                selectByMouse: true
            }
        }

        // Apps list
        ListView {
            id: appListView
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 6
            model: root.filteredApps
            delegate: appDelegate
        }

        // Empty state
        Text {
            visible: root.filteredApps.length === 0
            Layout.alignment: Qt.AlignHCenter
            text: "No applications found"
            color: Theme.muted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
        }
    }

    // Delegate for each app
    Component {
        id: appDelegate

        Item {
            id: delegateRoot
            width: ListView.view ? ListView.view.width : 224
            height: 56

            property var app: modelData
            readonly property string iconSource: {
                const icon = app.icon || "";
                if (icon === "") return "";
                if (icon.startsWith("/")) return icon;          // resolved file path
                if (Quickshell.hasThemeIcon(icon)) return Quickshell.iconPath(icon);
                return "";
            }
            readonly property bool hasIcon: iconSource !== ""

            Rectangle {
                id: itemBg
                anchors.fill: parent
                anchors.topMargin: 1
                anchors.bottomMargin: 1
                radius: Theme.itemRadius
                color: mouse.containsMouse ? Theme.bg : Theme.surface
                border.width: 1
                border.color: Theme.border
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.topMargin: 8
                anchors.rightMargin: 14
                anchors.bottomMargin: 8
                spacing: 12

                // App icon
                Image {
                    id: appIcon
                    visible: delegateRoot.hasIcon
                    source: delegateRoot.iconSource
                    sourceSize.width: Theme.iconSize
                    sourceSize.height: Theme.iconSize
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    Layout.preferredWidth: Theme.iconSize
                    Layout.preferredHeight: Theme.iconSize
                }

                // Fallback glyph when the theme has no icon for this app
                Text {
                    visible: !delegateRoot.hasIcon
                    text: "󰀻"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.iconSize
                    color: Theme.muted
                    Layout.preferredWidth: Theme.iconSize
                    Layout.preferredHeight: Theme.iconSize
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }

                // App name
                Text {
                    Layout.fillWidth: true
                    text: app.name
                    elide: Text.ElideRight
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                }
            }

            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.launchApp(app)
            }
        }
    }
}
