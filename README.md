# E-Ink Hyprland Dotfiles

Monochrome e-ink desktop configuration (`#0a0a0a`, `#141414`, `#363632`, `#eaeae4`, `#8a8a83`, `#565651`) using `JetBrainsMono Nerd Font` and `Bibata-Modern-Classic` (18px).

## Included
- **Compositor & Lock/Idle**: `hypr` (`hyprland.lua`, `hyprlock.conf`, `hypridle.conf`)
- **Shell & Greeter**: `quickshell` (bar, OSD, desktop clock, Caelestia-style lock, launcher, clipboard, wallpaper picker, power dock) and `greetd` (procedural animated login screen)
- **Fallbacks**: `waybar`, `rofi`, `powermenu.sh`
- **Apps & Terminal**: `kitty`, `nvim` (LazyVim), `swaync`, `fastfetch`, `btop`, `cava`, `yazi`, `starship.toml`, `VSCodium`, `firefox` (`userChrome.css`)
- **System Theme**: `gtk-3.0`, `gtk-4.0`, `.gtkrc-2.0.mine`, `qt6ct`, `fontconfig`, `icons/default/index.theme`, `.zshrc`

## Usage
```sh
# Pull current live configs into this repo and commit
./sync.sh
git add -A
git commit -m "Update dotfiles"

# Restore onto a machine (creates a timestamped backup first)
./install.sh
```
