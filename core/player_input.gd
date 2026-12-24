## PlayerInput autoload (D-004): builds the input actions in code (no editor) and
## turns them into the sim's per-player bitmask (game/sim/buttons.gd).
## Slice 1: player 1 takes the keyboard and every pad. Slice 2 gives each player
## their own pad or keyboard half.
extends Node

const Buttons = preload("res://game/sim/buttons.gd")
const DEADZONE := 0.35

# Editable physical keys. Arrows, Enter and Esc stay available for navigation.
const DEFAULT_KEYS := {
 "up": KEY_W, "left": KEY_A, "down": KEY_S, "right": KEY_D,
 "run": KEY_SHIFT, "jump": KEY_F, "evade": KEY_SPACE, "block": KEY_V,
 "attack": KEY_J, "special": KEY_C, "aim": KEY_CTRL, "reload": KEY_R,
 "aim_l": KEY_Z, "aim_r": KEY_X, "start": KEY_TAB, "map": KEY_M,
 "tab_l": KEY_Q, "tab_r": KEY_E, "cancel": KEY_BACKSPACE,
 "quick_l": KEY_1, "quick_u": KEY_2, "quick_r": KEY_3, "quick_d": KEY_4,
}
const FIXED_KEYS := {"up": KEY_UP, "down": KEY_DOWN, "left": KEY_LEFT, "right": KEY_RIGHT, "start": KEY_ENTER}
var keyboard := DEFAULT_KEYS.duplicate()
var keyboard_layout := "QWERTY"
var _layout_id := -1
var _custom_keys := false


static func identify_layout(w: int, a: int, z: int) -> String:
	if w == KEY_Z and a == KEY_Q:
		return "AZERTY"
	if z == KEY_Y:
		return "QWERTZ"
	return "QWERTY"


static func default_keys(layout: String) -> Dictionary:
	# Physical WASD already gives ZQSD on AZERTY. Keep the two target
	# keys adjacent (Z/X, Y/X or W/X), but follow the printed M for Map.
	var keys := DEFAULT_KEYS.duplicate()
	if layout == "AZERTY":
		keys.map = KEY_SEMICOLON
	return keys


func _refresh_layout() -> void:
	_layout_id = DisplayServer.keyboard_get_current_layout()
	keyboard_layout = identify_layout(DisplayServer.keyboard_get_keycode_from_physical(KEY_W),
		DisplayServer.keyboard_get_keycode_from_physical(KEY_A),
		DisplayServer.keyboard_get_keycode_from_physical(KEY_Z))
	if not _custom_keys:
		set_keyboard({})


func _process(_delta: float) -> void:
	if _layout_id != DisplayServer.keyboard_get_current_layout():
		_refresh_layout()


func saved_keyboard() -> Dictionary:
	return keyboard if _custom_keys else {}


static func allowed_key(code: int) -> bool:
	return code > 0 and code not in [KEY_ESCAPE, KEY_ALT, KEY_META, KEY_KP_ENTER, KEY_UNKNOWN] and not FIXED_KEYS.values().has(code) and not (code >= KEY_F1 and code <= KEY_F12) and OS.get_keycode_string(code) != ""


func set_keyboard(saved: Variant) -> void:
	var layout := {}
	if saved is Dictionary:
		for action in DEFAULT_KEYS:
			var code = saved.get(action)
			if not code is int or not allowed_key(code) or layout.values().has(code):
				break
			layout[action] = code
	_custom_keys = layout.size() == DEFAULT_KEYS.size() and layout != default_keys(keyboard_layout)
	keyboard = layout if _custom_keys else default_keys(keyboard_layout)
	for action in keyboard:
		var name_id := _action(0, action)
		for old in InputMap.action_get_events(name_id):
			if old is InputEventKey:
				InputMap.action_erase_event(name_id, old)
		var codes := [keyboard[action]]
		if FIXED_KEYS.has(action):
			codes.append(FIXED_KEYS[action])
		for code in codes:
			var event := InputEventKey.new()
			event.physical_keycode = code
			InputMap.action_add_event(name_id, event)


