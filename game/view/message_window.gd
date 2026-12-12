## A short message over the room (D-085), e.g. "The door is locked. It needs a
## Lab Keycard.": a box at the foot of the screen, the room dimmed a little.
## The sim waits until INTERACT closes it (RoomSim.message).
extends CanvasLayer

const UI = preload("res://core/ui/ui.gd")

var _text: Label


func _init() -> void:
	layer = 6
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var border := ColorRect.new()
	border.color = UI.CYAN.darkened(0.45)
	_anchor(border, 0.115, 0.885, 0.735, 0.915)
	add_child(border)
	var box := ColorRect.new()
	box.color = Color(0.02, 0.02, 0.05, 0.95)
	_anchor(box, 0.12, 0.88, 0.74, 0.91)
	add_child(box)
	_text = UI.label("", 36)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_anchor(_text, 0.04, 0.96, 0.05, 0.75)
	box.add_child(_text)
	var hint := UI.label(tr("MESSAGE_NEXT"), 24, UI.GREY, HORIZONTAL_ALIGNMENT_RIGHT)
	_anchor(hint, 0.5, 0.97, 0.74, 0.96)
	box.add_child(hint)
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


func open(text: String) -> void:
	_text.text = text
	visible = true


func close() -> void:
	visible = false
