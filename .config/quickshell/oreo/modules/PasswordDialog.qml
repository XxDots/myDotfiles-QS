import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Hyprland

PopupWindow {
    id: root

    property var network
    property var onAccepted: (psk) => {}
    property var onRejected: () => {}
    property var anchorWindow

    implicitWidth: 300
    implicitHeight: content.implicitHeight + 24

    anchor.window: root.anchorWindow
    anchor.edges: Edges.HorizontalCenter | Edges.Top
    anchor.gravity: Edges.Bottom

    grabFocus: true
    visible: false

    HyprlandFocusGrab {
        id: focusGrab
        windows: [root]
        onCleared: root.close()
    }

    function open() {
        passwordField.text = "";
        passwordField.forceActiveFocus();
        visible = true;
    }

    function close() {
        visible = false;
    }

    onVisibleChanged: {
        if (visible) {
            focusGrab.active = true;
        } else {
            focusGrab.active = false;
        }
    }

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: 10
        color: Theme.surface
        border.width: 1
        border.color: Theme.border
    }

    ColumnLayout {
        id: content
        anchors.fill: parent
        anchors.margins: 12
        spacing: 12

        // Title
        Text {
            Layout.fillWidth: true
            text: "Connect to " + (network ? network.name : "")
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize + 1
            font.bold: true
            color: Theme.text
        }

        // Password field
        TextField {
            id: passwordField
            Layout.fillWidth: true
            placeholderText: "Password"
            echoMode: TextField.Password
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            color: Theme.text
            background: Rectangle {
                radius: 6
                color: Theme.bg
                border.width: 1
                border.color: passwordField.focus ? Theme.accent : Theme.border
            }
            padding: [8, 10]
            selectByMouse: true
            Keys.onReturnPressed: accept()
            Keys.onEscapePressed: reject()
        }

        // Show/hide password checkbox
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            CheckBox {
                id: showPassword
                text: "Show password"
                checked: false
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize - 1
                onCheckedChanged: passwordField.echoMode = checked ? TextField.Normal : TextField.Password
            }

            Item { Layout.fillWidth: true }
        }

        // Error message
        Text {
            id: errorText
            Layout.fillWidth: true
            visible: false
            text: ""
            color: Theme.warning
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize - 1
            wrapMode: Text.WordWrap
        }

        // Buttons
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Button {
                Layout.fillWidth: true
                text: "Cancel"
                flat: true
                onClicked: reject()
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize - 1
            }

            Button {
                Layout.fillWidth: true
                text: "Connect"
                highlighted: true
                onClicked: accept()
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize - 1
            }
        }
    }

    function accept() {
        const psk = passwordField.text.trim();
        if (psk.length < 8) {
            errorText.text = "Password must be at least 8 characters";
            errorText.visible = true;
            return;
        }
        errorText.visible = false;
        onAccepted(psk);
        close();
    }

    function reject() {
        errorText.visible = false;
        onRejected();
        close();
    }
}