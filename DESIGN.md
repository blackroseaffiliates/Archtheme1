# Archtheme1 desktop design

This is a Linux interpretation of the Apple Human Interface Guidelines, not a copy of macOS. Use frosted material on the floating bar and dock, with quieter, solid cards for system data. Keep the Arch palette, the segmented usage badge, and Pac-Man workspaces.

- [Getting started](https://developer.apple.com/design/human-interface-guidelines/getting-started) and [Designing for macOS](https://developer.apple.com/design/human-interface-guidelines/designing-for-macos): desktop keyboard and pointer first; Super+Space and the Arch icon open the same app launcher.
- [Materials](https://developer.apple.com/design/human-interface-guidelines/materials), [Layout](https://developer.apple.com/design/human-interface-guidelines/layout), [Color](https://developer.apple.com/design/human-interface-guidelines/color), [Typography](https://developer.apple.com/design/human-interface-guidelines/typography): contrast and readable hierarchy before decorative translucency.
- [Search fields](https://developer.apple.com/design/human-interface-guidelines/search-fields), [Keyboards](https://developer.apple.com/design/human-interface-guidelines/keyboards), [Menus](https://developer.apple.com/design/human-interface-guidelines/menus): installed-app scope, ranked results, visible focus, arrow navigation, Return to open and Escape to close.
- [Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility) and [Motion](https://developer.apple.com/design/human-interface-guidelines/motion): do not use color as the only selected-state cue; keep movement brief. Set `ARCHTHEME_REDUCE_MOTION=1` before starting Quickshell to disable decorative dock and workspace motion, or `ARCHTHEME_REDUCE_TRANSPARENCY=1` for solid theme surfaces.
- [Menu bar](https://developer.apple.com/design/human-interface-guidelines/the-menu-bar), [Dock menus](https://developer.apple.com/design/human-interface-guidelines/dock-menus), [Alerts](https://developer.apple.com/design/human-interface-guidelines/alerts): keep the shell consistent, use the dock to focus running apps, and preserve confirmation for restart, shutdown and logout.

## Icon foundations

The [Foundations index](https://developer.apple.com/design/human-interface-guidelines/foundations) separates [app icons](https://developer.apple.com/design/human-interface-guidelines/app-icons) from [interface symbols](https://developer.apple.com/design/human-interface-guidelines/icons). The dock and launcher share a rounded, layered frame with a rim highlight and one clear foreground mark. Files and Terminal use original folder and prompt artwork; Firefox and ChatGPT load their installed app marks. System status glyphs remain flat. No Apple system app artwork or SF Symbols are distributed.

## Desktop scope across the HIG

- [Patterns](https://developer.apple.com/design/human-interface-guidelines/patterns): preserve the bottom-edge reveal for screen-filling apps; group notifications without obscuring the current task; show Wi-Fi progress inline without exposing a password.
- [Components](https://developer.apple.com/design/human-interface-guidelines/components): keep status gauges, action buttons, toggles, search fields and app identities visually distinct; reserve layered app art for the dock and launcher.
- [Inputs](https://developer.apple.com/design/human-interface-guidelines/inputs): preserve mouse and trackpad behavior, provide keyboard shortcuts and focus states, and name controls without relying on color alone.
- [Technologies](https://developer.apple.com/design/human-interface-guidelines/technologies): this is a Quickshell/Hyprland desktop. Apple-specific platform APIs, device interactions and services are not ported. Use native Wayland, NetworkManager and system services without changing authorization or lock behavior.

## Sketch kit reference

The public [macOS 27 kit](https://www.sketch.com/s/57153a31-3379-4737-8ac6-dbfd6525f052/components) shows dark app tiles with a brighter foreground, and a separate frosted dock tray below the app marks. Archtheme1 uses that visual separation: original app tiles sit above a shared rim-lit material for the dock, menu bar, and popovers. Data cards stay opaque enough to read, and solid mode removes shell translucency. No kit layers, exported assets, or app icons were copied.

The menu bar quota uses an original circular capacity gauge inspired by [Apple's gauge guidance](https://developer.apple.com/design/human-interface-guidelines/gauges). A fixed arc shows the available range and its fill shows remaining quota. An unavailable reading shows a dash rather than implying zero. Dock tiles draw their color from the underlying icon identity; no Apple artwork is bundled.
