# Archtheme1

A dark, macOS-inspired Quickshell theme for Arch Linux and Hyprland. This repository is the recovery copy of the first desktop theme, not a full machine backup.

- Dark frosted bar and menus, centered app search and confirmed power controls.
- Pac-Man marks the current workspace; ghosts mark occupied workspaces; compact dots mark empty pinned slots.
- Wi-Fi, battery profiles, calendar, local notifications, and optional live Codex quota. Claude and Antigravity are shortcuts, not live meters.

## Restore on a new Arch machine

Tested with Hyprland 0.57.2 and Quickshell 0.3.2. Use a fully updated Arch installation and official packages.

Install the desktop dependencies you need from Arch's repositories: `hyprland`, `quickshell`, `python`, `kitty`, `networkmanager`, and `power-profiles-daemon`. The theme uses Adwaita Sans if that font is installed. It does not change how you manage your system's NetworkManager or display manager.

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

The snippet enables the bar at login and supplies its frosted layer rules. It also sets Hyprland's shared blur radius and passes, which can affect other surfaces that already use blur. It does not change keymaps, application opacity, or monitor layout. Remove the `dofile` line to undo integration.

If you use a custom `XDG_CONFIG_HOME`, clone into its `quickshell/archtheme1` folder instead. The Arch icon is loaded from Arch's installed filesystem artwork; it is not bundled here.

### Optional services

- Wi-Fi uses your running NetworkManager service. New secured connections open `nmtui` in Kitty so credentials never pass through the theme.
- Battery modes are shown according to what `power-profiles-daemon` and your hardware offer.
- Live Codex quota is optional. It uses an already-signed-in local `/usr/bin/codex` through the Codex app-server protocol, only when the panel opens. The theme never stores credentials; without a supported sign-in it shows “Live limits unavailable.”
- If Quickshell warns that it was built against a different Qt patch release, use Arch's matching packages when available. The snapshot does not install or modify Qt.

## Recovery checkpoints

Keep a local checkpoint after each verified change. Push verified changes only after the owner explicitly approves that push. Public visibility is for viewing and forking; do not add collaborators or enable third-party write automation.

This repository intentionally excludes personal dotfiles, keymaps, credentials, runtime data, local backups, and wallpapers.
