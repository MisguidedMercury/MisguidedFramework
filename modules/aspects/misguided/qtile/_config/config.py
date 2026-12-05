# Copyright (c) 2025 JustAGuyLinux
# Misguided Framework's qtile: adapted from JustAGuyLinux's qtile setup
# (GPL-2.0, see LICENSE). Deployed read-only from the Nix store by
# misguided.qtile; the theme switcher keeps what changes in
# ~/.local/state/misguided-qtile/.

from libqtile import bar, layout, widget
from libqtile.widget import base
from libqtile.config import Click, Drag, Group, Key, Match, Screen, ScratchPad, DropDown
from libqtile.lazy import lazy
import os
import subprocess

from libqtile import hook, qtile
from colors import *


# ─── Backend ──────────────────────────────────────────────────────────
# The same config runs under X11 today and under qtile's Wayland backend
# later (settings.misguided.qtile.backend). Everything that differs between
# the two goes through WAYLAND below, so the Wayland work stays in one place.
def _backend():
    name = getattr(getattr(qtile, "core", None), "name", None)
    if name:
        return name
    # `qtile check`, or no core yet: go by the environment
    return "wayland" if os.environ.get("WAYLAND_DISPLAY") else "x11"


WAYLAND = _backend() == "wayland"

QTILE_DIR = os.path.expanduser("~/.config/qtile")
scripts = QTILE_DIR + "/scripts/"

# Session-local kitty config — the theme switcher writes its palette there
# (in the state folder: ~/.config/qtile is read-only); ~/.config/kitty stays
# untouched. Set here because qtile itself launches the terminal
# (lazy.spawn), so this is the environment kitty inherits.
os.environ["KITTY_CONFIG_DIRECTORY"] = os.path.join(STATE_DIR, "kitty")

# ─── Scaling ──────────────────────────────────────────────────────────
# Xft.dpi is the one size every X11 app agrees on. Without it kitty and Zed
# go by the panel's physical DPI (~141 on Romina's 15.6" 1080p) and come out
# about 1.5x bigger than Firefox and the GTK apps, which assume 96. 96 = 100%.
# Qtile doesn't scale, and apps are launched by qtile itself (lazy.spawn),
# so this is set here, in qtile's own environment, for them to inherit.
XFT_DPI = 96
if not WAYLAND:
    try:
        subprocess.run(["xrdb", "-merge"], text=True, timeout=2,
                       input=f"Xft.dpi: {XFT_DPI}\n")
    except (OSError, subprocess.SubprocessError):
        pass

# HiDPI / 4K: if type is tiny, set XFT_DPI to 192 (~200%) and uncomment the
# lines below, then restart qtile. For ~150% use 144, drop GDK_SCALE, and set
# the cursor size to 36.
# subprocess.run(["xrdb", "-merge"], text=True, input="Xcursor.size: 48\n")
# os.environ["GDK_SCALE"] = "2"          # GTK app widgets (thunar, zed)
# os.environ["GDK_DPI_SCALE"] = "0.5"    # cancel GTK's double font scaling
# os.environ["QT_AUTO_SCREEN_SCALE_FACTOR"] = "1"   # Qt apps follow Xft.dpi
# os.environ["XCURSOR_SIZE"] = "48"
# ──────────────────────────────────────────────────────────────────────

def notify_layout():
    """Show current layout in notification"""
    def _notify_layout(qtile):
        layout_name = qtile.current_group.layout.name
        layout_map = {
            "monadtall": "Monad Tall",
            "columns": "Columns", 
            "bsp": "BSP",
            "treetab": "Tree Tab",
            "matrix": "Matrix",
            "plasma": "Plasma",
            "floating": "Floating",
            "spiral": "Spiral",
            "ratiotile": "Ratio Tile",
            "max": "Maximized",
            "monadwide": "Monad Wide",
            "tile": "Tile",
            "verticaltile": "Vertical Tile",
            "stack": "Stack",
            "zoomy": "Zoomy"
        }
        display_name = layout_map.get(layout_name, layout_name.title())
        subprocess.run(["notify-send", "Layout", display_name, "-t", "1500", "-u", "low"])
    return _notify_layout

