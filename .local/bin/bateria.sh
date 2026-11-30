#!/bin/bash

BAT=$(cat /sys/class/power_supply/BAT0/capacity)
STATUS=$(cat /sys/class/power_supply/BAT0/status)

if [ "$BAT" -le 15 ] && [ "$STATUS" = "Discharging" ]; then
    notify-send -u critical "⚠️ Batería baja" "Queda $BAT% de batería"
fi
