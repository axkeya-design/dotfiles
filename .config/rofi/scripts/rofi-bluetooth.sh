#!/usr/bin/env bash

bt_state=$(bluetoothctl show | grep -oP 'Powered:\s*\K\w+')
if [ "$bt_state" = "no" ]; then
    bluetoothctl power on >/dev/null
    sleep 1
fi

devices=$(bluetoothctl devices | awk '{
    mac = $2
    $1 = ""
    $2 = ""
    sub(/^[[:space:]]+/, "")
    print $0 " -> " mac
}')

[ -z "$devices" ] && exit 1

chosen_line=$(printf '%s\n' "$devices" | rofi -dmenu -i -p "Bluetooth:")
[ -z "$chosen_line" ] && exit 0

mac=$(printf '%s\n' "$chosen_line" | awk '{print $NF}')
[ -z "$mac" ] && exit 1

if bluetoothctl info "$mac" | grep -q "Connected: yes"; then
    bluetoothctl disconnect "$mac"
else
    bluetoothctl connect "$mac"
fi