def notify_restart():
    """Show restart notification"""
    def _notify_restart(qtile):
        subprocess.run(["notify-send", "Qtile", "Restarting...", "-t", "2000", "-u", "normal"])
    return _notify_restart

def toggle_float_center():
    """Toggle floating and center at 75% size"""
    def _toggle_float_center(qtile):
        window = qtile.current_window
        if window:
            was_floating = window.floating
            window.toggle_floating()
            if not was_floating and window.floating:
                # Only resize/center when going from tiled to floating
                screen = qtile.current_screen
                width = int(screen.width * 0.70)
                height = int(screen.height * 0.60)
                window.set_size_floating(width, height)
                window.center()
    return _toggle_float_center

def resize_left():
    """Resize window left - intuitive based on focus"""
    def _resize_left(qtile):
        if not qtile.current_window:
            return
        layout = qtile.current_layout.name
        group = qtile.current_group

        if layout in ["bsp", "columns"]:
            qtile.current_layout.grow_left()
        elif layout in ["monadtall", "monadwide", "tile", "ratiotile"]:
            current_idx = group.windows.index(qtile.current_window)
            if current_idx == 0:
                qtile.current_layout.shrink()
            else:
                qtile.current_layout.grow()
        elif hasattr(qtile.current_layout, "shrink"):
            qtile.current_layout.shrink()
    return _resize_left

def resize_right():
    """Resize window right - intuitive based on focus"""
    def _resize_right(qtile):
        if not qtile.current_window:
            return
        layout = qtile.current_layout.name
        group = qtile.current_group

        if layout in ["bsp", "columns"]:
            qtile.current_layout.grow_right()
        elif layout in ["monadtall", "monadwide", "tile", "ratiotile"]:
            current_idx = group.windows.index(qtile.current_window)
            if current_idx == 0:
                qtile.current_layout.grow()
            else:
                qtile.current_layout.shrink()
        elif hasattr(qtile.current_layout, "grow"):
            qtile.current_layout.grow()
    return _resize_right

def resize_vertical(direction):
    """Grow the window up or down: bsp and columns grow that edge, monad
    layouts grow or shrink the window in its stack"""
    def _resize_vertical(qtile):
        if not qtile.current_window:
            return
        layout = qtile.current_layout
        if layout.name in ["bsp", "columns"]:
            layout.grow_up() if direction == "up" else layout.grow_down()
        elif layout.name in ["monadtall", "monadwide"]:
            layout.grow() if direction == "up" else layout.shrink()
    return _resize_vertical

def swap(direction):
    """Move the window that way, with the command the layout has for it"""
    def _swap(qtile):
        for prefix in ("shuffle_", "swap_", "move_"):
            cmd = getattr(qtile.current_layout, prefix + direction, None)
            if cmd:
                cmd()
                return
    return _swap

def window_to_screen(step):
    """Send the window to the group showing on the next or previous monitor,
    and follow it there"""
    def _window_to_screen(qtile):
        if qtile.current_window is None or len(qtile.screens) < 2:
            return
        i = (qtile.current_screen.index + step) % len(qtile.screens)
        qtile.current_window.togroup(qtile.screens[i].group.name)
        qtile.focus_screen(i)
    return _window_to_screen

def focus_left():
    """Focus window to the left, or cycle if floating"""
    def _focus_left(qtile):
        if not qtile.current_window:
            return
        if qtile.current_layout.name == "floating" or qtile.current_window.floating:
            qtile.current_group.prev_window()
        else:
            qtile.current_layout.left()
    return _focus_left

def focus_right():
    """Focus window to the right, or cycle if floating"""
    def _focus_right(qtile):
        if not qtile.current_window:
            return
        if qtile.current_layout.name == "floating" or qtile.current_window.floating:
            qtile.current_group.next_window()
        else:
            qtile.current_layout.right()
    return _focus_right

