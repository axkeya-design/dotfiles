#!/usr/bin/env bash
set -euo pipefail

trap 'kill 0' EXIT

emit() {
  LC_ALL=C pactl list sink-inputs | awk '
    function esc(s) { gsub(/[\\"]/, "", s); return s }
    function val(s) { match(s, /"/); s = substr(s, RSTART + 1); sub(/"$/, "", s); return s }
    /^Sink Input #/ { n++ }
    /Corked:/ { pl[n] = ($2 == "no") }
    /media.name = / { nm[n] = val($0) }
    /application.name = / { ap[n] = val($0) }
    /application.process.binary = / { bi[n] = tolower(val($0)) }
    END {
      if (n == 0) { print "{\"title\":\"No media\",\"playing\":false}"; exit }
      k = 1
      for (i = 1; i <= n; i++) if (pl[i]) { k = i; break }
      t = nm[k]; lt = tolower(t)
      if (t == "" || lt ~ /^(playback|audio stream|audiostream|playback stream|playing audio|stream|output|audio)$/ || lt == tolower(ap[k])) {
        cmd = "hyprctl clients 2>/dev/null"
        while ((cmd | getline line) > 0) {
          if (line ~ /^[ \t]*class:/) { c = tolower(line); sub(/^[ \t]*class: */, "", c) }
          else if (line ~ /^[ \t]*title:/) {
            w = line; sub(/^[ \t]*title: */, "", w)
            if (c != "" && w != "" && (index(c, bi[k]) || index(bi[k], c))) { t = w; break }
          }
        }
        close(cmd)
        if (t == nm[k] || t == "") t = (ap[k] != "" ? ap[k] : "Unknown")
      }
      printf "{\"title\":\"%s\",\"playing\":%s}\n", esc(t), (pl[k] ? "true" : "false")
    }'
}

emit
( while sleep 2; do emit; done ) &
pactl subscribe | while read -r l; do
  case "$l" in *sink-input*) emit ;; esac
done
