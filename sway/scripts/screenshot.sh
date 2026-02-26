#!/bin/bash

region=$(slurp 2> /dev/null)

if [ $1 == "copy" ]; then
	if [ -n "$region" ]; then
		grim -g "$region" - | wl-copy
	else 
		grim - | wl-copy
	fi
elif [ $1 == "save" ]; then
	save_file="./Screenshots/$(date +"%Y.%m.%d_%H-%M-%S")_screenshot.png"
	if [ -n "$region" ]; then
		grim -g "$region" $save_file
	else 
		grim $save_file
	fi

	notify-send "Screenshot taken" "Saved in $save_file" \
		--icon=$save_file --app-name=Screenshots
fi