import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "NoticeLogic.js" as Logic

PanelWindow {
    id: banner
    property bool solidSurfaces: false
    property var records: []
    signal showHistory()
    anchors { top: true; right: true }
    margins { top: 44; right: 12 }
    implicitWidth: Math.min(350, (screen?.width ?? 374) - 24)
    implicitHeight: rows.implicitHeight
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "rose-notice-banners"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    visible: records.length > 0
    color: "transparent"

    function present(n) {
        const now = Date.now();
        records = Logic.upsert(records, {
            id: n.id, summary: String(n.summary || n.appName || "Notification"),
            body: String(n.body || ""), app: String(n.appName || "Notification"), desktopEntry: String(n.desktopEntry || ""), until: now + 6000
        }, now);
    }
    function hide(id) { records = records.filter(record => record.id !== id); }
    Timer {
        interval: 250; repeat: true; running: banner.visible
        onTriggered: {
            const active = Logic.prune(banner.records, Date.now());
            if (active.length !== banner.records.length) banner.records = active;
        }
    }

    ColumnLayout {
        id: rows
        anchors { left: parent.left; right: parent.right; top: parent.top }
        spacing: 5
        Repeater {
            model: banner.records
            delegate: Item {
                id: toast
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: 78
                GlassSurface {
                    anchors.fill: parent
                    radius: 14; rimVisible: false; solidSurface: banner.solidSurfaces
                    upperTone: "#202020"; lowerTone: "#0d0d0d"; topOpacity: 0.94; bottomOpacity: 0.96
                }
                RowLayout {
                    anchors { fill: parent; margins: 7 }
                    spacing: 2
                    NoticeAppIcon {
                        senderName: toast.modelData.app
                        desktopEntry: toast.modelData.desktopEntry
                    }
                    Button {
                        id: toHistory
                        Layout.fillWidth: true; Layout.fillHeight: true
                        leftPadding: 6; rightPadding: 2
                        hoverEnabled: true
                        Accessible.name: toast.modelData.summary + ", open Notification Center"
                        background: Rectangle {
                            radius: 7; color: toHistory.hovered ? "#11ffffff" : "transparent"
                        }
                        contentItem: ColumnLayout {
                            spacing: 1
                            Label { Layout.fillWidth: true; text: toast.modelData.app; textFormat: Text.PlainText; elide: Text.ElideRight; font.pixelSize: 10; color: "#c9c9c9" }
                            Label { Layout.fillWidth: true; text: toast.modelData.summary; textFormat: Text.PlainText; elide: Text.ElideRight; font.bold: true; color: "#f5f7fc" }
                            Label { Layout.fillWidth: true; visible: text !== ""; text: toast.modelData.body; textFormat: Text.PlainText; elide: Text.ElideRight; font.pixelSize: 11; color: "#dedede" }
                        }
                        onClicked: { banner.hide(toast.modelData.id); banner.showHistory(); }
                    }
                    Button {
                        id: hideToast
                        Layout.alignment: Qt.AlignTop
                        Layout.preferredWidth: 24; Layout.preferredHeight: 24
                        padding: 0; hoverEnabled: true
                        Accessible.name: "Hide banner without clearing notification"
                        contentItem: Text { text: "×"; color: "#dfdfdf"; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                        background: Rectangle { radius: 7; color: hideToast.hovered ? "#26ffffff" : "#10ffffff" }
                        onClicked: banner.hide(toast.modelData.id)
                    }
                }
            }
        }
    }
}
