#!/bin/bash

FAN_STATE_FILE="/tmp/waybar-fan-mode"
ECTL="sudo ectool --name=cros_ec"

get_fan_rpm() {
    $ECTL pwmgetfanrpm all 2>/dev/null | grep -oP 'Fan \d+ RPM: \K\d+'
}

get_current_mode() {
    if [[ -f "$FAN_STATE_FILE" ]]; then
        cat "$FAN_STATE_FILE"
    else
        echo "auto"
    fi
}

output_status() {
    local rpm=$(get_fan_rpm)
    local mode=$(get_current_mode)
    local text
    local tooltip

    if [[ "$mode" == "auto" ]]; then
        text="󰈐 ${rpm}"
        tooltip="Fan: ${rpm} RPM (Auto)"
    else
        text="󰈐 ${rpm}"
        tooltip="Fan: ${rpm} RPM (${mode}%)"
    fi

    echo "{\"text\": \"$text\", \"tooltip\": \"$tooltip\", \"class\": \"$mode\"}"
}

show_menu() {
    local current_mode=$(get_current_mode)
    local options=("Auto" "0" "25" "50" "75" "100")
    local selected_idx=0

    for i in "${!options[@]}"; do
        if [[ "${options[$i]}" == "$current_mode" ]]; then
            selected_idx=$i
            break
        fi
    done

    local choice=$(printf "%s\n" "${options[@]}" | /usr/bin/walker --dmenu --placeholder "Fan Speed" --current "$selected_idx" 2>/dev/null)

    if [[ -z "$choice" ]]; then
        return
    fi

    case "$choice" in
        Auto)
            $ECTL autofanctrl on 2>/dev/null
            echo "auto" > "$FAN_STATE_FILE"
            ;;
        *)
            $ECTL fanduty "$choice" 2>/dev/null
            echo "$choice" > "$FAN_STATE_FILE"
            ;;
    esac
}

case "${1:-status}" in
    menu)
        show_menu
        ;;
    status|--status)
        output_status
        ;;
    *)
        output_status
        ;;
esac
