import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "DesktopPalette.js" as Blue

Pane {
    id: card
    property var quotaRows: []
    property bool checking: false
    property bool checkingAntigravity: false
    property var antigravity: ({})
    property bool showGauges: false
    property color ink: "#f5f7fc"
    property color quiet: "#ccd3df"
    property color accent: Blue.highlight

    function resetText(value, timeOnly) {
        // Codex uses Unix seconds; Antigravity uses a timezone-qualified ISO timestamp.
        const isIso = typeof value === "string" && /^\d{4}-\d\d-\d\dT.*(?:Z|[+-]\d\d:\d\d)$/.test(value);
        const millis = Number.isFinite(value) && value > 0 ? value * 1000 : isIso ? Date.parse(value) : NaN;
        const date = new Date(millis);
        return Number.isFinite(date.getTime())
            ? "Resets " + (timeOnly ? Qt.formatTime(date, "HH:mm") : Qt.formatDateTime(date, "ddd d MMM, HH:mm t"))
            : "Reset time unavailable";
    }
    function displayedResets() {
        return Array.from({length: quotaRepeater.count}, (_, i) => quotaRepeater.itemAt(i).resetLabel);
    }

    padding: 10
    background: Rectangle { radius: 14; color: "#222222"; border.color: "#404040" }
    contentItem: ColumnLayout {
        spacing: 4
        Label { text: "AI Usage"; color: card.ink; font.bold: true }
        Repeater {
            id: quotaRepeater
            model: ["5-hour", "Weekly", "Antigravity"]
            delegate: ColumnLayout {
                id: group
                required property string modelData
                readonly property bool external: modelData === "Antigravity"
                readonly property var reading: external
                    ? (card.antigravity.state === "ready" ? card.antigravity : null)
                    : (card.quotaRows.find(row => row.label === modelData) ?? null)
                readonly property alias resetLabel: resetCaption.text
                readonly property real percent: reading?.left ?? -1
                Layout.fillWidth: true
                spacing: 3

                Label {
                    visible: group.modelData !== "Weekly"
                    text: group.external ? "ANTIGRAVITY" : "CODEX"
                    color: card.accent; font.pixelSize: 10; font.bold: true
                    Layout.topMargin: group.external ? 3 : 0
                }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: quotaLine.implicitHeight + 10
                    radius: 8
                    color: "#16ffffff"
                    RowLayout {
                        id: quotaLine
                        anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                        spacing: 7
                        Canvas {
                            visible: card.showGauges
                            Layout.preferredWidth: 14
                            Layout.preferredHeight: 14
                            readonly property real progress: group.percent
                            onProgressChanged: requestPaint()
                            onVisibleChanged: if (visible) requestPaint()
                            onPaint: {
                                const c = getContext("2d");
                                c.reset();
                                c.lineWidth = 1.6;
                                c.strokeStyle = "#606060";
                                c.beginPath(); c.arc(7, 7, 5, 0, Math.PI * 2); c.stroke();
                                if (progress > 0) {
                                    c.strokeStyle = card.accent;
                                    c.beginPath(); c.arc(7, 7, 5, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.min(100, progress) / 100); c.stroke();
                                }
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            spacing: 1
                            Label {
                                text: group.modelData === "5-hour" ? "5-hour limit" : "Weekly limit"
                                color: card.ink; font.pixelSize: 12
                            }
                            Label {
                                id: resetCaption
                                Layout.fillWidth: true
                                text: card.resetText(group.reading?.reset, group.modelData === "5-hour")
                                color: card.quiet; font.pixelSize: 11
                                elide: Text.ElideRight
                            }
                        }
                        Label {
                            text: group.percent >= 0 ? group.percent + "% left" :
                                ((group.external ? card.checkingAntigravity : card.checking) ? "Checking…" :
                                group.external && card.antigravity.state === "missing" ? "Not installed" : "Unavailable")
                            color: group.percent < 0 ? card.quiet : card.accent
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }
        }
        Item { Layout.fillHeight: true; Layout.minimumHeight: 0 }
    }
}
