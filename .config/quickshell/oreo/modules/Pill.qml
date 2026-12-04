import QtQuick

Rectangle {
    id: root

    property int horizontalPadding: Theme.pillPadding

    default property alias contentData: content.data

    readonly property bool hovered: hover.hovered

    implicitHeight: Theme.pillHeight

    radius: Theme.pillRadius
    color: hover.hovered ? Theme.surface : Theme.bg
    border.width: 1
    border.color: Theme.border

    HoverHandler {
        id: hover
    }

    Item {
        id: content
        anchors.fill: parent
        clip: true
    }
}
