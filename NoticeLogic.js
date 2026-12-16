.pragma library

function prune(records, now) {
    return records.filter(record => record.until > now);
}
function upsert(records, next, now) {
    return [next].concat(prune(records, now).filter(record => record.id !== next.id)).slice(0, 3);
}
function batteryWarning(before, after, onBattery) {
    if (!onBattery || after < 0) return 0;
    for (const level of [5, 10, 20]) {
        if (after <= level && (before > level || before < 0)) return level;
    }
    return 0;
}

function appArtwork(entries, desktopEntry, sender) {
    const normalized = value => String(value || "").trim().toLowerCase();
    const id = normalized(desktopEntry).replace(/\.desktop$/, "");
    const name = normalized(sender);
    const desktop = id && entries.find(entry => normalized(entry.id) === id ||
        normalized(entry.id).replace(/\.desktop$/, "") === id);
    const named = name && entries.find(entry => normalized(entry.name) === name);
    return desktop?.icon || named?.icon || "";
}
