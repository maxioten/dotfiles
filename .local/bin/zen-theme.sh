#!/bin/sh
F="$HOME/.config/cute/colors.json"     # my palette (was Serpantinum's)
P="$HOME/.config/zen/b4xt1zbv.Default (release)"
[ -f "$F" ] || exit 1
c() { grep -o "\"$1\": *\"#[0-9a-fA-F]*" "$F" | sed 's/.*"//'; }
rgb() { h=${1#\#}; printf "%d, %d, %d" "0x$(echo $h | cut -c1-2)" "0x$(echo $h | cut -c3-4)" "0x$(echo $h | cut -c5-6)"; }
mkdir -p "$P/chrome"
grep -qs legacyUserProfileCustomizations "$P/user.js" || echo 'user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);' >> "$P/user.js"
cat > "$P/chrome/userChrome.css" << CSS
:root {
  --zen-colors-primary: $(c base) !important;
  --zen-colors-secondary: $(c mantle) !important;
  --zen-colors-tertiary: $(c crust) !important;
  --zen-colors-border: $(c surface2) !important;
  --zen-primary-color: $(c red) !important;
  --zen-main-browser-background: rgba($(rgb $(c crust)), 0.55) !important;
}
#navigator-toolbox {
  background: rgba($(rgb $(c mantle)), 0.65) !important;
}
CSS