def toggle_treetab():
    """Toggle between TreeTab (qtile's closest thing to bspwm-tabs) and MonadTall"""
    def _toggle_treetab(qtile):
        group = qtile.current_group
        target = "monadtall" if group.layout.name == "treetab" else "treetab"
        group.setlayout(target)
        subprocess.run(["notify-send", "Layout",
                        "Tree Tab" if target == "treetab" else "Monad Tall",
                        "-t", "1500", "-u", "low"])
    return _toggle_treetab

@hook.subscribe.startup_once
def autostart():
    subprocess.run([scripts + "autostart.sh", "wayland" if WAYLAND else "x11"])


mod = "mod4"
terminal = "kitty"
browser = "firefox"
editor = "zeditor"
launcher = "rofi -show drun -theme ~/.config/qtile/rofi/config.rasi"

# the active theme's palette (colors.ini, written by the theme switcher)
colors, backgroundColor, foregroundColor, workspaceColor, foregroundColorTwo = load_colors()

keys = [

# === WM CONTROL ===
    Key([mod], "q", lazy.window.kill(), desc="Close focused window"),
    # X11 restarts in place; Wayland can't, so it reloads the config instead
    Key([mod, "shift"], "r", lazy.function(notify_restart()),
        lazy.reload_config() if WAYLAND else lazy.restart(), desc="Restart Qtile"),
    Key([mod, "shift"], "q", lazy.shutdown(), desc="Exit Qtile"),
    Key([mod], "x", lazy.spawn(scripts + "power"), desc="Power menu"),

# === LAUNCH ===
    Key([mod], "space", lazy.spawn(launcher), desc="App launcher"),
    Key([mod], "Return", lazy.spawn(terminal), desc="Launch terminal"),
    Key([mod], "b", lazy.spawn(browser), desc="Launch browser"),
    Key([mod, "shift"], "b", lazy.spawn(browser + " --private-window"), desc="Launch browser (private)"),
    Key([mod], "f", lazy.spawn("thunar"), desc="Launch file manager"),
    Key([mod], "e", lazy.spawn(editor), desc="Launch editor (Zed)"),
    Key([mod], "slash", lazy.spawn(scripts + "help"), desc="Show keybindings"),
    Key([mod, "shift"], "t", lazy.spawn(scripts + "thememenu"), desc="Theme switcher"),

# === WINDOW NAVIGATION ===
    Key([mod], "Left", lazy.function(focus_left()), desc="Focus left"),
    Key([mod], "h", lazy.function(focus_left()), desc="Focus left"),
    Key([mod], "Right", lazy.function(focus_right()), desc="Focus right"),
    Key([mod], "l", lazy.function(focus_right()), desc="Focus right"),
    Key([mod], "Up", lazy.layout.up(), desc="Focus up"),
    Key([mod], "k", lazy.layout.up(), desc="Focus up"),
    Key([mod], "Down", lazy.layout.down(), desc="Focus down"),
    Key([mod], "j", lazy.layout.down(), desc="Focus down"),
    Key(["mod1"], "Tab", lazy.group.next_window(), desc="Alt-Tab cycle windows"),

# === WINDOW MOVE/SWAP ===
    Key([mod, "shift"], "Left",  lazy.function(swap("left")),  desc="Swap window left"),
    Key([mod, "shift"], "h",     lazy.function(swap("left")),  desc="Swap window left"),
    Key([mod, "shift"], "Right", lazy.function(swap("right")), desc="Swap window right"),
    Key([mod, "shift"], "l",     lazy.function(swap("right")), desc="Swap window right"),
    Key([mod, "shift"], "Up",    lazy.function(swap("up")),    desc="Swap window up"),
    Key([mod, "shift"], "k",     lazy.function(swap("up")),    desc="Swap window up"),
    Key([mod, "shift"], "Down",  lazy.function(swap("down")),  desc="Swap window down"),
    Key([mod, "shift"], "j",     lazy.function(swap("down")),  desc="Swap window down"),

# === MONITORS ===
    Key([mod], "comma", lazy.prev_screen(), desc="Focus previous monitor"),
    Key([mod], "period", lazy.next_screen(), desc="Focus next monitor"),
    Key([mod, "shift"], "comma", lazy.function(window_to_screen(-1)), desc="Send window to previous monitor, follow it"),
    Key([mod, "shift"], "period", lazy.function(window_to_screen(1)), desc="Send window to next monitor, follow it"),

# === WINDOW RESIZE ===
    Key([mod, "control"], "Left",  lazy.function(resize_left()),  desc="Resize window left"),
    Key([mod, "control"], "h",     lazy.function(resize_left()),  desc="Resize window left"),
    Key([mod, "control"], "Right", lazy.function(resize_right()), desc="Resize window right"),
    Key([mod, "control"], "l",     lazy.function(resize_right()), desc="Resize window right"),
    Key([mod, "control"], "Up",    lazy.function(resize_vertical("up")),   desc="Grow window up"),
    Key([mod, "control"], "k",     lazy.function(resize_vertical("up")),   desc="Grow window up"),
    Key([mod, "control"], "Down",  lazy.function(resize_vertical("down")), desc="Grow window down"),
    Key([mod, "control"], "j",     lazy.function(resize_vertical("down")), desc="Grow window down"),
    Key([mod, "control"], "equal", lazy.layout.normalize(), desc="Reset all window sizes"),

# === LAYOUTS ===
    Key([mod], "Tab", lazy.next_layout(), lazy.function(notify_layout()), desc="Cycle layouts"),
    Key([mod], "t", lazy.layout.toggle_split(), desc="Toggle split direction (BSP)"),
    Key([mod], "w", lazy.function(toggle_treetab()), desc="Toggle tab group (TreeTab)"),
    Key([mod], "y", lazy.spawn(scripts + "layoutmenu"), desc="Layout menu"),

# === WINDOW STATE ===
    Key([mod, "shift"], "space", lazy.function(toggle_float_center()), desc="Toggle floating, center"),
    Key([mod, "shift"], "f", lazy.window.toggle_fullscreen(), desc="Toggle fullscreen"),

# === SCRATCHPADS ===
    Key([mod, "shift"], "Return", lazy.group['scratchpad'].dropdown_toggle('terminal'), desc="Toggle terminal scratchpad"),
    Key([mod, "mod1"], "a", lazy.group['scratchpad'].dropdown_toggle('audio'), desc="Toggle audio scratchpad"),

# === MEDIA & BRIGHTNESS ===
    Key([mod], "F12", lazy.spawn(scripts + "changevolume up"), desc="Volume up"),
    Key([mod], "F11", lazy.spawn(scripts + "changevolume down"), desc="Volume down"),
    Key([mod], "F10", lazy.spawn(scripts + "changevolume mute"), desc="Mute/Unmute"),
    Key([], "XF86AudioRaiseVolume", lazy.spawn(scripts + "changevolume up"), desc="Volume up"),
    Key([], "XF86AudioLowerVolume", lazy.spawn(scripts + "changevolume down"), desc="Volume down"),
    Key([], "XF86AudioMute", lazy.spawn(scripts + "changevolume mute"), desc="Mute/Unmute"),
    Key([], "XF86MonBrightnessUp", lazy.spawn("brightnessctl set +5%"), desc="Brightness up"),
    Key([], "XF86MonBrightnessDown", lazy.spawn("brightnessctl set 5%-"), desc="Brightness down"),

# === SCREENSHOTS ===
    Key([mod], "s", lazy.spawn(scripts + "screenshot full"), desc="Screenshot (full)"),
    Key([mod, "shift"], "s", lazy.spawn(scripts + "screenshot region"), desc="Screenshot (region)"),
]

