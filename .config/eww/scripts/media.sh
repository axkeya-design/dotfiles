#!/usr/bin/env bash

emit() {
  local status title artist out

  status=$(playerctl status 2>/dev/null)

  if [ -z "$status" ] || [ "$status" = "Stopped" ]; then
    printf '{"title":"No media","playing":false}\n'
    return
  fi

  title=$(playerctl metadata xesam:title 2>/dev/null)
  artist=$(playerctl metadata xesam:artist 2>/dev/null)

  if [ -z "$title" ]; then
    local url
    url=$(playerctl metadata xesam:url 2>/dev/null)
    if [ -n "$url" ]; then
      title=$(basename "$url")
      title="${title%.*}"
      title=$(printf '%b' "${title//%/\\x}")
    fi
  fi

  if [ -n "$artist" ] && [ -n "$title" ]; then
    out="$artist - $title"
  elif [ -n "$title" ]; then
    out="$title"
  else
    out="Unknown track"
  fi

  out=$(printf '%s' "$out" | tr -d '\n\r' | sed 's/\\/\\\\/g; s/"/\\"/g')

  if [ "$status" = "Playing" ]; then
    printf '{"title":"%s","playing":true}\n' "$out"
  else
    printf '{"title":"%s","playing":false}\n' "$out"
  fi
}

while true; do
  emit
  sleep 1
done
