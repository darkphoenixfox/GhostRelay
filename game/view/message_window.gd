## A short message over the room (D-085), e.g. "The door is locked. It needs a
## Lab Keycard.": a neon-framed frosted-glass box at the foot of the screen
## (D-093, the director's concept). The sim waits until INTERACT closes it
## (RoomSim.message).
extends CanvasLayer

const UI = preload("res://core/ui/ui.gd")
const ButtonHints = preload("res://game/view/button_hints.gd")
const NeonPanel = preload("res://game/view/neon_panel.gd")

var _text: Label


func _init() -> void:
	layer = 6
	var box := NeonPanel.new()
	_anchor(box, 0.148, 0.852, 0.7, 0.92)   # 20 % narrower than at first, clear of the weapon panel (director)
	add_child(box)
	_text = UI.label("", 36, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_anchor(_text, 0.06, 0.94, 0.1, 0.8)
	box.add_child(_text)
	var hint := HBoxContainer.new()   # the button that closes it, in the device's glyph (D-120)
	hint.alignment = BoxContainer.ALIGNMENT_END
	_anchor(hint, 0.5, 0.955, 0.66, 0.9)
	box.add_child(hint)
	var glyph := ButtonHints.new()
	glyph.setup([[["interact"], ""]], 1)
	hint.add_child(glyph)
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
