#!/bin/sh
last=""
apply() {
  if [ "$(cat /sys/class/power_supply/ACAD/online)" = "1" ]; then hz=120; else hz=60; fi
  if [ "$hz" != "$last" ]; then
    hyprctl eval "hl.monitor({ output = 'eDP-1', mode = '2880x1800@$hz', position = '0x0', scale = 2 })" >/dev/null
    last="$hz"
  fi
}
apply
udevadm monitor --udev --subsystem-match=power_supply | while read -r _; do apply; done