func bind_key(action: String, code: int) -> void:
	if not keyboard.has(action) or not allowed_key(code):
		return
	var layout := keyboard.duplicate()
	var other = layout.find_key(code)
	if other != null:
		layout[other] = layout[action]
	layout[action] = code
	set_keyboard(layout)


func key_label(action: String) -> String:
	return physical_label(keyboard[action])


func physical_label(code: int) -> String:
	if keyboard_layout == "AZERTY" and code in [KEY_1, KEY_2, KEY_3, KEY_4]:
		return OS.get_keycode_string(code)
	var local := DisplayServer.keyboard_get_label_from_physical(code) if _layout_id >= 0 else code
	if local >= 33 and local <= 255:
		return String.chr(local).to_upper()
	return OS.get_keycode_string(local if local else code).to_upper()


## The pad's fixed buttons (Godot's SDL layout). The D-pad is the item
## shortcuts (D-346): the left stick walks, and menus read the D-pad as
## directions (menu_mask). L1 / R1 also turn a menu's tabs, whatever else
## they do. The rest are the player's to choose: `pad`.
const PAD_BUTTONS := {
	"map": [JOY_BUTTON_BACK],
	"up": [], "down": [], "left": [], "right": [],
	"quick_u": [JOY_BUTTON_DPAD_UP], "quick_d": [JOY_BUTTON_DPAD_DOWN], "quick_l": [JOY_BUTTON_DPAD_LEFT], "quick_r": [JOY_BUTTON_DPAD_RIGHT],
	"start": [JOY_BUTTON_START], "tab_l": [JOY_BUTTON_LEFT_SHOULDER], "tab_r": [JOY_BUTTON_RIGHT_SHOULDER],
	"attack": [], "jump": [], "special": [], "run": [], "cancel": [], "aim": [], "block": [], "evade": [],   # (`pad`)
	"aim_l": [], "aim_r": [],   # the right stick (PAD_AXES)
}
## The pad buttons the player chooses (D-351), in the settings' BUTTONS list's
## order: action -> control, a button index or a trigger (AXIS + its axis).
## "jump" is the bottom face button's bit, which the rooms read as INTERACT.
const BINDABLE := ["jump", "attack", "special", "cancel", "run", "aim", "block", "evade"]
const AXIS := 100
const L2 := AXIS + JOY_AXIS_TRIGGER_LEFT
const R2 := AXIS + JOY_AXIS_TRIGGER_RIGHT
const PAD_DEFAULT := {"jump": JOY_BUTTON_A, "attack": JOY_BUTTON_X, "special": JOY_BUTTON_Y, "cancel": JOY_BUTTON_B,
	"run": R2, "aim": L2, "block": JOY_BUTTON_LEFT_SHOULDER, "evade": JOY_BUTTON_RIGHT_SHOULDER}
## What can be chosen: the face buttons, shoulders, triggers, stick clicks, the
## extra button and back paddles. Not the D-pad, START, BACK, the guide or the touchpad.
const CHOOSABLE := [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER,
	L2, R2, JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK, JOY_BUTTON_MISC1,
	JOY_BUTTON_PADDLE1, JOY_BUTTON_PADDLE2, JOY_BUTTON_PADDLE3, JOY_BUTTON_PADDLE4]

var pad := PAD_DEFAULT.duplicate()
## Stick directions: [axis, sign].
const PAD_AXES := {"up": [JOY_AXIS_LEFT_Y, -1.0], "down": [JOY_AXIS_LEFT_Y, 1.0],
	"left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0],
	"aim_l": [JOY_AXIS_RIGHT_X, -1.0], "aim_r": [JOY_AXIS_RIGHT_X, 1.0]}
var _armed := {}   # "<device>:<axis>": that trigger was seen at rest (held())

## Dev runs (--press) hold logical buttons here, on top of the real devices.
var forced := [0, 0]
var forced_back := false   # --press=back: BACK, once


