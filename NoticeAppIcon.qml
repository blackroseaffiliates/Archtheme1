import QtQuick
import QtQuick.Effects
import Quickshell
import "NoticeLogic.js" as Logic

Item {
    id: badge
    property string senderName: ""
    property string desktopEntry: ""
    readonly property bool artworkReady: mark.status === Image.Ready
    readonly property string registeredIcon: Logic.appArtwork(DesktopEntries.applications.values,
        desktopEntry, senderName)
    readonly property string iconSource: registeredIcon === "firefox"
        ? "file:///usr/share/icons/hicolor/128x128/apps/firefox.png"
        : !registeredIcon ? "" : registeredIcon.startsWith("/")
            ? "file://" + registeredIcon : Quickshell.iconPath(registeredIcon, true)
    implicitWidth: 30
    implicitHeight: 30

    Rectangle {
        anchors.fill: parent
        radius: Math.min(width, height) * 0.28
        gradient: Gradient {
            GradientStop { position: 0; color: "#383838" }
            GradientStop { position: 1; color: "#191919" }
        }
    }
    Image {
        id: mark
        anchors.centerIn: parent
        width: Math.round(parent.width * 0.66)
        height: width
        sourceSize: Qt.size(48, 48)
        source: badge.iconSource
        fillMode: Image.PreserveAspectFit
        visible: false
    }
    MultiEffect {
        anchors.fill: mark
        source: mark
        visible: badge.artworkReady
        colorization: 0.55
        colorizationColor: "#ececec"
    }
    GlassGlyph {
        anchors.centerIn: parent
        width: 16; height: 16
        visible: !badge.artworkReady
        symbol: "bell"
    }
}
