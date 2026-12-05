#!/usr/bin/env bash

case "$1" in
  youtube) url="https://www.youtube.com" ;;
  github)  url="https://github.com" ;;
  reddit)  url="https://www.reddit.com" ;;
  *)       exit 1 ;;
esac

firefox "$url" >/dev/null 2>&1 &
