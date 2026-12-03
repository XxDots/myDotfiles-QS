pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property alias date: clock.date

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
}
