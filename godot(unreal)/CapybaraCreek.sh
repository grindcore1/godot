#!/bin/sh
printf '\033c\033]0;%s\a' Capybara Creek
base_path="$(dirname "$(realpath "$0")")"
"$base_path/CapybaraCreek.x86_64" "$@"
