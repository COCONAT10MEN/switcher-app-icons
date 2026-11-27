<div align="center">

# switcher-app-icons

[![Caelestia KDE](https://img.shields.io/badge/Caelestia_KDE-2.7.6_tested-9bd0cc?style=for-the-badge&labelColor=101418)](https://github.com/caelestia-kde/caelestia)
[![KDE Plasma](https://img.shields.io/badge/Plasma_6-1D99F3?logo=kde&logoColor=white&style=for-the-badge&labelColor=101418)](https://kde.org/plasma-desktop)
[![Version](https://img.shields.io/badge/Version-1.0.0-9bd0cc?style=for-the-badge&labelColor=101418)](metadata.json)
[![License: MIT](https://img.shields.io/badge/License-MIT-9bd0cc?style=for-the-badge&labelColor=101418)](LICENSE)

</div>

> [!NOTE]
> ✅ **Tested and working on Caelestia KDE 2.7.6** (Plasma 6.8.3). When a Caelestia update moves
> things around a little, the plugin adapts on its own. If it can't do that safely, it switches
> itself off, Caelestia keeps working as stock, and it looks for a fixed version right away.

Puts the app icon next to the window name in Caelestia's Alt+Tab switcher, like every other
switcher out there. Stock Caelestia only shows the title.

Works in both layouts: **Grid** (icon in the name bar on the selected window) and **Carousel**
(icon next to the name under each preview). The icons come from your icon theme, the same
ones your taskbar shows, so if you use an icon pack it shows up here too.

## Install

Grab the zip from the [latest release](https://github.com/COCONAT10MEN/switcher-app-icons/releases/latest), unzip it and double-click
**Install** inside. That's it.

Or paste this into Caelestia's *Settings → Plugins*:

```
https://github.com/COCONAT10MEN/switcher-app-icons
```

On first start it patches the switcher and restarts the shell once by itself.

### Updating

It checks for new releases about once a day, and right away after Caelestia updates. When
one's out you get a notification: hit **Update**, or **Skip this one**. There's also an update
badge on its row in *Settings → Plugins*. It never updates by itself, and right after an update
there's an **Undo** in case something breaks.

## Uninstall

Put the switcher back to stock, then remove the plugin in *Settings → Plugins*:

```bash
python3 ~/.config/caelestia/plugins/switcher-app-icons/patch.py revert ~/.config/quickshell/caelestia
```

Restart Caelestia afterwards (or just log out and back in).

## How it works

Caelestia's plugin API has no hook for the switcher, so the plugin makes a small edit to two
files, `WindowSwitcherTile.qml` (Grid) and `WindowSwitcherItem.qml` (Carousel). Every edit is
wrapped in marker comments that keep the original text, so `revert` puts the files back byte
for byte. If Caelestia ever fails to start right after a patch, it undoes itself within about
half a minute.

## License

MIT. Free to use, change and share. If you build on it, a credit to
[COCONAT10MEN](https://github.com/COCONAT10MEN) is appreciated.
