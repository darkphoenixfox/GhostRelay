## The D-pad's shortcuts (D-346): a holographic plate at the foot of the
## picture, bottom left, in the weapon panel's style (D-155): a cross of four
## cells, each item set on up, left or right as a blueprint drawing with how
## many she carries; down is kept for later and stays empty. A cell lights up
## when it is used, and a line over the plate says what happened.
## It shows while a shortcut is set, and for a moment when one is pressed.
extends Control

const UI = preload("res://core/ui/ui.gd")
const NeonPanel = preload("res://game/view/neon_panel.gd")
const Blueprint = preload("res://game/view/blueprint.gd")
const ButtonHints = preload("res://game/view/button_hints.gd")
const ItemKinds = preload("res://game/rooms/item_kinds.gd")

const SIZE := Vector2(460, 320)
const EDGE := Vector2(40, 36)      # from the picture's corner, as the weapon panel
const SCALE := 0.5
const INK := Color(0.62, 0.95, 1.0)
const DIM := Color(0.62, 0.95, 1.0, 0.22)
const CELL := Vector2(148, 96)
## Each direction's cell, and the button it answers to.
const CELLS := {"up": Vector2(156, 12), "left": Vector2(12, 112), "right": Vector2(300, 112), "down": Vector2(156, 212)}
const ACTIONS := {"up": "quick_u", "left": "quick_l", "right": "quick_r", "down": "quick_d"}
const SAY_TIME := 2.2
const FLASH_TIME := 0.35

var _lines: Control
var _drawings := {}
var _counts := {}
var _keys := {}
var _kinds := {}
var _have := {}
var _in_hand := ""
var _flash := {}
var _say: Label
var _say_t := 0.0
var _set := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	offset_left = EDGE.x
	offset_top = -SIZE.y - EDGE.y
	offset_right = EDGE.x + SIZE.x
	offset_bottom = -EDGE.y
	pivot_offset = Vector2(0, SIZE.y)   # shrinks toward its corner of the picture
	scale = Vector2.ONE * SCALE
	var plate := NeonPanel.new(NeonPanel.HUD)
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(plate)
	_lines = Control.new()
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.size = SIZE
	_lines.draw.connect(_draw_lines)
	add_child(_lines)
	for d in CELLS:
		_flash[d] = 0.0
		_kinds[d] = ""
		_have[d] = 0
		if d == "down":
			continue
		var b := Blueprint.new()
		b.position = CELLS[d] + Vector2(4, 3)
		b.size = CELL - Vector2(8, 6)
		add_child(b)
		_drawings[d] = b
		var n := UI.label("", 30, INK, HORIZONTAL_ALIGNMENT_RIGHT, Color(0, 0.2, 0.3, 0.6))
		n.position = CELLS[d] + Vector2(CELL.x - 76, CELL.y - 40)
		n.size = Vector2(70, 38)
		add_child(n)
		_counts[d] = n
		var k := UI.label("", 22, INK, HORIZONTAL_ALIGNMENT_LEFT)
		k.position = CELLS[d] + Vector2(8, 2)
		k.size = Vector2(40, 30)
		k.modulate.a = 0.7
		add_child(k)
		_keys[d] = k
	_say = UI.label("", 40, INK, HORIZONTAL_ALIGNMENT_LEFT, Color(0, 0.2, 0.3, 0.8))
	_say.position = Vector2(4, -64)
	_say.size = Vector2(1400, 56)
	_say.modulate.a = 0.0
	add_child(_say)
	modulate.a = 0.0


## What the shortcuts hold now: `quick` {dir: item kind}, how many of each she
## carries (`count_of`), and the kind of the weapon in hand, "" for none.
func show_quick(quick: Dictionary, counts: Dictionary, in_hand: String, hidden: bool, dt: float) -> void:
	var changed := in_hand != _in_hand
	_in_hand = in_hand
	_set = false
	for d in _drawings:
		var kind: String = quick.get(d, "")
		var n: int = counts.get(d, 0)
		_set = _set or kind != ""
		if kind != _kinds[d] or n != _have[d]:
			_kinds[d] = kind
			_have[d] = n
			_drawings[d].show_model(ItemKinds.model(kind) if kind != "" else "")
			changed = true
		var weapon := kind != "" and ItemKinds.type(kind) in ["ranged", "melee"]
		var alpha := 1.0
		if kind == "":
			alpha = 0.0
		elif n <= 0:
			alpha = 0.22
		elif weapon and kind != in_hand:
			alpha = 0.45
		_drawings[d].modulate.a = alpha
		_counts[d].text = "" if kind == "" or ItemKinds.slot(kind) != "belt" else "x%d" % n
		var key := ""
		if ButtonHints.current() == "keys":   # a pad shows the cross; the keyboard its keys
			key = str(ButtonHints.NAMES["keys"][ACTIONS[d]])
		_keys[d].text = key
	for d in _flash:
		if _flash[d] > 0.0:
			_flash[d] = maxf(0.0, _flash[d] - dt)
			changed = true
	if changed:
		_lines.queue_redraw()
	if _say_t > 0.0:
		_say_t -= dt
	_say.modulate.a = clampf(_say_t / 0.4, 0.0, 1.0)
	var want := 0.0 if hidden else (1.0 if _set or _say_t > 0.0 else 0.0)
	modulate.a = move_toward(modulate.a, want, dt * 6.0)


## A shortcut was pressed: its cell lights up, and `text` shows over the plate.
func say(dir: String, text: String) -> void:
	if _flash.has(dir):
		_flash[dir] = FLASH_TIME
	_say.text = text
	_say_t = SAY_TIME
	_lines.queue_redraw()


func _line(pts: PackedVector2Array, c: Color) -> void:
	pts.append(pts[0])
	_lines.draw_polyline(pts, Color(c.r, c.g, c.b, c.a * 0.25), 6.0, true)   # its glow
	_lines.draw_polyline(pts, c, 2.4, true)


func _draw_lines() -> void:
	# The cross between the cells: a D-pad, its arms toward them.
	var c := SIZE / 2.0
	var a := 16.0
	var r := 6.0
	var cross := PackedVector2Array([c + Vector2(-r, -a), c + Vector2(r, -a), c + Vector2(r, -r), c + Vector2(a, -r), c + Vector2(a, r),
		c + Vector2(r, r), c + Vector2(r, a), c + Vector2(-r, a), c + Vector2(-r, r), c + Vector2(-a, r), c + Vector2(-a, -r), c + Vector2(-r, -r)])
	_line(cross, DIM)
	for d in CELLS:
		var p: Vector2 = CELLS[d]
		var k := 12.0   # the corner cut, as the plate's
		var box := PackedVector2Array([p + Vector2(k, 0), p + Vector2(CELL.x, 0), p + Vector2(CELL.x, CELL.y - k), p + Vector2(CELL.x - k, CELL.y),
			p + Vector2(0, CELL.y), p + Vector2(0, k)])
		var lit: float = _flash[d] / FLASH_TIME
		if lit > 0.0:
			_lines.draw_colored_polygon(box, Color(INK.r, INK.g, INK.b, 0.35 * lit))
		elif d != "down" and _kinds[d] != "" and _kinds[d] == _in_hand:   # the weapon in hand: its cell filled faintly
			_lines.draw_colored_polygon(box, Color(INK.r, INK.g, INK.b, 0.12))
		var on: bool = d != "down" and _kinds[d] != ""
		_line(box, INK if on else DIM)