groups = [
	Group('1', label="1", layout="monadtall"),
	Group('2', label="2", layout="monadtall"),
	Group('3', label="3", layout="monadtall"),
	Group('4', label="4", layout="monadtall"),
	Group('5', label="5", layout="monadtall"),
	Group('6', label="6", layout="monadtall"),
	Group('7', label="7", layout="monadtall"),
	Group('8', label="8", matches=[Match(wm_class='discord')], layout="monadtall"),
	Group('9', label="9", matches=[Match(wm_class='gimp')], layout="max"),
	Group('0', label="10", matches=[Match(wm_class='obs')], layout="columns"),
	Group('minus', label="11", layout="monadtall"),
	Group('equal', label="12", layout="monadtall"),
]

# the number each group shows when it has windows (the bar's dots)
group_numbers = {g.name: g.label for g in groups}

# Define scratchpads
groups.append(ScratchPad("scratchpad", [
    DropDown("terminal", "kitty", width=0.6, height=0.6, x=0.2, y=0.02),
    DropDown("audio", "kitty --class audio -e pulsemixer", width=0.5, height=0.5, x=0.25, y=0.02),
]))



for i in groups:
    if i.name != "scratchpad":  # Skip scratchpad groups
        keys.extend(
            [
                # mod1 + letter of group = switch to group
                Key(
                    [mod],
                    i.name,
                    lazy.group[i.name].toscreen(),
                    desc="Switch to group {}".format(i.name),
                ),
                # mod1 + shift + letter of group = switch to & move focused window to group
                Key(
                    [mod, "shift"],
                    i.name,
                    lazy.window.togroup(i.name, switch_group=True),
                    desc="Switch to & move focused window to group {}".format(i.name),
                ),
                # Or, use below if you prefer not to switch to that group.
                # # mod1 + shift + letter of group = move focused window to group
                # Key([mod, "shift"], i.name, lazy.window.togroup(i.name),
                #     desc="move focused window to group {}".format(i.name)),
            ]
        )

