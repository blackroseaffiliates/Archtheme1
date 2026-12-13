import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

Button {
    id: control
    property string glyph: ""
    property string detail: ""
    property bool marked: false
    property bool disclosure: false
    property bool tile: false
    hoverEnabled: true
    horizontalPadding: 10
    verticalPadding: 4
    implicitHeight: detail.length ? 44 : 34
    Accessible.name: text + (detail.length ? ", " + detail : "") + (marked ? ", selected" : "")
    background: Rectangle {
        radius: control.tile ? 12 : 8
        color: control.pressed ? "#466a8abb" :
               control.hovered ? "#16ffffff" :
               control.tile ? "#16ffffff" : "transparent"
        border.width: control.visualFocus ? 1 : 0
        border.color: "#8fc7ff"
        opacity: control.enabled ? 1 : .65
    }
    contentItem: RowLayout {
        spacing: 9
        Rectangle {
            visible: control.glyph !== ""
            implicitWidth: 25
            implicitHeight: 25
            radius: 12.5
            color: control.marked ? "#315d92" : "#16ffffff"
            GlassGlyph { anchors.centerIn: parent; width: 15; height: 15; symbol: control.glyph }
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 1
            Text {
                Layout.fillWidth: true
                textFormat: Text.PlainText
                text: control.text
                color: control.enabled ? "#f5f7fc" : "#a5adbb"
                font.family: "Adwaita Sans"
                font.pixelSize: 13
                font.weight: control.marked ? Font.DemiBold : Font.Medium
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                visible: control.detail.length > 0
                textFormat: Text.PlainText
                text: control.detail
                color: "#c3cbd9"
                font.family: "Adwaita Sans"
                font.pixelSize: 11
                elide: Text.ElideRight
            }
        }
        GlassGlyph {
            visible: control.marked
            Layout.preferredWidth: 15
            Layout.preferredHeight: 15
            symbol: "check"
        }
        Text {
            visible: control.disclosure && !control.marked
            text: "›"
            color: "#becbe0"
            font.pixelSize: 18
        }
    }
}
