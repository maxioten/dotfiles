#!/bin/sh
F="$HOME/.config/cute/colors.json"     # my palette (was Serpantinum's)
OUT="$HOME/.config/spicetify/Themes/matugen/color.ini"
[ -f "$F" ] || exit 1
c() { grep -o "\"$1\": *\"#[0-9a-fA-F]*" "$F" | sed 's/.*#//'; }
cat > "$OUT" << INI
[cute]
text = $(c text)
subtext = $(c subtext0)
main = $(c surface0)
main-elevated = $(c surface1)
highlight = $(c surface1)
highlight-elevated = $(c surface2)
sidebar = $(c base)
player = $(c crust)
card = $(c surface1)
shadow = $(c crust)
selected-row = $(c subtext1)
button = $(c red)
button-active = $(c pink)
button-disabled = $(c overlay0)
tab-active = $(c surface2)
notification = $(c surface2)
notification-error = $(c maroon)
equalizer = $(c red)
misc = $(c surface2)
INI
spicetify apply