# Define layouts and layout themes
layout_theme = {
        "margin":5,
        "border_width": 2,
        "border_focus": colors[3],
        "border_normal": colors[1]
    }

# Layout preference by monitor type:
# MonadTall - Default layout (master-stack tiling)
# BSP - Traditional monitors (16:9, 4:3)
# Columns - Ultrawide monitors (21:9, 32:9)
layouts = [
    layout.MonadTall(**layout_theme),
    layout.Bsp(**layout_theme),
    layout.Columns(**layout_theme, num_columns=3),
    layout.Max(**layout_theme),
    layout.TreeTab(
        active_bg=colors[3][0],
        active_fg=backgroundColor,
        inactive_bg=colors[1][0],
        inactive_fg=foregroundColor,
        bg_color=backgroundColor,
        border_width=2,
        font='Inter',
        fontsize=13,
        panel_width=200,
        sections=['Main'],
        section_fontsize=14,
        section_fg=foregroundColorTwo,
    ),
    layout.Floating(**layout_theme),
    layout.Zoomy(**layout_theme),
]

# The bar: Roboto Mono's Propo build (the icons at their own width),
# the taskbar's titles in Inter like the rofi menus
widget_defaults = dict(
    font="RobotoMono Nerd Font Propo",
    background=backgroundColor,
    foreground=foregroundColor,
    fontsize=14,
    padding=6,
)
extension_defaults = widget_defaults.copy()

primary = colors[3][0]
secondary = colors[4][0]
alert = colors[9][0]
bg_alt = colors[1][0]


def mix(a, b, r):
    """#rrggbb: r of color a over color b"""
    a, b = a.lstrip("#"), b.lstrip("#")
    return "#" + "".join(
        f"{round(int(a[i:i + 2], 16) * r + int(b[i:i + 2], 16) * (1 - r)):02x}"
        for i in (0, 2, 4))


faded = mix(foregroundColor, backgroundColor, 0.55)


def icon(glyph, color=primary):
    """a glyph in the accent, before a widget's text"""
    return f"<span foreground='{color}'>{glyph}</span> {{}}"


