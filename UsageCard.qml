import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

Pane {
    id: card
    property var quotaRows: []
    property bool checking: false
    property bool checkingAntigravity: false
    property var antigravity: ({})
    property bool showGauges: false
    property color ink: "#f5f7fc"
    property color quiet: "#ccd3df"
    property color accent: "#8fc7ff"
    padding: 10
    background: Rectangle { radius: 14; color: "#10ffffff"; border.color: "#1cffffff" }
    contentItem: ColumnLayout {
        spacing: 5
        Label { text: "AI Usage"; color: card.ink; font.bold: true }
        Label {
            text: "CODEX"; color: card.accent; font.pixelSize: 10; font.bold: true
        }
        Repeater {
            model: 3
            delegate: Rectangle {
        id: line
        required property int index
        readonly property var reading: index < 2 ? card.quotaRows[index] : null
        readonly property string label: (index === 2 ? "Antigravity weekly" : (reading?.label ?? (index === 0 ? "5-hour limit" : "Weekly limit")))
        readonly property string value: index === 2
            ? (card.antigravity.state === "ready" ? card.antigravity.left + "% left" :
               (card.checkingAntigravity ? "Checking…" : card.antigravity.state === "missing" ? "CLI not installed" : "Unavailable"))
            : (reading ? reading.left + "% left" : card.checking ? "Checking…" : "Unavailable")
        readonly property real percent: index === 2 ? (card.antigravity.left ?? -1) : (reading?.left ?? -1)
        Layout.fillWidth: true
        implicitHeight: 24
        color: "#16ffffff"
        radius: 7
        RowLayout {
            anchors { fill: parent; leftMargin: 7; rightMargin: 7 }
            spacing: 6
            Canvas {
                visible: card.showGauges
                Layout.preferredWidth: 14
                Layout.preferredHeight: 14
                readonly property real progress: line.percent
                onProgressChanged: requestPaint()
                onVisibleChanged: if (visible) requestPaint()
                onPaint: {
                    const c = getContext("2d");
                    c.reset();
                    c.lineWidth = 1.6;
                    c.strokeStyle = "#526174";
                    c.beginPath(); c.arc(7, 7, 5, 0, Math.PI * 2); c.stroke();
                    if (progress >= 0) {
                        c.strokeStyle = card.accent;
                        c.beginPath(); c.arc(7, 7, 5, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.min(100, progress) / 100); c.stroke();
                    }
                }
            }
            Label {
                text: line.label; Layout.fillWidth: true; Layout.minimumWidth: 0
                color: card.ink; elide: Text.ElideRight; font.pixelSize: 12
            }
            Label { text: line.value; color: line.percent < 0 ? card.quiet : card.accent; font.pixelSize: 11 }
        }
            }
        }
        Item { Layout.fillHeight: true; Layout.minimumHeight: 0 }
    }
}
