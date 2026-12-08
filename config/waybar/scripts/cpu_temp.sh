#!/bin/bash
for p in /sys/class/hwmon/hwmon*/temp*_input; do
  name=$(cat "$(dirname "$p")/name" 2>/dev/null)
  case "$name" in
    k10temp|coretemp|zenpower)
      printf '%d\n' "$(( $(cat "$p") / 1000 ))"
      exit 0
      ;;
  esac
done
exit 0
