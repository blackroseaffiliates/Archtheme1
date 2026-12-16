# Archtheme1

A dark, macOS-inspired Quickshell theme for Arch Linux and Hyprland. This repository is the recovery copy of the first desktop theme, not a full machine backup.

- Dark frosted bar and menus, centered app search and confirmed power controls.
- Pac-Man marks the current workspace; ghosts mark occupied workspaces; compact dots mark empty pinned slots.
- A floating dock, calendar, local notifications, system monitor, and brightness and volume sliders. The menu bar includes Wi-Fi, battery profiles, and optional live Codex and Antigravity quota.

## Restore on a new Arch machine

Tested with Hyprland 0.57.2 and Quickshell 0.3.2. Use a fully updated Arch installation and official packages.

Install the desktop dependencies you need from Arch's repositories: `hyprland`, `quickshell`, `python`, `kitty`, `networkmanager`, `brightnessctl`, `pipewire`, `wireplumber`, and `power-profiles-daemon`. The theme uses Adwaita Sans if that font is installed. It does not change how you manage your system's NetworkManager or display manager.

```sh
mkdir -p "$HOME/.config/quickshell"
git clone https://github.com/blackroseaffiliates/Archtheme1.git "$HOME/.config/quickshell/archtheme1"
qs -n -p "$HOME/.config/quickshell/archtheme1/shell.qml"
```

Run the preview in Hyprland. Stop other bars first to avoid overlapping surfaces. Quickshell owns the desktop notification inbox while this theme is running; don't start it alongside a separate notification daemon. Stop the preview with Ctrl+C in the launching terminal.

To start it automatically, add this line once at the end of your existing `~/.config/hypr/hyprland.lua`. Do not replace your Hyprland config. Remove any prior autostart for a different copy of this same theme to avoid duplicate bars.

```lua
dofile((os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/quickshell/archtheme1/hyprland/archtheme1.lua")
```

The snippet enables the menu bar and dock at login and supplies its frosted layer rules. It also sets Hyprland's shared blur radius and passes, which can affect other surfaces that already use blur. It sets focused, unfocused, and fullscreen window opacity to 96%, 93%, and 98%, respectively. It does not change keymaps or monitor layout. Remove the `dofile` line to undo integration.

If you use a custom `XDG_CONFIG_HOME`, clone into its `quickshell/archtheme1` folder instead. The Arch icon is loaded from Arch's installed filesystem artwork; it is not bundled here.

### Optional desktop integration

- For the optional side-by-side floating window layout, load `hyprland/floating-apps.lua` from your Hyprland config. It applies only to Kitty and GNOME Files (or Thunar if installed). Other apps still tile.
- Bind your app launcher shortcut to `qs ipc -p "$HOME/.config/quickshell/archtheme1/shell.qml" call preview toggleLauncher`, adjusting the path if you cloned elsewhere.
- The original Files and Terminal SVGs in `glass-icons/` can also be used in a user-local GTK icon theme. Use the folder artwork for `org.gnome.Nautilus`, `org.xfce.thunar`, and `folder`, and the Terminal artwork for `kitty` and `utilities-terminal`; inherit Adwaita and hicolor for all other icons. The repository does not automatically install user GTK settings or modify SDDM or the lock screen.

- For macOS-style GTK window buttons, copy `gtk/window-controls.css` into your user config for GTK 3 or GTK 4 and import it at the top of that toolkit’s `gtk.css`. Set `gtk-decoration-layout=close,minimize,maximize:` under `[Settings]`. This applies to apps that use GTK title bars; Qt and custom chrome do not inherit it.

- Optional Kitty cursor animation: install Arch’s `shader-slang` package, copy the two files in `kitty/shaders/` into your Kitty configuration’s `shaders/` directory, and set `cursor_trail 1`, `cursor_trail_start_threshold 1`, `cursor_shape block`, and `custom_shaders liquid-bridge` in `kitty.conf`. The effect retracts when cursor movement stops; it is not a global key listener.

- For rimless GTK headers, copy `gtk/rimless-surfaces.css` into your user GTK config and import it at the top of `gtk.css`. It removes ornamental top edges from standard GTK headers without changing controls or app chrome outside GTK.

### Optional services

- Wi-Fi uses your running NetworkManager service. Supported personal networks prompt inline through Quickshell and NetworkManager. The optional network settings shortcut uses `nmtui`.
- Battery modes are shown according to what `power-profiles-daemon` and your hardware offer.
- Live quota is optional. When the panels open, the theme reads limits from an already-signed-in Codex (via its app-server) or Antigravity CLI (via its usage command). The theme does not store credentials or provide sign-in.
- If Quickshell warns that it was built against a different Qt patch release, use Arch's matching packages when available. The snapshot does not install or modify Qt.

## Launcher tiles and Notification Center

Launchpad and the Dock use the same rounded app tiles. Brand colors are sampled from installed artwork in a separate, optional tool, not while Quickshell renders. New or artwork-free apps fall back to charcoal. To refresh the preset after changing your installed icon theme or apps, run `tools/refresh-icon-tints` from the checkout. It needs a C++ compiler, `pkg-config`, Qt 6 development files, and Python; none of these build tools is needed just to use the theme.

Notification Center stays open while the pointer moves between the date and the panel. The Top Apps card shows two rows at a time, ranks by RAM and reports whole-machine CPU share. Expand an app and scroll to see its subprocesses. A confirmed stop is available only for a verified web renderer; it can reload tabs or discard unsaved input. Main app processes, agent helpers, graphics and services are not stoppable from the panel.

Personal icon overrides and third-party artwork are separate from this checkout. Stock app artwork remains the fallback, and restoring the theme does not require the Icon-Icons MCP.

## Recovery checkpoints

Keep a local checkpoint after each verified change. Push verified changes only after the owner explicitly approves that push. Public visibility is for viewing and forking; do not add collaborators or enable third-party write automation.

This repository intentionally excludes personal dotfiles, keymaps, credentials, runtime data, local backups, and wallpapers.
