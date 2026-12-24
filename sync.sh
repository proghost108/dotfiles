#!/usr/bin/env bash
set -euo pipefail

DEST="$(cd "$(dirname "$0")" && pwd)"

copy_dir() {
    local src="$1"
    local rel="$2"
    if [[ -d "$src" ]]; then
        mkdir -p "$DEST/$(dirname "$rel")"
        rm -rf "$DEST/$rel"
        cp -a "$src" "$DEST/$rel"
        echo "  synced dir:  $rel"
    fi
}

copy_file() {
    local src="$1"
    local rel="$2"
    if [[ -f "$src" ]]; then
        mkdir -p "$DEST/$(dirname "$rel")"
        cp -a "$src" "$DEST/$rel"
        echo "  synced file: $rel"
    fi
}

echo "Syncing e-ink Hyprland dotfiles into $DEST..."

for dir in hypr quickshell waybar kitty nvim swaync fastfetch rofi btop cava yazi luciole satty xdg-desktop-portal fontconfig greetd qt6ct gtk-3.0 gtk-4.0; do
    copy_dir "$HOME/.config/$dir" ".config/$dir"
done

copy_file "$HOME/.config/starship.toml" ".config/starship.toml"
copy_file "$HOME/.config/VSCodium/User/settings.json" ".config/VSCodium/User/settings.json"
copy_file "$HOME/.zshrc" ".zshrc"
copy_file "$HOME/.gitconfig" ".gitconfig"
copy_file "$HOME/.gtkrc-2.0.mine" ".gtkrc-2.0.mine"
copy_file "$HOME/.local/bin/powermenu.sh" ".local/bin/powermenu.sh"
copy_file "$HOME/.local/share/icons/default/index.theme" ".local/share/icons/default/index.theme"

for uc in "$HOME"/.config/mozilla/firefox/*/chrome/userChrome.css; do
    [[ -f "$uc" ]] && copy_file "$uc" "firefox/userChrome.css" && break
done

echo "Done. Review changes with: cd \"$DEST\" && git status"
