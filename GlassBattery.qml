import QtQuick

Item {
    id: meter
    property int charge: -1
    property bool charging: false
    implicitWidth: 23
    implicitHeight: 16
    Rectangle {
        id: body
        x: 1
        width: 18
        height: 10
        anchors.verticalCenter: parent.verticalCenter
        radius: 3
        color: "transparent"
        border.width: 1
        border.color: "#f5f7fc"
        Rectangle {
            anchors { left: parent.left; leftMargin: 2; verticalCenter: parent.verticalCenter }
            width: Math.round(14 * Math.min(100, Math.max(0, meter.charge)) / 100)
            height: 6
            radius: 1.5
            color: meter.charging ? "#97edb0" : meter.charge <= 15 ? "#ffa1a1" : "#f5f7fc"
            visible: meter.charge >= 0
        }
    }
    Rectangle {
        x: body.x + body.width + 1
        width: 2
        height: 4
        radius: 1
        anchors.verticalCenter: parent.verticalCenter
        color: "#d5e0ed"
    }
}
