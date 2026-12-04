import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Hyprland
import Quickshell.Hyprland._GlobalShortcuts

PopupWindow {
    id: root

    property var panelWindow

    // Fixed width, height fills screen
    property int panelWidth: 240
    implicitWidth: panelWidth
    implicitHeight: root.panelWindow ? root.panelWindow.height : 768

    // Anchor to left edge of screen/panel window, full height
    anchor.window: root.panelWindow
    anchor.item: root.panelWindow ? root.panelWindow.contentItem : undefined
    anchor.rect: root.panelWindow ? Qt.rect(
        0,
        0,
        panelWidth,
        root.panelWindow.height
    ) : Qt.rect(0, 0, 240, 768)
    anchor.edges: Edges.Left
    anchor.gravity: Edges.Right | Edges.Top | Edges.Bottom

    grabFocus: true
    visible: false
    color: "transparent"

    // Global shortcut: Super + A to toggle
    GlobalShortcut {
        id: toggleShortcut
        name: "Toggle App Launcher"
        triggerDescription: "SUPER + A"
        onPressed: {
            console.log("AppLauncherLeft: shortcut fired, toggling visible");
            root.visible = !root.visible;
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

    // Load applications from .desktop files
    function loadApplications() {
        const apps = [];

        // Use Quickshell's DesktopEntries if available
        if (Quickshell.desktopEntries && Quickshell.desktopEntries.applications) {
            const entries = Quickshell.desktopEntries.applications;
            for (let i = 0; i < entries.length; ++i) {
                const e = entries[i];
                if (e && !e.noDisplay) {
                    apps.push({
                        name: e.name || e.id || "Unknown",
                        icon: e.icon || "application-x-executable",
                        exec: e.execString || e.command || "",
                        id: e.id || ""
                    });
                }
            }
        }

        // Sort by name
        apps.sort(function(a, b) {
            return (a.name || "").localeCompare(b.name || "");
        });

        console.log("AppLauncherLeft: loaded", apps.length, "applications");
        root.appList = apps;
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
        // Rounded only on right side (top-right & bottom-right)
        radius: 0
        clip: true
        color: Theme.surface
        border.width: 0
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
                    radius: 8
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

            Rectangle {
                id: itemBg
                anchors.fill: parent
                anchors.topMargin: 1
                anchors.bottomMargin: 1
                radius: 8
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
                    source: app.icon || "application-x-executable"
                    sourceSize.width: Theme.iconSize
                    sourceSize.height: Theme.iconSize
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    Layout.preferredWidth: Theme.iconSize
                    Layout.preferredHeight: Theme.iconSize
                    onStatusChanged: {
                        if (status === Image.Error) source = "application-x-executable";
                    }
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