func _ready() -> void:
	if InputMap.has_action("p1_reload"):
		return
	for p in 2:
		for b in Buttons.NAMES:
			var action := _action(p, b)
			if not InputMap.has_action(action):
				InputMap.add_action(action, DEADZONE)
	for b in Buttons.NAMES:
		var action := _action(0, b)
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


	InputMap.add_action("p1_reload")
	if DisplayServer.get_name() in ["headless", "Web"]:
		set_process(false)
		set_keyboard({})
	else:
		_refresh_layout()

	# BACK: leave the game for the title, or the title for the desktop.
	InputMap.add_action("back")
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	InputMap.action_add_event("back", esc)
	var pad_back := InputEventJoypadButton.new()
	pad_back.device = -1
	pad_back.button_index = JOY_BUTTON_BACK
	InputMap.action_add_event("back", pad_back)


# Polled actions ignore handled events. Remember the modifier from key-down
# even if Alt is released before Enter, or both keys change in one frame.
var _fullscreen_enter := false


func _input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var shortcut: bool = event is InputEventKey and event.alt_pressed and (
		event.keycode in [KEY_ENTER, KEY_KP_ENTER] or event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER])
	if event.is_action("p1_start"):
		_fullscreen_enter = shortcut
	if shortcut:
		get_viewport().set_input_as_handled()
		Settings.toggle_fullscreen()
		Settings.save()


func back_pressed(include_pad := true) -> bool:
	if forced_back:
		forced_back = false
		return true
	return Input.is_action_just_pressed("back") and (include_pad or not Input.is_action_just_pressed(_action(0, "map")))


func _action(player: int, button: String) -> String:
	return "p%d_%s" % [player + 1, button]


## This tick's buttons for `player` (0 or 1) as a Buttons bitmask, with the
## left stick's angle when it is pushed past the dead zone (D-074).
func mask(player: int) -> int:
	var m: int = forced[player]
	for b in Buttons.NAMES:
		if player == 0 and b == "start" and _fullscreen_enter:
			continue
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
	if player == 0:
		for d in Input.get_connected_joypads():
			for b in pad:
				if held(d, pad[b]):
					m |= Buttons.NAMES[b]
	return m


## Whether pad `d` holds `control` (a button, or a trigger past the dead zone).
## A trigger counts only once it has been seen at rest, so a pad that reports
## one fully pulled before it is touched can't hold the button down.
func held(d: int, control: int) -> bool:
	if control < AXIS:
		return Input.is_joy_button_pressed(d, control as JoyButton)
	var v := Input.get_joy_axis(d, (control - AXIS) as JoyAxis)
	var key := "%d:%d" % [d, control]
	if v < DEADZONE:
		_armed[key] = true
		return false
	return _armed.get(key, false)


## The choosable controls held now on any pad.
func held_controls() -> Array:
	var out := []
	for d in Input.get_connected_joypads():
		for c in CHOOSABLE:
			if held(d, c) and not c in out:
				out.append(c)
	return out


## Puts `control` on `action`; the action that had it takes the action's old
## one (D-351), so every action keeps a button and no button does two.
func bind(action: String, control: int) -> void:
	var old: int = pad[action]
	for a in pad:
		if a != action and pad[a] == control:
			pad[a] = old
	pad[action] = control


## Takes a saved layout if it is whole (every action, choosable controls, none
## twice); else the defaults.
func set_pad(saved: Dictionary) -> void:
	var seen := []
	for a in BINDABLE:
		var c = saved.get(a)
		if not (c is int or c is float) or not int(c) in CHOOSABLE or int(c) in seen:
			pad = PAD_DEFAULT.duplicate()
			return
		seen.append(int(c))
	pad = {}
	for a in BINDABLE:
		pad[a] = int(saved[a])


## The mask for a menu: the D-pad moves its cursor (D-346).
func menu_mask(player: int) -> int:
	return Buttons.menu_dirs(mask(player))


func any_start() -> bool:
	return (not _fullscreen_enter and Input.is_action_just_pressed(_action(0, "start"))) or Input.is_action_just_pressed(_action(1, "start"))
