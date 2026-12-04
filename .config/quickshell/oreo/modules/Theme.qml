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
    readonly property int pillRadius: 15
    readonly property int pillPadding: 14
    readonly property int itemSpacing: 6

    // Panel corner radii
    // Convex (rounded out / "red out") = corner bulges outward from panel
    // Concave (rounded in / "green in") = corner curves inward into panel
    // Outer corners (touching screen edge) = convex; inner corners (facing center) = concave
    readonly property int panelRadius: 16
    readonly property int cardRadius: 10
    readonly property int itemRadius: 8
    readonly property int buttonRadius: 6

    // Corner style flags: true = convex (out), false = concave (in)
    readonly property bool cornerConvex: true
    readonly property bool cornerConcave: false

    // Workspaces (dots)
    readonly property int workspaceDotSize: 6
    readonly property int workspaceActiveWidth: 16

    // Dynamic island
    readonly property int expandDuration: 180
    readonly property int collapseDelay: 220
    readonly property int islandGap: 8
    readonly property int dateGap: 6

    // Typography
    readonly property string fontFamily: "MesloLGL Nerd Font"
    readonly property int fontSize: 11
    readonly property int iconSize: 15
    readonly property int titleMaxWidth: 170

    // Colours
    readonly property color bg: "#0e0f13"
    readonly property color surface: "#15171d"
    readonly property color border: "#20222b"
    readonly property color text: "#d7dae0"
    readonly property color muted: "#8a8f98"
    readonly property color workspaceDot: "#d7dae0"
    readonly property color accent: "#7aa2f7"
    readonly property color accentText: "#0e0f13"
    readonly property color warning: "#f7768e"

    // Popup sizing
    readonly property int maxPopupHeight: 480
}
