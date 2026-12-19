#!/usr/bin/env bash

# Toggle off if Rofi is already open
if pkill -x rofi; then
    exit 0
fi

chosen=$(printf "Lock\nSuspend\nLogout\nReboot\nShutdown" | rofi -dmenu -p "Power" -theme ~/.config/rofi/launchers/type-1/style-3.rasi)

case "$chosen" in
    Lock) qs ipc call lock lock || hyprlock ;;
    Suspend) systemctl suspend ;;
    Logout) hyprctl dispatch exit ;;
    Reboot) systemctl reboot ;;
    Shutdown) systemctl poweroff ;;
esac
