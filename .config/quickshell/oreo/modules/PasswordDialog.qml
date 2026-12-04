import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

Popup {
    id: root

    property var network
    property var onAccepted: (psk) => {}
    property var onRejected: () => {}
    property bool submitting: false

    width: 300
    implicitHeight: formLayout.implicitHeight + 24
    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    padding: 0
    background: null

    onVisibleChanged: {
        if (visible) {
            submitting = false;
            clearError();
            passwordField.text = "";
            Qt.callLater(function() { passwordField.forceActiveFocus(); });
        }
    }

    onClosed: {
        onRejected();
    }

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: Theme.cardRadius
        color: Theme.surface
        border.width: 1
        border.color: Theme.border

        ColumnLayout {
            id: formLayout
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
                    radius: Theme.buttonRadius
                    color: Theme.bg
                    border.width: 1
                    border.color: passwordField.focus ? Theme.accent : Theme.border
                }
                leftPadding: 8
                rightPadding: 8
                topPadding: 10
                bottomPadding: 10
                selectByMouse: true
                Keys.onReturnPressed: accept()
                Keys.onEscapePressed: root.close()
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
                    enabled: !submitting
                    onClicked: root.close()
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize - 1
                    background: Rectangle {
                        radius: Theme.buttonRadius
                        color: enabled ? Theme.surface : Theme.border
                        border.width: 1
                        border.color: Theme.border
                    }
                    contentItem: Text {
                        text: parent.text
                        color: enabled ? Theme.text : Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 1
                        font.bold: enabled
                    }
                }

                Button {
                    Layout.fillWidth: true
                    text: submitting ? "Connecting…" : "Connect"
                    flat: true
                    enabled: !submitting
                    onClicked: accept()
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize - 1
                    background: Rectangle {
                        radius: Theme.buttonRadius
                        color: enabled ? Theme.accent : Theme.border
                        border.width: 0
                    }
                    contentItem: Text {
                        text: parent.text
                        color: enabled ? Theme.accentText : Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 1
                        font.bold: enabled
                    }
                }
            }
        }
    }

    function accept() {
        const psk = passwordField.text.trim();
        if (psk.length < 8 || psk.length > 63) {
            showError("Password must be 8-63 characters");
            return;
        }
        clearError();
        submitting = true;
        onAccepted(psk);
    }

    function showError(msg) {
        errorText.text = msg;
        errorText.visible = true;
    }

    function clearError() {
        errorText.text = "";
        errorText.visible = false;
    }

    function setSubmitting(v) {
        submitting = v;
    }
}