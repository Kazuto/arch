#!/usr/bin/env bash
# Locks the screen. wleave's Lock button runs this.
#
# The lock screen shows each monitor's wallpaper, blurred, instead of a screenshot of it, so
# open windows don't show through. hyprlock can't ask awww which image a monitor has, and a
# split wallpaper is a different crop on every monitor, so this writes them to the file
# hyprlock.conf sources. hyprlock started some other way uses the file from the last lock.

pidof hyprlock >/dev/null && exit 0

dir="$HOME/.cache/hyprlock"
mkdir -p "$dir"

# hyprlang reads # as the start of a comment, unless it's doubled. The settings are variables
# from hyprlock.conf.
awww query 2>/dev/null |
    sed -n 's/^[^:]*: \([^:]*\): .*currently displaying: image: \(.*\)$/\1\t\2/p' |
    while IFS=$'\t' read -r output image; do
        printf 'background {\n    monitor = %s\n    path = %s\n' "$output" "${image//#/##}"
        printf '    %s\n' 'blur_passes = $blur_passes' 'blur_size = $blur_size' \
            'brightness = $brightness' 'vibrancy = $vibrancy' 'zindex = -1'
        printf '}\n'
    done >"$dir/backgrounds.conf.tmp" && mv -f "$dir/backgrounds.conf.tmp" "$dir/backgrounds.conf"

# The cover's image widget needs the file to exist when it starts
[ -f "$dir/cover.png" ] || magick -size 1x1 xc:none "$dir/cover.png"

exec hyprlock "$@"
