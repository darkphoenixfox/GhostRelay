## The settings menu (D-154), opened with BACK (Esc / the pad's Back button):
## sound effects and music volume, how much your clothes reflect, the
## antialiasing (D-342), modern or tank controls, the pad's buttons (D-351:
## its own page, ButtonsPage),
## the pickup window's wait on or off (D-278), restart the level,
## exit. The game is paused under it (the tree's pause); this node and the
## Audio autoload keep running. Up / down pick a row, left / right change it,
## INTERACT chooses, CANCEL or BACK closes.
extends CanvasLayer

const UI = preload("res://core/ui/ui.gd")
const Buttons = preload("res://game/sim/buttons.gd")
const ButtonHints = preload("res://game/view/button_hints.gd")
const NeonPanel = preload("res://game/view/neon_panel.gd")
const ButtonsPage = preload("res://game/view/buttons_page.gd")

signal restart
signal exit

const ROWS := ["SET_SFX", "SET_MUSIC", "SET_SHINE", "SET_AA", "SET_CONTROLS", "SET_BUTTONS", "SET_PICK_WAIT", "SET_RESTART", "SET_EXIT"]
const SFX := 0
const MUSIC := 1
const SHINE := 2
const AA := 3
const CONTROLS := 4
const BUTTONS := 5
const PICK_WAIT := 6
const RESTART := 7
const EXIT := 8
const AA_NAMES := ["SET_AA_OFF", "SET_AA_FXAA", "SET_AA_SMAA", "SET_AA_MSAA2", "SET_AA_MSAA4", "SET_AA_MSAA8", "SET_AA_MSAA4_SMAA"]   # (Settings.AA_MODES' order)
const ROW_STEP := 0.064      # (nine rows between the title and the hints)
const REPEAT_AFTER := 0.4    # s a direction is held before it repeats
const REPEAT_EVERY := 0.09
const BEEP_DB := -8.0
const ON := Color(0.55, 0.95, 1.0)
const OFF := Color(0.55, 0.95, 1.0, 0.16)

var at := 0
var _names: Array[Label] = []
var _bars: Array = []          # per volume row: its STEPS segments
var _controls: Label
var _aa: Label
var _pick_wait: Label
var _buttons: Label
var _page: Control
var _prev := 0
var _held := 0.0
var _opened := -1


func _init() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var box := NeonPanel.new()
	_anchor(box, 0.27, 0.73, 0.16, 0.84)
	add_child(box)
	var title := UI.label(tr("SET_TITLE"), 48, ON)
	_anchor(title, 0.0, 1.0, 0.09, 0.2)
	box.add_child(title)
	for i in ROWS.size():
		var top := 0.225 + i * ROW_STEP
		var action := i >= RESTART
		var l := UI.label(tr(ROWS[i]), 36, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER if action else HORIZONTAL_ALIGNMENT_LEFT)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_anchor(l, 0.12, 0.88 if action else 0.55, top, top + ROW_STEP)
		box.add_child(l)
		_names.append(l)
		if i <= SHINE:
			var segs := []
			for s in Settings.STEPS:
				var r := ColorRect.new()
				var x := 0.56 + s * 0.032
				_anchor(r, x, x + 0.024, top + 0.013, top + 0.057)
				box.add_child(r)
				segs.append(r)
			_bars.append(segs)
		elif i == AA or i == CONTROLS or i == PICK_WAIT or i == BUTTONS:
			var v := UI.label("", 36, ON, HORIZONTAL_ALIGNMENT_RIGHT)
			v.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_anchor(v, 0.45 if i == AA else 0.5, 0.88, top, top + ROW_STEP)
			box.add_child(v)
			if i == AA:
				_aa = v
			elif i == CONTROLS:
				_controls = v
			elif i == BUTTONS:
				_buttons = v
			else:
				_pick_wait = v
	var hints := ButtonHints.new()
	hints.setup([[["interact"], tr("SET_HINT_SELECT")], [["cancel"], tr("INV_HINT_BACK")]], 2)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_anchor(row, 0.0, 1.0, 0.83, 0.91)
	row.add_child(hints)
	box.add_child(row)
	_page = ButtonsPage.new()
	add_child(_page)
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


func open() -> void:
	at = 0
	_prev = PlayerInput.menu_mask(0)   # what is held now is not a press
	_held = 0.0
	_opened = Engine.get_process_frames()
	visible = true
	_page.visible = false
	get_tree().paused = true
	_show()


