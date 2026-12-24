## Interactive Settings tab. The terminal owns navigation and the pause.
extends Control

const UI = preload("res://core/ui/ui.gd")
const Buttons = preload("res://game/sim/buttons.gd")
const ButtonHints = preload("res://game/view/button_hints.gd")
const NeonPanel = preload("res://game/view/neon_panel.gd")
const ButtonsPage = preload("res://game/view/buttons_page.gd")

signal restart
signal exit

const ROWS := ["SET_SFX", "SET_MUSIC", "SET_SHINE", "SET_OUTPUT", "SET_AA", "SET_RESOLUTION", "SET_FULLSCREEN", "SET_KEYBOARD", "SET_BUTTONS", "SET_PICK_WAIT", "SET_RESTART", "SET_EXIT"]
const SFX := 0
const MUSIC := 1
const SHINE := 2
const OUTPUT := 3
const AA := 4
const RESOLUTION := 5
const FULLSCREEN := 6
const KEYBOARD := 7
const BUTTONS := 8
const PICK_WAIT := 9
const RESTART := 10
const EXIT := 11
const AA_NAMES := ["SET_AA_OFF", "SET_AA_FXAA", "SET_AA_SMAA", "SET_AA_MSAA2", "SET_AA_MSAA4", "SET_AA_MSAA8", "SET_AA_MSAA4_SMAA"]   # (Settings.AA_MODES' order)
const ROW_STEP := 0.064
const ROW_TOP := 0.05
const REPEAT_AFTER := 0.4    # s a direction is held before it repeats
const REPEAT_EVERY := 0.09
const BEEP_DB := -8.0
const ON := Color(0.55, 0.95, 1.0)
const OFF := Color(0.55, 0.95, 1.0, 0.16)

var at := 0
var _names: Array[Label] = []
var _bars: Array = []          # per volume row: its STEPS segments
var _output: Label
var _resolution: Label
var _fullscreen: Label
var _highlight := ColorRect.new()
var _adjust: Label
var _select: Control
var _aa: Label
var _pick_wait: Label
var _buttons: Label
var _keyboard := preload("res://game/view/keyboard_page.gd").new()
var _keyboard_link: Label
var _page: Control
var _prev := 0
var _held := 0.0



func _init() -> void:
	size = Vector2(1920, 1080)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := NeonPanel.new(NeonPanel.SMALL)
	box.position = Vector2(360, 182)
	box.size = Vector2(1200, 820)
	add_child(box)
	_highlight.color = Color(0.15, 0.76, 1.0, 0.22)
	box.add_child(_highlight)
	for i in ROWS.size():
		var top := ROW_TOP + i * ROW_STEP
		var action := i >= RESTART
		var l := UI.label(tr(ROWS[i]), 32, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER if action else HORIZONTAL_ALIGNMENT_LEFT)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_anchor(l, 0.08, 0.92 if action else 0.555, top, top + ROW_STEP)
		box.add_child(l)
		_names.append(l)
		if i <= SHINE:
			var segs := []
			for s in Settings.STEPS:
				var r := ColorRect.new()
				var x := 0.60 + s * 0.032
				_anchor(r, x, x + 0.024, top + 0.013, top + 0.057)
				box.add_child(r)
				segs.append(r)
			_bars.append(segs)
		elif not action:
			var v := UI.label("", 22 if i == OUTPUT else 30, ON, HORIZONTAL_ALIGNMENT_RIGHT)
			v.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_anchor(v, 0.37 if i == OUTPUT else (0.45 if i == AA else 0.5), 0.92, top, top + ROW_STEP)
			box.add_child(v)
			if i == OUTPUT:
				_output = v
				v.clip_text = true
				v.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			elif i == AA:
				_aa = v
			elif i == RESOLUTION:
				_resolution = v
			elif i == FULLSCREEN:
				_fullscreen = v
			elif i == KEYBOARD:
				_keyboard_link = v
				v.text = ">"
			elif i == BUTTONS:
				_buttons = v
			else:
				_pick_wait = v
	var hints := ButtonHints.new()
	hints.setup([[["cancel"], tr("INV_HINT_BACK")]], 1)
	var select := ButtonHints.new()
	select.setup([[["interact"], tr("SET_HINT_SELECT")]], 1)
	_select = select
	_adjust = UI.label(tr("SET_ADJUST"), 24, ON)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_anchor(row, 0.0, 1.0, 0.86, 0.94)
	row.add_theme_constant_override("separation", 36)
	row.add_child(_adjust)
	row.add_child(_select)
	row.add_child(hints)
	box.add_child(row)
	_page = ButtonsPage.new()
	add_child(_page)
	_keyboard.size = size
	_keyboard.hide()
	add_child(_keyboard)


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
	_prev = PlayerInput.menu_mask(0)
	_held = 0.0
	_page.visible = false
	_keyboard.hide()
	_show()


func editing_controls() -> bool:
	return _page.visible or _keyboard.visible


