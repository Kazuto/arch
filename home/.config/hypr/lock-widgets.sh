#!/usr/bin/env bash
# Prints what the lock screen's labels show, for hyprlock.conf:
#
#   lock-widgets.sh weather   location, sky and temperature from wttr.in, at most every 15 minutes
#   lock-widgets.sh media     what's playing, and its cover in ~/.cache/hyprlock/cover.png
#   lock-widgets.sh battery   charge with an icon
#
# hyprlock runs label commands in the background, so a slow download only delays its own label.
# Every monitor has its own labels, which run at the same time, so the downloads are locked.

# So that ${#text} counts characters, which the media rows are padded by
export LC_ALL=C.UTF-8

CACHE="$HOME/.cache/hyprlock"
mkdir -p "$CACHE"

# The media rows are all this many characters wide, in a monospace font, so the block has a
# fixed width. hyprlock.conf places the cover next to it by that width.
WIDTH=32

# Labels are Pango markup
escape() {
    local text=${1//&/&amp;}
    text=${text//</&lt;}
    printf '%s' "${text//>/&gt;}"
}

trim() {
    local text=$1
    text=${text#"${text%%[![:space:]]*}"}
    printf '%s' "${text%"${text##*[![:space:]]}"}"
}

weather() {
    local file="$CACHE/weather" line location icon sky temperature place
    exec 9>"$CACHE/weather.lock"
    flock -w 6 9

    if [ -z "$(find "$file" -mmin -15 2>/dev/null)" ]; then
        # wttr.in finds the location from the IP address
        line=$(curl -sf --max-time 5 'https://wttr.in/?format=%l|%c|%C|%t')
        case $line in
            *'|'*'|'*'|'*) printf '%s\n' "$line" >"$file.tmp" && mv -f "$file.tmp" "$file" ;;
        esac
    fi

    # Old weather is better than none for a while
    [ -n "$(find "$file" -mmin -120 2>/dev/null)" ] || return 0

    IFS='|' read -r location icon sky temperature <"$file"

    # "Karlsruhe, Baden-Wurttemberg, DE" becomes "DE, Karlsruhe"
    place=$location
    [ "${location#*, }" != "$location" ] && place="${location##*, }, ${location%%,*}"

    escape "$place  $(trim "$icon")  $(trim "$sky") $(trim "$temperature")"
}

# A player that's playing, or else one that's paused
player() {
    local name status paused=
    while read -r name; do
        status=$(playerctl -p "$name" status 2>/dev/null)
        case $status in
            Playing) printf '%s' "$name" && return ;;
            Paused) [ -n "$paused" ] || paused=$name ;;
        esac
    done < <(playerctl -l 2>/dev/null)
    printf '%s' "$paused"
}

# The name the player gives itself, such as "Spotify"
identity() {
    local name
    name=$(busctl --user get-property "org.mpris.MediaPlayer2.$1" /org/mpris/MediaPlayer2 \
        org.mpris.MediaPlayer2 Identity 2>/dev/null)
    name=${name#s \"}
    name=${name%\"}
    [ -n "$name" ] || name=${1%%.*}
    printf '%s' "${name^}"
}

# Shortens text to a number of characters, marking the cut
fit() {
    if [ "${#1}" -gt "$2" ]; then
        printf '%s…' "${1:0:$2-1}"
    else
        printf '%s' "$1"
    fi
}

# Text on the left and a short value on the right, with spaces between them to make WIDTH
row() {
    local left right=$2
    left=$(fit "$1" $((WIDTH - ${#right} - 2)))
    printf '%s%*s%s' "$(escape "$left")" $((WIDTH - ${#left} - ${#right})) '' "$(escape "$right")"
}

# The image widget reloads the file when it changes. Covers are cropped square, so the block's
# width doesn't depend on them, and nothing playing is a transparent pixel, which hides it.
cover() {
    local url=$1 file="$CACHE/cover.png" source=
    [ -f "$file" ] && [ "$url" = "$(cat "$CACHE/cover.url" 2>/dev/null)" ] && return

    case $url in
        file://*) source=${url#file://} ;;
        http://* | https://*)
            source="$CACHE/cover.download"
            curl -sf --max-time 5 -o "$source" "$url" || source=
            ;;
    esac

    if [ -z "$source" ] ||
        ! magick "$source" -resize 256x256^ -gravity center -extent 256x256 "$file.tmp.png" 2>/dev/null; then
        magick -size 1x1 xc:none "$file.tmp.png"
    fi
    mv -f "$file.tmp.png" "$file"
    printf '%s' "$url" >"$CACHE/cover.url"
}

media() {
    local name status title artist album length icon
    exec 9>"$CACHE/media.lock"
    flock -w 6 9

    name=$(player)
    if [ -z "$name" ]; then
        cover ""
        return 0
    fi

    {
        read -r status
        read -r title
        read -r artist
        read -r album
        read -r length
    } < <(playerctl -p "$name" metadata --format \
        $'{{status}}\n{{title}}\n{{artist}}\n{{album}}\n{{duration(mpris:length)}}' 2>/dev/null)

    cover "$(playerctl -p "$name" metadata mpris:artUrl 2>/dev/null)"

    [ "$status" = Playing ] && icon=$'' || icon=$''
    printf '<b>%s</b>\n%s\n<span fgalpha="60%%">%s</span>' \
        "$(row "$title" "$icon")" "$(row "$artist" "$length")" "$(row "$album" "$(identity "$name")")"
}

battery() {
    local dir=/sys/class/power_supply/BAT0 level icon index
    [ -r "$dir/capacity" ] || return 0
    level=$(<"$dir/capacity")

    if [ "$(<"$dir/status")" = Charging ]; then
        icon=$'\U000f0084'
    else
        # Empty to full, in tenths
        local icons=($'\U000f007a' $'\U000f007b' $'\U000f007c' $'\U000f007d' $'\U000f007e'
            $'\U000f007f' $'\U000f0080' $'\U000f0081' $'\U000f0082' $'\U000f0079')
        index=$(((level + 9) / 10 - 1))
        [ "$index" -lt 0 ] && index=0
        [ "$index" -gt 9 ] && index=9
        icon=${icons[index]}
    fi

    printf '%s%% %s' "$level" "$icon"
}

case $1 in
    weather | media | battery) "$1" ;;
    *)
        echo "Usage: $0 weather|media|battery" >&2
        exit 1
        ;;
esac
