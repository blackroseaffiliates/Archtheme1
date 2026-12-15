import QtQuick
import QtQuick.Controls.Basic

Button {
    id: item
    property int number: 1
    property string character: "dot"
    property bool chomp: false
    property bool reduceMotion: false
    property int paletteIndex: (number - 1) % 4
    hoverEnabled: true
    implicitWidth: 22
    implicitHeight: 28
    padding: 0
    Accessible.name: "Workspace " + number + (character === "pac" ? ", active" : character === "ghost" ? ", has windows" : ", empty")
    onCharacterChanged: {
        chomp = character === "pac" && !reduceMotion;
        if (chomp) bite.restart();
    }
    Timer { id: bite; interval: 115; onTriggered: item.chomp = false }
    background: Rectangle {
        radius: 13
        color: item.visualFocus || item.hovered ? "#202020" : "transparent"
        border.width: item.visualFocus ? 1 : 0
        border.color: "#e7e7e7"
    }
    contentItem: Item {
        Rectangle {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 1
            width: 5
            height: 5
            radius: 2.5
            visible: item.character === "dot"
            color: "#a0bdbdbd"
        }
        GlassGlyph {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 1
            width: 17
            height: 17
            visible: item.character !== "dot"
            symbol: item.character === "dot" ? "" : item.character === "pac" ?
                (item.chomp ? "workspace-pac-bite" : "workspace-pac") :
                "workspace-ghost-" + item.paletteIndex
        }
    }
}
