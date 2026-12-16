import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import "DesktopInteractions.js" as Desktop
import "DesktopPalette.js" as Blue

PanelWindow {
    id: dock
    property bool reduceMotion: false
    property bool solidSurfaces: false
    anchors { bottom: true }
    implicitWidth: row.implicitWidth + 18
    readonly property int trayHeight: 59
    readonly property int bodyHeight: 69
    readonly property int revealHeight: 3
    readonly property int bufferHeight: Math.ceil(trayHeight / 3)
    implicitHeight: bodyHeight + bufferHeight
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "rose-dock-preview"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    color: "transparent"
    property bool edgeReveal: false
    readonly property var dockMonitor: screen ? Hyprland.monitorFor(screen) : null
    property var clientGeometry: []
    readonly property var workspaceWindows: {
        const workspace = dockMonitor?.activeWorkspace?.id ?? Hyprland.focusedWorkspace?.id;
        const special = dockMonitor?.lastIpcObject?.specialWorkspace?.id ?? 0;
        const monitor = dockMonitor?.id;
        return clientGeometry.filter(w => (monitor === undefined || w.monitor === monitor) &&
            (w.pinned || w.workspace === workspace || (special !== 0 && w.workspace === special)));
    }
    readonly property int workspaceWindowCount: workspaceWindows.length
    Process {
        id: inspectWindow
        command: ["/usr/bin/hyprctl", "-j", "clients"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    if (Array.isArray(data)) dock.clientGeometry = data.filter(w => w.mapped !== false && !w.hidden)
                        .map(w => ({monitor: w.monitor, workspace: w.workspace?.id, pinned: w.pinned,
                            size: w.size, floating: w.floating, fullscreen: w.fullscreen, fullscreenClient: w.fullscreenClient}));
                } catch (_) {}
            }
        }
        Component.onCompleted: running = true
    }
    Timer {
        id: refreshGeometry
        interval: 95
        onTriggered: {
            if (inspectWindow.running) restart();
            else inspectWindow.running = true;
        }
    }
    Connections {
        target: Hyprland
        function onActiveToplevelChanged() { refreshGeometry.restart(); }
        function onFocusedWorkspaceChanged() { refreshGeometry.restart(); }
        function onRawEvent(event) {
            if (["activewindow","activewindowv2","fullscreen","openwindow","closewindow","movewindow",
                 "movewindowv2","changefloatingmode","activespecial","activespecialv2","pin","monitoradded","monitorremoved","configreloaded"].includes(event.name))
                refreshGeometry.restart();
        }
    }
    readonly property bool appFillsScreen: workspaceWindows.some(w =>
        (w.fullscreen ?? 0) > 0 || (w.fullscreenClient ?? 0) > 0 ||
        (!w.floating && w.size?.length === 2 && screen &&
            w.size[0] >= screen.width * 0.94 && w.size[1] >= screen.height * 0.86))
    readonly property bool autoHide: appFillsScreen || workspaceWindowCount > 1
    readonly property bool shown: !autoHide || edgeReveal
    readonly property bool pointerInReveal: dockHover.hovered &&
        dockHover.point.position.y >= inputArea.height - revealHeight
    readonly property bool pointerInHold: edgeReveal && dockHover.hovered
    onAutoHideChanged: if (!autoHide) edgeReveal = false
    mask: Region { item: inputArea }
    Timer {
        id: hideDelay
        interval: 200
        running: dock.autoHide && dock.edgeReveal && !dockHover.hovered && !windowMenu.visible
        onTriggered: dock.edgeReveal = false
    }

    function loadedIconCount() {
        let count = 0;
        for (let i = 0; i < tiles.count; ++i) if (tiles.itemAt(i)?.artworkReady) ++count;
        return count;
    }

    property bool testMode: false
    readonly property var pinStore: savedPins
    readonly property var entries: Array.from(DesktopEntries.applications.values)
    readonly property var pins: savedPins.ids.map(id => entryFor(id)).filter(entry => entry !== null)
    readonly property var openWindows: Array.from(ToplevelManager.toplevels.values)
    readonly property var dockEntries: {
        const seen = new Set();
        for (const entry of pins)
            for (const match of windowsFor(entry, openWindows)) seen.add(match);
        const transient = [];
        for (const window of openWindows) {
            if (transient.length + pins.length >= savedPins.limit) break;
            if (seen.has(window)) continue;
            const entry = entries.find(candidate => windowsFor(candidate, [window]).length);
            if (!entry) continue;
            transient.push(entry);
            for (const match of windowsFor(entry, openWindows)) seen.add(match);
        }
        return [...pins, ...transient];
    }
    DockPins {
        id: savedPins
        limit: Math.max(4, Math.min(24, Math.floor(((dock.screen?.width ?? 1000) - 92) / 53)))
    }

    function entryFor(id) {
        const normalized = savedPins.normalized(id);
        return entries.find(entry => savedPins.normalized(entry.id) === normalized) ?? null;
    }
    function appKey(entry) {
        const keys = {"org.gnome.nautilus":"files", "nautilus":"files", "thunar":"files",
            "org.xfce.thunar":"files", "kitty":"terminal", "net.kovidgoyal.kitty":"terminal",
            "firefox":"firefox", "org.mozilla.firefox":"firefox", "chatgpt":"chatgpt", "com.openai.chatgpt":"chatgpt"};
        return keys[savedPins.normalized(entry.id)] ?? keys[savedPins.normalized(entry.icon)] ?? "";
    }
    function appArtwork(entry) {
        const key = appKey(entry);
        if (key === "firefox") return "file:///usr/share/icons/hicolor/128x128/apps/firefox.png";
        if (key === "chatgpt") return "file:///usr/share/pixmaps/chatgpt.png";
        return entry.icon ? Quickshell.iconPath(entry.icon, true) : "";
    }
    function windowsFor(entry, toplevels) {
        const key = appKey(entry);
        const aliases = [entry.id, entry.startupClass].concat(({
            files: ["nautilus", "org.gnome.nautilus"],
            terminal: ["kitty", "net.kovidgoyal.kitty"],
            firefox: ["firefox", "org.mozilla.firefox"],
            chatgpt: ["chatgpt", "com.openai.chatgpt"]
        })[key] ?? []).map(value => savedPins.normalized(value)).filter(Boolean);
        return Array.from(toplevels).filter(window => aliases.includes(savedPins.normalized(window.appId)));
    }
    function compositorWindow(window) {
        if (!window || !Hyprland.usingLua) return null;
        return Array.from(Hyprland.toplevels.values).find(handle => handle.wayland === window) ?? null;
    }
    function parkedWindow(window) {
        const handle = compositorWindow(window);
        return Desktop.restoreSelector(handle?.address, handle?.workspace?.name);
    }
    function canPark(window) {
        const handle = compositorWindow(window);
        return !!handle && handle.workspace?.id > 0 && !(handle.lastIpcObject?.pinned ?? false)
            && /^(?:0x)?[0-9a-f]{1,16}$/i.test(handle.address);
    }
    function parkWindow(window) {
        if (testMode || !canPark(window)) return false;
        const handle = compositorWindow(window);
        const address = handle.address.replace(/^0x/i, "");
        Hyprland.dispatch('hl.dsp.window.move({window="address:0x' + address + '", workspace="special:archtheme1-minimized-' +
            handle.workspace.id + '", follow=false})');
        return true;
    }
    function windowIsMinimized(window) { return window?.minimized || !!parkedWindow(window); }
    function activateWindow(window) {
        const target = parkedWindow(window);
        if (target && Hyprland.usingLua) {
            Hyprland.dispatch('hl.dsp.window.move({window="address:' + target.address + '", workspace=' +
                target.workspace + ', follow=true})');
        } else {
            Desktop.activateWindow(window);
        }
    }
    function openApp(entry, windows) {
        if (!entry || testMode) return;
        const running = windows?.find(w => w.activated) ?? windows?.find(w => !windowIsMinimized(w)) ?? windows?.[0];
        if (running) { activateWindow(running); return; }
        if (entry.runInTerminal && entry.command.length) {
            Quickshell.execDetached({command: ["/usr/bin/kitty", ...entry.command], workingDirectory: entry.workingDirectory});
        } else {
            entry.execute();
        }
    }

    readonly property string trashLocation: "trash:///"

    function openWindowMenu(tile) {
        if (!tile?.windows.length) return;
        windowMenu.tile = tile;
        windowMenu.visible = true;
    }

    function previewWindowMenu(id) {
        for (let i = 0; i < tiles.count; ++i) {
            const tile = tiles.itemAt(i);
            if (tile && savedPins.normalized(tile.entry.id) === savedPins.normalized(id)) {
                openWindowMenu(tile);
                return;
            }
        }
    }
    function hideWindowMenu() { windowMenu.visible = false; }

    function polishState() {
        return {trash: trashTile.visible, trashLocation: dock.trashLocation, chooser: windowMenu.visible, choices: windowMenu.windows.length,
            running: Array.from({length: tiles.count}, (_, i) => {
                const tile = tiles.itemAt(i);
                return {app: tile.entry.id, windows: tile.windows.length, dash: tile.runningDash.visible,
                    dashWidth: tile.runningDash.width, dashHeight: tile.runningDash.height};
            })};
    }

    PopupWindow {
        id: windowMenu
        property var tile: null
        readonly property var windows: tile?.windows ?? []
        anchor.item: tile
        anchor.edges: Edges.Top
        anchor.gravity: Edges.Top
        anchor.margins.top: 4
        grabFocus: true
        implicitWidth: 260
        implicitHeight: 41 + Math.min(6, windows.length) * 32 + (minimizeChoice.visible ? 34 : 0)
        color: "transparent"
        onVisibleChanged: if (visible) {
            windowList.currentIndex = 0;
            Qt.callLater(() => { if (visible) windowList.forceActiveFocus(); });
        }
        onWindowsChanged: if (!windows.length) visible = false
        function choose(window) {
            visible = false;
            if (!dock.testMode) dock.activateWindow(window);
        }
        GlassSurface {
            anchors.fill: parent
            radius: 13
            rimVisible: false
            solidSurface: dock.solidSurfaces
        }
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 8
            spacing: 3
            Label {
                Layout.fillWidth: true
                text: windowMenu.tile?.entry.name ?? "Windows"
                textFormat: Text.PlainText; elide: Text.ElideRight
                color: "#f5f7fc"; font.bold: true
            }
            ListView {
                id: windowList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: windowMenu.windows
                keyNavigationEnabled: true
                ScrollBar.vertical: ScrollBar {}
                Keys.onEscapePressed: windowMenu.visible = false
                Keys.onReturnPressed: windowMenu.choose(windowMenu.windows[currentIndex])
                Keys.onEnterPressed: windowMenu.choose(windowMenu.windows[currentIndex])
                delegate: Button {
                    id: windowChoice
                    required property var modelData
                    required property int index
                    width: ListView.view.width
                    height: 32
                    hoverEnabled: true
                    text: modelData.title || windowMenu.tile?.entry.name || "Window"
                    Accessible.name: text + (dock.windowIsMinimized(modelData) ? ", minimized" : modelData.activated ? ", active" : "")
                    contentItem: Label {
                        text: windowChoice.text + (dock.windowIsMinimized(windowChoice.modelData) ? "  ·  Minimized" : "")
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        verticalAlignment: Text.AlignVCenter
                        color: "#f5f7fc"
                    }
                    background: Rectangle {
                        radius: 7
                        color: windowChoice.hovered || windowList.currentIndex === windowChoice.index ? Blue.selection : "transparent"
                    }
                    onClicked: windowMenu.choose(modelData)
                    onHoveredChanged: if (hovered) windowList.currentIndex = index
                }
            }
            GlassMenuRow {
                id: minimizeChoice
                Layout.fillWidth: true
                visible: dock.canPark(windowMenu.windows[windowList.currentIndex])
                text: "Minimize selected window"
                onClicked: {
                    const window = windowMenu.windows[windowList.currentIndex];
                    windowMenu.visible = false;
                    dock.parkWindow(window);
                }
            }
        }
    }

    readonly property var trayMaterial: dockMaterial

    Item {
        id: inputArea
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: !dock.autoHide ? dock.bodyHeight : dock.edgeReveal ? dock.height : dock.revealHeight
        HoverHandler {
            id: dockHover
            blocking: false
            onHoveredChanged: if (hovered && dock.autoHide && !dock.edgeReveal) dock.edgeReveal = true
        }
        Item {
            id: dockBody
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: dock.bodyHeight
            visible: dock.shown
            GlassSurface {
                id: dockMaterial
                anchors { left: parent.left; right: parent.right; top: parent.top }
                height: dock.trayHeight
                visible: dock.shown
                radius: 19
                solidSurface: dock.solidSurfaces
                rimVisible: false
                upperTone: "#202020"
                lowerTone: "#080808"
                topOpacity: 0.62
                bottomOpacity: 0.73
            }
            RowLayout {
                id: row
                anchors.horizontalCenter: parent.horizontalCenter
                y: 4
                visible: dock.shown
                spacing: 4
                Repeater {
                    id: tiles
                    model: dock.dockEntries
                    delegate: Button {
                        id: tile
                        required property var modelData
                        readonly property var entry: modelData
                        readonly property var windows: dock.windowsFor(modelData, dock.openWindows)
                        readonly property alias iconReady: appIcon.artworkReady
                        readonly property alias runningDash: runningDash
                        readonly property bool artworkReady: appIcon.artworkReady
                        Accessible.name: modelData.name + (windows.length > 0 ? ', running' : '')
                        enabled: !!entry || windows.length > 0
                        hoverEnabled: true
                        Layout.preferredWidth: 49
                        Layout.preferredHeight: 50
                        background: Rectangle {
                            radius: 12
                            color: tile.hovered || tile.visualFocus ? "#292929" : "transparent"
                            border.width: tile.visualFocus ? 2 : 0
                            border.color: "#e7e7e7"
                        }
                        contentItem: Item {
                            AppGlassIcon {
                                id: appIcon
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: 0
                                width: 37
                                height: 37
                                artwork: dock.appArtwork(tile.modelData)
                                appKey: dock.appKey(tile.modelData)
                                desktopId: tile.modelData.id
                                fallbackLabel: tile.modelData.name
                                illuminated: tile.hovered || tile.visualFocus
                                solidSurface: dock.solidSurfaces
                                rimVisible: false
                                scale: tile.hovered && !dock.reduceMotion ? 1.07 : 1
                                Behavior on scale { enabled: !dock.reduceMotion; NumberAnimation { duration: 100 } }
                            }
                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                id: runningDash
                                anchors.bottom: parent.bottom
                                width: 11
                                height: 3
                                radius: 2
                                color: tile.windows.some(w => w.activated) ? Blue.highlight : "#d8d8d8"
                                visible: tile.windows.length > 0
                            }
                        }
                        TapHandler {
                            acceptedButtons: Qt.RightButton
                            onTapped: dock.openWindowMenu(tile)
                        }
                        Keys.onPressed: event => {
                            if (event.key === Qt.Key_Menu || (event.key === Qt.Key_F10 && event.modifiers & Qt.ShiftModifier)) {
                                dock.openWindowMenu(tile);
                                event.accepted = true;
                            }
                        }
                        onClicked: dock.openApp(entry, windows)
                    }
                }
                Rectangle {
                    visible: trashTile.visible && dock.dockEntries.length > 0
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: 29
                    Layout.leftMargin: 3
                    Layout.rightMargin: 3
                    color: "#32ffffff"
                }
                Button {
                    id: trashTile
                    Accessible.name: "Open Trash"
                    hoverEnabled: true
                    Layout.preferredWidth: 46
                    Layout.preferredHeight: 50
                    background: Rectangle {
                        radius: 12
                        color: trashTile.hovered || trashTile.visualFocus ? "#292929" : "transparent"
                    }
                    contentItem: GlassGlyph {
                        symbol: "trash"
                        sourceSize.width: 34
                        sourceSize.height: 34
                    }
                    onClicked: if (!dock.testMode)
                        Quickshell.execDetached(["/usr/bin/nautilus", "--new-window", dock.trashLocation])
                }
            }
        }
    }
}
