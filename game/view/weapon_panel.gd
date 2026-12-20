## The weapon in hand and its rounds (D-155, the director's reference): a
## holographic plate at the foot of the picture with the weapon as a blueprint
## drawing, its magazine, a round for each one it holds (bright while it is
## still in the gun), a bar of how full it is, and "in the gun | spare".
## All of it comes from the item's entry in the Library: nothing here is the
## handgun's own.
extends Control

const UI = preload("res://core/ui/ui.gd")
const NeonPanel = preload("res://game/view/neon_panel.gd")
const Blueprint = preload("res://game/view/blueprint.gd")
const ItemKinds = preload("res://game/rooms/item_kinds.gd")

const SIZE := Vector2(440, 190)
const EDGE := Vector2(40, 36)      # from the picture's corner
const SCALE := 0.5                 # the director: half the size it was first drawn at
const INK := Color(0.62, 0.95, 1.0)
const DIM := Color(0.62, 0.95, 1.0, 0.22)

var _drawing: TextureRect
var _icons: Control
var _in_gun: Label
var _spare: Label
var _kind := ""
var _rounds := 0
var _ammo := -1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	offset_left = -SIZE.x - EDGE.x
	offset_top = -SIZE.y - EDGE.y
	offset_right = -EDGE.x
	offset_bottom = -EDGE.y
	pivot_offset = SIZE   # shrinks toward its corner of the picture
	scale = Vector2.ONE * SCALE
	var plate := NeonPanel.new(NeonPanel.HUD)
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(plate)
	_drawing = Blueprint.new()
	_drawing.position = Vector2(14, 14)
	_drawing.size = Vector2(210, SIZE.y - 28)
	add_child(_drawing)
	_icons = Control.new()
	_icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icons.position = Vector2(236, 20)
	_icons.size = Vector2(190, 66)
	_icons.draw.connect(_draw_icons)
	add_child(_icons)
	_in_gun = UI.label("", 72, INK, HORIZONTAL_ALIGNMENT_RIGHT, Color(0, 0.2, 0.3, 0.6))
	_in_gun.position = Vector2(226, 92)
	_in_gun.size = Vector2(104, 84)
	_in_gun.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_in_gun)
	_spare = UI.label("", 60, INK, HORIZONTAL_ALIGNMENT_LEFT, Color(0, 0.2, 0.3, 0.6))
	_spare.position = Vector2(338, 92)
	_spare.size = Vector2(96, 84)
	_spare.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_spare.modulate.a = 0.45
	add_child(_spare)
	modulate.a = 0.0


## `kind`: the Library item in hand; `ammo` rounds in it, `spare` carried.
func show_weapon(kind: String, ammo: int, spare: int) -> void:
	if kind != _kind:
		_kind = kind
		_rounds = ItemKinds.rounds(kind)
		_drawing.show_model(ItemKinds.model(kind))
		_ammo = -1
	if ammo != _ammo:
		_ammo = ammo
		_icons.queue_redraw()
	_in_gun.text = str(ammo)
	_spare.text = "| %d" % spare


func _line(pts: PackedVector2Array, c: Color, closed := true) -> void:
	if closed:
		pts.append(pts[0])
	_icons.draw_polyline(pts, Color(c.r, c.g, c.b, c.a * 0.25), 6.0, true)   # its glow
	_icons.draw_polyline(pts, c, 2.4, true)


func _draw_icons() -> void:
	if ItemKinds.uses_slugs(_kind):
		var pitch := 186.0 / maxi(1, _rounds)
		for i in _rounds:
			var x := pitch * i + 2.0
			var w := pitch * 0.76
			var ink := INK if i < _ammo else DIM
			var shell := Rect2(x, 5, w, 52)
			if i < _ammo:
				_icons.draw_rect(shell, Color(INK.r, INK.g, INK.b, 0.28))
			_icons.draw_rect(shell, ink, false, 2.4)
			_icons.draw_line(Vector2(x, 43), Vector2(x + w, 43), ink, 2.4)
			_icons.draw_line(Vector2(x - 1, 60), Vector2(x + w + 1, 60), ink, 3.0)
		return
	# The magazine, leaning as it does in a hand.
	var mag := PackedVector2Array([Vector2(12, 0), Vector2(30, 3), Vector2(20, 58), Vector2(22, 62), Vector2(2, 62), Vector2(0, 56)])
	_line(mag, INK)
	for i in 3:
		var y := 16.0 + i * 9.0
		_icons.draw_line(Vector2(13 - i * 1.6, y), Vector2(20 - i * 1.6, y + 1.0), INK, 2.4, true)
	# A round for each one the magazine holds.
	var n := maxi(_rounds, 1)
	var x0 := 44.0
	var pitch := minf(146.0 / n, 18.0)
	var w := minf(pitch - 3.0, 11.0)
	for i in n:
		var x := x0 + i * pitch
		var c := INK if i < _ammo else DIM
		var r := PackedVector2Array([Vector2(x, 30), Vector2(x, 12), Vector2(x + w * 0.5, 2), Vector2(x + w, 12), Vector2(x + w, 30)])
		if i < _ammo:
			_icons.draw_colored_polygon(r, Color(INK.r, INK.g, INK.b, 0.28))
		_line(r, c)
	# How full it is: a bar the shape of a round on its side.
	var bw := 146.0
	var bar := PackedVector2Array([Vector2(x0, 42), Vector2(x0 + bw - 10, 42), Vector2(x0 + bw, 51), Vector2(x0 + bw - 10, 60), Vector2(x0, 60)])
	_line(bar, INK)
	var full := clampf(float(_ammo) / n, 0.0, 1.0)
	if full > 0.0:
		_icons.draw_rect(Rect2(x0 + 4, 46, (bw - 16) * full, 10), Color(INK.r, INK.g, INK.b, 0.8))
