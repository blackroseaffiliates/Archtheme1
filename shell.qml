import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Services.Notifications
import Quickshell.Services.UPower
import Quickshell.Wayland

PanelWindow {
    id: bar
    property color ink: "#f5f7fc"
    property color quiet: "#ccd3df"
    property color accent: "#8fc7ff"
    property string face: "Adwaita Sans"
    property string batteryText: "Battery"
    property bool powerReady: false
    property string wifiError: ""
    readonly property var workspaceNumbers: {
        const ids = [1, 2, 3];
        for (const workspace of Hyprland.workspaces.values) {
            if (Number.isInteger(workspace.id) && workspace.id > 3 && !ids.includes(workspace.id))
                ids.push(workspace.id);
        }
        const active = Hyprland.focusedWorkspace?.id;
        if (Number.isInteger(active) && active > 3 && !ids.includes(active)) ids.push(active);
        return ids.sort((a,b) => a-b);
    }
    function workspaceCharacter(number) {
        if (Hyprland.focusedWorkspace?.id === number) return "pac";
        const workspace = Array.from(Hyprland.workspaces.values).find(w => w.id === number);
        return workspace && workspace.toplevels.values.length > 0 ? "ghost" : "dot";
    }
    readonly property var wifiDevice: Array.from(Networking.devices.values).find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var visibleNetworks: wifiDevice ? Array.from(wifiDevice.networks.values)
        .filter(n => n.name.length).sort((a,b) => Number(b.connected)-Number(a.connected) || b.signalStrength-a.signalStrength).slice(0,24) : []
    function trimName(name) { return name.length > 26 ? name.slice(0,25) + "…" : name; }
    readonly property int dropdownTop: height + 1
    property var pendingPane: null
    property var activeMenu: null
    property bool keyboardPinned: false
    function openPane(target, pin) {
        if (!target) return;
        activeMenu = target;
        keyboardPinned = pin === true;
        for (const pane of [wireless, battery, dateDrawer, popup, powerMenu, appLauncher])
            if (pane !== target) pane.visible = false;
        target.visible = true;
    }
    function triggerHover(target, entered) {
        if (!target) return;
        if (entered) {
            if (target === activeMenu) keyboardPinned = false;
            if (!target.visible) { pendingPane = target; openDelay.restart(); }
        } else if (pendingPane === target) {
            openDelay.stop();
            pendingPane = null;
        }
    }
    function keyboardMenu(target, source) {
        if (source.hovered) return;
        if (target.visible) target.visible = false;
        else openPane(target, true);
    }
    Timer {
        id: openDelay
        interval: 115
        onTriggered: {
            const pane = bar.pendingPane;
            bar.pendingPane = null;
            if (pane && pane.triggerHovered) bar.openPane(pane, false);
        }
    }
    Timer {
        id: closeDelay
        interval: 230
        running: !!bar.activeMenu && bar.activeMenu.visible && !bar.keyboardPinned &&
            !bar.activeMenu.triggerHovered && !bar.activeMenu.pointerInside
        onTriggered: {
            const pane = bar.activeMenu;
            if (pane && !pane.triggerHovered && !pane.pointerInside) pane.visible = false;
        }
    }
    Binding { target: bar.wifiDevice; property: "scannerEnabled"; value: true; when: bar.wifiDevice !== null && wireless.visible && Networking.wifiEnabled }
    NotificationServer {
        id: notices
        keepOnReload: true
        persistenceSupported: true
        onNotification: n => {
            const current = Array.from(trackedNotifications.values);
            if (current.length >= 50) current[0].expire();
            n.tracked = !n.transient;
        }
    }
    Process {
        id: powerCheck
        command: ["/usr/bin/busctl", "--system", "--timeout=4s", "get-property",
            "org.freedesktop.UPower.PowerProfiles", "/org/freedesktop/UPower/PowerProfiles",
            "org.freedesktop.UPower.PowerProfiles", "ActiveProfile"]
        stdout: StdioCollector {}
        onExited: (code, state) => { bar.powerReady = code === 0; }
    }
    property var codexRows: []
    anchors { top: true; left: true; right: true }
    implicitHeight: 38
    color: "transparent"
    Rectangle {
        anchors { fill: parent; leftMargin: 6; rightMargin: 6; topMargin: 2; bottomMargin: 2 }
        z: -1
        radius: 15
        border.color: "#397d8698"
        gradient: Gradient {
            GradientStop { position: 0; color: "#d4171920" }
            GradientStop { position: 1; color: "#dc0d0e14" }
        }
        Rectangle {
            anchors { top: parent.top; left: parent.left; right: parent.right; topMargin: 2; leftMargin: 18; rightMargin: 18 }
            height: 1
            color: "#14ffffff"
        }
    }
    WlrLayershell.namespace: "rose-panel-preview"

    SystemClock { id: clock; precision: SystemClock.Minutes }
    Process {
        id: metrics
        command: ["/usr/bin/python3", Quickshell.shellDir + "/usage.py", "status"]
        stdout: StdioCollector { onStreamFinished: bar.batteryText = text.trim().split("  ·  ")[1] || "Battery" }
        Component.onCompleted: running = true
    }
    Timer { interval: 60000; running: true; repeat: true; onTriggered: metrics.running = true }
    Process {
        id: limits
        command: ["/usr/bin/python3", Quickshell.shellDir + "/usage.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { bar.codexRows = JSON.parse(text) }
                catch (error) { bar.codexRows = [] }
            }
        }
    }

    component Chip: Button {
        id: chip
        property bool selected: false
        implicitHeight: 28
        padding: 8
        hoverEnabled: true
        font.family: bar.face
        contentItem: Text {
            text: chip.text
            color: chip.selected ? bar.accent : bar.ink
            font.family: bar.face
            font.pixelSize: 12
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            color: chip.selected ? "#4747658e" : (chip.hovered || chip.visualFocus ? "#30ffffff" : "transparent")
            border.width: chip.visualFocus || chip.selected ? 1 : 0
            border.color: chip.visualFocus ? bar.accent : "#526281a8"
            radius: height / 2
        }
    }

    Row {
        anchors { left: parent.left; leftMargin: 9; verticalCenter: parent.verticalCenter }
        spacing: 2
        Button {
            id: archTrigger
            width: 32; height: 28; padding: 5
            hoverEnabled: true
            Accessible.name: "Open applications menu"
            background: Rectangle { radius: 14; color: archTrigger.hovered || appLauncher.visible ? "#30ffffff" : "transparent" }
            contentItem: Image {
                source: "file:///usr/share/pixmaps/archlinux-logo.svg"
                fillMode: Image.PreserveAspectFit
                sourceSize.width: 24
                sourceSize.height: 24
            }
            onClicked: {
                if (appLauncher.visible) appLauncher.visible = false;
                else bar.openPane(appLauncher, true);
            }
        }
        Repeater {
            id: pacSlots
            model: bar.workspaceNumbers
            PacWorkspace {
                required property int modelData
                number: modelData
                character: bar.workspaceCharacter(modelData)
                onClicked: Hyprland.dispatch(Hyprland.usingLua
                    ? "hl.dsp.focus({ workspace = " + modelData + " })"
                    : "workspace " + modelData)
            }
        }
    }

    GlassStatusChip {
        id: dateTrigger
        anchors.centerIn: parent
        glyph: notices.trackedNotifications.values.length ? "bell" : "calendar"
        hint: "Calendar and notifications"
        text: Qt.formatDateTime(clock.date, bar.width >= 700 ? "ddd d MMM  ·  HH:mm" : "HH:mm") +
            (notices.trackedNotifications.values.length ? "  •" : "")
        Accessible.name: "Open calendar and notifications"
        selected: dateDrawer.visible
        onHoveredChanged: bar.triggerHover(dateDrawer, hovered)
        onClicked: bar.keyboardMenu(dateDrawer, dateTrigger)
        Keys.onEscapePressed: dateDrawer.visible = false
    }

    Row {
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        spacing: 4
        GlassStatusChip {
            id: wifiTrigger
            glyph: Networking.wifiEnabled ? "wifi" : "wifi-off"
            hint: Networking.wifiEnabled ? "Wi-Fi settings" : "Wi-Fi is off"
            selected: wireless.visible
            onHoveredChanged: bar.triggerHover(wireless, hovered)
            onClicked: bar.keyboardMenu(wireless, wifiTrigger)
            Keys.onEscapePressed: wireless.visible = false
        }
        GlassStatusChip {
            id: batteryTrigger
            glyph: "battery"
            hint: bar.batteryText + " · Power profiles"
            charge: parseInt(bar.batteryText.match(/[0-9]+/)?.[0] ?? "-1", 10)
            charging: bar.batteryText.startsWith("Charging")
            text: charge < 0 ? "" : String(charge) + "%"
            selected: battery.visible
            onHoveredChanged: bar.triggerHover(battery, hovered)
            onClicked: bar.keyboardMenu(battery, batteryTrigger)
            Keys.onEscapePressed: battery.visible = false
        }
        Chip {
            id: usage
            text: "AI Usage"
            selected: popup.visible
            onHoveredChanged: bar.triggerHover(popup, hovered)
            onClicked: bar.keyboardMenu(popup, usage)
            Keys.onEscapePressed: popup.visible = false
        }
        GlassStatusChip {
            id: powerTrigger
            glyph: "power"
            hint: "Power menu"
            selected: powerMenu.visible
            onClicked: {
                if (powerMenu.visible) powerMenu.visible = false;
                else bar.openPane(powerMenu, true);
            }
            Keys.onEscapePressed: powerMenu.visible = false
        }
    }

    PanelWindow {
        id: popup
        anchors { top: true; right: true }
        margins { top: bar.dropdownTop; right: 8 }
        exclusionMode: ExclusionMode.Ignore
        readonly property bool triggerHovered: usage.hovered
        readonly property bool pointerInside: usageHover.hovered
        Item {
            anchors.fill: parent
            z: 10
            HoverHandler { id: usageHover; blocking: false }
        }
        WlrLayershell.namespace: "rose-usage-preview"
        implicitWidth: 322
        implicitHeight: body.implicitHeight + 28
        color: "transparent"
        visible: false
        onVisibleChanged: if (visible && !limits.running) limits.running = true
        Rectangle {
            anchors.fill: parent
            z: -1
            radius: 20
            border.color: "#437c8597"
            color: "#dd161820"
        }

        ColumnLayout {
            id: body
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
            spacing: 7
            RowLayout {
                Layout.fillWidth: true
                Label { Layout.fillWidth: true; text: "AI Usage"; color: bar.ink; font.bold: true; font.pixelSize: 16 }
            }
            Label { text: "CODEX"; color: bar.accent; font.pixelSize: 11; font.bold: true }
            Label {
                visible: limits.running || !bar.codexRows.length
                text: limits.running ? "Checking…" : "Live limits unavailable"
                color: bar.quiet
            }
            Repeater {
                model: bar.codexRows
                Label {
                    required property var modelData
                    text: modelData.label + "  ·  " + modelData.left + "% left" +
                          (modelData.reset ? "  ·  " + Qt.formatDateTime(new Date(modelData.reset * 1000), "ddd HH:mm") : "")
                    color: bar.ink
                    font.pixelSize: 12
                }
            }
            Chip {
                text: "Open Codex usage"
                onClicked: Qt.openUrlExternally("https://chatgpt.com/codex/settings/usage")
            }
            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: "#49434e" }
            Chip {
                text: "Claude  ↗  Usage settings"
                onClicked: Qt.openUrlExternally("https://claude.ai/settings/usage")
            }
            Chip {
                text: "Antigravity  ↗  Quota guide"
                onClicked: Qt.openUrlExternally("https://antigravity.google/docs/cli/commands/usage/")
            }
        }
    }


    component Drawer: PanelWindow {
        id: drawer
        property bool centered: false
        property bool leftAligned: false
        property int rightOffset: 8
        property bool opened: visible
        anchors { top: true; left: centered || leftAligned; right: !centered && !leftAligned }
        margins { top: bar.dropdownTop; left: centered ? Math.max(8, Math.round((bar.width - width) / 2)) : (leftAligned ? 8 : 0); right: centered || leftAligned ? 0 : rightOffset }
        exclusionMode: ExclusionMode.Ignore
        property bool triggerHovered: false
        readonly property bool pointerInside: drawerHover.hovered
        Item {
            anchors.fill: parent
            z: 10
            HoverHandler { id: drawerHover; blocking: false }
        }
        WlrLayershell.namespace: "rose-controls"
        implicitWidth: 330
        color: "transparent"
        visible: false
        Rectangle {
            anchors.fill: parent
            z: -1
            radius: 20
            border.color: "#437c8597"
            gradient: Gradient {
                GradientStop { position: 0; color: "#dc1e2028" }
                GradientStop { position: 1; color: "#e113141b" }
            }
            Rectangle {
                anchors { top: parent.top; left: parent.left; right: parent.right; topMargin: 2; leftMargin: 19; rightMargin: 19 }
                height: 1
                color: "#14ffffff"
            }
        }
    }

    Drawer {
        id: wireless
        triggerHovered: wifiTrigger.hovered
        rightOffset: 82
        implicitHeight: wifiBody.implicitHeight + 24
        onVisibleChanged: { if (visible) bar.wifiError = ""; else confirmOff.visible = false; }
        ColumnLayout {
            id: wifiBody
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
            spacing: 5
            RowLayout {
                Layout.fillWidth: true
                Label { text: "Wi-Fi"; color: bar.ink; font.family: bar.face; font.pixelSize: 17; font.weight: Font.DemiBold; Layout.fillWidth: true }
                GlassToggle {
                    active: Networking.wifiEnabled
                    Accessible.name: "Wi-Fi"
                    enabled: Networking.wifiHardwareEnabled && bar.wifiDevice !== null
                    onClicked: {
                        if (Networking.wifiEnabled) confirmOff.visible = !confirmOff.visible;
                        else Networking.wifiEnabled = true;
                    }
                }
            }
            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: "#24c7d0e0" }
            RowLayout {
                id: confirmOff
                visible: false
                Chip { text: "Disconnect Wi-Fi"; onClicked: { Networking.wifiEnabled = false; confirmOff.visible = false; } }
                Chip { text: "Cancel"; onClicked: confirmOff.visible = false }
            }
            Label {
                visible: bar.wifiDevice === null || !Networking.wifiHardwareEnabled || !Networking.wifiEnabled
                text: bar.wifiDevice === null ? "No Wi-Fi adapter found" : (!Networking.wifiHardwareEnabled ? "Wi-Fi is blocked by hardware" : "Wi-Fi is off")
                color: bar.quiet
            }
            Label {
                visible: Networking.wifiEnabled && accessPoints.count > 0
                text: "NETWORKS"; color: bar.quiet; font.family: bar.face; font.pixelSize: 10; font.weight: Font.DemiBold
                Layout.topMargin: 4; Layout.leftMargin: 5
            }
            ListView {
                id: accessPoints
                Layout.fillWidth: true
                Layout.preferredHeight: visible ? Math.min(208, count * 36 + (bar.visibleNetworks.some(n => n.connected) ? 9 : 0)) : 0
                visible: Networking.wifiEnabled && count > 0
                clip: true
                spacing: 2
                model: bar.visibleNetworks
                ScrollBar.vertical: ScrollBar {}
                delegate: GlassMenuRow {
                    required property var modelData
                    width: ListView.view.width - 7
                    height: modelData.connected ? 43 : 34
                    glyph: "wifi"
                    marked: modelData.connected
                    tile: marked
                    detail: modelData.connected ? "Connected" : (modelData.known ? "Saved" : "")
                    text: modelData.name
                    onClicked: {
                        bar.wifiError = "";
                        if (modelData.connected) return;
                        if (modelData.known || modelData.security === WifiSecurityType.Open) modelData.connect();
                        else Quickshell.execDetached(["/usr/bin/kitty", "--title", "Wi-Fi setup", "/usr/bin/nmtui", "connect"]);
                    }
                    Connections {
                        target: modelData
                        function onConnectionFailed(reason) { bar.wifiError = "Could not connect. Open Network Manager to check the connection."; }
                    }
                }
            }
            Label {
                visible: Networking.wifiEnabled && bar.wifiDevice !== null && accessPoints.count === 0
                text: "Looking for networks…"; color: bar.quiet
            }
            Label {
                visible: bar.wifiError !== ""
                text: bar.wifiError; color: bar.accent
                Layout.fillWidth: true; wrapMode: Text.WordWrap
            }
            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: "#24c7d0e0" }
            GlassMenuRow {
                Layout.fillWidth: true
                text: "Network Settings…"
                disclosure: true
                onClicked: Quickshell.execDetached(["/usr/bin/kitty", "--title", "Wi-Fi setup", "/usr/bin/nmtui", "connect"])
            }
        }
    }

    Drawer {
        id: battery
        triggerHovered: batteryTrigger.hovered
        rightOffset: 8
        implicitWidth: 300
        implicitHeight: powerBody.implicitHeight + 24
        onVisibleChanged: if (visible && !powerCheck.running) powerCheck.running = true
        ColumnLayout {
            id: powerBody
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
            spacing: 5
            RowLayout {
                Layout.fillWidth: true
                Label { text: "Battery"; color: bar.ink; font.family: bar.face; font.pixelSize: 17; font.weight: Font.DemiBold; Layout.fillWidth: true }
                Label { text: bar.batteryText.replace(/^Battery /, ""); color: bar.quiet; font.family: bar.face; font.pixelSize: 13 }
            }
            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: "#24c7d0e0" }
            Label {
                text: "ENERGY MODE"; color: bar.quiet; font.family: bar.face; font.pixelSize: 10; font.weight: Font.DemiBold
                Layout.topMargin: 4; Layout.leftMargin: 5
            }
            Label {
                visible: !bar.powerReady
                text: powerCheck.running ? "Checking available profiles…" : "Power-profile service unavailable"
                color: bar.quiet
            }
            Repeater {
                model: [
                    { label: "Battery saver", profile: PowerProfile.PowerSaver },
                    { label: "Balanced", profile: PowerProfile.Balanced },
                    { label: "Performance", profile: PowerProfile.Performance }
                ]
                GlassMenuRow {
                    required property var modelData
                    Layout.fillWidth: true
                    glyph: modelData.profile === PowerProfile.PowerSaver ? "leaf" :
                        (modelData.profile === PowerProfile.Performance ? "bolt" : "balance")
                    enabled: bar.powerReady && (modelData.profile !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile)
                    marked: bar.powerReady && PowerProfiles.profile === modelData.profile
                    tile: marked
                    text: modelData.label
                    detail: bar.powerReady && !enabled ? "Not supported on this laptop" : ""
                    onClicked: PowerProfiles.profile = modelData.profile
                }
            }
        }
    }

    Drawer {
        id: dateDrawer
        triggerHovered: dateTrigger.hovered
        centered: true
        implicitWidth: Math.min(370, Math.max(260, bar.width - 20))
        implicitHeight: dateBody.implicitHeight + 24
        onVisibleChanged: if (visible) monthView.month = new Date(clock.date.getFullYear(), clock.date.getMonth(), 1)
        ColumnLayout {
            id: dateBody
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
            spacing: 6
            RowLayout {
                Layout.fillWidth: true
                Label { text: Qt.formatDate(clock.date, "dddd, d MMMM"); color: bar.ink; font.family: bar.face; font.pixelSize: 17; font.weight: Font.DemiBold; Layout.fillWidth: true }
            }
            Pane {
                Layout.fillWidth: true
                padding: 9
                background: Rectangle { radius: 14; color: "#10ffffff"; border.color: "#1cffffff" }
                contentItem: ColumnLayout {
                    spacing: 3
                    RowLayout {
                        Layout.fillWidth: true
                        Chip { text: "‹"; Accessible.name: "Previous month"; onClicked: monthView.shift(-1) }
                        Label {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: Qt.formatDate(monthView.month, "MMMM yyyy")
                            color: bar.ink
                        }
                        Chip { text: "›"; Accessible.name: "Next month"; onClicked: monthView.shift(1) }
                    }
                    GridLayout {
                        id: monthView
                        property date month: new Date(clock.date.getFullYear(), clock.date.getMonth(), 1)
                        readonly property int leading: (month.getDay() + 6) % 7
                        readonly property int days: new Date(month.getFullYear(), month.getMonth() + 1, 0).getDate()
                        function shift(delta) { month = new Date(month.getFullYear(), month.getMonth() + delta, 1); }
                        Layout.fillWidth: true
                        columns: 7
                        columnSpacing: 2
                        rowSpacing: 1
                        Repeater {
                            model: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
                            Label {
                                required property string modelData
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: modelData; color: bar.quiet; font.pixelSize: 11
                            }
                        }
                        Repeater {
                            model: 42
                            Rectangle {
                                required property int index
                                readonly property int day: index - monthView.leading + 1
                                readonly property bool today: day === clock.date.getDate() &&
                                    monthView.month.getMonth() === clock.date.getMonth() &&
                                    monthView.month.getFullYear() === clock.date.getFullYear()
                                Layout.fillWidth: true
                                implicitHeight: 22
                                radius: 9
                                color: today ? bar.accent : "transparent"
                                Label {
                                    anchors.centerIn: parent
                                    text: parent.day >= 1 && parent.day <= monthView.days ? String(parent.day) : ""
                                    color: parent.today ? "#22232a" : bar.ink
                                }
                            }
                        }
                    }
                }
            }
            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: "#24c7d0e0"; Layout.topMargin: 4 }
            RowLayout {
                Layout.fillWidth: true
                GlassGlyph { symbol: "bell"; Layout.preferredWidth: 17; Layout.preferredHeight: 17 }
                Label { text: "Notifications"; color: bar.ink; font.family: bar.face; font.pixelSize: 15; font.weight: Font.DemiBold; Layout.fillWidth: true }
                Chip {
                    visible: noticeList.count > 0
                    text: "Clear all"
                    onClicked: Array.from(notices.trackedNotifications.values).forEach(n => n.dismiss())
                }
            }
            GlassMenuRow {
                visible: noticeList.count === 0
                Layout.fillWidth: true
                tile: true
                enabled: false
                text: "No notifications"
            }
            ListView {
                id: noticeList
                Layout.fillWidth: true
                Layout.preferredHeight: count ? Math.min(180, count * 57) : 0
                visible: count > 0
                clip: true
                spacing: 3
                model: notices.trackedNotifications
                ScrollBar.vertical: ScrollBar {}
                delegate: RowLayout {
                    required property var modelData
                    width: ListView.view.width - 8
                    height: 54
                    ColumnLayout {
                        Layout.fillWidth: true; Layout.minimumWidth: 0; spacing: 2
                        Label {
                            Layout.fillWidth: true
                            text: modelData.summary || modelData.appName
                            textFormat: Text.PlainText; elide: Text.ElideRight
                            color: bar.ink; font.bold: true
                        }
                        Label {
                            Layout.fillWidth: true
                            text: modelData.body
                            textFormat: Text.PlainText; wrapMode: Text.Wrap
                            maximumLineCount: 2; elide: Text.ElideRight
                            color: bar.quiet; font.pixelSize: 11
                        }
                    }
                    Chip { text: "×"; Accessible.name: "Dismiss notification"; onClicked: modelData.dismiss() }
                }
            }
        }
    }


    Drawer {
        id: appLauncher
        anchors { top: false; right: false; bottom: false; left: false }
        margins { top: 0; right: 0; bottom: 0; left: 0 }
        implicitWidth: Math.min(350, bar.width - 16)
        implicitHeight: launcherBody.implicitHeight + 24
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        readonly property var matches: {
            const query = appSearch.text.trim().toLocaleLowerCase();
            return Array.from(DesktopEntries.applications.values)
                .filter(entry => entry.name && entry.command.length && (entry.name + " " + entry.genericName).toLocaleLowerCase().includes(query))
                .sort((a,b) => a.name.localeCompare(b.name));
        }
        function launch(entry) {
            if (!entry) return;
            visible = false;
            if (entry.runInTerminal)
                Quickshell.execDetached({command: ["/usr/bin/kitty", ...entry.command], workingDirectory: entry.workingDirectory});
            else entry.execute();
        }
        onVisibleChanged: if (visible) {
            appSearch.text = "";
            Qt.callLater(() => { if (visible) appSearch.forceActiveFocus(); });
        }
        ColumnLayout {
            id: launcherBody
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
            spacing: 7
            RowLayout {
                Layout.fillWidth: true
                Image { source: "file:///usr/share/pixmaps/archlinux-logo.svg"; Layout.preferredWidth: 19; Layout.preferredHeight: 19; fillMode: Image.PreserveAspectFit }
                Label { text: "Applications"; color: bar.ink; font.family: bar.face; font.pixelSize: 17; font.weight: Font.DemiBold; Layout.fillWidth: true }
            }
            TextField {
                id: appSearch
                Layout.fillWidth: true
                placeholderText: "Search applications"
                placeholderTextColor: bar.quiet
                color: bar.ink
                selectionColor: "#315d92"
                font.family: bar.face
                Accessible.name: "Search applications"
                background: Rectangle { radius: 9; color: "#20000000"; border.width: 1; border.color: appSearch.activeFocus ? "#7193c1" : "#4154677c" }
                onTextChanged: appList.currentIndex = 0
                onAccepted: appLauncher.launch(appLauncher.matches[appList.currentIndex])
                Keys.onEscapePressed: appLauncher.visible = false
                Keys.onDownPressed: { if (appList.count) appList.currentIndex = Math.min(appList.count - 1, appList.currentIndex + 1); }
                Keys.onUpPressed: { if (appList.count) appList.currentIndex = Math.max(0, appList.currentIndex - 1); }
            }
            Label { visible: appList.count === 0; text: "No matching applications"; color: bar.quiet }
            ListView {
                id: appList
                Layout.fillWidth: true
                Layout.preferredHeight: count > 0 ? Math.min(288, count * 36) : 0
                model: appLauncher.matches
                currentIndex: 0
                clip: true
                ScrollBar.vertical: ScrollBar {}
                delegate: Button {
                    id: appRow
                    required property var modelData
                    required property int index
                    width: ListView.view.width - 8
                    height: 36
                    hoverEnabled: true
                    Accessible.name: modelData.name
                    background: Rectangle {
                        radius: 8
                        color: appRow.index === appList.currentIndex || appRow.hovered ? "#2b789bd3" : "transparent"
                    }
                    contentItem: RowLayout {
                        spacing: 9
                        Image {
                            source: appRow.modelData.icon ? Quickshell.iconPath(appRow.modelData.icon, true) : ""
                            Layout.preferredWidth: 19; Layout.preferredHeight: 19
                            sourceSize.width: 19; sourceSize.height: 19
                            fillMode: Image.PreserveAspectFit
                        }
                        Text {
                            Layout.fillWidth: true
                            text: appRow.modelData.name; textFormat: Text.PlainText
                            color: bar.ink; font.family: bar.face; font.pixelSize: 13
                            elide: Text.ElideRight
                        }
                    }
                    onClicked: appLauncher.launch(modelData)
                }
            }
        }
    }

    Drawer {
        id: powerMenu
        anchors { top: false; right: false; bottom: false; left: false }
        margins { top: 0; right: 0; bottom: 0; left: 0 }
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        implicitWidth: 288
        implicitHeight: powerMenuBody.implicitHeight + 24
        property string requested: ""
        property string actionError: ""
        function request(action) {
            if (["logout", "restart", "shutdown"].includes(action)) { requested = action; actionError = ""; }
        }
        function confirm() {
            const action = requested;
            requested = "";
            if (!visible || powerCommand.running) return;
            if (action === "logout") {
                powerCommand.command = ["/usr/bin/hyprctl", "eval", "hl.dispatch(hl.dsp.exit())"];
            } else if (action === "restart" || action === "shutdown") {
                powerCommand.command = ["/usr/bin/systemctl", "--check-inhibitors=yes", "--no-ask-password",
                    action === "restart" ? "reboot" : "poweroff"];
            } else return;
            powerCommand.running = true;
        }
        onVisibleChanged: {
            requested = "";
            actionError = "";
            if (visible) Qt.callLater(() => { if (visible) powerMenuBody.forceActiveFocus(); });
        }
        ColumnLayout {
            id: powerMenuBody
            Keys.onEscapePressed: powerMenu.visible = false
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
            spacing: 5
            Label { text: "Power"; color: bar.ink; font.family: bar.face; font.pixelSize: 17; font.weight: Font.DemiBold; Layout.fillWidth: true }
            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: "#24c7d0e0" }
            GlassMenuRow { visible: !powerMenu.requested; Layout.fillWidth: true; glyph: "logout"; text: "Log Out…"; onClicked: powerMenu.request("logout") }
            GlassMenuRow { visible: !powerMenu.requested; Layout.fillWidth: true; glyph: "restart"; text: "Restart…"; onClicked: powerMenu.request("restart") }
            GlassMenuRow { visible: !powerMenu.requested; Layout.fillWidth: true; glyph: "power"; text: "Shut Down…"; onClicked: powerMenu.request("shutdown") }
            Label {
                visible: !!powerMenu.requested
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: "Save your work first. This will end your current session."
                color: bar.quiet
            }
            RowLayout {
                visible: !!powerMenu.requested
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                Chip { text: "Cancel"; onClicked: powerMenu.requested = "" }
                Chip {
                    enabled: !powerCommand.running
                    selected: true
                    text: powerMenu.requested === "restart" ? "Restart" : (powerMenu.requested === "shutdown" ? "Shut Down" : "Log Out")
                    onClicked: powerMenu.confirm()
                }
            }
            Label { visible: powerMenu.actionError !== ""; text: powerMenu.actionError; Layout.fillWidth: true; wrapMode: Text.WordWrap; color: bar.accent }
        }
        Process {
            id: powerCommand
            onExited: (code, state) => {
                if (code !== 0 && powerMenu.visible)
                    powerMenu.actionError = "The session or system blocked the request. Nothing was forced.";
            }
        }
    }

    IpcHandler {
        target: "preview"
        function showUsage(): void { bar.openPane(popup, true); }
        function hideUsage(): void { popup.visible = false }
        function showWifi(): void { bar.openPane(wireless, true); }
        function showBattery(): void { bar.openPane(battery, true); }
        function showDate(): void { bar.openPane(dateDrawer, true); }
        function hideControls(): void { wireless.visible = false; battery.visible = false; dateDrawer.visible = false; }
        function controlRect(name: string): string {
            const item = ({date: dateTrigger, wifi: wifiTrigger, battery: batteryTrigger, usage: usage, power: powerTrigger, arch: archTrigger})[name];
            if (!item) return "";
            const p = item.mapToItem(bar.contentItem, 0, 0);
            return JSON.stringify([p.x,p.y,item.width,item.height]);
        }
        function hoverState(): string {
            return JSON.stringify([wireless, battery, dateDrawer, popup].map(p =>
                [p.visible, p.triggerHovered, p.pointerInside]).concat([[closeDelay.running, openDelay.running]]));
        }
        function showPowerMenu(): void { bar.openPane(powerMenu, true); }
        function hidePowerMenu(): void { powerMenu.visible = false; }
        function showLauncher(): void { bar.openPane(appLauncher, true); }
        function hideLauncher(): void { appLauncher.visible = false; }
        function launcherState(): string {
            return JSON.stringify([appLauncher.visible, appLauncher.width, appLauncher.height,
                appLauncher.implicitHeight, appSearch.activeFocus, bar.keyboardPinned]);
        }
        function applicationCount(): int { return appLauncher.matches.length; }
        function workspaceWidths(): string {
            return JSON.stringify(bar.workspaceNumbers.map((n,i) => [n,pacSlots.itemAt(i)?.width ?? 0]));
        }
        function workspaceState(): string { return JSON.stringify(bar.workspaceNumbers.map(n => [n,bar.workspaceCharacter(n)])); }
        function workspaceList(): string { return bar.workspaceNumbers.join(","); }
        function notificationCount(): int { return notices.trackedNotifications.values.length; }
        function powerAvailable(): bool { return bar.powerReady; }
        function performanceAvailable(): bool { return PowerProfiles.hasPerformanceProfile; }
        function wifiAvailable(): bool { return bar.wifiDevice !== null; }
    }
}
