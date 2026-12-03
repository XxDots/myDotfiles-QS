pragma Singleton

import QtQuick
import Quickshell

Singleton {
    // Layout
    readonly property int gap: 8
    readonly property int barHeight: 30
    readonly property int exclusiveZone: 10

    // Pills
    readonly property int pillHeight: barHeight
    readonly property int pillRadius: 30
    readonly property int pillPadding: 15
    readonly property int itemSpacing: 6

    // Workspaces (dots)
    readonly property int workspaceDotSize: 6
    readonly property int workspaceActiveWidth: 16

    // Dynamic island
    readonly property int expandDuration: 200
    readonly property int collapseDelay: 250
    readonly property int islandGap: 8
    readonly property int dateGap: 6

    // Typography
    readonly property string fontFamily: "MesloLGL Nerd Font"
    readonly property int fontSize: 10
    readonly property int iconSize: 14
    readonly property int titleMaxWidth: 150

    // Colours
    readonly property color bg: "#0e0f13"
    readonly property color surface: "#15171d"
    readonly property color border: "#1c1e26"
    readonly property color text: "#d7dae0"
    readonly property color muted: "#8a8f98"
    readonly property color workspaceDot: "#d7dae0"
    readonly property color accent: "#7aa2f7"
    readonly property color accentText: "#0e0f13"
    readonly property color warning: "#f7768e"

    // Popup sizing
    readonly property int maxPopupHeight: 480
}
