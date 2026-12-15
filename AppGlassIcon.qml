import QtQuick

// Original layered frame for the theme; app marks are loaded from installed apps.
Item {
    id: icon
    property string appKey: ""
    property string fallbackLabel: ""
    property url artwork
    property bool illuminated: false
    property bool solidSurface: false
    property bool rimVisible: true
    readonly property color tint:
        appKey === "files" ? "#2375b5" : appKey === "terminal" ? "#263e37" :
        appKey === "firefox" ? "#7a3d42" : appKey === "chatgpt" ? "#777982" : "#41464d"
    readonly property color shade:
        appKey === "firefox" ? "#352244" : appKey === "chatgpt" ? "#393a42" : Qt.darker(tint, 2.05)
    readonly property bool artworkReady: image.status === Image.Ready
    readonly property real side: Math.min(width, height)
    readonly property url localArtwork:
        appKey === "files" ? Qt.resolvedUrl("glass-icons/app-folder.svg") :
        appKey === "terminal" ? Qt.resolvedUrl("glass-icons/app-terminal.svg") : artwork

    Rectangle {
        anchors.centerIn: parent
        width: icon.side
        height: icon.side
        radius: icon.side * 0.26
        color: "#172130"
        border.width: icon.rimVisible ? 1 : 0
        border.color: icon.illuminated ? "#c3dfff" : "#7a9bb4ca"
        gradient: Gradient {
            GradientStop { position: 0; color: icon.solidSurface ? icon.tint : Qt.lighter(icon.tint, icon.illuminated ? 1.57 : 1.35) }
            GradientStop { position: 0.42; color: icon.solidSurface ? icon.tint : Qt.darker(icon.tint, 1.12) }
            GradientStop { position: 1; color: icon.solidSurface ? Qt.darker(icon.tint, 1.18) : icon.shade }
        }
        Rectangle {
            visible: icon.rimVisible
            anchors { top: parent.top; left: parent.left; right: parent.right; topMargin: 2; leftMargin: parent.radius; rightMargin: parent.radius }
            height: 1
            radius: 1
            color: icon.illuminated ? "#99ffffff" : "#55ffffff"
        }
    }

    Image {
        id: image
        anchors.centerIn: parent
        width: Math.round(icon.side * (icon.appKey === "chatgpt" ? 0.64 : 0.72))
        height: width
        sourceSize.width: 64
        sourceSize.height: 64
        source: icon.localArtwork
        fillMode: Image.PreserveAspectFit
    }
    Text {
        anchors.centerIn: parent
        visible: image.status === Image.Error || image.status === Image.Null
        text: icon.fallbackLabel.substring(0, 1).toUpperCase()
        font.pixelSize: Math.max(10, Math.round(icon.side * 0.43))
        font.weight: Font.DemiBold
        color: "#f6faff"
    }
}
