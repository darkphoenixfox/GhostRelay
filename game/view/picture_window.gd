## A picture scene (D-125): a tall picture over the whole screen, panned from
## its foot to its top as the sim counts, then held until the interact button.
## The interact glyph shows at its foot once it has stopped.
## The picture fills the screen's width (D-126): the director's pictures are
## 2160 x 3840, so at 1920 wide they are still sharper than the screen.
extends CanvasLayer

const ButtonHints = preload("res://game/view/button_hints.gd")
const DIR := "res://assets/scenes/%s.png"
const FADE := 0.25            # s the scene takes to come in and to go

var _root: Control
var _pic: TextureRect
var _hint: Control
var _open := false
var _a := 0.0


func _ready() -> void:
	layer = 20
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.modulate.a = 0.0
	add_child(_root)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(black)
	_pic = TextureRect.new()
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_SCALE
	_root.add_child(_pic)
	var hints := ButtonHints.new()
	hints.setup([[["interact"], ""]], 1)
	_hint = hints
	_root.add_child(hints)
	visible = false


func open(image: String) -> void:
	var path := DIR % image
	_pic.texture = load(path) if ResourceLoader.exists(path) else null
	_open = true
	visible = true


func close() -> void:
	_open = false


## Whether the scene hides the room entirely (so looks can change unseen).
func covers() -> bool:
	return _open and _a >= 1.0


## `t` of `total` ticks into the pan: the picture's foot first, its top at the end.
func show_at(t: int, total: int, dt: float) -> void:
	_a = move_toward(_a, 1.0 if _open else 0.0, dt / FADE)
	_root.modulate.a = _a
	if not _open and _a <= 0.0:
		visible = false
	if _pic.texture == null:
		return
	var k := clampf(float(t) / maxf(total, 1), 0.0, 1.0)
	k = k * k * (3.0 - 2.0 * k)   # eased at both ends
	var screen := get_viewport().get_visible_rect().size   # (wider or taller than 1920 x 1080 on other shapes)
	_pic.size = Vector2(screen.x, screen.x * _pic.texture.get_height() / _pic.texture.get_width())
	var travel := maxf(_pic.size.y - screen.y, 0.0)
	_pic.position = Vector2(0.0, -travel * (1.0 - k))
	_hint.position = Vector2(screen.x - 96.0, screen.y - 96.0)
	_hint.modulate.a = 1.0 if t >= total else 0.0
