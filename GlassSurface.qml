import QtQuick

// A quiet, dark material for floating shell chrome; blur stays in the compositor.
Rectangle {
    id: surface
    property bool solidSurface: false
    property real topOpacity: 0.80
    property real bottomOpacity: 0.90
    property color upperTone: "#343c49"
    property color lowerTone: "#181d27"
    border.width: 1
    border.color: solidSurface ? "#526071" : "#6c8795aa"
    gradient: Gradient {
        GradientStop {
            position: 0
            color: surface.solidSurface ? surface.upperTone : Qt.alpha(surface.upperTone, surface.topOpacity)
        }
        GradientStop {
            position: 1
            color: surface.solidSurface ? surface.lowerTone : Qt.alpha(surface.lowerTone, surface.bottomOpacity)
        }
    }

    Rectangle {
        anchors { top: parent.top; left: parent.left; right: parent.right; topMargin: 2 }
        anchors.leftMargin: Math.ceil(surface.radius)
        anchors.rightMargin: anchors.leftMargin
        height: 1
        radius: 1
        color: surface.solidSurface ? "#475362" : "#38d9e8ff"
    }
}
