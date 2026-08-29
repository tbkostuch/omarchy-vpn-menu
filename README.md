# omarchy-vpn-menu

A small, self-contained addition for [Omarchy](https://omarchy.org) (Wayland/Hyprland
desktop) that gives you:

- a **clickable VPN bar widget** with a menu listing **WireGuard** and **GlobalProtect**
  (toggle each with a click, plus a shortcut to the `omarchy-vpn` TUI);
- a **fixed GlobalProtect login dialog**: instead of a giant dialog spanning half the
  screen, the NetworkManager/openconnect auth window opens **small, floating and
  centered** (like the launcher / `cmd+k` panel) — **480×440**;
- **smaller fonts** inside GTK3 auth dialogs (**9pt**);
- **nm-applet autostart** so NetworkManager can prompt for VPN credentials at boot;
- a NetworkManager profile that **asks for username/password every time** (no stale
  cookie reuse).

Built and verified on Omarchy 4.0.1 (Hyprland, Qubes/shell) with
`networkmanager-openconnect 1.2.10`.

---

## Screenshots

The VPN bar menu (WireGuard + GlobalProtect) — click the shield icon in the bar:

![VPN menu](docs/vpn-menu.png)

The GlobalProtect login dialog — now small, floating and centered instead of
spanning half the screen:

![GlobalProtect login dialog](docs/vpn-login.png)

---

## What it fixes

The GlobalProtect (openconnect) login dialog shipped by NetworkManager opens as a
full-height tiled window (~621×752 on a 1080p screen) — awkward. This project adds a
Hyprland window rule so it opens centered and small, plus a GTK CSS tweak so the fonts
are compact. Everything else (the bar menu, nm-applet, the ask-every-time profile) is
the supporting machinery to make connecting feel deliberate and clean.

## Requirements

- Omarchy (Hyprland-based)
- `networkmanager-openconnect` + `openconnect` (GlobalProtect)
- `omarchy-vpn` 0.4.x (WireGuard) — optional; the menu supports it if present
- `nm-applet` (from `network-manager-applet`)

```bash
sudo pacman -S networkmanager-openconnect openconnect network-manager-applet
```

## Install

```bash
git clone https://github.com/tbkostuch/omarchy-vpn-menu
cd omarchy-vpn-menu
./install.sh
```

The installer copies the files into place and, at the end, optionally walks you through
creating your GlobalProtect NetworkManager profile (you type in your own gateway — this
repo intentionally ships **no corporate data**).

Apply the changes:

```bash
hyprctl reload
rm -rf ~/.cache/quickshell/qmlcache && omarchy restart shell
# or just reboot
```

### Doing it by hand

See `nm/globalprotect.nmconnection.example` and the comments inside each file. The
important part for the "ask every time" behavior is these three lines in the profile's
`[vpn]` section:

```
password-flags=1
cookie-flags=1
username-flags=1
```

## Usage

- **Click the shield icon** in the bar → VPN menu with **WireGuard** and
  **GlobalProtect** rows. Click a row to connect/disconnect.
- **Right-click** the icon, or click "Open omarchy-vpn TUI" in the menu → the
  `omarchy-vpn` TUI.
- The GP login dialog now opens **small and centered** (480×440), compact fonts.

## Repository layout

```
.
├── install.sh                     # copies files into place (interactive)
├── hypr/
│   ├── looknfeel.vpn.lua          # window rule: nm-openconnect-auth-dialog float+center+480x440
│   └── autostart.vpn.lua          # o.launch_on_start("nm-applet --no-icon")
├── gtk/
│   └── gtk.css                    # GTK3: smaller fonts (9pt) in auth dialogs
├── omarchy-plugin/
│   ├── VpnPanel.qml               # bar widget + KeyboardPanel menu (WG + GP)
│   └── manifest.json              # Omarchy plugin manifest (entryPoints.barWidget)
└── nm/
    └── globalprotect.nmconnection.example   # profile TEMPLATE (no corporate data)
```

## How it works

- **Window rule** — `/usr/share/omarchy/default/hypr/apps/system.lua` already floats
  many things; this adds an explicit one for the openconnect dialog class so it is
  always small + centered regardless of how often it appears.
- **nm-applet autostart** — NetworkManager needs a *secrets agent* to show the
  username/password dialog. `nm-applet` provides it; without it you get
  `No agents were available for this request`.
- **ask-every-time flags** — `password-flags=1` etc. force NM to re-prompt instead of
  silently reusing a cached cookie (which caused `Invalid authentication cookie`).

## Uninstall / revert

If you were using the previous stock behavior, removing this is easy:

- Delete the window-rule lines from `~/.config/hypr/looknfeel.lua`.
- `rm ~/.config/gtk-3.0/gtk.css` (or remove its additions).
- Remove `limehawk.vpn` from `~/.config/omarchy/plugins/`.
- `nmcli connection delete "GlobalProtect <NAME>"` (only if you created it via installer).

## Security note

This project does **not** contain corporate network credentials, gateway cert pins, or
portal XML — those live only in your local NM profile (which we do not ship). Keep it
that way if you fork.

## License

MIT — see [LICENSE](LICENSE).
