import QtQuick
import QtQuick.Controls.Basic
import "DesktopPalette.js" as Blue

Button {
    id: control
    property bool active: false
    hoverEnabled: true
    implicitWidth: 40
    implicitHeight: 28
    Accessible.role: Accessible.CheckBox
    Accessible.checked: active
    background: Rectangle {
        anchors.centerIn: parent
        width: 34
        height: 20
        radius: 10
        color: !control.enabled ? "#414141" :
               control.active ? (control.hovered ? Blue.activeHover : Blue.activeToggle) : "#3e3e3e"
        border.width: 1
        border.color: control.visualFocus ? "#f5f7fc" : "#35ffffff"
        Rectangle {
            width: 15
            height: 15
            radius: 7.5
            x: control.active ? parent.width - width - 2.5 : 2.5
            anchors.verticalCenter: parent.verticalCenter
            color: control.enabled ? "#f6f8fc" : "#8390a1"
        }
    }
    contentItem: Item {}
}