func close() -> void:
	if not visible:
		return
	visible = false
	Settings.save()
	get_tree().paused = false


func _process(delta: float) -> void:
	if not visible or Engine.get_process_frames() == _opened:
		return
	if _page.visible:
		if not _page.tick(delta):
			_prev = PlayerInput.menu_mask(0)
			_show()
		return
	if PlayerInput.back_pressed():
		close()
		return
	var m := PlayerInput.menu_mask(0)
	var pressed := m & ~_prev
	_prev = m
	var dirs := Buttons.UP | Buttons.DOWN | Buttons.LEFT | Buttons.RIGHT
	if m & dirs and pressed & dirs == 0:   # a held direction repeats
		_held += delta
		if _held >= REPEAT_AFTER:
			_held -= REPEAT_EVERY
			pressed |= m & dirs
	elif pressed & dirs or m & dirs == 0:
		_held = 0.0
	if pressed & Buttons.CANCEL:
		close()
		return
	if pressed & (Buttons.UP | Buttons.DOWN):
		at = posmod(at + (1 if pressed & Buttons.DOWN else -1), ROWS.size())
		if at == CONTROLS and not Settings.TANK_OFFERED:   # (dimmed, skipped: D-279)
			at = posmod(at + (1 if pressed & Buttons.DOWN else -1), ROWS.size())
		Audio.play_pool("beep", BEEP_DB - 7.0, 0.9)
	var step := (1 if pressed & Buttons.RIGHT else 0) - (1 if pressed & Buttons.LEFT else 0)
	if step != 0:
		match at:
			SFX:
				Settings.sfx = clampi(Settings.sfx + step, 0, Settings.STEPS)
			MUSIC:
				Settings.music = clampi(Settings.music + step, 0, Settings.STEPS)
			SHINE:
				Settings.shine = clampi(Settings.shine + step, 0, Settings.STEPS)
			AA:
				Settings.aa = posmod(Settings.aa + step, Settings.AA_MODES.size())
			CONTROLS:
				if Settings.TANK_OFFERED:
					Settings.tank = not Settings.tank
			PICK_WAIT:
				Settings.pick_wait = not Settings.pick_wait
		if at <= PICK_WAIT:
			Settings.apply()
			Audio.play_pool("beep", BEEP_DB)   # (at the new level, when it is the sound effects')
	if pressed & Buttons.JUMP:
		match at:
			AA:
				Settings.aa = posmod(Settings.aa + 1, Settings.AA_MODES.size())
				Settings.apply()
				Audio.play_pool("beep", BEEP_DB)
			CONTROLS:
				if Settings.TANK_OFFERED:
					Settings.tank = not Settings.tank
					Audio.play_pool("beep", BEEP_DB)
			PICK_WAIT:
				Settings.pick_wait = not Settings.pick_wait
				Settings.apply()
				Audio.play_pool("beep", BEEP_DB)
			BUTTONS:
				_page.open()
				Audio.play_pool("beep", BEEP_DB)
				_show()
				return
			RESTART:
				close()
				restart.emit()
				return
			EXIT:
				Settings.save()
				exit.emit()
				return
	_show()


func _show() -> void:
	for i in _names.size():
		UI.set_color(_names[i], ON if i == at else Color.WHITE)
		_names[i].modulate.a = 1.0 if i == at else 0.6
	var levels := [Settings.sfx, Settings.music, Settings.shine]
	for b in _bars.size():
		for s in _bars[b].size():
			_bars[b][s].color = ON if s < levels[b] else OFF
	_aa.text = "<  %s  >" % tr(AA_NAMES[Settings.aa])
	_aa.modulate.a = 1.0 if at == AA else 0.6
	_controls.text = "<  %s  >" % tr("SET_TANK" if Settings.tank else "SET_MODERN")
	_controls.modulate.a = 1.0 if at == CONTROLS else 0.6
	if not Settings.TANK_OFFERED:   # not offered for now (D-279): dimmed, no arrows
		_controls.text = tr("SET_TANK" if Settings.tank else "SET_MODERN")
		_controls.modulate.a = 0.25
		_names[CONTROLS].modulate.a = 0.25
	_pick_wait.text = "<  %s  >" % tr("SET_ON" if Settings.pick_wait else "SET_OFF")
	_pick_wait.modulate.a = 1.0 if at == PICK_WAIT else 0.6
	_buttons.text = ">"
	_buttons.modulate.a = 1.0 if at == BUTTONS else 0.6
	var box: Control = _names[0].get_parent()
	box.visible = not _page.visible
