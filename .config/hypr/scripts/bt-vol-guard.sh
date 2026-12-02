#!/usr/bin/env bash

VOLUME="40%"

apply_volume() {
    sleep 0.3

    pactl list short sinks | awk '{print $1}' | while read -r sink_id; do
        pactl set-sink-volume "$sink_id" "$VOLUME" 2>/dev/null
        pactl set-sink-mute "$sink_id" 0 2>/dev/null
    done

    pactl list short sink-inputs | awk '{print $1}' | while read -r input_id; do
        pactl set-sink-input-volume "$input_id" "$VOLUME" 2>/dev/null
        pactl set-sink-input-mute "$input_id" 0 2>/dev/null
    done
}

apply_volume

pactl subscribe | while read -r line; do
    case "$line" in
        *"Event 'new' on sink #"*|*"Event 'new' on sink-input #"*)
            apply_volume
            ;;
    esac
done
