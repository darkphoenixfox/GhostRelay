## The neural training's programs menu (D-257): the Library's combat programs
## by name, then Quit simulation, on the game's neon panel. UP / DOWN choose
## (the sim's RoomSim.prog_at), INTERACT takes the line. Opened after a death in
## a program it says so at the top. Like the pickup window, the lines show once
## the sim takes an answer (D-173).
extends CanvasLayer

const UI = preload("res://core/ui/ui.gd")
const NeonPanel = preload("res://game/view/neon_panel.gd")
const ButtonHints = preload("res://game/view/button_hints.gd")
const Library = preload("res://game/rooms/library.gd")
const SOFT := Color(0.72, 0.82, 0.88)   # the lines not chosen (as the pickup window's)
const CHOSEN := Color("4f9dff")         # the chosen line (D-206)
const TITLE := Color(0.55, 0.95, 1.0)
const FAILED := Color(1.0, 0.42, 0.38)
const ROW := 0.1

var _box: Control
var _title: Label
var _rows: Array[Label] = []
var _names: Array[String] = []
var _hints: Control


func _init() -> void:
	layer = 6
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_box = NeonPanel.new()
	add_child(_box)
	_title = UI.label(tr("PROGRAMS_TITLE"), 48, TITLE)
	_box.add_child(_title)
	var hint := ButtonHints.new()
	hint.setup([[["interact"], tr("SET_HINT_SELECT")]], 1)
	_hints = HBoxContainer.new()
	(_hints as HBoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
	_hints.add_child(hint)
	_box.add_child(_hints)
	visible = false


## Opens on the sim's options (RoomSim.prog_options(): program ids, "" for quit;
## between waves "reload", "difficulty" (D-280) and "" for exit, D-261).
func open(options: Array, failed: bool, wave := false) -> void:
	for l in _rows:
		l.queue_free()
	_rows.clear()
	_names.clear()
	for id in options:
		if id == "reload":
			_names.append(tr("PROGRAM_RELOAD"))
		elif id == "difficulty":
			_names.append(tr("PROGRAM_DIFFICULTY"))
		elif id == "":
			_names.append(tr("PROGRAM_EXIT") if wave else tr("PROGRAM_QUIT"))
		else:
			_names.append(tr(str(Library.program(id).get("name", id))))
	var n := options.size()
	var h := 0.24 + n * ROW + 0.12   # the panel's height as a share of the screen
	var top := 0.5 - h / 2.0
	_anchor(_box, 0.3, 0.7, top, top + h)
	var unit := 1.0 / h   # one screen share in the panel's own shares
	_title.text = tr("PROGRAM_DIED") if failed else tr("PROGRAM_WAVE_CLEAR") if wave else tr("PROGRAMS_TITLE")
	UI.set_color(_title, FAILED if failed else TITLE)
	_anchor(_title, 0.0, 1.0, 0.06 * unit, 0.16 * unit)
	for i in n:
		var l := UI.label(_names[i], 40, SOFT)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var y := (0.19 + i * ROW) * unit
		_anchor(l, 0.05, 0.95, y, y + ROW * unit)
		if i == n - 1:   # Quit stands a little apart
			l.offset_top = 12
			l.offset_bottom = 12
		_box.add_child(l)
		_rows.append(l)
	_anchor(_hints, 0.0, 1.0, (h - 0.1) * unit, (h - 0.03) * unit)
	visible = true


func close() -> void:
	visible = false


## Each frame while open: the chosen line, and (ready < 1) the lines hidden
## while the sim does not yet take an answer.
func show_choice(at: int, ready: float, opponent := "") -> void:
	if not visible:
		return
	for i in _rows.size():
		var l := _rows[i]
		l.modulate.a = 1.0 if ready >= 1.0 else 0.25   # (alpha, so nothing in the layout jumps)
		UI.set_color(l, CHOSEN if i == at else SOFT)
		var choosing := i == at and opponent != ""
		l.add_theme_font_size_override("font_size", 29 if choosing else 40)
		if choosing:
			var name_key: String = Library.enemy(opponent).get("name", opponent)
			l.text = "%s  ·  %s\n<  %s  >" % [_names[i], tr("PROGRAM_OPPONENT"), tr(name_key)]
		else:
			l.text = ("> %s <" if i == at else "%s") % _names[i]


static func _anchor(c: Control, l: float, r: float, t: float, b: float) -> void:
	c.anchor_left = l
	c.anchor_right = r
	c.anchor_top = t
	c.anchor_bottom = b
	c.offset_left = 0
	c.offset_right = 0
	c.offset_top = 0
	c.offset_bottom = 0
