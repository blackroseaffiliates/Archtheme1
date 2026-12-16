.pragma library

function preferredWindow(windows) {
    return windows?.find(w => w.activated) ?? windows?.find(w => !w.minimized) ?? windows?.[0] ?? null;
}

function activateWindow(window) {
    if (!window) return;
    if (window.minimized) window.minimized = false;
    window.activate();
}

function networkGlyph(wired, wifiEnabled, wifiConnected) {
    return wired ? "ethernet" : wifiEnabled && wifiConnected ? "wifi" : "wifi-off";
}

function shouldOpenMenu(visible, pinned) {
    return !(visible && pinned);
}

function shouldCloseMenu(visible, pinned, dismissOnDeparture, triggerHovered, pointerInside) {
    return visible && (!pinned || dismissOnDeparture) && !triggerHovered && !pointerInside;
}

function restoreSelector(address, workspaceName) {
    const flags = /^special:archtheme1-minimized-([1-9][0-9]{0,8})$/.exec(workspaceName ?? "");
    const hex = /^(?:0x)?([\da-f]{1,16})$/i.exec(address ?? "");
    return flags && hex ? {address: "0x" + hex[1], workspace: Number(flags[1])} : null;
}