def hairline():
    return widget.Sep(linewidth=1, size_percent=45, padding=14,
                      foreground=mix(foregroundColor, backgroundColor, 0.25))


def slash():
    return widget.TextBox(text="╱", padding=10, foreground=mix(foregroundColor, backgroundColor, 0.35))


def count_monitors():
    # one bar per monitor; any failure falls back to a single bar.
    # Wayland: qtile matches outputs to the screens list in order and ignores
    # the extra ones, so a few spare bars cover any monitor count.
    if WAYLAND:
        return 4
    try:
        out = subprocess.run(["xrandr", "--listactivemonitors"],
                             capture_output=True, text=True, timeout=2).stdout
        return max(1, len(out.splitlines()) - 1)
    except (OSError, subprocess.SubprocessError):
        return 1


# laptops: brightness and battery show only where there are some
backlight = next(iter(sorted(os.listdir("/sys/class/backlight"))), None) \
    if os.path.isdir("/sys/class/backlight") else None
has_battery = any(n.startswith("BAT") for n in os.listdir("/sys/class/power_supply")) \
    if os.path.isdir("/sys/class/power_supply") else False

# The layout beside the groups: a symbol in the accent (True) or qtile's
# layout picture (False)
LAYOUT_SYMBOLS = True
layout_symbols = {
    "monadtall": "\U000f0574",  # quilt: one big, a stack beside
    "bsp": "\U000f056e",        # split and split again
    "columns": "\U000f0576",    # columns
    "max": "\U000f05af",        # one window
    "treetab": "\U000f0645",    # tree
    "floating": "\U000f0137",   # stacked windows
    "zoomy": "\U000f06ed",      # magnifier
}


class LayoutSymbol(base._TextBox):
    """The current layout of this bar's screen, as a symbol"""

    def __init__(self, **config):
        base._TextBox.__init__(self, "", bar.CALCULATED, **config)

    def _configure(self, qtile, bar):
        base._TextBox._configure(self, qtile, bar)
        self.show(self.bar.screen.group.layout)
        hook.subscribe.layout_change(self.layout_changed)

    def show(self, layout):
        self.text = layout_symbols.get(layout.name, layout.name)

    def layout_changed(self, layout, group):
        if group.screen is not None and group.screen == self.bar.screen:
            self.show(layout)
            self.bar.draw()

    def finalize(self):
        hook.unsubscribe.layout_change(self.layout_changed)
        base._TextBox.finalize(self)


def layout_widget():
    click = {"Button1": lazy.spawn(scripts + "layoutmenu")}
    if LAYOUT_SYMBOLS:
        return LayoutSymbol(foreground=primary, fontsize=17, padding=4, mouse_callbacks=click)
    # CurrentLayoutIcon is gone from qtile 0.33: the name instead
    if hasattr(widget, "CurrentLayoutIcon"):
        return widget.CurrentLayoutIcon(
            custom_icon_paths=[QTILE_DIR + "/icons/layouts"],
            scale=0.6, padding=2, mouse_callbacks=click)
    return widget.CurrentLayout(foreground=primary, mouse_callbacks=click)


def caps_lock():
    """ CAPS  while Caps Lock is on (X11 only: xset reads it)"""
    if WAYLAND:
        return ""
    try:
        out = subprocess.run(["xset", "q"], capture_output=True, text=True, timeout=1).stdout
    except (OSError, subprocess.SubprocessError):
        return ""
    return " CAPS " if "Caps Lock:   on" in out else ""


def tray():
    """X11's system tray; under Wayland qtile has StatusNotifier instead"""
    if WAYLAND:
        return widget.StatusNotifier(icon_size=18, padding=8)
    return widget.Systray(icon_size=18, padding=8)


