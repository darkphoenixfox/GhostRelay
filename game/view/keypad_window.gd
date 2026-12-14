## The keypad of a PIN-locked door (D-085), drawn after the director's mockup
## (D-091) in the neon glass style (D-096, the look of D-093): a neon-framed
## frosted-glass panel over the room, 1-9, * 0 #, then
## CANCEL, CLEAR, OK, the selected key lit (RoomSim.pad_at), the button hints
## along the foot. A slim readout above the keys shows what has been typed.
## Wrong codes flash red and clear. Laid out in a 1920 x 1080 frame scaled to
## fit the window.
extends CanvasLayer

const UI = preload("res://core/ui/ui.gd")
const ButtonHints = preload("res://game/view/button_hints.gd")
const NeonPanel = preload("res://game/view/neon_panel.gd")
const KEYS := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "*", "0", "#", "cancel", "clear", "ok"]
const W := 1920.0
const H := 1080.0
const LINE := Color(0.42, 0.82, 0.95)
const LINE_DIM := Color(0.25, 0.5, 0.62)
const KEY_BG := Color(0.62, 0.78, 0.88, 0.1)   # see-through, on the glass
const KEY_ON := Color(0.45, 0.85, 0.98, 0.95)
const FLASH := 0.45          # seconds a wrong / right flash lasts

var _frame: Control
var _keys: Array[Panel] = []
var _labels: Array[Label] = []
var _display: Label
var _flash := 0.0
var _flash_color := UI.RED


func _init() -> void:
	layer = 6
	_frame = Control.new()
	_frame.size = Vector2(W, H)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	var outer := NeonPanel.new()   # the glass panel; its inner pane is the mockup's inner frame
	outer.position = Vector2(672, 196)
	outer.size = Vector2(576, 640)
	_frame.add_child(outer)
	var screen := Panel.new()
	screen.position = Vector2(733, 236)
	screen.size = Vector2(454, 62)
	screen.add_theme_stylebox_override("panel", _box(Color(0.01, 0.06, 0.08, 0.85), LINE_DIM, 2, 8))
	_frame.add_child(screen)
	_display = UI.label("", 48, LINE)
	_display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_display.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	screen.add_child(_display)
	for i in KEYS.size():
		var key := Panel.new()
		key.position = Vector2(733 + (i % 3) * 157, 316 + (i / 3) * 94)
		key.size = Vector2(140, 76)
		_frame.add_child(key)
		_brackets(key)
		var k: String = KEYS[i]
		var text: String = tr("KEYPAD_" + k.to_upper()) if k.length() > 1 else k
		var l := UI.label(text, 48 if k.length() == 1 else 24, LINE)
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		key.add_child(l)
		_keys.append(key)
		_labels.append(l)
	var hints := HBoxContainer.new()
	hints.position = Vector2(0, 1010)
	hints.size = Vector2(W, 48)
	hints.alignment = BoxContainer.ALIGNMENT_CENTER
	hints.add_theme_constant_override("separation", 48)
	var buttons := ButtonHints.new()   # the device's own glyphs (D-120)
	buttons.setup([[["interact"], tr("KEYPAD_HINT_SELECT")], [["attack"], tr("KEYPAD_HINT_CLEAR")],
		[["cancel"], tr("KEYPAD_HINT_CANCEL")]], 3, 24)
	hints.add_child(buttons)
	var ok := HBoxContainer.new()   # OK is a key on the pad itself, not a button
	ok.add_theme_constant_override("separation", 12)
	ok.add_child(UI.label("OK", 24, LINE))
	ok.add_child(UI.label(tr("KEYPAD_HINT_OK"), 24, UI.WHITE))
	hints.add_child(ok)
	_frame.add_child(hints)
	visible = false


## Thin corner brackets inside a key, as on the mockup.
static func _brackets(key: Panel) -> void:
	for c in 4:
		for horiz in [true, false]:
			var r := ColorRect.new()
			r.color = LINE_DIM
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			r.size = Vector2(14, 2) if horiz else Vector2(2, 14)
			var x := 8.0 if c % 2 == 0 else 140.0 - 8.0 - r.size.x
			var y := 8.0 if c < 2 else 76.0 - 8.0 - r.size.y
			r.position = Vector2(x, y)
			key.add_child(r)


static func _box(bg: Color, border: Color, w: int, r: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(w)
	s.set_corner_radius_all(r)
	s.corner_detail = 1   # straight cut corners (D-155)
	return s


func open(_length: int) -> void:
	_flash = 0.0
	visible = true


func close() -> void:
	visible = false


func wrong() -> void:
	_flash = FLASH
	_flash_color = UI.RED


func right() -> void:
	_flash = FLASH
	_flash_color = LINE


## Each frame while open: what has been typed and the selected key.
func show_state(pin: String, at: int, dt: float) -> void:
	if not visible:
		return
	var vs := get_viewport().get_visible_rect().size
	var k := minf(vs.x / W, vs.y / H)
	_frame.scale = Vector2(k, k)
	_frame.position = (vs - Vector2(W, H) * k) / 2.0
	_flash = maxf(_flash - dt, 0.0)
	_display.text = " ".join(pin.split("")) if pin != "" else "-"
	UI.set_color(_display, _flash_color if _flash > 0.0 else LINE)
	for i in _keys.size():
		var on := i == at
		_keys[i].add_theme_stylebox_override("panel", _box(KEY_ON if on else KEY_BG, Color(0.8, 0.97, 1.0) if on else LINE_DIM, 3 if on else 2, 10))
		UI.set_color(_labels[i], Color(0.02, 0.1, 0.14) if on else LINE)
