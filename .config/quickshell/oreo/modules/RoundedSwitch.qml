import QtQuick

Item {
    id: root

    property bool checked: false
    signal clicked

    width: 44
    height: 24

    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Theme.accent : Theme.muted
        border.width: 1
        border.color: root.checked ? Theme.accent : Theme.border
        Behavior on color { ColorAnimation { duration: 150 } }

        Rectangle {
            id: thumb
            width: parent.height - 4
            height: parent.height - 4
            radius: width / 2
            color: "white"
            x: root.checked ? parent.width - width - 2 : 2
            y: 2
            Behavior on x { SpringAnimation { spring: 2; damping: 0.8 } }
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            root.checked = !root.checked;
            root.clicked();
        }
    }
}