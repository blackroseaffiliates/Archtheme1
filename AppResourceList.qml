import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

ColumnLayout {
    id: panel
    property var samples: []
    property var nameFor: key => key
    property int rowsOnScreen: 2
    property string expandedKey: ""
    property var pendingStop: null
    property string statusText: ""
    property bool stopping: false
    signal stopRequested(string key, int pid, double born)
    readonly property int shownProcesses: expandedKey
        ? (samples.find(app => app.key === expandedKey)?.processes?.length ?? 0) : 0
    spacing: 3

    function memory(bytes, approximate) {
        const mib = bytes / 1048576;
        return (approximate ? "~" : "") + (mib >= 1024 ? (mib / 1024).toFixed(1) + " GiB" : Math.round(mib) + " MiB");
    }
    function reset() {
        pendingStop = null;
        expandedKey = "";
        statusText = "";
    }
    function rebuild() {
        const next = [];
        const ranked = Array.from(samples).sort((a, b) => b.rss - a.rss || b.cpu - a.cpu || a.key.localeCompare(b.key));
        for (const app of ranked) {
            next.push({rowId: "app:" + app.key, appKey: app.key, child: false, label: panel.nameFor(app.key),
                ramText: panel.memory(app.rss, app.approximate), cpuText: Math.round(app.cpu) + "%",
                stoppable: false, pid: 0, born: 0});
            if (app.key === expandedKey) {
                for (const p of app.processes ?? []) {
                    next.push({rowId: "pid:" + p.pid + ":" + p.born, appKey: app.key, child: true,
                        label: p.role + " · " + p.pid, ramText: panel.memory(p.rss, p.approximate),
                        cpuText: Math.round(p.cpu) + "%", stoppable: p.stoppable, pid: p.pid, born: p.born});
                }
            }
        }
        const keys = new Set(next.map(row => row.rowId));
        for (let i = rows.count - 1; i >= 0; i--)
            if (!keys.has(rows.get(i).rowId)) rows.remove(i);
        next.forEach((row, i) => {
            let index = i;
            while (index < rows.count && rows.get(index).rowId !== row.rowId) index++;
            if (index === rows.count) rows.insert(i, row);
            else {
                if (index !== i) rows.move(index, i, 1);
                rows.set(i, row);
            }
        });
    }
    onSamplesChanged: rebuild()
    onExpandedKeyChanged: rebuild()
    Component.onCompleted: rebuild()
    ListModel { id: rows }

    component MonitorButton: Button {
        id: action
        padding: 5
        hoverEnabled: true
        font.pixelSize: 11
        contentItem: Text {
            text: action.text
            color: "#eeeeee"
            font: action.font
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: 7
            color: action.down ? "#525252" : action.hovered || action.visualFocus ? "#424242" : "#303030"
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 6
        Label {
            text: panel.statusText || "Top Apps"
            color: "#f5f7fc"; font.bold: true; Layout.fillWidth: true
            elide: Text.ElideRight
            HoverHandler { id: titleHover }
            ToolTip.visible: titleHover.hovered && panel.statusText !== ""
            ToolTip.text: panel.statusText
        }
        Label { text: "RAM ↓"; color: "#f5f7fc"; font.pixelSize: 11; Layout.preferredWidth: 58; horizontalAlignment: Text.AlignRight }
        Label { text: "CPU"; color: "#c5c5c5"; font.pixelSize: 11; Layout.preferredWidth: 34; horizontalAlignment: Text.AlignRight }
        Item { Layout.preferredWidth: 34 }
    }
    ListView {
        id: list
        visible: panel.pendingStop === null
        Layout.fillWidth: true
        Layout.preferredHeight: panel.rowsOnScreen * 27
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: rows
        reuseItems: true
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
        delegate: RowLayout {
            id: row
            required property string appKey
            required property bool child
            required property string label
            required property string ramText
            required property string cpuText
            required property bool stoppable
            required property int pid
            required property double born
            width: Math.max(0, list.width - 8)
            height: 27
            spacing: 6
            MonitorButton {
                visible: !row.child
                text: (panel.expandedKey === row.appKey ? "▾ " : "▸ ") + row.label
                Accessible.name: (panel.expandedKey === row.appKey ? "Collapse " : "Show processes for ") + row.label
                Layout.minimumWidth: 0
                Layout.fillWidth: true
                onClicked: {
                    panel.pendingStop = null;
                    panel.statusText = "";
                    panel.expandedKey = panel.expandedKey === row.appKey ? "" : row.appKey;
                }
                contentItem: Text {
                    text: parent.text
                    textFormat: Text.PlainText
                    color: "#f5f7fc"
                    font.pixelSize: 11; font.bold: true
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                }
            }
            Label {
                visible: row.child
                text: row.label
                textFormat: Text.PlainText
                leftPadding: 12
                elide: Text.ElideRight
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                color: "#e0e0e0"; font.pixelSize: 11
            }
            Label {
                text: row.ramText; color: "#f5f7fc"; font.pixelSize: 11
                horizontalAlignment: Text.AlignRight; Layout.preferredWidth: 58
            }
            Label {
                text: row.cpuText; color: "#bdbdbd"; font.pixelSize: 11
                horizontalAlignment: Text.AlignRight; Layout.preferredWidth: 34
            }
            Item {
                Layout.preferredWidth: 26; Layout.preferredHeight: 23
                MonitorButton {
                    anchors.fill: parent
                    visible: row.stoppable
                    enabled: !panel.stopping
                    text: "×"
                    Accessible.name: "Review stopping " + row.label
                    padding: 0
                    onClicked: panel.pendingStop = {key: row.appKey, pid: row.pid, born: row.born, label: row.label}
                }
            }
        }
        Label {
            anchors.centerIn: parent
            visible: list.count === 0
            text: "No open apps to show"
            color: "#c5c5c5"
            font.pixelSize: 11
        }
    }
    ColumnLayout {
        visible: panel.pendingStop !== null
        Layout.fillWidth: true
        Layout.preferredHeight: panel.rowsOnScreen * 27
        spacing: 2
        Label {
            text: "Stop " + (panel.pendingStop?.label ?? "") + "? Tabs or unsaved input may be lost."
            Layout.fillWidth: true; color: "#eeeeee"; textFormat: Text.PlainText; wrapMode: Text.WordWrap
            font.pixelSize: 10
        }
        RowLayout {
            Layout.alignment: Qt.AlignRight
            MonitorButton { text: "Cancel"; onClicked: panel.pendingStop = null }
            MonitorButton {
                text: "Stop renderer"
                enabled: !panel.stopping
                onClicked: {
                    const next = panel.pendingStop;
                    panel.pendingStop = null;
                    if (next) panel.stopRequested(next.key, next.pid, next.born);
                }
            }
        }
    }
}
