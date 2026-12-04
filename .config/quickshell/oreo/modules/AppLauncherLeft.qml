import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Hyprland

PopupWindow {
    id: root

    property var panelWindow

    implicitWidth: 280
    implicitHeight: 560

    // Anchor to left side of panel window, vertically centered
    anchor.window: root.panelWindow
    anchor.item: root.panelWindow ? root.panelWindow.contentItem : undefined
    anchor.rect: root.panelWindow ? Qt.rect(
        0,
        (root.panelWindow.height - height) / 2,
        width,
        height
    ) : Qt.rect(0, 0, 1, 1)
    anchor.edges: Edges.Left | Edges.VerticalCenter
    anchor.gravity: Edges.Right

    grabFocus: true
    visible: false
    color: "transparent"

    HyprlandFocusGrab {
        id: focusGrab
        windows: [root]
        onCleared: {
            root.visible = false;
        }
    }

    onVisibleChanged: {
        if (visible) {
            focusGrab.active = true;
            searchField.text = "";
            root.searchText = "";
            currentCategory = "All";
            Qt.callLater(function() { searchField.forceActiveFocus(); });
        } else {
            focusGrab.active = false;
        }
    }

    // --- Search ---
    property string searchText: ""
    property string currentCategory: "All"

    // --- Apps Model ---
    readonly property var allApps: Quickshell.desktopEntries ? Quickshell.desktopEntries.applications : null

    // Filtered apps based on search + category
    readonly property var filteredApps: (function() {
        if (!allApps) return [];
        const result = [];
        const search = searchText.toLowerCase();
        const cat = currentCategory;
        for (let i = 0; i < allApps.length; ++i) {
            const entry = allApps[i];
            if (!entry || entry.noDisplay) continue;
            const name = (entry.name || "").toLowerCase();
            const generic = (entry.genericName || "").toLowerCase();
            const comment = (entry.comment || "").toLowerCase();
            if (search !== "" && !name.includes(search) && !generic.includes(search) && !comment.includes(search))
                continue;
            // Simple category heuristic based on name/desktop id
            if (cat !== "All") {
                const id = (entry.id || "").toLowerCase();
                const lowerName = name;
                let match = false;
                switch (cat) {
                case "System":
                    match = id.includes("settings") || id.includes("system") || id.includes("control") ||
                            lowerName.includes("settings") || lowerName.includes("system");
                    break;
                case "Internet":
                    match = id.includes("firefox") || id.includes("chromium") || id.includes("browser") ||
                            id.includes("network") || lowerName.includes("browser") || lowerName.includes("network");
                    break;
                case "Multimedia":
                    match = id.includes("vlc") || id.includes("mpv") || id.includes("audacious") ||
                            id.includes("media") || id.includes("audio") || id.includes("video") ||
                            lowerName.includes("vlc") || lowerName.includes("media");
                    break;
                case "Graphics":
                    match = id.includes("gimp") || id.includes("inkscape") || id.includes("image") ||
                            id.includes("graphics") || lowerName.includes("gimp") || lowerName.includes("image");
                    break;
                case "Office":
                    match = id.includes("libreoffice") || id.includes("writer") || id.includes("calc") ||
                            id.includes("impress") || id.includes("office") || lowerName.includes("office");
                    break;
                }
                if (!match) continue;
            }
            result.push(entry);
        }
        return result;
    })()

    function launchApp(entry) {
        if (!entry) return;
        if (entry.execute) {
            entry.execute();
        } else if (entry.execString) {
            Quickshell.execDetached(entry.execString.split(" "));
        }
        root.visible = false;
    }

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: 12
        color: Theme.surface
        border.width: 1
        border.color: Theme.border
    }

    ColumnLayout {
        id: content
        anchors.fill: parent
        anchors.margins: 12
        spacing: 10

        // Header: App Launcher title
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 32
            spacing: 8

            Text {
                text: "App Launcher"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize + 2
                font.bold: true
                color: Theme.text
            }

            Item { Layout.fillWidth: true }
        }

        // Search bar
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            spacing: 8

            TextField {
                id: searchField
                Layout.fillWidth: true
                placeholderText: "Search applications..."
                text: root.searchText
                onTextChanged: {
                    if (text !== root.searchText) root.searchText = text;
                }
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                color: Theme.text
                background: Rectangle {
                    radius: 6
                    color: Theme.bg
                    border.width: 1
                    border.color: focus ? Theme.accent : Theme.border
                }
                leftPadding: 8
                rightPadding: 8
                topPadding: 10
                bottomPadding: 10
                selectByMouse: true
            }
        }

        // Category chips
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 32
            spacing: 6

            Repeater {
                model: ["All", "System", "Internet", "Multimedia", "Graphics", "Office"]
                Button {
                    text: modelData
                    flat: true
                    highlighted: root.currentCategory === modelData
                    onClicked: root.currentCategory = modelData
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize - 1
                    leftPadding: 6
                    rightPadding: 6
                    topPadding: 4
                    bottomPadding: 4
                    background: Rectangle {
                        radius: 4
                        color: root.currentCategory === modelData ? Theme.accent : Theme.surface
                        border.width: root.currentCategory === modelData ? 0 : 1
                        border.color: Theme.border
                    }
                    contentItem: Text {
                        text: parent.text
                        color: root.currentCategory === modelData ? Theme.accentText : Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 1
                    }
                }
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
            width: ListView.view ? ListView.view.width : 280
            height: 52

            property var entry: modelData

            readonly property string iconName: entry ? entry.icon : ""
            readonly property string displayName: entry ? (entry.name || entry.id || "Unknown") : ""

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
                anchors.leftMargin: 12
                anchors.topMargin: 8
                anchors.rightMargin: 12
                anchors.bottomMargin: 8
                spacing: 12

                // App icon
                Image {
                    id: appIcon
                    source: iconName || "application-x-executable"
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
                    text: displayName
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
                onClicked: root.launchApp(entry)
            }
        }
    }
}
