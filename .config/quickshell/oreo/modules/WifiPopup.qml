import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Networking
import Quickshell.Hyprland

PopupWindow {
    id: root

    property var wifiDevice
    property var panelWindow
    property var pendingNetwork: null
    property var enterpriseNotice: null

    implicitWidth: 320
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

    HyprlandFocusGrab {
        id: focusGrab
        windows: [root]
        onCleared: {
            root.visible = false;
        }
    }

    Timer {
        id: submitTimer
        interval: 45000
        repeat: false
        onTriggered: {
            if (pendingNetwork && passwordDialog.submitting) {
                passwordDialog.setSubmitting(false);
                passwordDialog.showError("Connection timed out");
            }
        }
    }

    onVisibleChanged: {
        if (visible) {
            focusGrab.active = true;
            if (wifiDevice) wifiDevice.scannerEnabled = true;
        } else {
            focusGrab.active = false;
            if (wifiDevice) wifiDevice.scannerEnabled = false;
            cancelPending();
        }
    }

    function isEnterprise(network) {
        if (!network) return false;
        const s = network.security;
        return s === WifiSecurityType.WpaEap
            || s === WifiSecurityType.Wpa2Eap
            || s === WifiSecurityType.Wpa3SuiteB192
            || s === WifiSecurityType.Leap;
    }

    function isPersonal(network) {
        if (!network) return false;
        const s = network.security;
        return s === WifiSecurityType.WpaPsk
            || s === WifiSecurityType.Wpa2Psk
            || s === WifiSecurityType.Sae;
    }

    function openNetworkSettings() {
        Quickshell.execDetached([
            "sh", "-c",
            "command -v nm-connection-editor >/dev/null 2>&1 " +
            "&& exec nm-connection-editor " +
            "|| exec kitty -e nmtui"
        ]);
    }

    function cancelPending() {
        if (pendingNetwork && (pendingNetwork.stateChanging || passwordDialog.submitting)) {
            pendingNetwork.disconnect();
        }
        cleanupPending();
    }

    function cleanupPending() {
        if (submitTimer.running) {
            submitTimer.stop();
        }
        pendingNetwork = null;
        enterpriseNotice = null;
        if (passwordDialog.visible) {
            passwordDialog.close();
        }
    }

    function connectToNetwork(network) {
        if (!network || network.connected) return;

        if (isEnterprise(network)) {
            enterpriseNotice = network;
            return;
        }

        if (isPersonal(network) && !network.known) {
            showPasswordDialog(network);
            return;
        }

        pendingNetwork = network;
        network.connect();
    }

    function submitPsk(psk) {
        if (!pendingNetwork) return;
        passwordDialog.setSubmitting(true);
        submitTimer.start();

        pendingNetwork.connectWithPsk(psk);
    }

    function showPasswordDialog(network) {
        if (!network || network.connected) return;

        if (isEnterprise(network)) {
            enterpriseNotice = network;
            return;
        }

        pendingNetwork = network;
        passwordDialog.network = network;
        passwordDialog.open();
    }

    Connections {
        target: root.pendingNetwork
        onConnectionFailed: {
            if (!pendingNetwork) return;

            if (passwordDialog.visible) {
                passwordDialog.setSubmitting(false);
                if (reason === ConnectionFailReason.NoSecrets) {
                    passwordDialog.showError("Wrong password, try again");
                } else if (reason === ConnectionFailReason.WifiAuthTimeout || reason === ConnectionFailReason.WifiClientFailed) {
                    passwordDialog.showError("Connection failed — check password");
                } else {
                    passwordDialog.showError("Connection failed (reason " + reason + ")");
                }
            } else if (reason === ConnectionFailReason.NoSecrets) {
                showPasswordDialog(pendingNetwork);
            }
        }
        onConnectedChanged: {
            if (pendingNetwork && pendingNetwork.connected) {
                cleanupPending();
            }
        }
    }

    // Password Dialog (inline Popup)
    PasswordDialog {
        id: passwordDialog
        parent: bg
        anchors.centerIn: parent
        onAccepted: root.submitPsk
        onRejected: root.cancelPending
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
        spacing: 10

        // Header Card: WiFi title + rounded toggle
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 48
            radius: Theme.cardRadius
            color: Theme.bg
            border.width: 1
            border.color: Theme.border

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.topMargin: 8
                anchors.rightMargin: 12
                anchors.bottomMargin: 8

                Text {
                    text: "WiFi"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize + 2
                    font.bold: true
                    color: Theme.text
                }

                Item { Layout.fillWidth: true }

                // Custom Rounded Switch
                RoundedSwitch {
                    checked: Networking.wifiEnabled
                    onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
                }
            }
        }

        // Networks Card
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: networksCard.implicitHeight
            visible: root.wifiDevice && Networking.wifiEnabled
            radius: Theme.cardRadius
            color: Theme.bg
            border.width: 1
            border.color: Theme.border

            ColumnLayout {
                id: networksCard
                anchors.fill: parent
                anchors.margins: 8
                spacing: 6

                // Scan header row
                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        text: root.wifiDevice && root.wifiDevice.networks.values.length === 0 ? "󰡰 Scanning..." : "󰤨 Available Networks"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize
                        font.bold: true
                        color: root.wifiDevice && root.wifiDevice.networks.values.length === 0 ? Theme.accent : Theme.text
                    }

                    Item { Layout.fillWidth: true }

                    // Rescan button
                    Button {
                        visible: root.wifiDevice
                        text: "󰑓 Rescan"
                        flat: true
                        onClicked: {
                            if (root.wifiDevice) {
                                root.wifiDevice.scannerEnabled = false;
                                root.wifiDevice.scannerEnabled = true;
                            }
                        }
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 1
                    }
                }

                // Enterprise notice banner
                Rectangle {
                    visible: enterpriseNotice !== null
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    radius: Theme.itemRadius
                    color: Theme.warning
                    opacity: 0.15
                    border.width: 1
                    border.color: Theme.warning

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.topMargin: 6
                        anchors.rightMargin: 12
                        anchors.bottomMargin: 6
                        spacing: 8

                        Text {
                            text: "⚠ Enterprise network — configure identity & certificate in Network Settings"
                            color: Theme.warning
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize - 1
                            wrapMode: Text.WordWrap
                        }

                        Item { Layout.fillWidth: true }

                        Button {
                            text: "Open Settings"
                            flat: true
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize - 1
                            font.bold: true
                            onClicked: root.openNetworkSettings()
                        }
                    }
                }

                // Networks list
                ListView {
                    id: networkListView
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(contentHeight, Theme.maxPopupHeight - 200)
                    clip: true
                    spacing: 2
                    model: root.wifiDevice ? root.wifiDevice.networks : null
                    delegate: wifiNetworkDelegate
                }

                // No networks found
                Text {
                    visible: root.wifiDevice && root.wifiDevice.networks.values.length === 0
                    Layout.alignment: Qt.AlignHCenter
                    text: "No networks found"
                    color: Theme.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                }
            }
        }

        // Disabled state card
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 60
            visible: !Networking.wifiEnabled
            radius: Theme.cardRadius
            color: Theme.bg
            border.width: 1
            border.color: Theme.border

            RowLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 8

                Text {
                    text: "󰤮"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.iconSize + 4
                    color: Theme.muted
                }

                Text {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    text: "WiFi is disabled"
                    color: Theme.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                }

                RoundedSwitch {
                    checked: false
                    onClicked: Networking.wifiEnabled = true
                }
            }
        }

        // Footer actions
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Button {
                Layout.fillWidth: true
                text: "Open Network Settings"
                flat: true
                onClicked: root.openNetworkSettings()
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize - 1
            }
        }
    }

    // Delegate for each WiFi network
    Component {
        id: wifiNetworkDelegate

        Item {
            id: delegateRoot
            width: ListView.view ? ListView.view.width : 320
            height: 52

            property var network: modelData
            signal connectRequested(var network)
            onConnectRequested: root.connectToNetwork(network)

            readonly property bool isConnected: network && network.connected
            readonly property bool isConnecting: network && network.stateChanging
            readonly property string signalIcon: network ? root.signalIconFor(network.signalStrength) : "󰤯"
            readonly property string securityIcon: network && network.security !== WifiSecurityType.Open ? "󰌾" : ""
            readonly property bool isEnterprise: network && root.isEnterprise(network)

            // Network card background
            Rectangle {
                id: netCard
                anchors.fill: parent
                anchors.topMargin: 1
                anchors.bottomMargin: 1
                radius: Theme.itemRadius
                color: isConnected ? Theme.accent : Theme.surface
                border.width: isConnected ? 0 : 1
                border.color: Theme.border
                opacity: isConnecting ? 0.7 : 1

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.topMargin: 8
                    anchors.rightMargin: 12
                    anchors.bottomMargin: 8
                    spacing: 10

                    // Signal icon
                    Text {
                        text: signalIcon
                        color: isConnected ? Theme.accentText : Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.iconSize
                    }

                    // Network name
                    Text {
                        Layout.fillWidth: true
                        text: network ? network.name : ""
                        elide: Text.ElideRight
                        color: isConnected ? Theme.accentText : Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize
                        font.bold: isConnected
                    }

                    // Security icon
                    Text {
                        visible: securityIcon !== "" && !isConnected && !isEnterprise
                        text: securityIcon
                        color: Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.iconSize - 2
                    }

                    // Enterprise badge
                    Text {
                        visible: isEnterprise && !isConnected
                        text: "Enterprise"
                        color: Theme.warning
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 1
                        font.bold: true
                    }

                    // Connected badge
                    Text {
                        visible: isConnected
                        text: "Connected"
                        color: Theme.accentText
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 1
                        font.bold: true
                    }

                    // Loading spinner when connecting
                    BusyIndicator {
                        visible: isConnecting && !isConnected
                        running: true
                    }

                    // Connect/Disconnect/Settings button
                    Button {
                        visible: !isConnecting
                        text: isConnected ? "Disconnect" : (isEnterprise ? "Settings…" : "Connect")
                        flat: !isConnected && !isEnterprise
                        highlighted: !isConnected && !isEnterprise
                        enabled: !isConnected
                        onClicked: isEnterprise ? root.openNetworkSettings() : connectRequested(network)
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 1
                        padding: 6
                        background: Rectangle {
                            radius: Theme.buttonRadius
                            color: isConnected ? "transparent" : (parent.highlighted ? Theme.accent : (isEnterprise ? Theme.warning : Theme.bg))
                            border.width: isConnected ? 1 : 0
                            border.color: Theme.border
                        }
                        contentItem: Text {
                            text: parent.text
                            color: isConnected ? Theme.muted : (parent.highlighted ? Theme.accentText : (isEnterprise ? Theme.accentText : Theme.text))
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize - 1
                            font.bold: !isConnected
                        }
                    }
                }
            }
        }
    }

    function signalIconFor(strength) {
        if (strength >= 0.75) return "󰤨";
        if (strength >= 0.5) return "󰤥";
        if (strength >= 0.25) return "󰤢";
        return "󰤟";
    }
}