# Widgets can't be shared between bars, so every bar gets a fresh list.
# Only one tray may exist: it goes on the first screen's bar.
def init_bar(systray):
    return bar.Bar(
        [
            # the launcher, the groups, the layout
            widget.TextBox(
                text="",  # NixOS
                foreground=primary,
                fontsize=17,
                padding=10,
                mouse_callbacks={"Button1": lazy.spawn(launcher)},
            ),
            widget.GroupBox(
                disable_drag=True,
                use_mouse_wheel=False,
                highlight_method="text",
                active=foregroundColor,
                inactive=mix(foregroundColor, backgroundColor, 0.3),
                this_current_screen_border=primary,
                this_screen_border=secondary,
                other_current_screen_border=faded,
                other_screen_border=faded,
                urgent_alert_method="text",
                urgent_text=alert,
                margin_x=0,
                padding_x=5,
                fontsize=15,
            ),
            hairline(),
            layout_widget(),
            hairline(),

            # the taskbar: this group's windows, the focused one on a block
            widget.TaskList(
                font="Inter",
                fontsize=13,
                highlight_method="block",
                border=bg_alt,
                urgent_border=alert,
                rounded=True,
                icon_size=16,
                margin_y=4,
                padding_x=10,
                padding_y=4,
                spacing=4,
                max_title_width=240,
                markup_normal=f"<span foreground='{faded}'>{{}}</span>",
                # no state marks (Inter has none of the Nerd Font glyphs):
                # a minimized window is in faded italics instead
                txt_floating="",
                txt_maximized="",
                txt_minimized="",
                markup_minimized=f"<span foreground='{faded}'><i>{{}}</i></span>",
            ),

            # what's playing, while something is
            widget.Mpris2(
                format="{xesam:title} · {xesam:artist}",
                paused_text="",
                stopped_text="",
                no_metadata_text="",
                max_chars=40,
                scroll=False,
                fmt=icon("󰎆"),
            ),
            # cpu, memory, disk, volume, then date and time, each an icon in the
            # second color before its value, groups apart by a faint slash (oxwm's)
            widget.CPU(format="{load_percent:.0f}%", fmt=icon("󰻠", secondary)),
            slash(),
            widget.Memory(format="{MemPercent:.0f}%", fmt=icon("󰍛", secondary)),
            slash(),
            widget.DF(partition="/", visible_on_warn=False, format="{r:.0f}%", fmt=icon("󰋊", secondary)),
            slash(),
            widget.Volume(
                fmt=icon("󰕾", secondary),
                mute_command="pamixer -t",
                volume_up_command="pamixer -i 2",
                volume_down_command="pamixer -d 2",
                get_volume_command="pamixer --get-volume-human",
                check_mute_command="pamixer --get-mute",
                check_mute_string="true",
                mouse_callbacks={"Button3": lazy.spawn("pavucontrol")},
            ),
            *([slash(), widget.Backlight(backlight_name=backlight, fmt=icon("󰃠", secondary),
                                         change_command="brightnessctl set {0}%")] if backlight else []),
            *([slash(), widget.Battery(format="{percent:2.0%}", fmt=icon("󰁹", secondary),
                                       low_foreground=alert, show_short_text=False,
                                       update_interval=30)] if has_battery else []),
            slash(),
            widget.Clock(
                format="%a %-d %b",
                mouse_callbacks={"Button1": lazy.spawn("gsimplecal")},
            ),
            widget.Clock(
                format="%-I:%M %p",
                foreground=primary,
            ),
            slash(),
            widget.GenPollText(
                func=caps_lock,
                update_interval=1,
                padding=4,
                foreground=backgroundColor,
                background=alert,
            ),
            # a screenshot of a region (Super + Shift + s; Super + s for the whole screen)
            widget.TextBox(
                text="󰻛",
                foreground=secondary,
                fontsize=16,
                padding=8,
                mouse_callbacks={"Button1": lazy.spawn(scripts + "screenshot region")},
            ),
            *([tray()] if systray else []),
            widget.TextBox(
                text="󰐥",
                foreground=alert,
                fontsize=16,
                padding=12,
                mouse_callbacks={"Button1": lazy.spawn(scripts + "power")},
            ),
        ],
        32,
        background=backgroundColor,
        # floating, in line with the windows' gaps, framed like an unfocused
        # window: the borders' 2px in the theme's second background
        margin=[5, 5, 0, 5],
        border_width=2,
        border_color=bg_alt,
    )


