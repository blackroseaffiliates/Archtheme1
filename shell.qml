import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Services.Notifications
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Wayland
import "DesktopInteractions.js" as Desktop
import "NoticeLogic.js" as NoticeLogic
import "LauncherSearch.js" as LauncherSearch
import "DesktopPalette.js" as Blue

PanelWindow {
    id: bar
    readonly property bool reduceMotion: Quickshell.env("ARCHTHEME_REDUCE_MOTION") === "1"
    readonly property bool solidSurfaces: Quickshell.env("ARCHTHEME_REDUCE_TRANSPARENCY") === "1"
    RoseDock { id: appDock; reduceMotion: bar.reduceMotion; solidSurfaces: bar.solidSurfaces; testMode: bar.testMode }
    property color ink: "#f5f7fc"
    property color quiet: "#cbd5e3"
    property color accent: Blue.highlight
    property color accentInk: Blue.accentInk
    property color cardFill: "#222222"
    property color cardEdge: "#404040"
    property string face: "Adwaita Sans"
    readonly property string localCrest: "file://" +
        (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") +
        "/archtheme1/black-rose-ivory.svg"
    property color launcherCrestTint: "#f2eee7"
    readonly property var batteryDevice: UPower.displayDevice
    readonly property int batteryCharge: {
        const reading = batteryDevice?.percentage;
        return batteryDevice?.ready && batteryDevice.isPresent && Number.isFinite(reading) && reading >= 0
            ? Math.round(Math.min(1, reading) * 100) : -1;
    }
    readonly property bool batteryCharging: batteryDevice?.state === UPowerDeviceState.Charging
    readonly property string batteryText: batteryCharge < 0 ? "Charge unavailable" :
        (batteryCharging ? "Charging · " : batteryDevice.state === UPowerDeviceState.FullyCharged ? "Fully charged · " : "") +
            batteryCharge + "%"
    property bool powerReady: false
    property string wifiError: ""
    property var systemStats: ({})
    readonly property bool testMode: Quickshell.env("ARCHTHEME_UI_TEST") === "1"
    readonly property var testNetwork: ({name: "Preview WPA network", security: WifiSecurityType.Wpa2Psk, known: false, connected: false})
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
    readonly property var wiredDevices: Array.from(Networking.devices.values).filter(d => d.type === DeviceType.Wired)
    readonly property var wiredDevice: wiredDevices.find(d => d.hasLink && d.connected) ?? wiredDevices.find(d => d.hasLink) ?? wiredDevices[0] ?? null
    readonly property bool ethernetLinked: wiredDevice?.hasLink ?? false
    function networkGlyph(hasWiredLink, wifiEnabled, wifiConnected) {
        return Desktop.networkGlyph(hasWiredLink, wifiEnabled, wifiConnected);
    }
    readonly property bool wifiConnected: wifiDevice?.connected ?? false
    readonly property bool networkRestricted: [NetworkConnectivity.None, NetworkConnectivity.Portal,
        NetworkConnectivity.Limited].includes(Networking.connectivity)
    readonly property string networkWarning: Networking.connectivity === NetworkConnectivity.Portal
        ? "Sign-in required" : networkRestricted ? "No internet" : ""
    readonly property string ethernetStatus: !wiredDevice ? "No Ethernet adapter" :
        !wiredDevice.nmManaged ? (ethernetLinked ? "Cable connected · unmanaged" : "Unmanaged") :
        !ethernetLinked ? "Cable unplugged" : wiredDevice.connected ? "Connected" :
        wiredDevice.state === ConnectionState.Connecting ? "Connecting…" : "Cable connected"
    readonly property string ethernetSpeed: ethernetLinked && wiredDevice.linkSpeed > 0 ?
        (wiredDevice.linkSpeed >= 1000 ? (wiredDevice.linkSpeed / 1000) + " Gb/s" : wiredDevice.linkSpeed + " Mb/s") : ""

    readonly property var visibleNetworks: wifiDevice ? Array.from(wifiDevice.networks.values)
        .filter(n => n.name.length).sort((a,b) => Number(b.connected)-Number(a.connected) || b.signalStrength-a.signalStrength).slice(0,24) : []
    function trimName(name) { return name.length > 26 ? name.slice(0,25) + "…" : name; }
    readonly property int dropdownTop: height + 1
    property var pendingPane: null
    property var activeMenu: null
    property bool keyboardPinned: false
    property bool dismissOnPointerDeparture: false
    readonly property bool menuPointerAway: Desktop.shouldCloseMenu(activeMenu?.visible ?? false,
        keyboardPinned, dismissOnPointerDeparture, activeMenu?.triggerHovered ?? false,
        activeMenu?.pointerInside ?? false)
    function openPane(target, pin, dismissOnDeparture) {
        if (!target) return;
        pendingPane = null;
        openDelay.stop();
        activeMenu = target;
        keyboardPinned = pin === true;
        dismissOnPointerDeparture = dismissOnDeparture === true;
        for (const pane of [wireless, battery, dateDrawer, usageDrawer, powerMenu, appLauncher])
            if (pane !== target) pane.visible = false;
        target.visible = true;
    }
    function triggerHover(target, entered) {
        if (!target) return;
        if (entered) {
            if (!target.visible) { pendingPane = target; openDelay.restart(); }
        } else if (pendingPane === target) {
            openDelay.stop();
            pendingPane = null;
        }
    }
    function togglePane(target, dismissOnDeparture) {
        pendingPane = null;
        openDelay.stop();
        if (Desktop.shouldOpenMenu(target.visible, keyboardPinned && activeMenu === target)) openPane(target, true, dismissOnDeparture);
        else target.visible = false;
    }

    // Hover previews never take keyboard focus. Explicitly opened menus do.
    HyprlandFocusGrab {
        active: !!bar.activeMenu && bar.activeMenu.visible && bar.keyboardPinned
        windows: active ? [bar.activeMenu, bar] : []
        onCleared: if (bar.activeMenu?.visible && bar.keyboardPinned) bar.activeMenu.visible = false
    }
    Shortcut {
        sequence: "Esc"
        enabled: !!bar.activeMenu && bar.activeMenu.visible
        onActivated: bar.activeMenu.visible = false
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
        interval: bar.activeMenu === dateDrawer ? 340 : 230
        running: bar.menuPointerAway
        onTriggered: if (bar.menuPointerAway) bar.activeMenu.visible = false
    }
    Binding { target: bar.wifiDevice; property: "scannerEnabled"; value: true; when: bar.wifiDevice !== null && wireless.visible && Networking.wifiEnabled && !bar.testMode }
    NoticeBanners {
        id: noticeBanners
        screen: bar.screen
        solidSurfaces: bar.solidSurfaces
        onShowHistory: bar.openPane(dateDrawer, true, true)
    }
    NotificationServer {
        id: notices
        keepOnReload: true
        persistenceSupported: true
        onNotification: n => {
            if (!n.lastGeneration) {
                noticeBanners.present(n);
            }
            n.tracked = !n.transient;
        }
    }

    property bool systemSignalsReady: false
    property int lastBatteryCharge: -1
    function systemNotice(title, message, urgent) {
        if (!systemSignalsReady || testMode) return;
        Quickshell.execDetached(["/usr/bin/notify-send", "--app-name=Archtheme1",
            "--urgency=" + (urgent ? "critical" : "normal"), title, message]);
    }
    function checkBatteryWarning() {
        const level = NoticeLogic.batteryWarning(lastBatteryCharge, batteryCharge, UPower.onBattery);
        lastBatteryCharge = batteryCharge;
        if (level) systemNotice(level === 5 ? "Battery critically low" : "Battery low",
            batteryCharge + "% remaining. Save your work and connect power.", level <= 10);
    }
    Timer {
        interval: 2500
        running: !bar.testMode
        onTriggered: { bar.systemSignalsReady = true; bar.checkBatteryWarning(); }
    }
    onBatteryChargeChanged: if (systemSignalsReady) checkBatteryWarning()
    Timer {
        id: wifiNoticeDebounce
        interval: 800
        onTriggered: if (bar.wifiConnected) bar.systemNotice("Wi-Fi connected", "Wireless connection is ready.", false)
    }
    onWifiConnectedChanged: if (wifiConnected && systemSignalsReady) wifiNoticeDebounce.restart()

    onEthernetLinkedChanged: if (ethernetLinked) systemNotice("Ethernet cable connected", "Wired link detected.", false)
    Connections {
        target: UPower
        function onOnBatteryChanged() {
            if (!bar.systemSignalsReady || bar.batteryCharge < 0) return;
            bar.systemNotice(UPower.onBattery ? "On battery" : "Charger connected",
                UPower.onBattery ? "The laptop is running on battery power." : "External power is connected.", false);
            bar.lastBatteryCharge = -1;
            bar.checkBatteryWarning();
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
    property var antigravityQuota: ({})
    property double lastAntigravityCheck: 0
    function refreshUsage() {
        if (testMode) return;
        if (!limits.running) limits.running = true;
        if (!antigravityLimits.running && Date.now() - lastAntigravityCheck > (antigravityQuota.state === "ready" ? 60000 : 10000)) {
            lastAntigravityCheck = Date.now();
            antigravityLimits.running = true;
        }
    }
    anchors { top: true; left: true; right: true }
    implicitHeight: 38
    readonly property int menuControlHeight: 28
    color: "transparent"
    GlassSurface {
        id: menuMaterial
        anchors { fill: parent; leftMargin: 6; rightMargin: 6; topMargin: 2; bottomMargin: 2 }
        z: -1
        radius: 15
        solidSurface: bar.solidSurfaces
        upperTone: "#222222"
        lowerTone: "#090909"
        rimVisible: false
        topOpacity: 0.77
        bottomOpacity: 0.85
    }
    WlrLayershell.namespace: "rose-panel-preview"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    SystemClock { id: clock; precision: SystemClock.Minutes }
    // The menu bar gauge should not depend on opening its menu first.
    Timer {
        interval: 300000
        repeat: true
        running: !bar.testMode
        triggeredOnStart: true
        onTriggered: bar.refreshUsage()
    }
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

    Process {
        id: antigravityLimits
        command: ["/usr/bin/python3", Quickshell.shellDir + "/usage.py", "antigravity"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { bar.antigravityQuota = JSON.parse(text); }
                catch (_) { bar.antigravityQuota = {state: "unavailable"}; }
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
            color: chip.selected ? "#303030" : (chip.hovered || chip.visualFocus ? "#202020" : "transparent")
            border.width: chip.visualFocus || chip.selected ? 1 : 0
            border.color: chip.visualFocus ? "#e7e7e7" : "#464646"
            radius: height / 2
        }
    }

    Row {
        anchors { left: parent.left; leftMargin: 9; verticalCenter: parent.verticalCenter }
        spacing: 1
        Button {
            id: archTrigger
            width: 28; height: bar.menuControlHeight; padding: 5; leftPadding: 3; rightPadding: 3
            hoverEnabled: true
            Accessible.name: "Black Rose Affiliates, open applications menu"
            background: Rectangle {
                radius: 8
                color: appLauncher.visible ? "#141414" : archTrigger.hovered || archTrigger.visualFocus ? "#202020" : "transparent"
                border.width: archTrigger.visualFocus ? 1 : 0
                border.color: "#e7e7e7"
            }
            contentItem: Item {
                Image {
                    id: brandCrest
                    anchors.fill: parent
                    source: bar.localCrest
                    sourceSize.width: 48; sourceSize.height: 48
                    fillMode: Image.PreserveAspectFit
                    layer.enabled: true
                    layer.effect: MultiEffect { colorization: 1.0; colorizationColor: bar.launcherCrestTint }
                }
                Image {
                    visible: brandCrest.status !== Image.Ready
                    anchors.fill: parent
                    source: "file:///usr/share/pixmaps/archlinux-logo.svg"
                    fillMode: Image.PreserveAspectFit
                }
            }
            onClicked: bar.togglePane(appLauncher)
            Keys.onReturnPressed: bar.togglePane(appLauncher)
            Keys.onEnterPressed: bar.togglePane(appLauncher)
        }
        Repeater {
            id: pacSlots
            model: bar.workspaceNumbers
            PacWorkspace {
                required property int modelData
                number: modelData
                height: bar.menuControlHeight
                reduceMotion: bar.reduceMotion
                character: bar.workspaceCharacter(modelData)
                onClicked: Hyprland.dispatch(Hyprland.usingLua
                    ? "hl.dsp.focus({ workspace = " + modelData + " })"
                    : "workspace " + modelData)
            }
        }
    }

    GlassStatusChip {
        id: dateTrigger
        height: bar.menuControlHeight
        anchors.centerIn: parent
        glyph: notices.trackedNotifications.values.length ? "bell" : "calendar"
        hint: "Calendar and notifications"
        text: Qt.formatDateTime(clock.date, bar.width >= 700 ? "ddd d MMM   HH:mm" : "HH:mm") +
            (notices.trackedNotifications.values.length ? "  •" : "")
        Accessible.name: "Open calendar and notifications"
        selected: dateDrawer.visible
        onHoveredChanged: bar.triggerHover(dateDrawer, hovered)
        onClicked: bar.togglePane(dateDrawer, dateTrigger.hovered)
        Keys.onReturnPressed: bar.togglePane(dateDrawer)
        Keys.onEnterPressed: bar.togglePane(dateDrawer)
        Keys.onEscapePressed: dateDrawer.visible = false
    }

    Row {
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        spacing: 1
        GlassStatusChip {
            id: networkTrigger
            width: 26
            height: bar.menuControlHeight
            artworkOffset: 1
            glyph: bar.networkGlyph(bar.ethernetLinked, Networking.wifiEnabled, bar.wifiConnected)
            indicatorWarning: bar.networkRestricted && (bar.ethernetLinked || bar.wifiConnected)
            hint: (bar.ethernetLinked ? "Ethernet: " + bar.ethernetStatus :
                !Networking.wifiEnabled ? "Wi-Fi is off" :
                bar.wifiConnected ? "Wi-Fi connected" : "Wi-Fi not connected") +
                (bar.networkWarning ? " · " + bar.networkWarning : "")
            selected: wireless.visible
            onHoveredChanged: bar.triggerHover(wireless, hovered)
            onClicked: bar.togglePane(wireless)
            Keys.onReturnPressed: bar.togglePane(wireless)
            Keys.onEnterPressed: bar.togglePane(wireless)
            Keys.onEscapePressed: wireless.visible = false
        }
        GlassStatusChip {
            id: batteryTrigger
            artworkOffset: 1
            width: 64
            padding: 3
            height: bar.menuControlHeight
            glyph: "battery"
            hint: bar.batteryText + " · Power profiles"
            charge: bar.batteryCharge
            charging: bar.batteryCharging
            text: charge < 0 ? "" : String(charge) + "%"
            selected: battery.visible
            onHoveredChanged: bar.triggerHover(battery, hovered)
            onClicked: bar.togglePane(battery)
            Keys.onReturnPressed: bar.togglePane(battery)
            Keys.onEnterPressed: bar.togglePane(battery)
            Keys.onEscapePressed: battery.visible = false
        }
        Chip {
            id: usage
            width: 26
            height: bar.menuControlHeight
            padding: 3
            readonly property string provider: bar.codexRows.length ? "Codex" : "Antigravity weekly"
            Accessible.name: usageGauge.hasReading ? "AI usage, " + provider + ", " +
                Math.round(usageGauge.fraction * 100) + "% remaining" : "AI usage, quota unavailable"
            selected: usageDrawer.visible
            onHoveredChanged: bar.triggerHover(usageDrawer, hovered)
            onClicked: bar.togglePane(usageDrawer)
            Keys.onReturnPressed: bar.togglePane(usageDrawer)
            Keys.onEnterPressed: bar.togglePane(usageDrawer)
            Keys.onEscapePressed: usageDrawer.visible = false
            contentItem: Item {
                CapacityGauge {
                    id: usageGauge
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: 1
                    width: 18; height: 18
                    accent: bar.accent
                    remaining: bar.codexRows[0]?.left ?? bar.antigravityQuota.left ?? -1
                }
            }
        }
        GlassStatusChip {
            id: powerTrigger
            artworkOffset: 1
            width: 26
            height: bar.menuControlHeight
            glyph: "power"
            hint: "Power menu"
            selected: powerMenu.visible
            onClicked: bar.togglePane(powerMenu)
            Keys.onReturnPressed: bar.togglePane(powerMenu)
            Keys.onEnterPressed: bar.togglePane(powerMenu)
            Keys.onEscapePressed: powerMenu.visible = false
        }
    }

    readonly property var monitorWindows: Array.from(Hyprland.toplevels.values).filter(w => !!w.wayland)
    function monitorAppKey(window) {
        const data = window.lastIpcObject;
        return String(data?.initialClass || window.wayland?.appId || data?.class || "").trim().toLowerCase();
    }
    function monitorAppName(key) {
        const windows = bar.monitorWindows;
        const window = windows.find(w => bar.monitorAppKey(w) === key);
        const normalize = value => String(value || "").toLowerCase().replace(/\.desktop$/, "");
        const entry = Array.from(DesktopEntries.applications.values).find(app =>
            [app.id, app.startupClass, app.name].some(value => normalize(value) === normalize(key)));
        return entry?.name || window?.lastIpcObject?.initialClass || key;
    }
    Process {
        id: stopMonitoredRenderer
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    appLoadList.statusText = JSON.parse(text).sent
                        ? "Stop requested." : "Process changed or is no longer safe to stop.";
                } catch (_) {
                    appLoadList.statusText = "Could not stop that process.";
                }
            }
        }
        onExited: if (dateDrawer.visible && !systemMonitor.running) systemMonitor.running = true
    }
    Process {
        id: systemMonitor
        command: ["/usr/bin/python3", Quickshell.shellDir + "/system_monitor.py", "--windows"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { bar.systemStats = JSON.parse(text); }
                catch (_) { bar.systemStats = {}; }
            }
        }
    }
    Timer {
        interval: 4000
        repeat: true
        running: dateDrawer.visible
        onTriggered: if (!systemMonitor.running) systemMonitor.running = true
    }

    component Drawer: PanelWindow {
        id: drawer
        property bool centered: false
        property bool leftAligned: false
        property int rightOffset: 8
        property bool opened: visible
        property real materialTopOpacity: 0.82
        property real materialBottomOpacity: 0.90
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
        WlrLayershell.keyboardFocus: bar.activeMenu === drawer && bar.keyboardPinned
            ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        Shortcut { sequence: "Esc"; enabled: drawer.visible; onActivated: drawer.visible = false }
        implicitWidth: 330
        color: "transparent"
        visible: false
        GlassSurface {
            anchors.fill: parent
            z: -1
            radius: 20
            solidSurface: bar.solidSurfaces
            rimVisible: false
            upperTone: "#242424"
            lowerTone: "#0d0d0d"
            topOpacity: drawer.materialTopOpacity
            bottomOpacity: drawer.materialBottomOpacity
        }
    }

    Drawer {
        id: wireless
        triggerHovered: networkTrigger.hovered
        rightOffset: 82
        implicitHeight: wifiBody.implicitHeight + 24
        property var selectedNetwork: null
        WlrLayershell.keyboardFocus: selectedNetwork || bar.keyboardPinned ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        onVisibleChanged: {
            if (visible) bar.wifiError = "";
            else { confirmOff.visible = false; selectedNetwork = null; }
        }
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
            Label {
                visible: bar.networkWarning !== ""
                text: bar.networkWarning
                color: "#efc27d"
                Layout.fillWidth: true
            }
            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: "#24e0e0e0" }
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
                Layout.preferredHeight: visible ? Math.min(250, count * 36 + (bar.visibleNetworks.some(n => n.connected) ? 9 : 0) + (wireless.selectedNetwork ? 40 : 0)) : 0
                visible: (Networking.wifiEnabled || bar.testMode) && count > 0
                clip: true
                spacing: 2
                model: bar.testMode ? [bar.testNetwork] : bar.visibleNetworks
                ScrollBar.vertical: ScrollBar {}
                delegate: Column {
                    id: networkRow
                    required property var modelData
                    width: ListView.view.width - 7
                    spacing: 4
                    readonly property bool expanded: wireless.selectedNetwork === modelData
                    GlassMenuRow {
                        width: parent.width
                        height: networkRow.modelData.connected ? 43 : 34
                        glyph: "wifi"
                        marked: networkRow.modelData.connected
                        tile: marked
                        detail: networkRow.modelData.stateChanging ? "Connecting…" : (marked ? "Connected" : (networkRow.modelData.known ? "Saved" : ""))
                        enabled: !networkRow.modelData.stateChanging
                        text: networkRow.modelData.name
                        onClicked: {
                            const n = networkRow.modelData;
                            bar.wifiError = "";
                            if (n.connected) return;
                            wireless.selectedNetwork = null;
                            if (n.known || n.security === WifiSecurityType.Open || n.security === WifiSecurityType.Owe) {
                                if (!bar.testMode) n.connect();
                            } else if ([WifiSecurityType.Wpa2Psk, WifiSecurityType.WpaPsk, WifiSecurityType.Sae].includes(n.security)) {
                                bar.keyboardPinned = true;
                                wireless.selectedNetwork = n;
                                Qt.callLater(() => { if (networkRow.expanded) password.forceActiveFocus(); });
                            } else {
                                bar.wifiError = "This network needs enterprise or advanced settings.";
                            }
                        }
                    }
                    RowLayout {
                        width: parent.width
                        visible: networkRow.expanded
                        height: visible ? 36 : 0
                        onVisibleChanged: if (!visible) password.clear()
                        TextField {
                            id: password
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            placeholderText: "Wi-Fi password"
                            Accessible.name: "Wi-Fi password"
                            echoMode: TextInput.Password
                            inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                            color: bar.ink
                            placeholderTextColor: bar.quiet
                            selectByMouse: true
                            background: Rectangle { radius: 8; color: "#242424"; border.color: password.activeFocus ? bar.accent : "#505050" }
                            onAccepted: if (joinButton.enabled) joinButton.clicked()
                            Keys.onEscapePressed: wireless.selectedNetwork = null
                        }
                        Chip {
                            id: joinButton
                            text: "Join"
                            enabled: password.length > 0
                            onClicked: {
                                const secret = password.text;
                                password.clear();
                                wireless.selectedNetwork = null;
                                if (!bar.testMode) networkRow.modelData.connectWithPsk(secret);
                            }
                        }
                        Chip { text: "Cancel"; onClicked: wireless.selectedNetwork = null }
                    }
                    Connections {
                        target: bar.testMode ? null : networkRow.modelData
                        function onConnectionFailed(reason) { bar.wifiError = "Could not connect. Select the network to try again."; }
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
            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: "#24e0e0e0" }
            GlassMenuRow {
                Layout.fillWidth: true
                text: "Network Settings…"
                disclosure: true
                onClicked: Quickshell.execDetached(["/usr/bin/kitty", "--title", "Network Settings", "/usr/bin/nmtui"])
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
                Label { text: bar.batteryText; color: bar.quiet; font.family: bar.face; font.pixelSize: 13 }
            }
            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: "#24e0e0e0" }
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
        id: usageDrawer
        triggerHovered: usage.hovered
        rightOffset: 44
        implicitWidth: Math.min(310, bar.width - 16)
        implicitHeight: usageCard.implicitHeight + 24
        onVisibleChanged: if (visible) bar.refreshUsage()
        UsageCard { accent: bar.accent; quotaRows: bar.codexRows; checking: limits.running; antigravity: bar.antigravityQuota; checkingAntigravity: antigravityLimits.running;
            id: usageCard
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 12 }
        }
    }

    Drawer {
        id: dateDrawer
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        readonly property var outputAudio: Pipewire.defaultAudioSink?.audio ?? null
        property int brightness: -1
        property int pendingBrightness: -1
        property bool brightnessFailed: false
        PwObjectTracker { objects: dateDrawer.visible && Pipewire.defaultAudioSink ? [Pipewire.defaultAudioSink] : [] }
        function readBrightness() {
            if (!bar.testMode && !brightnessRead.running && !brightnessWrite.running && pendingBrightness < 0)
                brightnessRead.running = true;
        }
        function setBrightness(percent) {
            if (bar.testMode) return;
            pendingBrightness = Math.max(5, Math.min(100, Math.round(percent)));
            brightnessDebounce.restart();
        }
        Process {
            id: brightnessRead
            command: ["/usr/bin/brightnessctl", "-c", "backlight", "-m", "i"]
            stdout: StdioCollector {
                onStreamFinished: {
                    const report = text.split(",")[3]?.trim();
                    if (dateDrawer.pendingBrightness < 0 && !brightnessWrite.running)
                        dateDrawer.brightness = report && report.endsWith("%") ? parseInt(report, 10) : -1;
                }
            }
        }
        Timer {
            id: brightnessDebounce
            interval: 75
            onTriggered: {
                if (brightnessWrite.running || brightnessRead.running) { restart(); return; }
                const value = dateDrawer.pendingBrightness;
                if (value < 0) return;
                dateDrawer.pendingBrightness = -1;
                dateDrawer.brightness = value;
                dateDrawer.brightnessFailed = false;
                brightnessWrite.command = ["/usr/bin/brightnessctl", "-c", "backlight", "-q", "set", value + "%"];
                brightnessWrite.running = true;
            }
        }
        Process {
            id: brightnessWrite
            onExited: exitCode => {
                dateDrawer.brightnessFailed = exitCode !== 0;
                Qt.callLater(dateDrawer.readBrightness);
            }
        }
        Timer { interval: 1500; repeat: true; running: dateDrawer.visible && !bar.testMode; onTriggered: dateDrawer.readBrightness() }
        triggerHovered: dateTrigger.hovered
        centered: true
        implicitWidth: Math.min(650, Math.max(270, bar.width - 20))
        readonly property var items: Array.from(notices.trackedNotifications.values).reverse()
        readonly property var notice: items[0] ?? null
        property bool expandedNotices: false
        function dismissTop() { notice?.dismiss(); }
        function clearStack() { items.slice().forEach(n => n.dismiss()); }
        implicitHeight: dateBody.implicitHeight + 24
        onVisibleChanged: if (visible) {
            monthView.month = new Date(clock.date.getFullYear(), clock.date.getMonth(), 1);
            readBrightness();
            bar.refreshUsage();
            if (!systemMonitor.running) systemMonitor.running = true;
        } else {
            expandedNotices = false;
            appLoadList.reset();
        }
        ColumnLayout {
            id: dateBody
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
            spacing: 6
            RowLayout {
                Layout.fillWidth: true
                Label { text: Qt.formatDate(clock.date, "dddd, d MMMM"); color: bar.accent; font.family: bar.face; font.pixelSize: 17; font.weight: Font.DemiBold; Layout.fillWidth: true }
            }
            GridLayout {
                Layout.fillWidth: true
                columns: dateDrawer.width >= 520 ? 2 : 1
                columnSpacing: 8
                rowSpacing: 6
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    id: centerLeft
                    Layout.minimumWidth: 0
                    spacing: 6
                    Pane {
                        Layout.fillWidth: true
                        padding: 9
                        background: Rectangle { radius: 14; color: bar.cardFill; border.color: bar.cardEdge }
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
                                            color: parent.today ? bar.accentInk : bar.ink
                                        }
                                    }
                                }
                            }
                        }
                    }
                    UsageCard { id: centerUsageCard; accent: bar.accent; quotaRows: bar.codexRows; checking: limits.running; antigravity: bar.antigravityQuota; checkingAntigravity: antigravityLimits.running; showGauges: true; Layout.fillWidth: true; Layout.alignment: Qt.AlignTop }
                    Item { Layout.fillHeight: true; Layout.minimumHeight: 0 }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    id: centerRight
                    Layout.minimumWidth: 0
                    spacing: 6
                    Pane {
                        Layout.fillWidth: true
                        padding: 10
                        background: Rectangle { radius: 14; color: bar.cardFill; border.color: bar.cardEdge }
                        contentItem: ColumnLayout {
                            spacing: 3
                            Label { text: "Controls"; color: bar.ink; font.bold: true }
                            GlassMenuRow {
                                Layout.fillWidth: true; text: "Wi-Fi"; glyph: "wifi"; disclosure: true
                                detail: Networking.wifiEnabled ? "On" : "Off"
                                onClicked: bar.openPane(wireless, true)
                            }
                            GlassMenuRow {
                                Layout.fillWidth: true; text: "Bluetooth"; glyph: "bluetooth"
                                enabled: Bluetooth.defaultAdapter !== null
                                detail: !Bluetooth.defaultAdapter ? "No adapter" : (Bluetooth.defaultAdapter.enabled ? "On" : "Off")
                                onClicked: if (Bluetooth.defaultAdapter && !bar.testMode) Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled
                            }
                        }
                    }
                    Pane {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        padding: 10
                        background: Rectangle { radius: 14; color: bar.cardFill; border.color: bar.cardEdge }
                        contentItem: ColumnLayout {
                            spacing: 4
                            Label { text: "System Monitor"; color: bar.ink; font.bold: true }
                            Repeater {
                                model: [
                                    ["CPU", "cpu"], ["RAM", "ram"], ["Swap", "swap"], ["Storage /", "storage"],
                                    ["Network ↓", "download"], ["Network ↑", "upload"]
                                ]
                                RowLayout {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    Label { text: modelData[0]; Layout.fillWidth: true; color: bar.quiet; font.pixelSize: 12 }
                                    Label { text: bar.systemStats[modelData[1]] ?? "—"; color: bar.ink; font.pixelSize: 12 }
                                }
                            }
                        }
                    }
                    Pane {
                        Layout.fillWidth: true
                        padding: 10
                        background: Rectangle { radius: 14; color: bar.cardFill; border.color: bar.cardEdge }
                        contentItem: AppResourceList {
                            id: appLoadList
                            rowsOnScreen: 2
                            samples: bar.systemStats.apps ?? []
                            nameFor: key => bar.monitorAppName(key)
                            stopping: stopMonitoredRenderer.running
                            onStopRequested: (key, pid, born) => {
                                if (bar.testMode || stopMonitoredRenderer.running) return;
                                stopMonitoredRenderer.command = ["/usr/bin/python3", Quickshell.shellDir + "/system_monitor.py",
                                    "--stop-renderer", key, String(pid), String(born)];
                                stopMonitoredRenderer.running = true;
                            }
                        }
                    }
                }
            }
            GridLayout {
                id: mediaControls
                Layout.fillWidth: true
                columns: dateDrawer.width >= 520 ? 2 : 1
                columnSpacing: 8
                rowSpacing: 6
                MediaLevel {
                    Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.minimumWidth: 0
                    label: "Brightness"; minimum: 5; accent: bar.accent
                    level: dateDrawer.pendingBrightness >= 0 ? dateDrawer.pendingBrightness : dateDrawer.brightness
                    available: dateDrawer.brightness >= 0
                    statusText: dateDrawer.brightnessFailed ? "Could not set" : ""
                    onAdjust: percent => dateDrawer.setBrightness(percent)
                }
                MediaLevel {
                    Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.minimumWidth: 0
                    label: "Volume"; accent: bar.accent
                    level: (dateDrawer.outputAudio?.volume ?? 0) * 100
                    available: dateDrawer.outputAudio !== null
                    statusText: dateDrawer.outputAudio?.muted ? "Muted" : ""
                    onAdjust: percent => {
                        const audio = dateDrawer.outputAudio;
                        if (!audio || bar.testMode) return;
                        audio.volume = percent / 100;
                        if (audio.muted && percent > 0) audio.muted = false;
                    }
                }
            }
            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: "#24e0e0e0"; Layout.topMargin: 4 }
            RowLayout {
                Layout.fillWidth: true
                GlassGlyph { symbol: "bell"; Layout.preferredWidth: 17; Layout.preferredHeight: 17 }
                Label { text: "Notifications"; color: bar.ink; font.bold: true; Layout.fillWidth: true }
                Chip {
                    visible: dateDrawer.items.length > 0
                    text: "Clear all"
                    onClicked: dateDrawer.clearStack()
                }
            }
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: dateDrawer.items.length > 2 ? 70 : dateDrawer.items.length > 1 ? 65 : 59
                Rectangle { visible: dateDrawer.items.length > 2; x: 12; y: 10; width: parent.width - 24; height: 57; radius: 12; color: "#303030"; border.color: "#4b4b4b" }
                Rectangle { visible: dateDrawer.items.length > 1; x: 6; y: 5; width: parent.width - 12; height: 57; radius: 12; color: "#353535"; border.color: "#4b4b4b" }
                Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top } height: 57; radius: 12; color: bar.cardFill; border.color: bar.cardEdge }
                RowLayout {
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
                    height: 41
                    Chip {
                        visible: !!dateDrawer.notice
                        text: "×"; Accessible.name: "Dismiss top notification"
                        onClicked: dateDrawer.dismissTop()
                    }
                    NoticeAppIcon {
                        visible: !!dateDrawer.notice
                        senderName: dateDrawer.notice?.appName ?? ""
                        desktopEntry: dateDrawer.notice?.desktopEntry ?? ""
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        spacing: 2
                        Label {
                            Layout.fillWidth: true; textFormat: Text.PlainText; elide: Text.ElideRight
                            text: dateDrawer.notice?.summary || dateDrawer.notice?.appName || "No notifications"
                            color: bar.ink; font.bold: true
                        }
                        Label {
                            visible: !!dateDrawer.notice?.body
                            Layout.fillWidth: true; textFormat: Text.PlainText; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                            text: dateDrawer.notice?.body || ""; color: bar.quiet; font.pixelSize: 11
                        }
                    }
                    Chip {
                        visible: dateDrawer.items.length > 1
                        text: dateDrawer.expandedNotices ? "Collapse" : "+" + (dateDrawer.items.length - 1)
                        Accessible.name: dateDrawer.expandedNotices ? "Collapse notification stack" : "Show " +
                            (dateDrawer.items.length - 1) + " older notifications"
                        onClicked: dateDrawer.expandedNotices = !dateDrawer.expandedNotices
                    }
                }
            }
            ListView {
                id: olderNotices
                visible: dateDrawer.expandedNotices && count > 0
                Layout.fillWidth: true
                Layout.preferredHeight: visible ? Math.min(165, count * 45) : 0
                clip: true
                spacing: 4
                model: dateDrawer.items.slice(1)
                ScrollBar.vertical: ScrollBar {}
                delegate: Pane {
                    required property var modelData
                    width: Math.max(0, olderNotices.width - 8)
                    height: 41
                    padding: 6
                    background: Rectangle { radius: 8; color: bar.cardFill }
                    contentItem: RowLayout {
                        spacing: 8
                        NoticeAppIcon {
                            Layout.preferredWidth: 25
                            Layout.preferredHeight: 25
                            senderName: modelData?.appName ?? ""
                            desktopEntry: modelData?.desktopEntry ?? ""
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            Label { Layout.fillWidth: true; text: modelData?.summary || modelData?.appName || ""; textFormat: Text.PlainText; elide: Text.ElideRight; color: bar.ink; font.bold: true; font.pixelSize: 11 }
                            Label { Layout.fillWidth: true; text: modelData?.body || ""; textFormat: Text.PlainText; elide: Text.ElideRight; color: bar.quiet; font.pixelSize: 10 }
                        }
                    }
                }
            }
        }
    }


    Drawer {
        id: appLauncher
        materialTopOpacity: 0.66
        materialBottomOpacity: 0.77
        centered: true
        margins.top: Math.max(bar.dropdownTop + 6, Math.round(((screen?.height ?? 720) - implicitHeight) / 2))
        implicitWidth: Math.min(844, bar.width - 26)
        implicitHeight: launcherBody.implicitHeight + 36
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        readonly property bool searching: appSearch.text.trim() !== ""
        // Include the app name, desktop metadata, and familiar system-app aliases.
        readonly property var matches: LauncherSearch.find(DesktopEntries.applications.values, appSearch.text, appDock.pinStore.ids)
        function select(dx, dy, focusGrid) {
            if (!appList.count) return;
            appList.currentIndex = LauncherSearch.nextIndex(appList.currentIndex, dx, dy, appList.columns, appList.count);
            appList.positionViewAtIndex(appList.currentIndex, GridView.Contain);
            if (focusGrid) appList.forceActiveFocus();
        }
        function openCurrentPinMenu() {
            const tile = appList.currentItem;
            if (tile) openPinMenu(matches[appList.currentIndex], tile, tile.width / 2, tile.height / 2);
        }
        function iconKey(entry) {
            const icon = String(entry.icon || "").toLowerCase();
            const id = String(entry.id || "").toLowerCase().replace(/\.desktop$/, "");
            for (const identity of [icon, id]) {
                if (["thunar", "org.xfce.thunar", "nautilus", "org.gnome.nautilus", "system-file-manager"].includes(identity)) return "files";
                if (["kitty", "net.kovidgoyal.kitty", "utilities-terminal"].includes(identity)) return "terminal";
                if (["firefox", "org.mozilla.firefox"].includes(identity)) return "firefox";
                if (["chatgpt", "com.openai.chatgpt"].includes(identity)) return "chatgpt";
            }
            return "";
        }
        function icon(entry) {
            const icons = ({
                "firefox": "/usr/share/icons/hicolor/128x128/apps/firefox.png",
                "kitty": "/usr/share/icons/hicolor/scalable/apps/kitty.svg",
                "org.xfce.thunar": "/usr/share/icons/hicolor/scalable/apps/org.xfce.thunar.svg",
                "chatgpt": "/usr/share/pixmaps/chatgpt.png"
            });
            const path = Object.prototype.hasOwnProperty.call(icons, entry.icon) ? icons[entry.icon] : "";
            return path ? "file://" + path : entry.icon ? Quickshell.iconPath(entry.icon, true) : "";
        }
        function launch(entry) {
            if (!entry || bar.testMode) return;
            visible = false;
            appDock.openApp(entry, []);
        }
        function openPinMenu(entry, anchor, x, y) {
            if (!entry) return;
            pinMenu.entry = entry;
            pinMenu.popup(anchor, x, y);
        }
        Menu {
            id: pinMenu
            property var entry: null
            popupType: Popup.Item
            width: 170
            padding: 4
            background: Rectangle { radius: 10; color: "#252525" }
            onClosed: Qt.callLater(() => { if (appLauncher.visible) appSearch.forceActiveFocus(); })
            MenuItem {
                id: pinAction
                text: appDock.pinStore.has(pinMenu.entry?.id) ? "Unpin from Dock" : "Pin to Dock"
                enabled: !!pinMenu.entry && appDock.pinStore.ready && appDock.pinStore.pending === null
                contentItem: Text { text: pinAction.text; color: bar.ink; font.family: bar.face; font.pixelSize: 12; verticalAlignment: Text.AlignVCenter }
                background: Rectangle { radius: 6; color: pinAction.highlighted ? Blue.selection : "transparent" }
                onTriggered: appDock.pinStore.toggle(pinMenu.entry.id)
            }
        }
        onVisibleChanged: if (visible) {
            appDock.pinStore.status = "";
            appSearch.text = "";
            appList.currentIndex = 0;
            appList.positionViewAtBeginning();
            Qt.callLater(() => { if (visible) appSearch.forceActiveFocus(); });
        }
        ColumnLayout {
            id: launcherBody
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 18 }
            spacing: 10
            TextField {
                id: appSearch
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: Math.min(345, launcherBody.width)
                Layout.preferredHeight: 44
                leftPadding: 41
                rightPadding: 44
                placeholderText: "Search apps"
                placeholderTextColor: "#bec1c7"
                color: bar.ink
                selectionColor: Blue.strongSelection
                font.family: bar.face
                font.pixelSize: 17
                Accessible.name: "Search installed applications"
                background: Rectangle {
                    radius: 13
                    color: "#1a1a1a"
                    border.width: 1
                    border.color: appSearch.activeFocus ? Blue.accent : "#353535"
                }
                GlassGlyph {
                    anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                    width: 20; height: 20; symbol: "search"
                }
                Button {
                    id: clearAppSearch
                    visible: appSearch.text !== ""
                    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    width: 26; height: 26; padding: 0
                    hoverEnabled: true
                    Accessible.name: "Clear app search"
                    contentItem: Text { text: "×"; color: bar.ink; font.pixelSize: 16; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                    background: Rectangle { radius: 13; color: clearAppSearch.hovered || clearAppSearch.visualFocus ? "#404040" : "#292929" }
                    onClicked: { appSearch.clear(); appSearch.forceActiveFocus(); }
                }
                onTextChanged: { appList.currentIndex = 0; appList.positionViewAtBeginning(); }
                onAccepted: appLauncher.launch(appLauncher.matches[appList.currentIndex])
                Keys.onEscapePressed: appLauncher.visible = false
                Keys.onDownPressed: {
                    if (appList.count) appList.forceActiveFocus();
                }
                Keys.onUpPressed: appLauncher.select(0, -1, true)
                Keys.onLeftPressed: event => {
                    if (text) event.accepted = false;
                    else appLauncher.select(-1, 0, true);
                }
                Keys.onRightPressed: event => {
                    if (text) event.accepted = false;
                    else appLauncher.select(1, 0, true);
                }
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Menu || (event.key === Qt.Key_F10 && event.modifiers & Qt.ShiftModifier)) {
                        appLauncher.openCurrentPinMenu();
                        event.accepted = true;
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 4
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                Label {
                    text: appLauncher.searching ? "Search results" : "Applications"
                    Layout.fillWidth: true
                    color: bar.quiet; font.pixelSize: 11; font.weight: Font.DemiBold
                }
                Label {
                    visible: appLauncher.searching
                    text: appList.count === 1 ? "1 app" : appList.count + " apps"
                    color: bar.quiet; font.pixelSize: 11
                }
            }
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: appList.viewportHeight
                Label {
                    anchors.centerIn: parent
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    visible: appList.count === 0
                    text: "No matching apps. Try another name."
                    color: bar.quiet
                }
                GridView {
                    id: appList
                    anchors.fill: parent
                    readonly property int columns: Math.max(1, Math.min(6, Math.floor(width / 108)))
                    readonly property int visibleRows: Math.max(1, Math.min(5, Math.floor(((appLauncher.screen?.height ?? 720) - 170) / cellHeight)))
                    readonly property int viewportHeight: visibleRows * cellHeight
                    cellWidth: width / columns
                    cellHeight: width < 450 ? 99 : 116
                    model: appLauncher.matches
                    currentIndex: 0
                    clip: true
                    activeFocusOnTab: true
                    keyNavigationEnabled: false
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                    Keys.onLeftPressed: appLauncher.select(-1, 0, false)
                    Keys.onRightPressed: appLauncher.select(1, 0, false)
                    Keys.onUpPressed: {
                        if (currentIndex < columns) appSearch.forceActiveFocus();
                        else appLauncher.select(0, -1, false);
                    }
                    Keys.onDownPressed: appLauncher.select(0, 1, false)
                    Keys.onReturnPressed: appLauncher.launch(appLauncher.matches[currentIndex])
                    Keys.onEnterPressed: appLauncher.launch(appLauncher.matches[currentIndex])
                    Keys.onEscapePressed: appLauncher.visible = false
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Menu || (event.key === Qt.Key_F10 && event.modifiers & Qt.ShiftModifier)) {
                            appLauncher.openCurrentPinMenu();
                            event.accepted = true;
                        } else if (event.text.trim() && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
                            appSearch.forceActiveFocus();
                            appSearch.insert(appSearch.cursorPosition, event.text);
                            event.accepted = true;
                        }
                    }
                    delegate: Item {
                        id: cell
                        required property var modelData
                        required property int index
                        width: GridView.view.cellWidth
                        height: GridView.view.cellHeight
                        readonly property alias themedIcon: gridIcon
                        Button {
                            id: appTile
                            anchors { fill: parent; margins: 4 }
                            padding: 5
                            hoverEnabled: true
                            focusPolicy: Qt.NoFocus
                            Accessible.name: cell.modelData.name
                            background: Rectangle {
                                radius: 14
                                color: appList.activeFocus && cell.index === appList.currentIndex
                                    ? Blue.selection : appTile.hovered ? "#262626" : "transparent"
                                border.width: appList.activeFocus && cell.index === appList.currentIndex ? 1 : 0
                                border.color: Blue.accent
                            }
                            contentItem: Column {
                                spacing: 6
                                topPadding: 4
                                AppGlassIcon {
                                    id: gridIcon
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: appList.width < 450 ? 49 : 63
                                    height: width
                                    artwork: appLauncher.icon(cell.modelData)
                                    appKey: appLauncher.iconKey(cell.modelData)
                                    desktopId: cell.modelData.id
                                    rimVisible: false
                                    fallbackLabel: cell.modelData.name
                                    illuminated: appTile.hovered || (appList.activeFocus && cell.index === appList.currentIndex)
                                    solidSurface: bar.solidSurfaces
                                }
                                Text {
                                    width: parent.width
                                    text: cell.modelData.name
                                    textFormat: Text.PlainText
                                    horizontalAlignment: Text.AlignHCenter
                                    color: bar.ink; font.family: bar.face; font.pixelSize: 12
                                    elide: Text.ElideRight
                                }
                            }
                            TapHandler {
                                acceptedButtons: Qt.RightButton
                                onTapped: point => {
                                    appList.currentIndex = cell.index;
                                    appLauncher.openPinMenu(cell.modelData, appTile, point.position.x, point.position.y);
                                }
                            }
                            onClicked: appLauncher.launch(cell.modelData)
                        }
                    }
                }
            }
            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: "#33ffffff" }
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                Label {
                    Layout.fillWidth: true; elide: Text.ElideRight
                    text: appDock.pinStore.status || "Arrow keys  Select    ↵  Open    ·    Right-click to pin"
                    color: bar.quiet; font.pixelSize: 11
                }
                Label { text: "Esc  Close"; color: bar.quiet; font.pixelSize: 11 }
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
            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: "#24e0e0e0" }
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
        function previewDockWindowMenu(app: string): void { appDock.previewWindowMenu(app); }
        function hideDockWindowMenu(): void { appDock.hideWindowMenu(); }
        function dockPolishState(): string { return JSON.stringify(appDock.polishState()); }
        function toggledMenuState(name: string): string {
            const trigger = ({date: dateTrigger, network: networkTrigger, battery: batteryTrigger, usage: usage, power: powerTrigger, launcher: archTrigger})[name];
            if (!trigger) return "{}";
            trigger.click();
            return JSON.stringify({open: trigger.selected ?? appLauncher.visible, pinned: bar.keyboardPinned});
        }
        function showUsage(): void { bar.openPane(usageDrawer, true); }
        function hideUsage(): void { usageDrawer.visible = false }
        function showWifi(): void { bar.openPane(wireless, true); }
        function showBattery(): void { bar.openPane(battery, true); }
        function showDate(): void { bar.openPane(dateDrawer, true); }
        function hideControls(): void { wireless.visible = false; battery.visible = false; dateDrawer.visible = false; }
        function controlRect(name: string): string {
            const item = ({date: dateTrigger, network: networkTrigger, wifi: networkTrigger, ethernet: networkTrigger, battery: batteryTrigger, usage: usage, power: powerTrigger, arch: archTrigger, firstWorkspace: pacSlots.itemAt(0)})[name];
            if (!item) return "";
            const p = item.mapToItem(bar.contentItem, 0, 0);
            return JSON.stringify([p.x,p.y,item.width,item.height]);
        }
        function hoverState(): string {
            return JSON.stringify([wireless, battery, dateDrawer, usageDrawer].map(p =>
                [p.visible, p.triggerHovered, p.pointerInside]).concat([[closeDelay.running, openDelay.running]]));
        }
        function showPowerMenu(): void { bar.openPane(powerMenu, true); }
        function hidePowerMenu(): void { powerMenu.visible = false; }
        function showLauncher(): void { bar.openPane(appLauncher, true); }
        function hideLauncher(): void { appLauncher.visible = false; }
        function toggleLauncher(): void {
            if (appLauncher.visible) appLauncher.visible = false;
            else bar.openPane(appLauncher, true);
        }
        function launcherSearch(query: string): string {
            appSearch.text = query;
            return JSON.stringify({ count: appLauncher.matches.length, first: appLauncher.matches[0]?.name ?? "" });
        }
        function launcherGridState(): string {
            return JSON.stringify({columns: appList.columns, resultCount: appList.count,
                index: appList.currentIndex, rows: appList.visibleRows, capacity: appList.visibleRows * appList.columns,
                gridHeight: appList.height, topOpacity: appLauncher.materialTopOpacity, bottomOpacity: appLauncher.materialBottomOpacity, iconSide: appList.currentItem?.themedIcon.width ?? 0});
        }
        function launcherState(): string {
            return JSON.stringify([appLauncher.visible, appLauncher.width, appLauncher.height,
                appLauncher.implicitHeight, appSearch.activeFocus, bar.keyboardPinned]);
        }
        function applicationCount(): int { return appLauncher.matches.length; }
        function launcherIconState(): string {
            const icon = appList.currentItem?.themedIcon;
            return JSON.stringify({ key: icon?.appKey ?? "", rim: icon?.rimVisible ?? null,
                ready: icon?.artworkReady ?? false, tint: String(icon?.tint ?? "") });
        }
        function workspaceWidths(): string {
            return JSON.stringify(bar.workspaceNumbers.map((n,i) => [n,pacSlots.itemAt(i)?.width ?? 0]));
        }
        function workspaceState(): string { return JSON.stringify(bar.workspaceNumbers.map(n => [n,bar.workspaceCharacter(n)])); }
        function workspaceList(): string { return bar.workspaceNumbers.join(","); }
        function usageResetState(): string {
            return JSON.stringify({menu: usageCard.displayedResets(), notificationCenter: centerUsageCard.displayedResets(),
                menuHeight: usageCard.height, centerHeight: centerUsageCard.height});
        }
        function notificationPreviewState(): string {
            return JSON.stringify({history: dateDrawer.items.map(n => n.id),
                banners: noticeBanners.records.map(n => n.id), visible: noticeBanners.visible,
                crestReady: brandCrest.status === Image.Ready});
        }
        function systemMonitorState(): string {
            return JSON.stringify({windowCount: bar.monitorWindows.length, sampleCount: appLoadList.samples.length,
                rowLimit: appLoadList.rowsOnScreen, aiHeight: centerUsageCard.height,
                aiNaturalHeight: centerUsageCard.implicitHeight,
                processCount: appLoadList.samples.reduce((n, app) => n + (app.processes?.length ?? 0), 0),
                dataLoaded: Array.isArray(bar.systemStats.apps)});
        }
        function notificationCount(): int { return notices.trackedNotifications.values.length; }
        function testTopNotification(): int { return bar.testMode ? (dateDrawer.notice?.id ?? -1) : -1; }
        function testDismissTop(): void { if (bar.testMode) dateDrawer.dismissTop(); }
        function testClearStack(): void { if (bar.testMode) dateDrawer.clearStack(); }
        function powerAvailable(): bool { return bar.powerReady; }
        function performanceAvailable(): bool { return PowerProfiles.hasPerformanceProfile; }
        function dockIconsReady(): int { return appDock.loadedIconCount(); }
        function dockPinsState(): string {
            return JSON.stringify({ ready: appDock.pinStore.ready, configured: appDock.pinStore.ids,
                entries: appDock.pins.map(entry => ({id: entry.id, key: appDock.appKey(entry),
                    hasCommand: entry.command.length > 0, terminal: entry.runInTerminal})),
                context: pinMenu.visible ? pinAction.text : "" });
        }
        function gaugeState(): string {
            return JSON.stringify({ ready: usageGauge.hasReading, fraction: usageGauge.fraction,
                width: usageGauge.width, height: usageGauge.height });
        }
        function accentState(): string {
            return JSON.stringify({accent: Blue.accent, highlight: bar.accent, selection: Blue.selection,
                launcherFocus: String(appSearch.background.border.color), launcherSelection: String(appSearch.selectionColor)});
        }
        function materialState(): string {
            return JSON.stringify([menuMaterial, appDock.trayMaterial].map(
                m => [m.rimVisible, m.border.width, m.topOpacity, m.bottomOpacity, m.solidSurface]));
        }
        function dockState(): string {
            return JSON.stringify({ fills: appDock.appFillsScreen, shown: appDock.shown, edge: appDock.edgeReveal,
                autoHide: appDock.autoHide, windows: appDock.workspaceWindowCount,
                inReveal: appDock.pointerInReveal, inHold: appDock.pointerInHold, bufferHeight: appDock.bufferHeight,
                revealHeight: appDock.revealHeight, bodyHeight: appDock.bodyHeight, width: appDock.width });
        }
        function detailState(): string {
            return JSON.stringify({ antigravity: bar.antigravityQuota.state ?? null, codexRows: bar.codexRows.length, center: dateDrawer.visible, usageMenu: usageDrawer.visible, usageHeight: usageDrawer.height, width: dateDrawer.width, height: dateDrawer.height,
                stats: Object.keys(bar.systemStats).length, notifications: dateDrawer.items.length, left: centerLeft.height, right: centerRight.height, wifiHeight: wireless.height,
                selectedWifi: !!wireless.selectedNetwork, media: {
                    brightness: dateDrawer.brightness, volume: dateDrawer.outputAudio?.volume ?? null,
                    columns: mediaControls.columns, height: mediaControls.height
                } });
        }
        function previewWifiForm(): void {
            if (bar.testMode) { bar.openPane(wireless, true); wireless.selectedNetwork = bar.testNetwork; }
        }
        function closeWifiForm(): void { if (bar.testMode) wireless.selectedNetwork = null; }
        function wifiAvailable(): bool { return bar.wifiDevice !== null; }
        function networkAndBatteryState(): string {
            return JSON.stringify({ networkIcon: networkTrigger.glyph, ethernetIcon: networkTrigger.glyph === "ethernet", link: bar.ethernetLinked,
                ethernet: bar.ethernetStatus, speed: bar.ethernetSpeed, networkMenu: wireless.visible,
                batteryPercent: batteryTrigger.charge, batteryLabel: bar.batteryText, batteryMenu: battery.visible });
        }
    }
}
