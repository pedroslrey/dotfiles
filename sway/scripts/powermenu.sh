#!/bin/bash

[ "${FLOCKER}" != "$0" ] && exec env FLOCKER="$0" flock -en "$0" "$0" "$@" || :

poweroff=""
reboot=""
screenoff=""
hibernate=""
lock=""
logout=""
option=$(printf "$poweroff\n$reboot\n$screenoff\n$hibernate\n$lock\n$logout" | wofi --dmenu --cache-file=/dev/null --style=.config/wofi/powermenu/style.css --conf=.config/wofi/powermenu/config)
case "$option" in
"$poweroff")
	systemctl poweroff
	;;
"$reboot")
	systemctl reboot
	;;
"$screenoff")
	systemctl suspend
	gtklock
	;;
"$hibernate")
	gtklock &
	systemctl hibernate
	;;
"$lock")
	gtklock
	;;
"$logout")
	loginctl terminate-user rey 
	;;
esac
