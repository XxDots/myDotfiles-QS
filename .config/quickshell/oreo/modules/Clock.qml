import QtQuick

Item {
    id: root

    property real reveal: 0

    readonly property real dateWidth: dateText.implicitWidth

    implicitWidth: timeText.implicitWidth
    implicitHeight: timeText.implicitHeight

    Text {
        id: timeText

        anchors.centerIn: parent
        text: Qt.formatDateTime(Time.date, "HH:mm")
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize + 1
        font.bold: true
    }

    Text {
        id: dateText

        anchors.left: timeText.right
        anchors.leftMargin: Theme.dateGap
        anchors.verticalCenter: timeText.verticalCenter
        text: Qt.formatDateTime(Time.date, "ddd, dd MMM")
        color: Theme.muted
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize - 1
        opacity: root.reveal
    }
}
