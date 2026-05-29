#!/bin/sh
# install.sh — FreeBSD Hyprland setup
# Run as your regular user: sh install.sh

set -e

USERNAME=$(whoami)
UID_NUM=$(id -u)
DOTFILES_DIR="$(cd "$(dirname "$0")" && pwd)"
CONFIGS="$DOTFILES_DIR/home/user/.config"

echo "==> Setting up FreeBSD Hyprland for user: $USERNAME (uid=$UID_NUM)"

# 1. Packages
echo "[1/6] Installing packages..."
grep -v '^#' "$DOTFILES_DIR/My_Pkgs" | grep -v '^$' | xargs doas pkg install -y

# 2. System files
echo "[2/6] Installing system config files..."
doas cp "$DOTFILES_DIR/etc/rc.conf"      /etc/rc.conf
doas cp "$DOTFILES_DIR/etc/sysctl.conf"  /etc/sysctl.conf
doas cp "$DOTFILES_DIR/boot/loader.conf" /boot/loader.conf
doas cp "$DOTFILES_DIR/usr/local/etc/doas.conf" /usr/local/etc/doas.conf
doas chmod 0400 /usr/local/etc/doas.conf

# 3. XDG runtime dir
echo "[3/6] Setting up XDG runtime dir..."
doas mkdir -p "/var/run/user/$UID_NUM"
doas chown "$USERNAME:$USERNAME" "/var/run/user/$UID_NUM"
doas chmod 700 "/var/run/user/$UID_NUM"

# 4. Groups
echo "[4/6] Adding $USERNAME to groups..."
doas pw groupmod video -m "$USERNAME"
doas pw groupmod wheel -m "$USERNAME"
doas pw groupmod _seatd -m "$USERNAME" 2>/dev/null || true

# 5. Dotfiles
echo "[5/6] Copying dotfiles..."
mkdir -p \
  "$HOME/.config/hypr" \
  "$HOME/.config/waybar" \
  "$HOME/.config/foot" \
  "$HOME/.config/mako"

cp "$CONFIGS/hypr/hyprland.conf"      "$HOME/.config/hypr/hyprland.conf"
cp "$CONFIGS/waybar/config.jsonc"     "$HOME/.config/waybar/config.jsonc"
cp "$CONFIGS/waybar/style.css"        "$HOME/.config/waybar/style.css"
cp "$CONFIGS/foot/foot.ini"           "$HOME/.config/foot/foot.ini"
cp "$CONFIGS/mako/config"             "$HOME/.config/mako/config"

# Fix XDG_RUNTIME_DIR uid in hyprland.conf to match actual uid
sed -i '' "s|/var/run/user/[0-9]*|/var/run/user/$UID_NUM|g" "$HOME/.config/hypr/hyprland.conf"

# 6. Shell env + auto-start
echo "[6/6] Writing ~/.profile..."
# Avoid writing duplicates if script is run again
if ! grep -q "XDG_SESSION_TYPE=wayland" "$HOME/.profile" 2>/dev/null; then
cat >> "$HOME/.profile" << EOF

export XDG_SESSION_TYPE=wayland
export XDG_CURRENT_DESKTOP=Hyprland
export XDG_SESSION_DESKTOP=Hyprland
export MOZ_ENABLE_WAYLAND=1
export QT_QPA_PLATFORM=wayland
export GDK_BACKEND=wayland
export SDL_VIDEODRIVER=wayland
export LIBVA_DRIVER_NAME=iHD
export WLR_NO_HARDWARE_CURSORS=1
export XDG_RUNTIME_DIR=/var/run/user/\$(id -u)
export EDITOR=nvim
export VISUAL=nvim

if [ -z "\$WAYLAND_DISPLAY" ] && [ "\$(tty)" = "/dev/ttyv0" ]; then
  exec Hyprland
fi
EOF
fi

doas service dbus enable  2>/dev/null || true
doas service seatd enable 2>/dev/null || true

echo ""
echo "Done. Reboot and log in on TTY1 — Hyprland will start automatically."
echo "Keybinds: SUPER+Enter=terminal  SUPER+D=launcher  SUPER+Q=close"
