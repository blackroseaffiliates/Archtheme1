import QtQuick
import QtQuick.Shapes
import "DesktopPalette.js" as Blue

// Original circular capacity gauge, with a fixed track and a measured fill.
Item {
    id: gauge
    property real remaining: -1
    property color accent: Blue.highlight
    readonly property bool hasReading: Number.isFinite(remaining) && remaining >= 0
    readonly property real fraction: hasReading ? Math.min(100, remaining) / 100 : 0
    implicitWidth: 18
    implicitHeight: 18
    Shape {
        anchors.fill: parent
        antialiasing: true
        ShapePath {
            strokeWidth: 1.8
            strokeColor: "#727777"
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: gauge.width / 2; centerY: gauge.height / 2; radiusX: 6.6; radiusY: 6.6; startAngle: 135; sweepAngle: 270 }
        }
        ShapePath {
            strokeWidth: 1.8
            strokeColor: gauge.fraction > 0 ? gauge.accent : "transparent"
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: gauge.width / 2; centerY: gauge.height / 2; radiusX: 6.6; radiusY: 6.6; startAngle: 135; sweepAngle: 270 * gauge.fraction }
        }
    }
    Rectangle {
        anchors.centerIn: parent
        width: gauge.hasReading ? 2 : 5
        height: 2
        radius: 1
        color: gauge.hasReading ? "#dfe8e7" : "#aab0af"
    }
}
