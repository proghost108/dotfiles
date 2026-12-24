#!/usr/bin/env bash
set -euo pipefail

SRC="$(cd "$(dirname "$0")" && pwd)"
BACKUP="$HOME/.dotfiles-backup-$(date +%Y%m%d-%H%M%S)"

echo "Backing up overwritten files to $BACKUP"
mkdir -p "$BACKUP"

restore_dir() {
    local rel="$1"
    local target="$HOME/$rel"
    if [[ -d "$SRC/$rel" ]]; then
        if [[ -e "$target" ]]; then
            mkdir -p "$BACKUP/$(dirname "$rel")"
            cp -a "$target" "$BACKUP/$rel"
        fi
        mkdir -p "$(dirname "$target")"
        cp -a "$SRC/$rel" "$target"
        echo "  restored dir:  $rel"
    fi
}

restore_file() {
    local rel="$1"
    local target="$HOME/$rel"
    if [[ -f "$SRC/$rel" ]]; then
        if [[ -e "$target" ]]; then
            mkdir -p "$BACKUP/$(dirname "$rel")"
            cp -a "$target" "$BACKUP/$rel"
        fi
        mkdir -p "$(dirname "$target")"
        cp -a "$SRC/$rel" "$target"
        echo "  restored file: $rel"
    fi
}

for dir in hypr quickshell waybar kitty nvim swaync fastfetch rofi btop cava yazi luciole satty xdg-desktop-portal fontconfig greetd qt6ct gtk-3.0 gtk-4.0; do
    restore_dir ".config/$dir"
done

restore_file ".config/starship.toml"
restore_file ".config/VSCodium/User/settings.json"
restore_file ".zshrc"
restore_file ".gitconfig"
restore_file ".gtkrc-2.0.mine"
restore_file ".local/bin/powermenu.sh"
restore_file ".local/share/icons/default/index.theme"

echo "Restore complete. Reload Hyprland/Quickshell and run 'fc-cache -f'."
echo "For /etc/greetd/, copy .config/greetd/{config.toml,quickshell/shell.qml} with sudo install."
