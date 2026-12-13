# ASUS DialPad layout for the ProArt PX13, built into the driver package as
# layouts/px13.py by asus-dialpad.nix (edit, then `nh os switch`).
#
# Geometry is copied from upstream's proartp16 layout (same touchpad dial).
#
# Every function is picked by the keyboard modifier held while turning (the
# driver watches the keyboard itself, so this works under any compositor):
#   turn          scroll
#   Ctrl + turn   zoom (the app sees Ctrl+scroll)
#   Shift + turn  volume  (wpctl, 3% a step, capped at 100%)
#   Alt + turn    screen brightness (brightnessctl, 5% a step)
# One step fires every `default_treshold` degrees of rotation (90 by
# default; set it in ~/.config/asus-dialpad-driver/dialpad_dev, read live).
#
# Entry fields: "key" (an EV_KEY, or a list of EV_KEY/EV_REL codes sent
# together, with "value" for EV_REL amounts), "command" (shell), "modifier"
# (must be held), "trigger" ("immediate" while turning).
# The centre button is left unbound: upstream's single-function code path
# looks up a per-function entry after a centre action and fails without one.
from libevdev import EV_KEY, EV_REL

top_right_icon_width = 250
top_right_icon_height = 250

circle_diameter = 919
center_button_diameter = 364
circle_center_x = 586
circle_center_y = 573

WHEEL = [EV_REL.REL_WHEEL, EV_REL.REL_WHEEL_HI_RES]


def turn(up, down, modifier=None):
    """One clockwise/counterclockwise pair, as entries for each direction."""
    def entry(action):
        e = dict(action, trigger="immediate")
        if modifier:
            e["modifier"] = modifier
        return e

    return entry(up), entry(down)


scroll = turn({"key": WHEEL, "value": [1, 120]}, {"key": WHEEL, "value": [-1, -120]})
zoom = turn(
    {"key": WHEEL, "value": [1, 120]},
    {"key": WHEEL, "value": [-1, -120]},
    EV_KEY.KEY_LEFTCTRL,
)
volume = turn(
    {"command": "wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 3%+"},
    {"command": "wpctl set-volume @DEFAULT_AUDIO_SINK@ 3%-"},
    EV_KEY.KEY_LEFTSHIFT,
)
brightness = turn(
    {"command": "brightnessctl -q set 5%+"},
    {"command": "brightnessctl -q set 5%-"},
    EV_KEY.KEY_LEFTALT,
)

functions = [scroll, zoom, volume, brightness]

app_shortcuts = {
    "none": {
        "center": [],
        "clockwise": [cw for cw, _ in functions],
        "counterclockwise": [ccw for _, ccw in functions],
    }
}
