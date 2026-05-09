#!/bin/bash

STATE_FILE="/tmp/waybar-net-traffic"
INTERVAL=2

get_iface() {
    ip route | grep -m1 '^default' | awk '{print $5}'
}

get_bytes() {
    local iface=$1
    awk -v iface="$iface:" '$1 == iface {print $2, $10}' /proc/net/dev
}

format_speed() {
    local val=$1
    if (( val >= 1048576 )); then
        printf "%.1fM" "$(echo "scale=1; $val / 1048576" | bc)"
    elif (( val >= 1024 )); then
        printf "%.0fK" "$(echo "scale=0; $val / 1024" | bc)"
    elif (( val > 0 )); then
        echo "${val}B"
    else
        echo "0"
    fi
}

iface=$(get_iface)
[[ -z "$iface" ]] && { echo '{"text": "↓0 ↑0"}'; exit 0; }

read -r rx tx <<< "$(get_bytes "$iface")"

if [[ -f "$STATE_FILE" ]]; then
    read -r prev_rx prev_tx prev_ts < "$STATE_FILE"
    now=$(date +%s)
    elapsed=$(( now - prev_ts ))
    if (( elapsed > 0 && elapsed < 30 )); then
        rx_speed=$(( (rx - prev_rx) / elapsed ))
        tx_speed=$(( (tx - prev_tx) / elapsed ))
        [[ $rx_speed -lt 0 ]] && rx_speed=0
        [[ $tx_speed -lt 0 ]] && tx_speed=0
        rx_fmt=$(format_speed $rx_speed)
        tx_fmt=$(format_speed $tx_speed)
        echo "{\"text\": \"↓$rx_fmt ↑$tx_fmt\", \"tooltip\": \"$iface: ↓$rx_fmt/s ↑$tx_fmt/s\"}"
    else
        echo "{\"text\": \"↓0 ↑0\", \"tooltip\": \"$iface\"}"
    fi
else
    echo "{\"text\": \"↓0 ↑0\", \"tooltip\": \"$iface\"}"
fi

echo "$rx $tx $(date +%s)" > "$STATE_FILE"
