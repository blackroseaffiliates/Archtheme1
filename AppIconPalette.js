.pragma library

// Generated from installed artwork by tools/refresh-icon-tints.
const desktopTints = {
    "ai.lmstudio.lmstudio.local": "#463b83",
    "ai.opencode.desktop.local": "#41464d",
    "app.zen_browser.zen": "#41464d",
    "btop": "#830e0e",
    "com.brave.browser": "#832a17",
    "com.cloudflare.warptaskbar": "#834f20",
    "com.google.antigravitydesktop.local": "#315683",
    "com.microsoft.vscode.local": "#165c83",
    "com.obsproject.studio": "#836720",
    "discord": "#393f83",
    "google-chrome": "#835b1d",
    "libreoffice-base": "#773483",
    "libreoffice-calc": "#388339",
    "libreoffice-draw": "#836832",
    "libreoffice-impress": "#834128",
    "libreoffice-math": "#83253a",
    "libreoffice-startcenter": "#41464d",
    "libreoffice-writer": "#1e5a83",
    "obsidian": "#5a4583",
    "org.flameshot.flameshot": "#760e83",
    "org.gnome.calculator": "#834a19",
    "org.gnome.calendar": "#703c83",
    "org.gnome.clocks": "#41464d",
    "org.kde.kleopatra": "#831716",
    "org.kde.kwatchgnupg": "#1e6183",
    "org.keepassxc.keepassxc": "#55833c",
    "org.localsend.localsend_app": "#0e8383",
    "org.mozilla.vpn": "#41464d",
    "org.neovim.nvim": "#538337",
    "org.nomacs.imagelounge": "#125e83",
    "org.telegram.desktop": "#216283",
    "org.torproject.torbrowser-launcher": "#652683",
    "org.torproject.torbrowser-launcher.settings": "#652683",
    "pidgin": "#7c5c83",
    "qv4l2": "#837b64",
    "qvidcap": "#837b64",
    "spotify": "#1f8343",
    "steam": "#265683",
    "tradingview": "#41464d",
    "vim": "#0e830f",
    "vlc": "#834d11",
    "wechat": "#16834a",
    "wps-office-et": "#20835f",
    "wps-office-pdf": "#832b3f",
    "wps-office-prometheus": "#832517",
    "wps-office-wpp": "#833021",
    "wps-office-wps": "#2a3f83",
    "xfce4-about": "#83730f"
};

function tileTint(key, desktopId) {
    switch (key) {
    case "files": return "#2375b5";
    case "terminal": return "#1b1c1e";
    case "firefox": return "#7a3d42";
    case "chatgpt": return "#777982";
    default:
        const exact = String(desktopId || "").toLowerCase();
        if (Object.prototype.hasOwnProperty.call(desktopTints, exact)) return desktopTints[exact];
        const id = exact.replace(/\.desktop$/, "");
        return Object.prototype.hasOwnProperty.call(desktopTints, id) ? desktopTints[id] : "#41464d";
    }
}
