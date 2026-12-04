#!/bin/bash

rm -f "$HOME/.local/share/rofi/rofi_calc_history"
rm -f "$HOME/.local/share/rofi/rofi_history"
rm -rf "$HOME/.local/share/rofimoji"
rm -f "/tmp/rofi_wallpaper_list"

rm -f "$HOME/.cache/rofi"*
rm -f "$HOME/.cache/rofi-entry-history.txt"

notify-send "Rofi" "History and cache cleared successfully! 󰃢" --icon=dialog-information
