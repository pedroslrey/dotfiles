#!/bin/bash

# [ "${FLOCKER}" != "$0" ] && exec env FLOCKER="$0" flock -en "$0" "$0" "$@" || :

echo "" | wofi --dmenu --prompt "Loading..." \
	--conf=./.config/wofi/wifimenu/config --style=./.config/wofi/wifimenu/style.css &
P1_PID=$!

tmp_file=$(mktemp)
nmcli -t -f ACTIVE,SSID,SIGNAL dev wifi list > "$tmp_file" &
P2_PID=$!

wait -n

if ! ps -p $P1_PID > /dev/null; then
	rm -f "$tmp_file"
	kill $P2_PID
	exit
fi

raw_list="$(cat "$tmp_file")"
rm -f $tmp_file
kill $P1_PID

nmcli dev wifi rescan
current=$(echo "$raw_list" | grep "^yes" | cut -d: -f2)

network_list=$(echo "$raw_list" \
	| grep "^no:" \
	| grep -v "::" \
	| sed "s/^no://" \
	| awk -F':' '{printf "%-32s  %s%%\n", $1, $2}')

menu=""
if [ -n "$current" ]; then
	menu="Disconnect: $current\n"
fi
menu+="$network_list"

chosen=$(echo -e "$menu" | wofi --dmenu --prompt "Search for a Wi-Fi Network..." \
	--conf=./.config/wofi/wifimenu/config --style=./.config/wofi/wifimenu/style.css \
	--matching=multicontains)

[ -z "$chosen" ] && exit

if [[ "$chosen" == Disconnect:* ]]; then
	notify-send "Wi-Fi" "Disconnecting..." \
			--icon network-wireless --app-name="Network Manager"
	nmcli connection down id "$current"
else
	chosen_ssid=$(echo "$chosen" | sed -E "s/[[:space:]]*.*$//")

	is_known=$(nmcli -t -f NAME connection show | grep -Fx "$chosen_ssid")

	if [ -n "$is_known" ]; then
		notify-send "Wi-Fi" "Connecting to $chosen_ssid..." \
			--icon network-wireless --app-name="Network Manager"
		if nmcli connection up id "$chosen_ssid"; then
			notify-send "Wi-Fi" "Successfully connected to $chosen_ssid." \
				--icon network-wireless --app-name="Network Manager"
		else
			notify-send "Wi-Fi" "Failed to connect to $chosen_ssid." \
				--icon=network-wireless --app-name="Network Manager"
			nmcli connection delete $chosen_ssid
		fi	
	else
		security=$(nmcli -t -f SSID,SECURITY dev wifi list \
			| grep -F "$chosen_ssid:" \
			| cut -d: -f2 \
			| head -n 1)

		if [ -z "$security" ] || [ "$security" == "--" ]; then
			notify-send "Wi-Fi" "Connecting to open network $chosen_ssid..." \
				--icon network-wireless --app-name="Network Manager"

			if nmcli dev wifi connect "$chosen_ssid"; then
				notify-send "Wi-Fi" "Successfully connected to $chosen_ssid." \
					--icon network-wireless --app-name="Network Manager"
			else
				notify-send "Wi-Fi" "Failed to connect to $chosen_ssid." \
					--icon network-wireless --app-name="Network Manager"
			fi
		else
			password=$(echo "" | wofi --dmenu --prompt "Password for $chosen_ssid" --password --lines=1)

			[ -z "$password" ] && exit

			notify-send "Wi-Fi" "Authenticating..." \
				--icon dialog-password --app-name="Network Manager"
			if nmcli dev wifi connect "$chosen_ssid" password "$password"; then
				notify-send "Wi-Fi" "Successfully connected to $chosen_ssid." \
					--icon network-wireless --app-name="Network Manager"
			else
				notify-send "Wi-Fi" "Failed to authenticate." \
					--icon network-wireless --app-name="Network Manager"
				nmcli connection delete $chosen_ssid
			fi
		fi
	fi
fi