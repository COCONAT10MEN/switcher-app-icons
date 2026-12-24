<div align="center">

<img src="assets/icon.svg" width="80" alt="Alt+Tab App Icons icon" />

# Alt+Tab App Icons

[![Caelestia KDE](https://img.shields.io/badge/Caelestia_KDE-3.0.0_tested-9bd0cc?style=for-the-badge&labelColor=101418)](https://github.com/caelestia-kde/caelestia)
[![KDE Plasma](https://img.shields.io/badge/Plasma_6-1D99F3?logo=kde&logoColor=white&style=for-the-badge&labelColor=101418)](https://kde.org/plasma-desktop)
[![Version](https://img.shields.io/badge/Version-1.1.0-9bd0cc?style=for-the-badge&labelColor=101418)](metadata.json)
[![License: MIT](https://img.shields.io/badge/License-MIT-9bd0cc?style=for-the-badge&labelColor=101418)](LICENSE)

</div>

> ✅ Tested and working on Caelestia KDE 3.0.0 (Plasma 6.8.4). On 2.8 or older? Use [v1.0.1](https://github.com/COCONAT10MEN/switcher-app-icons/releases/tag/v1.0.1).

A Caelestia plugin for the app icons in the Alt+Tab switcher. In the Carousel layout it puts the
app's icon in front of each window title, like most other switchers do. Caelestia 3.0 already
shows icons in the Grid layout; there the plugin makes them match your icon theme.

So in both layouts the icons are the same ones your taskbar shows.

![The Alt+Tab switcher before and after the plugin](assets/media/alttab-before-after.png)

![Going through windows in Alt+Tab, each showing its app icon](assets/media/alttab-icons.gif)

## Install

Download the zip from the [latest release](https://github.com/COCONAT10MEN/switcher-app-icons/releases/latest),
unzip it and double-click **Install**.

You can also paste this into Caelestia's *Settings → Plugins*:

```
https://github.com/COCONAT10MEN/switcher-app-icons
```

After it's installed, the shell restarts once on its own so the change takes effect.

## Updates

The plugin checks for new releases about once a day, and again after Caelestia updates. When
there's one you get a notification where you can update or skip it, and there's an update
button on the plugin in *Settings → Plugins*. It never updates without asking, and you can undo
an update right after installing it.

## Uninstall

Put the switcher back to stock first:

```bash
python3 ~/.config/caelestia/plugins/switcher-app-icons/patch.py revert ~/.config/quickshell/caelestia
```

Then remove the plugin in *Settings → Plugins* and restart Caelestia (logging out and back in
works too).

## How it works

Caelestia's plugin system has no hook for the switcher, so the plugin edits two of its files:
`WindowSwitcherTile.qml` (Grid) and `WindowSwitcherItem.qml` (Carousel). Each edit is marked and
keeps a copy of the original text, so it can be undone exactly.

It re-applies the edit after Caelestia updates. If an update changes those files too much, the
plugin turns itself off and leaves the switcher as it is. If Caelestia fails to start right after
the plugin changes something, the change is undone automatically.

## License

MIT. You're free to use, change and share it. If you build something on top of it, please
credit [COCONAT10MEN](https://github.com/COCONAT10MEN).
