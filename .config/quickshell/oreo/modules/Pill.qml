import QtQuick
import QtQuick.Shapes

Rectangle {
    id: root

    property int horizontalPadding: Theme.pillPadding

    default property alias contentData: content.data

    readonly property bool hovered: hover.hovered

    implicitHeight: Theme.pillHeight

    color: hover.hovered ? Theme.surface : Theme.bg
    border.width: 1
    border.color: Theme.border

    // Mixed concave/convex corners:
    // Top corners (touching bar top edge) = convex (out)
    // Bottom corners (facing screen center) = concave (in)
    clip: true
    layer.enabled: true
    layer.effect: Shape {
        id: pillMask
        width: root.width
        height: root.height
        ShapePath {
            strokeWidth: 0
            strokeColor: "transparent"
            fillColor: "white"

            // Start at top-left, radius in from left edge
            startX: Theme.pillRadius
            startY: 0

            // Top edge to top-right corner area
            PathLine { x: root.width - Theme.pillRadius; y: 0 }

            // Top-right: convex (bulges outward)
            PathArc {
                x: root.width
                y: Theme.pillRadius
                radiusX: Theme.pillRadius
                radiusY: Theme.pillRadius
                direction: PathArc.Clockwise
            }

            // Right edge down to bottom-right corner area
            PathLine { x: root.width; y: root.height - Theme.pillRadius }

            // Bottom-right: concave (curves inward into panel)
            PathArc {
                x: root.width - Theme.pillRadius
                y: root.height
                radiusX: Theme.pillRadius
                radiusY: Theme.pillRadius
                direction: PathArc.Counterclockwise
            }

            // Bottom edge to bottom-left corner area
            PathLine { x: Theme.pillRadius; y: root.height }

            // Bottom-left: concave (curves inward into panel)
            PathArc {
                x: 0
                y: root.height - Theme.pillRadius
                radiusX: Theme.pillRadius
                radiusY: Theme.pillRadius
                direction: PathArc.Counterclockwise
            }

            // Left edge up to top-left corner area
            PathLine { x: 0; y: Theme.pillRadius }

            // Top-left: convex (bulges outward)
            PathArc {
                x: Theme.pillRadius
                y: 0
                radiusX: Theme.pillRadius
                radiusY: Theme.pillRadius
                direction: PathArc.Clockwise
            }
        }
    }

    HoverHandler {
        id: hover
    }

    Item {
        id: content
        anchors.fill: parent
        clip: true
    }
}
