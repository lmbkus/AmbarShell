.pragma library

function key(value) {
    return (value || "").trim().replace(/\.desktop$/i, "").toLowerCase();
}

function catalog(entries) {
    const exact = new Map(), aliases = new Map();
    for (const entry of entries) {
        const id = key(entry.id);
        if (id) exact.set(id, entry);
        const startup = key(entry.startupClass);
        if (startup && !exact.has(startup)) exact.set(startup, entry);
        for (const alias of [id.split(".").pop(), key(entry.name)]) {
            if (alias && !aliases.has(alias)) aliases.set(alias, entry);
        }
    }
    return {exact, aliases};
}

function resolve(window, index, lookup, iconPath) {
    const ipc = window.lastIpcObject;
    const ids = [window.wayland?.appId, ipc?.class, ipc?.initialClass]
        .filter((id, i, values) => id && id.trim() && values.indexOf(id) === i)
        .map(id => id.trim().replace(/\.desktop$/i, ""));
    let name = "", icon = "";
    for (const find of [id => index.exact.get(key(id)), lookup,
                        id => index.aliases.get(key(id).split(".").pop())]) {
        for (const id of ids) {
            const entry = find(id);
            if (!entry) continue;
            if (!name) name = entry.name;
            if (entry.icon && iconPath) icon = iconPath(entry.icon, true);
            if (icon || !iconPath) break;
        }
        if (icon || (name && !iconPath)) break;
    }
    if (iconPath && !icon) {
        for (const id of ids) {
            for (const candidate of [id, key(id), key(id).split(".").pop()]) {
                if (/^[\w.+-]+$/.test(candidate)) icon = iconPath(candidate, false);
                if (icon) break;
            }
            if (icon) break;
        }
    }
    return {name: name || ids[0]?.split(".").pop() || "", icon};
}

function collect(workspaces, index, lookup, iconPath) {
    const result = {};
    for (const ws of workspaces) {
        const windows = ws.toplevels.values;
        if (!windows.length) continue;
        const last = ws.lastIpcObject?.lastwindow;
        const focused = windows.find(w => w.activated)
            || (last && windows.find(w => w.address === last)) || windows[0];
        const primary = resolve(focused, index, lookup, iconPath);
        const apps = [primary];
        let icon = primary.icon;
        if (iconPath && windows.length > 1) {
            for (const other of windows) {
                if (other === focused) continue;
                const candidate = resolve(other, index, lookup, iconPath);
                if (!icon) icon = candidate.icon;
                if (!apps.some(item => item.name === candidate.name && item.icon === candidate.icon))
                    apps.push(candidate);
            }
        }
        result[ws.id] = {name: primary.name, icon, apps};
    }
    return result;
}
