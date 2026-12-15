import QtQuick
import QtQuick.Controls.Basic

Button {
    id: statusChip
    property bool selected: false
    implicitHeight: 28
    padding: 8
    hoverEnabled: true
    background: Rectangle {
        color: statusChip.selected ? "#4747658e" : (statusChip.hovered || statusChip.visualFocus ? "#30ffffff" : "transparent")
        border.width: statusChip.visualFocus || statusChip.selected ? 1 : 0
        border.color: statusChip.visualFocus ? "#8fc7ff" : "#526281a8"
        radius: height / 2
    }
    property string glyph: ""
    property string hint: ""
    property int charge: -1
    property bool charging: false
    Accessible.name: hint || text
    Accessible.description: selected ? "Menu open" : ""
    contentItem: Item {
        implicitWidth: contents.implicitWidth
        implicitHeight: contents.implicitHeight
        Row {
            id: contents
            anchors.centerIn: parent
            spacing: 5
            GlassGlyph {
                width: 16
                height: 16
                symbol: statusChip.glyph === "battery" ? "" : statusChip.glyph
                visible: symbol !== ""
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
                font.family: "Adwaita Sans"
                font.pixelSize: 12
                font.weight: Font.Medium
                height: 16
                verticalAlignment: Text.AlignVCenter
            }
        }
    }
}
