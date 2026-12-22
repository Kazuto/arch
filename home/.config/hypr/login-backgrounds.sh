#!/usr/bin/env bash
# Gives the login screen the lock screen's backgrounds: what awww shows on each monitor,
# blurred and darkened with the settings in hyprlock.conf. login-backgrounds.path runs this
# when the wallpaper changes.
#
# The greeter runs as another user and can't open AVIF or blur like hyprlock, so this writes
# JPEGs into the SDDM theme, named after each monitor's position. The blur is a Gaussian fitted
# to hyprlock's at 3 passes of size 10, and scaled for other settings.

set -euo pipefail

theme=/usr/share/sddm/themes/mocha-lock
conf="$HOME/.config/hypr/hyprlock.conf"
contrast=0.8917 # hyprlock's default

if [ ! -w "$theme" ]; then
    echo "$theme is missing or not writable" >&2
    exit 1
fi

setting() {
    sed -n "s/^\\\$$1 *= *//p" "$conf"
}

sigma=$(awk -v p="$(setting blur_passes)" -v s="$(setting blur_size)" 'BEGIN { print 0.525 * s * 2 ^ p / 4 }')
saturation=$(awk -v v="$(setting vibrancy)" 'BEGIN { print 100 + 25 * v }')

tmp=$(mktemp -d)
trap 'rm -rf "$tmp" "$theme/backgrounds.new"' EXIT

# Contrast like hyprlock's shader, then brightness
magick -size 256x1 gradient:black-white \
    -fx "(u < 0.5 ? 0.5 * pow(2 * u, $contrast) : 1 - 0.5 * pow(2 * (1 - u), $contrast)) * $(setting brightness)" \
    "$tmp/lut.png"

# Fills <width>x<height> with the image the way awww and hyprlock do, then blurs it at a
# quarter of the size, which is much faster and looks the same
blur() { # <image> <width> <height> <output>
    magick "$1[0]" -background '#1e1e2e' -flatten \
        -resize "$2x$3^" -gravity center -extent "$2x$3" +gravity \
        "$tmp/lut.png" -channel RGB -clut +channel \
        -resize 25% -blur "0x$sigma" -resize "$2x$3!" \
        -modulate "100,$saturation" -quality 92 "$4"
}

render() { # <awww query output>
    local new="$theme/backgrounds.new" monitors output image x y w h wallpaper
    rm -rf "$new"
    mkdir "$new"

    monitors=$(hyprctl monitors -j)
    sed -n 's/^[^:]*: \([^:]*\): .*currently displaying: image: \(.*\)$/\1\t\2/p' <<<"$1" |
        while IFS=$'\t' read -r output image; do
            read -r x y w h < <(jq -r --arg name "$output" '.[] | select(.name == $name) |
                if .transform % 2 == 1 then [.x, .y, .height, .width] else [.x, .y, .width, .height] end |
                @tsv' <<<"$monitors")
            blur "$image" "$w" "$h" "$new/${x}_${y}.jpg"
        done

    # For a monitor at another position, like hyprlock's background without a monitor
    wallpaper=$(cat "$HOME/.cache/quickshell/current_wallpaper" 2>/dev/null || true)
    if [ -f "$wallpaper" ]; then
        read -r w h < <(magick identify -format '%w %h\n' "$wallpaper[0]")
        blur "$wallpaper" $((w * 1440 / h)) 1440 "$new/fallback.jpg"
    fi

    rm -rf "$theme/backgrounds.old"
    if [ -d "$theme/backgrounds" ]; then
        mv "$theme/backgrounds" "$theme/backgrounds.old"
    fi
    mv "$new" "$theme/backgrounds"
    rm -rf "$theme/backgrounds.old"
}

# Again if the wallpaper changed while this ran
while :; do
    state=$(awww query)
    render "$state"
    [ "$(awww query)" = "$state" ] && break
done