func tick(delta: float) -> void:
	if _page.visible:
		if not _page.tick(delta):
			_prev = PlayerInput.menu_mask(0)
			_show()
		return
	if _keyboard.visible:
		_keyboard.tick()
		_prev = PlayerInput.menu_mask(0)
		_show()
		return
	var m := PlayerInput.menu_mask(0)
	var pressed := m & ~_prev
	_prev = m
	var dirs := Buttons.UP | Buttons.DOWN | Buttons.LEFT | Buttons.RIGHT
	if m & dirs and pressed & dirs == 0 and not (at in [RESOLUTION, OUTPUT, FULLSCREEN, PICK_WAIT] and m & (Buttons.LEFT | Buttons.RIGHT)):
		_held += delta
		if _held >= REPEAT_AFTER:
			_held -= REPEAT_EVERY
			pressed |= m & dirs
	elif pressed & dirs or m & dirs == 0:
		_held = 0.0
	if pressed & (Buttons.UP | Buttons.DOWN):
		at = posmod(at + (1 if pressed & Buttons.DOWN else -1), ROWS.size())
		Audio.terminal_beep(BEEP_DB - 7.0, 0.9)
	var step := (1 if pressed & Buttons.RIGHT else 0) - (1 if pressed & Buttons.LEFT else 0)
	if step != 0:
		match at:
			SFX:
				Settings.sfx = clampi(Settings.sfx + step, 0, Settings.STEPS)
			MUSIC:
				Settings.music = clampi(Settings.music + step, 0, Settings.STEPS)
			SHINE:
				Settings.shine = clampi(Settings.shine + step, 0, Settings.STEPS)
			OUTPUT:
				Settings.step_output(step)
			RESOLUTION:
				_step_resolution(step)
			FULLSCREEN:
				Settings.toggle_fullscreen()
			AA:
				Settings.aa = posmod(Settings.aa + step, Settings.AA_MODES.size())
			PICK_WAIT:
				Settings.pick_wait = not Settings.pick_wait
		if at <= PICK_WAIT:
			Settings.apply()
			Audio.terminal_beep(BEEP_DB)   # (at the new level, when it is the sound effects')
	if pressed & Buttons.JUMP:
		match at:
			OUTPUT:
				Settings.step_output(1)
				Audio.terminal_beep(BEEP_DB)
			RESOLUTION:
				_step_resolution(1)
				Settings.apply()
				Audio.terminal_beep(BEEP_DB)
			AA:
				Settings.aa = posmod(Settings.aa + 1, Settings.AA_MODES.size())
				Settings.apply()
				Audio.terminal_beep(BEEP_DB)
			PICK_WAIT:
				Settings.pick_wait = not Settings.pick_wait
				Settings.apply()
				Audio.terminal_beep(BEEP_DB)
			KEYBOARD:
				_keyboard.open()
				Audio.terminal_beep(BEEP_DB)
			BUTTONS:
				_page.open()
				Audio.terminal_beep(BEEP_DB)
				_show()
				return
			RESTART:
				restart.emit()
				return
			EXIT:
				Settings.save()
				exit.emit()
				return
	_show()


func _step_resolution(step: int) -> void:
	var index := Settings.HEIGHTS.find(Settings.render_height)
	Settings.render_height = Settings.HEIGHTS[posmod(index + step, Settings.HEIGHTS.size())]


func _show() -> void:
	var top := ROW_TOP + at * ROW_STEP
	_anchor(_highlight, 0.045, 0.955, top, top + ROW_STEP)
	_select.visible = at in [KEYBOARD, BUTTONS, RESTART, EXIT]
	_adjust.visible = not _select.visible
	_fullscreen.text = "<  %s  >" % tr("SET_ON" if Settings.fullscreen else "SET_OFF")
	_fullscreen.modulate.a = 1.0 if at == FULLSCREEN else 0.6
	var device := AudioServer.output_device
	_output.text = "<  %s  >" % (tr("SET_OUTPUT_DEFAULT") if device == "Default" else device)
	_output.modulate.a = 1.0 if at == OUTPUT else 0.6
	var pixels := Settings.render_size()
	_resolution.text = "<  %d × %d  >" % [pixels.x, pixels.y]
	_resolution.modulate.a = 1.0 if at == RESOLUTION else 0.6
	for i in _names.size():
		UI.set_color(_names[i], ON if i == at else Color.WHITE)
		_names[i].modulate.a = 1.0 if i == at else 0.6
	var levels := [Settings.sfx, Settings.music, Settings.shine]
	for b in _bars.size():
		for s in _bars[b].size():
			_bars[b][s].color = ON if s < levels[b] else OFF
	_aa.text = "<  %s  >" % tr(AA_NAMES[Settings.aa])
	_aa.modulate.a = 1.0 if at == AA else 0.6
	_pick_wait.text = "<  %s  >" % tr("SET_ON" if Settings.pick_wait else "SET_OFF")
	_pick_wait.modulate.a = 1.0 if at == PICK_WAIT else 0.6
	_buttons.text = ">"
	_keyboard_link.modulate.a = 1.0 if at == KEYBOARD else 0.6
	_buttons.modulate.a = 1.0 if at == BUTTONS else 0.6
	var box: Control = _names[0].get_parent()
	box.visible = not editing_controls()
