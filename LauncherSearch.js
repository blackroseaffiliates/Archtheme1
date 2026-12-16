.pragma library

function normalize(value) { return String(value ?? "").toLocaleLowerCase(); }
function normalizeId(value) { return normalize(value).replace(/\.desktop$/, ""); }

function find(entries, query, pins) {
    const needle = normalize(query).trim();
    const terms = needle.split(/\s+/).filter(Boolean);
    const commonNames = {"org.gnome.nautilus": "file manager finder folders", "kitty": "terminal console"};
    const pinOrder = Array.from(pins ?? []).map(normalizeId);
    return Array.from(entries)
        .filter(entry => entry.name && entry.command?.length)
        .map(entry => {
            const name = normalize(entry.name);
            const id = normalizeId(entry.id);
            const other = [entry.genericName, entry.comment, id, commonNames[id],
                ...Array.from(entry.keywords ?? []), ...Array.from(entry.categories ?? [])]
                .map(normalize).join(" ");
            const matches = terms.every(term => (name + " " + other).includes(term));
            const pin = pinOrder.indexOf(id);
            const rank = !matches ? 0 : !terms.length ? (pin >= 0 ? pinOrder.length - pin + 1 : 1)
                : name === needle ? 4 : name.startsWith(needle) ? 3 : terms.every(term => name.includes(term)) ? 2 : 1;
            return {entry, rank};
        })
        .filter(result => result.rank > 0)
        .sort((a,b) => b.rank - a.rank || a.entry.name.localeCompare(b.entry.name))
        .map(result => result.entry);
}

function nextIndex(current, dx, dy, columns, count) {
    if (!count) return -1;
    if (current < 0 || current >= count) return 0;
    const row = Math.floor(current / columns);
    const col = current % columns;
    const nextRow = row + dy;
    if (nextRow < 0 || nextRow * columns >= count) return current;
    const nextCol = col + dx;
    if (nextCol < 0 || nextCol >= columns) return current;
    const next = nextRow * columns + nextCol;
    if (next >= count) return dy ? count - 1 : current;
    return next;
}
