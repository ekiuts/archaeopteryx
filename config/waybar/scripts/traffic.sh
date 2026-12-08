#!/bin/bash
# Simple network up/down throughput indicator for Waybar
IFACE=$(ip -o -4 route show default 2>/dev/null | awk '{print $5}' | head -1)
[ -z "$IFACE" ] && IFACE="lo"
RX1=$(cat /sys/class/net/$IFACE/statistics/rx_bytes 2>/dev/null || echo 0)
TX1=$(cat /sys/class/net/$IFACE/statistics/tx_bytes 2>/dev/null || echo 0)
sleep 1
RX2=$(cat /sys/class/net/$IFACE/statistics/rx_bytes 2>/dev/null || echo 0)
TX2=$(cat /sys/class/net/$IFACE/statistics/tx_bytes 2>/dev/null || echo 0)
RX=$(( (RX2 - RX1) / 1024 ))
TX=$(( (TX2 - TX1) / 1024 ))
printf "↓%dK ↑%dK" "$RX" "$TX"
