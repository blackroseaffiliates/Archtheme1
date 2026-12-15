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
    implicitHeight: 69
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "rose-dock-preview"
    WlrLayershell.layer: WlrLayer.Overlay
    color: "transparent"
    property bool edgeReveal: false
    property var activeWindow: null
    Process {
        id: inspectWindow
        command: ["/usr/bin/hyprctl", "-j", "activewindow"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const x = JSON.parse(text);
                    dock.activeWindow = x.size ? { size: x.size, floating: x.floating,
                        fullscreen: x.fullscreen, fullscreenClient: x.fullscreenClient } : null;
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
                 "movewindowv2","changefloatingmode","monitoradded","monitorremoved","configreloaded"].includes(event.name))
                refreshGeometry.restart();
        }
    }
    readonly property bool appFillsScreen: {
        if (ToplevelManager.activeToplevel?.fullscreen) return true;
        const w = activeWindow;
        if (!w) return false;
        if ((w.fullscreen ?? 0) > 0 || (w.fullscreenClient ?? 0) > 0) return true;
        return !w.floating && w.size?.length === 2 && screen &&
            w.size[0] >= screen.width * 0.94 && w.size[1] >= screen.height * 0.86;
    }
    readonly property bool shown: !appFillsScreen || edgeReveal
    mask: Region { item: inputArea }

    Item {
        id: inputArea
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: dock.shown ? dock.height : 3
        HoverHandler {
            id: edgeHover
            blocking: false
            onHoveredChanged: {
                if (hovered) { hideDelay.stop(); dock.edgeReveal = true; }
                else hideDelay.restart();
            }
        }
    }
    Timer {
        id: hideDelay
        interval: 240
        onTriggered: if (!edgeHover.hovered) dock.edgeReveal = false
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

    GlassSurface {
        id: dockMaterial
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: 59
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
