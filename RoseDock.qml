import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io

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
        running: dock.autoHide && dock.edgeReveal && !dockHover.hovered
        onTriggered: dock.edgeReveal = false
    }

    function loadedIconCount() {
        let count = 0;
        for (let i = 0; i < tiles.count; ++i) if (tiles.itemAt(i)?.artworkReady) ++count;
        return count;
    }

    readonly property var pins: [
        { desktop: "thunar", iconKey: "files", iconFile: "file:///usr/share/icons/hicolor/scalable/apps/org.xfce.thunar.svg", label: "Files", aliases: ["thunar", "org.xfce.thunar"] },
        { desktop: "firefox", iconKey: "firefox", iconFile: "file:///usr/share/icons/hicolor/128x128/apps/firefox.png", label: "Firefox", aliases: ["firefox", "org.mozilla.firefox"] },
        { desktop: "kitty", iconKey: "terminal", iconFile: "file:///usr/share/icons/hicolor/scalable/apps/kitty.svg", label: "Kitty", aliases: ["kitty", "net.kovidgoyal.kitty"] },
        { desktop: "chatgpt", iconKey: "chatgpt", iconFile: "file:///usr/share/pixmaps/chatgpt.png", label: "ChatGPT", aliases: ["chatgpt", "com.openai.chatgpt", "codex"] }
    ]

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
                topOpacity: 0.74
                bottomOpacity: 0.82
            }
            RowLayout {
                id: row
                anchors.horizontalCenter: parent.horizontalCenter
                y: 4
                visible: dock.shown
                spacing: 4
                Repeater {
                    id: tiles
                    model: dock.pins
                    delegate: Button {
                        id: tile
                        required property var modelData
                        readonly property var entry: DesktopEntries.byId(modelData.desktop)
                            ?? DesktopEntries.byId(modelData.desktop + ".desktop")
                        readonly property var windows: Array.from(ToplevelManager.toplevels.values)
                            .filter(w => modelData.aliases.includes(w.appId.toLowerCase()))
                        readonly property bool artworkReady: appIcon.artworkReady
                        Accessible.name: modelData.label + (windows.length > 0 ? ', running' : '')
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
                                artwork: tile.modelData.iconFile
                                appKey: tile.modelData.iconKey
                                fallbackLabel: tile.modelData.label
                                illuminated: tile.hovered || tile.visualFocus
                                solidSurface: dock.solidSurfaces
                                rimVisible: false
                                scale: tile.hovered && !dock.reduceMotion ? 1.07 : 1
                                Behavior on scale { enabled: !dock.reduceMotion; NumberAnimation { duration: 100 } }
                            }
                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.bottom
                                width: 4
                                height: 4
                                radius: 2
                                color: "#e1e1e1"
                                visible: tile.windows.length > 0
                            }
                        }
                        onClicked: {
                            if (windows.length > 0)
                                (windows.find(w => w.activated) ?? windows[0]).activate()
                            else if (entry)
                                entry.execute()
                        }
                    }
                }
            }
        }
    }
}
