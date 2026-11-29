#!/bin/bash
read -r cpu_line < /proc/stat
mapfile -t cores < <(grep -E '^cpu[0-9]' /proc/stat)

get_stats() {
  local -a f=($1)
  local idle=${f[4]}
  local total=0
  for i in 1 2 3 4 5 6 7 8; do total=$((total + ${f[i]:-0})); done
  echo "$idle $total"
}

read p_idle p_total < <(get_stats "$cpu_line")
declare -a p_core_idle p_core_total
for i in "${!cores[@]}"; do
  read idle total < <(get_stats "${cores[$i]}")
  p_core_idle[$i]=$idle
  p_core_total[$i]=$total
done

sleep 0.3

read -r cpu_line2 < /proc/stat
mapfile -t cores2 < <(grep -E '^cpu[0-9]' /proc/stat)
read n_idle n_total < <(get_stats "$cpu_line2")
diff_idle=$((n_idle - p_idle))
diff_total=$((n_total - p_total))
cpu_pct=0
[ "$diff_total" -gt 0 ] && cpu_pct=$(( (diff_total - diff_idle) * 100 / diff_total ))

core_pcts=""
for i in "${!cores2[@]}"; do
  read idle total < <(get_stats "${cores2[$i]}")
  di=$((idle - ${p_core_idle[$i]:-0}))
  dt=$((total - ${p_core_total[$i]:-0}))
  pct=0
  [ "$dt" -gt 0 ] && pct=$(( (dt - di) * 100 / dt ))
  core_pcts="${core_pcts}${pct},"
done

mem_total=$(awk '/MemTotal/{print $2}' /proc/meminfo)
mem_avail=$(awk '/MemAvailable/{print $2}' /proc/meminfo)
mem_pct=0
[ "$mem_total" -gt 0 ] && mem_pct=$(( (mem_total - mem_avail) * 100 / mem_total ))

thermal_c="N/A"
tz=$(ls -d /sys/class/thermal/thermal_zone* 2>/dev/null | head -1)
if [ -n "$tz" ] && [ -f "$tz/temp" ]; then
  thermal_c=$(( $(cat "$tz/temp") / 1000 ))
fi

storage_pct=$(df / --output=pcent | tail -1 | tr -dc '0-9')

echo "${cpu_pct}|${mem_pct}|${thermal_c}|${storage_pct}|${core_pcts%,}"
