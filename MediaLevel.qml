import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "DesktopPalette.js" as Blue

Pane {
    id: card
    required property string label
    required property real level
    property int minimum: 0
    property color accent: Blue.highlight
    property bool available: true
    property string statusText: ""
    signal adjust(real percent)
    padding: 9
    background: Rectangle { radius: 14; color: "#222222"; border.color: "#404040" }
    contentItem: ColumnLayout {
        spacing: 3
        RowLayout {
            Layout.fillWidth: true
            Label { Layout.fillWidth: true; text: card.label; color: "#f5f7fc"; font.weight: Font.DemiBold }
            Label {
                text: card.statusText || (card.available ? Math.round(control.value) + "%" : "Unavailable")
                color: "#cbd5e3"; font.pixelSize: 11
            }
        }
        Slider {
            id: control
            Layout.fillWidth: true
            implicitHeight: 23
            enabled: card.available
            from: card.minimum; to: 100; stepSize: 1
            value: Math.max(from, Math.min(to, card.level))
            Accessible.name: card.label
            onMoved: card.adjust(value)
            background: Rectangle {
                x: control.leftPadding
                y: control.topPadding + (control.availableHeight-height)/2
                width: control.availableWidth; height: 7; radius: 4; color: "#474747"
                Rectangle { width: parent.width * control.visualPosition; height: parent.height; radius: 4; color: card.accent }
            }
            handle: Rectangle {
                x: control.leftPadding + control.visualPosition * (control.availableWidth-width)
                y: control.topPadding + (control.availableHeight-height)/2
                width: 15; height: 15; radius: 8
                color: control.enabled ? "#f1f6ff" : "#858d9a"
                border.width: control.visualFocus ? 2 : 1
                border.color: control.visualFocus ? card.accent : "#818181"
            }
        }
    }
}
