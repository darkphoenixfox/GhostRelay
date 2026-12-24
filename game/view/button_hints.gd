## Button hints (D-120): a grid of "glyph + what it does", drawn in the
## terminal's own lines and glass, with the glyphs of the device in use:
## PlayStation shapes (cross, square, triangle, circle, L1 / R1), Xbox letters
## (A, X, Y, B, LB / RB) or the keyboard's keys. The device is whichever was
## touched last, so picking up the pad or the keyboard swaps the glyphs.
## A pad's glyph for an action the player can move (D-351) is the button it is
## on now (PlayerInput.pad).
extends GridContainer

const UI = preload("res://core/ui/ui.gd")

const LINE := Color(0.36, 0.78, 0.92)
const INK := Color(0.85, 0.95, 1.0)
const GLASS := Color(0.02, 0.08, 0.12, 0.85)
const SIZE := 30.0            # a face button's badge, in canvas pixels

## What each action's button is called on each device. PlayStation face
## buttons are shapes, drawn, not text.
const NAMES := {
	"ps": {"interact": "cross", "attack": "square", "special": "triangle", "cancel": "circle", "tab_l": "L1", "tab_r": "R1", "start": "OPTIONS",
		"quick_u": "dpad_u", "quick_l": "dpad_l", "quick_r": "dpad_r", "quick_d": "dpad_d", "quick": "dpad", "block": "L1", "evade": "R1", "run": "R2", "aim": "L2"},
	"xbox": {"interact": "A", "attack": "X", "special": "Y", "cancel": "B", "tab_l": "LB", "tab_r": "RB", "start": "MENU",
		"quick_u": "dpad_u", "quick_l": "dpad_l", "quick_r": "dpad_r", "quick_d": "dpad_d", "quick": "dpad", "block": "LB", "evade": "RB", "run": "RT", "aim": "LT"},
	"keys": {"interact": "K", "attack": "J", "special": "L", "cancel": "BKSP", "tab_l": "Q", "tab_r": "E", "start": "ENTER",
		"quick_u": "2", "quick_l": "1", "quick_r": "3", "quick_d": "4", "quick": "1-3", "block": "F", "evade": "BKSP", "run": "SHIFT", "aim": "Q"},
}
const SHAPES := ["cross", "square", "triangle", "circle"]
## A pad control's name on each pad (PlayerInput's codes: buttons, then the triggers).
const CONTROLS := {
	"ps": {JOY_BUTTON_A: "cross", JOY_BUTTON_B: "circle", JOY_BUTTON_X: "square", JOY_BUTTON_Y: "triangle",
		JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1", 104: "L2", 105: "R2",
		JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_MISC1: "MIC",
		JOY_BUTTON_PADDLE1: "P1", JOY_BUTTON_PADDLE2: "P2", JOY_BUTTON_PADDLE3: "P3", JOY_BUTTON_PADDLE4: "P4"},
	"xbox": {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
		JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", 104: "LT", 105: "RT",
		JOY_BUTTON_LEFT_STICK: "LS", JOY_BUTTON_RIGHT_STICK: "RS", JOY_BUTTON_MISC1: "SHARE",
		JOY_BUTTON_PADDLE1: "P1", JOY_BUTTON_PADDLE2: "P2", JOY_BUTTON_PADDLE3: "P3", JOY_BUTTON_PADDLE4: "P4"},
}
## The D-pad (D-346), drawn: the whole cross, or one arm of it lit. In a text they are words.
const DPAD := {"dpad": "BTN_DPAD", "dpad_u": "BTN_DPAD_U", "dpad_l": "BTN_DPAD_L", "dpad_r": "BTN_DPAD_R", "dpad_d": "BTN_DPAD_D"}
const PS_WORDS := ["dualsense", "dualshock", "ps5", "ps4", "ps3", "playstation", "sony", "wireless controller"]

static var style := ""        # "ps", "xbox" or "keys": the device touched last

var _items: Array = []        # [[actions], text]
var _text_size := 18
var _built := ""


