## PlayerInput autoload (D-004): builds the input actions in code (no editor) and
## turns them into the sim's per-player bitmask (game/sim/buttons.gd).
## Slice 1: player 1 takes the keyboard and every pad. Slice 2 gives each player
## their own pad or keyboard half.
extends Node

const Buttons = preload("res://game/sim/buttons.gd")
const DEADZONE := 0.35

const KEYS := {
	"up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT],
	"attack": [KEY_J, KEY_Z], "jump": [KEY_K, KEY_X], "special": [KEY_L, KEY_C], "start": [KEY_ENTER, KEY_SPACE],
	"run": [KEY_SHIFT],
	"cancel": [KEY_BACKSPACE, KEY_B], "tab_l": [KEY_Q], "tab_r": [KEY_E],   # the menu's (D-089)
	"aim_l": [KEY_COMMA], "aim_r": [KEY_PERIOD],   # aiming: the next enemy to the left / right (D-172)
	"quick_l": [KEY_1], "quick_u": [KEY_2], "quick_r": [KEY_3], "quick_d": [KEY_4],   # the D-pad's shortcuts (D-346)
	"block": [KEY_F],   # held: block (D-349)
}
## Pad buttons by position (Godot's SDL layout): bottom = jump, left = attack, top = special.
## The D-pad is the item shortcuts (D-346): the left stick walks, and menus
## read the D-pad as directions (menu_mask).
const PAD_BUTTONS := {
	"up": [], "down": [], "left": [], "right": [],
	"quick_u": [JOY_BUTTON_DPAD_UP], "quick_d": [JOY_BUTTON_DPAD_DOWN], "quick_l": [JOY_BUTTON_DPAD_LEFT], "quick_r": [JOY_BUTTON_DPAD_RIGHT],
	"attack": [JOY_BUTTON_X], "jump": [JOY_BUTTON_A], "special": [JOY_BUTTON_Y], "start": [JOY_BUTTON_START],
	"run": [JOY_BUTTON_RIGHT_SHOULDER],   # R1
	"cancel": [JOY_BUTTON_B], "tab_l": [JOY_BUTTON_LEFT_SHOULDER], "tab_r": [JOY_BUTTON_RIGHT_SHOULDER],   # B, L1, R1 (R1 also runs: in the menu it switches tabs)
	"aim_l": [], "aim_r": [],   # the right stick (PAD_AXES)
	"block": [],   # L2, a trigger: PAD_AXES
}
## Stick directions: [axis, sign].
const PAD_AXES := {"up": [JOY_AXIS_LEFT_Y, -1.0], "down": [JOY_AXIS_LEFT_Y, 1.0],
	"left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0],
	"aim_l": [JOY_AXIS_RIGHT_X, -1.0], "aim_r": [JOY_AXIS_RIGHT_X, 1.0],
	"block": [JOY_AXIS_TRIGGER_LEFT, 1.0]}   # L2 (D-349)

## Dev runs (--press) hold logical buttons here, on top of the real devices.
var forced := [0, 0]
var forced_back := false   # --press=back: BACK, once


func _ready() -> void:
	for p in 2:
		for b in Buttons.NAMES:
			var action := _action(p, b)
			if not InputMap.has_action(action):
				InputMap.add_action(action, DEADZONE)
	for b in Buttons.NAMES:
		var action := _action(0, b)
		for k in KEYS[b]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
		for btn in PAD_BUTTONS[b]:
			var ev := InputEventJoypadButton.new()
			ev.device = -1
			ev.button_index = btn
			InputMap.action_add_event(action, ev)
		if PAD_AXES.has(b):
			var ev := InputEventJoypadMotion.new()
			ev.device = -1
			ev.axis = PAD_AXES[b][0]
			ev.axis_value = PAD_AXES[b][1]
			InputMap.action_add_event(action, ev)


	# BACK: leave the game for the title, or the title for the desktop.
	InputMap.add_action("back")
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	InputMap.action_add_event("back", esc)
	var pad_back := InputEventJoypadButton.new()
	pad_back.device = -1
	pad_back.button_index = JOY_BUTTON_BACK
	InputMap.action_add_event("back", pad_back)


func back_pressed() -> bool:
	if forced_back:
		forced_back = false
		return true
	return Input.is_action_just_pressed("back")


func _action(player: int, button: String) -> String:
	return "p%d_%s" % [player + 1, button]


## This tick's buttons for `player` (0 or 1) as a Buttons bitmask, with the
## left stick's angle when it is pushed past the dead zone (D-074).
func mask(player: int) -> int:
	var m: int = forced[player]
	for b in Buttons.NAMES:
		if Input.is_action_pressed(_action(player, b)):
			m |= Buttons.NAMES[b]
	if player == 0 and m & (Buttons.UP | Buttons.DOWN | Buttons.LEFT | Buttons.RIGHT):
		for d in Input.get_connected_joypads():
			var x := Input.get_joy_axis(d, JOY_AXIS_LEFT_X)
			var y := -Input.get_joy_axis(d, JOY_AXIS_LEFT_Y)
			if x * x + y * y > DEADZONE * DEADZONE:
				var a := int(round(fposmod(rad_to_deg(atan2(x, y)), 360.0) / 360.0 * Buttons.ANGLE_STEPS)) % Buttons.ANGLE_STEPS
				m |= Buttons.ANALOG | (a << Buttons.ANGLE_SHIFT)
				break
	return m


## The mask for a menu: the D-pad moves its cursor (D-346).
func menu_mask(player: int) -> int:
	return Buttons.menu_dirs(mask(player))


func any_start() -> bool:
	return Input.is_action_just_pressed(_action(0, "start")) or Input.is_action_just_pressed(_action(1, "start"))
