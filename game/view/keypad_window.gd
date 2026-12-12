## The keypad of a PIN-locked door (D-085): a panel over the dimmed room with
## the digits typed so far and a 3 x 4 keypad, the highlighted key following
## the sim's RoomSim.pad_at. Wrong codes flash red and clear; the right one
## flashes cyan before the window closes.
extends CanvasLayer

const UI = preload("res://core/ui/ui.gd")
const KEYS := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "x", "0", "<"]
const CELL := Color(0.07, 0.08, 0.12, 0.95)
const CELL_ON := Color(0.95, 0.78, 0.2, 0.95)
const FLASH := 0.45          # seconds a wrong / right flash lasts

var _cells: Array[ColorRect] = []
var _labels: Array[Label] = []
var _display: Label
var _length := 4
var _flash := 0.0
var _flash_color := UI.RED


func _init() -> void:
	layer = 6
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var border := ColorRect.new()
	border.color = UI.CYAN.darkened(0.45)
	_anchor(border, 0.355, 0.645, 0.085, 0.915)
	add_child(border)
	var panel := ColorRect.new()
	panel.color = Color(0.02, 0.02, 0.05, 0.97)
	_anchor(panel, 0.36, 0.64, 0.09, 0.91)
	add_child(panel)
	var title := UI.label(tr("KEYPAD_TITLE"), 36, UI.CYAN)
	_anchor(title, 0.0, 1.0, 0.03, 0.1)
	panel.add_child(title)
	var screen := ColorRect.new()
	screen.color = Color(0.0, 0.06, 0.07)
	_anchor(screen, 0.1, 0.9, 0.12, 0.25)
	panel.add_child(screen)
	_display = UI.label("", 60, UI.CYAN)
	_display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_display.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	screen.add_child(_display)
	for i in KEYS.size():
		var col := i % 3
		var row := i / 3
		var cell := ColorRect.new()
		cell.color = CELL
		_anchor(cell, 0.1 + col * 0.275, 0.1 + col * 0.275 + 0.25, 0.3 + row * 0.145, 0.3 + row * 0.145 + 0.125)
		panel.add_child(cell)
		var k: String = KEYS[i]
		var text: String = tr("KEYPAD_EXIT") if k == "x" else tr("KEYPAD_DEL") if k == "<" else k
		var l := UI.label(text, 48 if k.is_valid_int() else 24)
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cell.add_child(l)
		_cells.append(cell)
		_labels.append(l)
	var hint := UI.label(tr("KEYPAD_HINT"), 24, UI.GREY)
	_anchor(hint, 0.0, 1.0, 0.9, 0.97)
	panel.add_child(hint)
	visible = false


static func _anchor(c: Control, l: float, r: float, t: float, b: float) -> void:
	c.anchor_left = l
	c.anchor_right = r
	c.anchor_top = t
	c.anchor_bottom = b
	c.offset_left = 0
	c.offset_right = 0
	c.offset_top = 0
	c.offset_bottom = 0
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE


func open(length: int) -> void:
	_length = maxi(length, 1)
	_flash = 0.0
	visible = true


func close() -> void:
	visible = false


func wrong() -> void:
	_flash = FLASH
	_flash_color = UI.RED


func right() -> void:
	_flash = FLASH
	_flash_color = UI.CYAN


## Each frame while open: the digits so far and the highlighted key.
func show_state(pin: String, at: int, dt: float) -> void:
	if not visible:
		return
	_flash = maxf(_flash - dt, 0.0)
	var shown := []
	for i in _length:
		shown.append(pin[i] if i < pin.length() else "_")
	_display.text = " ".join(shown)
	UI.set_color(_display, _flash_color if _flash > 0.0 else UI.CYAN)
	for i in _cells.size():
		_cells[i].color = CELL_ON if i == at else CELL
		UI.set_color(_labels[i], UI.DARK if i == at else UI.WHITE)
