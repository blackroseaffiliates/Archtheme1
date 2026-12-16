import QtQuick
import QtQuick.Controls.Basic

Button {
    id: statusChip
    property bool selected: false
    property int artworkOffset: 0
    property string menuFont: "Adwaita Sans"
    implicitHeight: 28
    padding: 7
    hoverEnabled: true
    background: Rectangle {
        color: statusChip.selected ? "#141414" : (statusChip.hovered || statusChip.visualFocus ? "#202020" : "transparent")
        border.width: statusChip.visualFocus || statusChip.selected ? 1 : 0
        border.color: statusChip.visualFocus ? "#e7e7e7" : "#262626"
        radius: 8
    }
    property string glyph: ""
    property string hint: ""
    property int charge: -1
    property bool charging: false
    property bool indicatorWarning: false
    Accessible.name: hint || text
    Accessible.description: selected ? "Menu open" : ""
    contentItem: Item {
        implicitWidth: contents.implicitWidth
        implicitHeight: contents.implicitHeight
        Row {
            id: contents
            anchors.centerIn: parent
            anchors.verticalCenterOffset: statusChip.artworkOffset
            spacing: 5
            Item {
                width: 16; height: 16
                visible: statusChip.glyph !== "" && statusChip.glyph !== "battery"
                GlassGlyph { anchors.fill: parent; symbol: parent.visible ? statusChip.glyph : "" }
                Rectangle {
                    visible: statusChip.indicatorWarning
                    anchors { right: parent.right; bottom: parent.bottom }
                    width: 7; height: 7; radius: 4
                    border.color: "#161616"; border.width: 1
                    color: "#efc27d"
                }
            }
            GlassBattery {
                width: 23
                height: 16
                visible: statusChip.glyph === "battery"
                charge: statusChip.charge
                charging: statusChip.charging
            }
            Text {
                visible: text.length > 0
                text: statusChip.text
                color: "#f5f7fc"
                font.family: statusChip.menuFont
                font.pixelSize: 12
                font.letterSpacing: 0.15
                font.weight: Font.Medium
                height: 16
                verticalAlignment: Text.AlignVCenter
            }
        }
    }
}