# The dots: a group with windows shows its number, an empty one a dot.
# Set once qtile is done with the event: a closing window still counts
# while its hook runs.
def relabel_groups():
    for g in qtile.groups:
        if g.name in group_numbers:
            g.set_label(group_numbers[g.name] if g.windows else "●")


def label_groups(*_):
    qtile.call_soon(relabel_groups)


for h in ("startup_complete", "client_managed", "client_killed", "group_window_add"):
    getattr(hook.subscribe, h)(label_groups)

# The theme's wallpaper, painted by qtile itself (X11 and Wayland alike)
wallpaper = load_wallpaper()
screens = [
    Screen(top=init_bar(systray=(n == 0)), wallpaper=wallpaper, wallpaper_mode="fill")
    for n in range(count_monitors())
]


# Monitors turned on, off or moved after login: the bars were made for
# the layout there at startup, so restart (windows stay) to give each
# monitor its own. One restart a second after the last change, as they
# come in bursts; qtile's own reconfigure is off (reconfigure_screens):
# rebuilding the bars in place, it starts a second tray before the first
# one is gone.
restart_pending = None


def restart_on_screen_change(event):
    # qtile (0.33+) fires screen_change with no event every time it loads the
    # config; restarting on that one would restart forever
    if event is None:
        return
    global restart_pending
    if restart_pending:
        restart_pending.cancel()
    restart_pending = qtile.call_later(1, qtile.restart)


# X11 only: Wayland can't restart, and qtile reconfigures its outputs itself
if not WAYLAND:
    hook.subscribe.screen_change(restart_on_screen_change)

# Drag floating layouts.
mouse = [
    Drag([mod], "Button1", lazy.window.set_position_floating(), start=lazy.window.get_position()),
    Drag([mod], "Button3", lazy.window.set_size_floating(), start=lazy.window.get_size()),
    Click([mod], "Button2", lazy.window.bring_to_front()),
]

dgroups_key_binder = None
dgroups_app_rules = []
follow_mouse_focus = True
bring_front_click = False
cursor_warp = False
floating_layout = layout.Floating(
border_width=2,
border_focus=colors[3],
border_normal=colors[1],
    float_rules=[
        # Run the utility of `xprop` to see the wm class and name of an X client.
        *layout.Floating.default_float_rules,
        Match(wm_class="org.gnome.Loupe"),  # image viewer
        Match(wm_class="blueman-manager"),  # bluetooth
        Match(wm_class="nm-connection-editor"),  # network connections
        Match(wm_class="nwg-look"),  # nwg-look (GTK theme manager)
        Match(wm_class="pavucontrol"),  # pavucontrol
        Match(wm_class="Galculator"),  # calculator
        Match(wm_class="confirmreset"),  # gitk
        Match(wm_class="makebranch"),  # gitk
        Match(wm_class="maketag"),  # gitk
        Match(wm_class="ssh-askpass"),  # ssh-askpass
        Match(title="branchdialog"),  # gitk
        Match(title="pinentry"),  # GPG key password entry
    ]
)
auto_fullscreen = True
focus_on_window_activation = "smart"
reconfigure_screens = WAYLAND

# If things like steam games want to auto-minimize themselves when losing
# focus, should we respect this or not?
auto_minimize = True

# When using the Wayland backend, this configures input devices (X11 gets
# the same from NixOS's libinput settings).
wl_input_rules = None
if WAYLAND:
    try:
        from libqtile.backend.wayland import InputConfig
        wl_input_rules = {
            "type:touchpad": InputConfig(tap=True, natural_scroll=True, dwt=True),
            "type:keyboard": InputConfig(kb_layout="us"),
        }
    except ImportError:
        pass

wmname = "qtile"
