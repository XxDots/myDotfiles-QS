import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland

RowLayout {
    id: root

    Layout.fillWidth: true
    Layout.preferredWidth: visible ? Math.min(Theme.titleMaxWidth, titleText.implicitWidth + 9) : 0
    Layout.alignment: Qt.AlignVCenter
    spacing: 8

    readonly property var toplevel: Hyprland.activeToplevel
    readonly property string title: toplevel ? toplevel.title : ""

    visible: title.length > 0

    Rectangle {
        Layout.preferredWidth: 1
        Layout.preferredHeight: 14
        color: Theme.border
    }

    Text {
        id: titleText

        Layout.fillWidth: true
        Layout.preferredWidth: 0
        text: root.title
        color: Theme.muted
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        elide: Text.ElideRight
        maximumLineCount: 1
    }
}
