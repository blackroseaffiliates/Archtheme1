import Quickshell
import Quickshell.Io

Scope {
    id: store
    property var defaults: ["org.gnome.Nautilus", "firefox", "kitty", "chatgpt"]
    property var ids: defaults
    property var pending: null
    property bool ready: false
    property string status: ""
    property string path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/archtheme1-dock-pins.json"
    property int limit: 24

    function normalized(id) { return String(id || "").replace(/\.desktop$/i, "").toLowerCase(); }
    function valid(id) { return typeof id === "string" && /^[A-Za-z0-9_.-]{1,160}$/.test(id); }
    function has(id) { return ids.some(current => normalized(current) === normalized(id)); }
    function toggle(id) {
        if (!ready || pending !== null || !valid(id)) return;
        const exists = has(id);
        if (!exists && ids.length >= limit) { status = "Dock is full. Unpin an app first."; return; }
        pending = exists ? ids.filter(current => normalized(current) !== normalized(id)) : ids.concat([id]);
        status = "";
        file.setText(JSON.stringify(pending, null, 2) + "\n");
    }

    FileView {
        id: file
        path: store.path
        atomicWrites: true
        printErrors: false
        onLoaded: {
            try {
                const data = JSON.parse(text());
                if (!Array.isArray(data) || !data.every(store.valid)) throw new Error("Invalid pin list");
                const deduplicated = [];
                for (const id of data) {
                    if (!deduplicated.some(other => store.normalized(other) === store.normalized(id)))
                        deduplicated.push(id);
                }
                store.ids = deduplicated;
                store.ready = true;
            } catch (_) {
                store.status = "Dock pin settings could not be read.";
            }
        }
        onLoadFailed: error => {
            store.ready = error === FileViewError.FileNotFound;
            if (!store.ready) store.status = "Dock pin settings could not be opened.";
        }
        onSaved: if (store.pending !== null) {
            store.status = store.pending.length > store.ids.length ? "Pinned to Dock" : "Removed from Dock";
            store.ids = store.pending;
            store.pending = null;
        }
        onSaveFailed: {
            store.pending = null;
            store.status = "Could not save the dock pins.";
        }
    }
}
