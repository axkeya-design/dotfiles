#!/bin/bash

WALL_DIR="$HOME/.dotfiles/wallpapers"
LAST_FILE="$HOME/.cache/last_wall"
TRANSITIONS=("left" "right" "top" "bottom" "wipe" "wave" "grow" "center" "any")

set_wall() {
    local mode="$1"
    local NEXT_WALL

    if [ "$mode" = "restore" ] && [ -f "$LAST_FILE" ] && [ -f "$(cat "$LAST_FILE")" ]; then
        NEXT_WALL=$(cat "$LAST_FILE")
    else
        NEXT_WALL=$(find "$WALL_DIR" -type f \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \) | shuf -n 1)
    fi

    [ -z "$NEXT_WALL" ] && return
    echo "$NEXT_WALL" > "$LAST_FILE"

    if [ "$mode" = "instant" ] || [ "$mode" = "restore" ]; then
        awww img "$NEXT_WALL" --transition-type none
    else
        local RANDOM_TRANSITION="${TRANSITIONS[RANDOM % ${#TRANSITIONS[@]}]}"
        awww img "$NEXT_WALL" \
            --transition-type "$RANDOM_TRANSITION" \
            --transition-fps 60 \
            --transition-duration 0.8
    fi
}

if [ "$1" = "startup" ] || [ "$1" = "loop" ]; then
    set_wall "restore"
    while true; do
        sleep 300
        set_wall "animated"
    done
else
    set_wall "animated"
fi
