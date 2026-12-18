#!/bin/sh
printf '\033c\033]0;%s\a' Капибара- Подземелье
base_path="$(dirname "$(realpath "$0")")"
"$base_path/Капибара: Подземелье.x86_64" "$@"