## `items`: [[action names], text shown beside them]; text "" shows glyphs alone.
func setup(items: Array, cols: int, text_size: int = 18) -> void:
	_items = items
	columns = cols
	_text_size = text_size
	add_theme_constant_override("h_separation", 26)
	add_theme_constant_override("v_separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	current()
	_build()


## The device in use ("ps", "xbox" or "keys"): until one is touched, a pad if one is connected.
static func current() -> String:
	if style == "":
		var pads := Input.get_connected_joypads()
		style = style_of(Input.get_joy_name(pads[0])) if not pads.is_empty() else "keys"
	return style


## A text with buttons in it (D-207): each {action} (e.g. {tab_l}) becomes that
## action's button on the device in use, in brackets: "{tab_l} Aim." reads "(L1) Aim.".
## PlayStation shapes are spelt out ("(Cross)").
static func fill(text: String) -> String:
	if not "{" in text:
		return text
	var names: Dictionary = NAMES[current()]
	for a in names:
		var n := name_of(a)
		text = text.replace("{%s}" % a, "(%s)" % (n.capitalize() if n in SHAPES else TranslationServer.translate(DPAD[n]) if n in DPAD else n))
	return text


## What `action`'s button is called on the device in use (or `on`): on a pad,
## the button the player put it on.
static func name_of(action: String, on := "") -> String:
	var st := on if on != "" else current()
	if st == "keys":
		var key := "jump" if action == "interact" else action
		if PlayerInput.keyboard.has(key):
			return PlayerInput.key_label(key)
		if action == "quick":
			return "/".join(["quick_l", "quick_u", "quick_r", "quick_d"].map(func(a): return PlayerInput.key_label(a)))
	if st != "keys":
		var bound := "jump" if action == "interact" else action
		if PlayerInput.pad.has(bound):
			return control_name(PlayerInput.pad[bound], st)
	return str(NAMES[st].get(action, "?"))


## A pad control's name on that pad ("ps" or "xbox").
static func control_name(control: int, st: String) -> String:
	return str(CONTROLS["xbox" if st == "keys" else st].get(control, "?"))


## Which glyphs a pad of this name takes.
static func style_of(pad_name: String) -> String:
	var n := pad_name.to_lower()
	for w in PS_WORDS:
		if w in n:
			return "ps"
	return "xbox"


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		style = style_of(Input.get_joy_name(event.device))
	elif event is InputEventKey or event is InputEventMouseButton:
		style = "keys"


func _process(_dt: float) -> void:
	if _key() != _built:
		_build()


## What the glyphs depend on: the device, and the pad's layout (D-351).
func _key() -> String:
	return "%s %s %d" % [style, PlayerInput.keyboard_layout, PlayerInput.keyboard.hash() if style == "keys" else PlayerInput.pad.hash()]


func _build() -> void:
	_built = _key()
	for c in get_children():
		remove_child(c)
		c.queue_free()
	for it in _items:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for a in it[0]:
			var g := Glyph.new()
			g.set_name_shown(name_of(a))
			row.add_child(g)
		if it[1] != "":
			var l := UI.label(it[1], _text_size, INK, HORIZONTAL_ALIGNMENT_LEFT)
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			row.add_child(l)
		add_child(row)


## One button: a round badge for a face button (a drawn shape or a letter), a
## pill for anything with a longer name (L1, BKSP, ENTER).
class Glyph extends Control:
	var _name := ""

	func set_name_shown(n: String) -> void:
		_name = n
		var wide: float = SIZE if n in SHAPES or n in DPAD or n.length() == 1 else SIZE + 11.0 * (n.length() - 1) + 8.0
		custom_minimum_size = Vector2(wide, SIZE)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		queue_redraw()

	func _draw() -> void:
		var r := SIZE / 2.0
		var c := Vector2(size.x / 2.0, size.y / 2.0)
		var box := StyleBoxFlat.new()   # the badge: dark glass, a thin neon edge
		box.bg_color = GLASS
		box.border_color = LINE
		box.set_border_width_all(2)
		box.set_corner_radius_all(int(r) if size.x <= SIZE + 0.5 else 8)
		box.anti_aliasing = true
		draw_style_box(box, Rect2(Vector2(c.x - size.x / 2.0, c.y - r), Vector2(size.x, SIZE)))
		var k := r * 0.42   # half the shape's size
		match _name:
			"cross":
				draw_line(c + Vector2(-k, -k), c + Vector2(k, k), INK, 2.0, true)
				draw_line(c + Vector2(-k, k), c + Vector2(k, -k), INK, 2.0, true)
			"square":
				draw_rect(Rect2(c - Vector2(k, k), Vector2(k, k) * 2.0), INK, false, 2.0)
			"circle":
				draw_arc(c, k * 1.1, 0.0, TAU, 32, INK, 2.0, true)
			"triangle":
				var pts := PackedVector2Array([c + Vector2(0, -k * 1.15), c + Vector2(k * 1.15, k * 0.85), c + Vector2(-k * 1.15, k * 0.85), c + Vector2(0, -k * 1.15)])
				draw_polyline(pts, INK, 2.0, true)
			"dpad", "dpad_u", "dpad_l", "dpad_r", "dpad_d":   # a cross; the arm meant filled
				var a := r * 0.62
				var w := r * 0.22
				var arms := {"dpad_u": Vector2(0, -1), "dpad_d": Vector2(0, 1), "dpad_l": Vector2(-1, 0), "dpad_r": Vector2(1, 0)}
				var cross := PackedVector2Array([c + Vector2(-w, -a), c + Vector2(w, -a), c + Vector2(w, -w), c + Vector2(a, -w), c + Vector2(a, w),
					c + Vector2(w, w), c + Vector2(w, a), c + Vector2(-w, a), c + Vector2(-w, w), c + Vector2(-a, w), c + Vector2(-a, -w), c + Vector2(-w, -w), c + Vector2(-w, -a)])
				draw_polyline(cross, INK, 1.6, true)
				if arms.has(_name):
					var d: Vector2 = arms[_name]
					var side := Vector2(-d.y, d.x)
					var tip := c + d * a
					var root := c + d * w
					draw_colored_polygon(PackedVector2Array([root + side * w, tip + side * w, tip - side * w, root - side * w]), INK)
			_:
				var fs := 18 if _name.length() == 1 else 15
				var w := UI.FONT.get_string_size(_name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				draw_string(UI.FONT, Vector2(c.x - w / 2.0, c.y + fs * 0.36), _name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK)
