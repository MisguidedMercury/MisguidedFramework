#!/bin/sh
# Run once per login by config.py, with the backend qtile is on:
#   autostart.sh x11 | wayland
# The wallpaper is painted by qtile itself (Screen(wallpaper=…) in config.py).

BACKEND=${1:-x11}
QTILE_DIR="$HOME/.config/qtile"
STATE="$HOME/.local/state/misguided-qtile"

# First login, or the state folder was cleared: write the theme files
# (Home Manager does this too, on every switch where they're missing).
[ -f "$STATE/current_theme" ] || "$QTILE_DIR/scripts/thememenu" --seed

# Password prompts for admin tasks (a wrapper misguided.qtile puts on PATH)
misguided-polkit-agent &

if [ "$BACKEND" = wayland ]; then
	# Tell D-Bus and systemd where the display is: portals (file pickers,
	# screen sharing) and anything D-Bus starts need it.
	dbus-update-activation-environment --systemd \
		WAYLAND_DISPLAY DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE
	# monitors: arrange them with wdisplays; qtile follows plug/unplug itself
fi

if [ "$BACKEND" = x11 ]; then
	# monitor layout saved in arandr (Layout > Save As, as default.sh)
	[ -x "$HOME/.screenlayout/default.sh" ] && "$HOME/.screenlayout/default.sh"

	# monitors plugged in after login: switched on (see the script)
	"$QTILE_DIR/scripts/randr-watch" &

	xsettingsd &    # open GTK apps follow theme switches through it

	picom --config "$QTILE_DIR/picom/picom.conf" -b &
fi

# tray icons: X11's tray is XEmbed; Wayland's (StatusNotifier) wants indicators
if [ "$BACKEND" = x11 ]; then nm-applet & else nm-applet --indicator & fi
blueman-applet &

dunst -config "$STATE/dunstrc" &

# first login only: where the keybindings are
if [ ! -f "$STATE/welcomed" ]; then
	mkdir -p "$STATE"
	touch "$STATE/welcomed"
	(sleep 3; notify-send -u normal -t 15000 \
		"Welcome to Misguided" \
		"Press Super + / anytime to see all keybindings.") &
fi
