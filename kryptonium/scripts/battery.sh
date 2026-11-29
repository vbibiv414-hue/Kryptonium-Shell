#!/bin/bash
bat=$(ls /sys/class/power_supply/ | grep -iE '^BAT' | head -1)
if [ -z "$bat" ]; then
  echo "N/A|N/A|N/A|N/A|N/A|N/A|N/A"
  exit 0
fi
base="/sys/class/power_supply/$bat"
percent=$(cat "$base/capacity" 2>/dev/null || echo "N/A")
status=$(cat "$base/status" 2>/dev/null || echo "N/A")
cycles=$(cat "$base/cycle_count" 2>/dev/null || echo "N/A")

voltage="N/A"
[ -f "$base/voltage_now" ] && voltage=$(awk -v v="$(cat "$base/voltage_now")" 'BEGIN{printf "%.1f", v/1000000}')

wattage="N/A"
if [ -f "$base/power_now" ]; then
  wattage=$(awk -v p="$(cat "$base/power_now")" 'BEGIN{printf "%.1f", p/1000000}')
elif [ -f "$base/current_now" ] && [ "$voltage" != "N/A" ]; then
  wattage=$(awk -v c="$(cat "$base/current_now")" -v v="$voltage" 'BEGIN{printf "%.1f", (c/1000000)*v}')
fi

health="N/A"
if [ -f "$base/energy_full" ] && [ -f "$base/energy_full_design" ]; then
  health=$(awk -v ef="$(cat "$base/energy_full")" -v efd="$(cat "$base/energy_full_design")" 'BEGIN{ if(efd>0) printf "%.0f", (ef/efd)*100; else print "N/A"}')
elif [ -f "$base/charge_full" ] && [ -f "$base/charge_full_design" ]; then
  health=$(awk -v cf="$(cat "$base/charge_full")" -v cfd="$(cat "$base/charge_full_design")" 'BEGIN{ if(cfd>0) printf "%.0f", (cf/cfd)*100; else print "N/A"}')
fi

temp="N/A"
[ -f "$base/temp" ] && temp=$(awk -v t="$(cat "$base/temp")" 'BEGIN{printf "%.1f", t/10}')

echo "${percent}|${status}|${cycles}|${voltage}|${wattage}|${health}|${temp}"
