#!/bin/bash
# omarchy-vpn-menu — installer
#
# Copies the VPN bar widget + GP login-dialog polish into an Omarchy system.
#
# What this sets up:
#   1. Omarchy VPN bar plugin  (VpnPanel.qml + manifest.json)
#   2. Hyprland window rule    (GlobalProtect login dialog: float + centered + small)
#   3. nm-applet autostart     (NetworkManager secrets agent)
#   4. GTK CSS                 (smaller fonts in GTK3 auth dialogs)
#   5. GlobalProtect NM profile (optional — you provide the gateway interactively)
#
# Usage:
#   ./install.sh            # interactive (asks about the GP profile)
#   ./install.sh --help
#
# Run on the Omarchy machine. Parts that touch /etc need sudo.

set -e

PROG_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
USER_CONFIG="$HOME/.config"
HYPR_DIR="$USER_CONFIG/hypr"
GTK_DIR="$USER_CONFIG/gtk-3.0"
PLUGIN_DIR="$USER_CONFIG/omarchy/plugins/limehawk.vpn"
NM_DIR="/etc/NetworkManager/system-connections"

STYLE_RESET=$'\033[0m'
STYLE_BOLD=$'\033[1m'
STYLE_GREEN=$'\033[32m'
STYLE_YELLOW=$'\033[33m'

say()  { printf '%s\n' "$*"; }
ok()   { printf '%s[ OK ]%s %s\n' "$STYLE_GREEN" "$STYLE_RESET" "$*"; }
warn() { printf '%s[WARN]%s %s\n' "$STYLE_YELLOW" "$STYLE_RESET" "$*"; }

if [[ "${1:-}" == "--help" || "${1:-}" == "-h" ]]; then
  sed -n '1,30p' "$0"
  exit 0
fi

echo "==> Installing omarchy-vpn-menu"

# 1. Omarchy VPN bar plugin
echo
echo "==> 1/5 Omarchy VPN bar plugin"
mkdir -p "$PLUGIN_DIR"
cp "$PROG_DIR/omarchy-plugin/VpnPanel.qml" "$PLUGIN_DIR/VpnPanel.qml"
cp "$PROG_DIR/omarchy-plugin/manifest.json" "$PLUGIN_DIR/manifest.json"
ok "plugin copied to $PLUGIN_DIR"

# 2. Hyprland window rule (GP login dialog: small + centered)
echo
echo "==> 2/5 Hyprland window rule (GP login dialog)"
mkdir -p "$HYPR_DIR"
if [[ -f "$HYPR_DIR/looknfeel.lua" ]] && ! grep -q "nm-openconnect-auth-dialog" "$HYPR_DIR/looknfeel.lua"; then
  cat "$PROG_DIR/hypr/looknfeel.vpn.lua" >> "$HYPR_DIR/looknfeel.lua"
  ok "appended window rule to $HYPR_DIR/looknfeel.lua"
elif [[ ! -f "$HYPR_DIR/looknfeel.lua" ]]; then
  cp "$PROG_DIR/hypr/looknfeel.vpn.lua" "$HYPR_DIR/looknfeel.lua"
  ok "created $HYPR_DIR/looknfeel.lua"
else
  ok "window rule already present, skipped"
fi

# 3. nm-applet autostart
echo
echo "==> 3/5 nm-applet autostart"
mkdir -p "$HYPR_DIR"
if [[ -f "$HYPR_DIR/autostart.lua" ]] && ! grep -q "nm-applet" "$HYPR_DIR/autostart.lua"; then
  cat "$PROG_DIR/hypr/autostart.vpn.lua" >> "$HYPR_DIR/autostart.lua"
  ok "added nm-applet to $HYPR_DIR/autostart.lua"
elif [[ ! -f "$HYPR_DIR/autostart.lua" ]]; then
  cp "$PROG_DIR/hypr/autostart.vpn.lua" "$HYPR_DIR/autostart.lua"
  ok "created $HYPR_DIR/autostart.lua"
else
  ok "nm-applet autostart already present, skipped"
fi

# 4. GTK CSS (smaller fonts in auth dialog)
echo
echo "==> 4/5 GTK CSS"
mkdir -p "$GTK_DIR"
if [[ -f "$GTK_DIR/gtk.css" ]] && ! grep -q "GtkDialog" "$GTK_DIR/gtk.css"; then
  cat "$PROG_DIR/gtk/gtk.css" >> "$GTK_DIR/gtk.css"
  ok "appended to $GTK_DIR/gtk.css"
elif [[ ! -f "$GTK_DIR/gtk.css" ]]; then
  cp "$PROG_DIR/gtk/gtk.css" "$GTK_DIR/gtk.css"
  ok "created $GTK_DIR/gtk.css"
else
  ok "gtk.css already present, skipped"
fi

# 5. GlobalProtect NM profile (optional, interactive)
echo
echo "==> 5/5 GlobalProtect NetworkManager profile (optional)"
if command -v nmcli >/dev/null 2>&1; then
  read -r -p "Create the GlobalProtect NM profile now? [y/N] " yn
  if [[ "${yn,,}" == "y" ]]; then
    read -r -p "Connection name (e.g. 'GlobalProtect corp'): " CONN_NAME
    read -r -p "Gateway URL (e.g. https://gp.example.com): " GATEWAY
    if [[ -z "$CONN_NAME" || -z "$GATEWAY" ]]; then
      warn "Empty name/gateway — skipping profile creation."
    else
      sudo nmcli connection add \
        type vpn vpn-type openconnect \
        con-name "$CONN_NAME" \
        vpn.data "gateway=$GATEWAY,protocol=gp,prevent_invalid_cert=yes,password-flags=1,cookie-flags=1,username-flags=1"
      sudo nmcli connection modify "$CONN_NAME" ipv4.method auto ipv6.method auto
      ok "created NM profile '$CONN_NAME' (ask-for-password flags set)"
      warn "Run 'nmcli connection edit \"$CONN_NAME\"' to fill in any extra data your gateway needs."
      warn "Connect with: nmcli connection up \"$CONN_NAME\""
    fi
  else
    ok "skipped. See nm/globalprotect.nmconnection.example for a manual template."
  fi
else
  warn "nmcli not found — skipping NM profile. Install networkmanager-openconnect + openconnect first."
fi

echo
echo "==> Done. Apply changes:"
echo "    hyprctl reload"
echo "    rm -rf $HOME/.cache/quickshell/qmlcache && omarchy restart shell"
echo "    (or reboot)"
