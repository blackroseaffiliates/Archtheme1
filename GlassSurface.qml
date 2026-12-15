import QtQuick

// A quiet, dark material for floating shell chrome; blur stays in the compositor.
Rectangle {
    id: surface
    property bool solidSurface: false
    property bool rimVisible: true
    property real topOpacity: 0.80
    property real bottomOpacity: 0.90
    property color upperTone: "#262626"
    property color lowerTone: "#0d0d0d"
    border.width: rimVisible ? 1 : 0
    border.color: solidSurface ? "#505050" : "#55858585"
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
        visible: surface.rimVisible
        anchors { top: parent.top; left: parent.left; right: parent.right; topMargin: 2 }
        anchors.leftMargin: Math.ceil(surface.radius)
        anchors.rightMargin: anchors.leftMargin
        height: 1
        radius: 1
        color: surface.solidSurface ? "#454545" : "#2effffff"
    }
}
