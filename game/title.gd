## The title (D-209): the game's logo with "(Start) Start" blinking under it;
## then a question, modern or tank controls (D-154), already on the one in
## the settings; then the loading screen and the game. --gr-play skips it.
## Its input is read here, outside the sim: nothing it does reaches a run.
extends Control

const UI = preload("res://core/ui/ui.gd")
const SaveGame = preload("res://core/save_game.gd")
const Buttons = preload("res://game/sim/buttons.gd")
const ButtonHints = preload("res://game/view/button_hints.gd")
const LOGO := "res://assets/textures/ui/logo.png"
const FADE := 0.6            # s the logo fades in, and each step fades out
const CHOSEN := Color("4f9dff")   # the chosen answer, as in the dialogs (D-206)
const SOFT := Color(0.72, 0.82, 0.88)
const BEEP_DB := -8.0
const HINT_SCALE := 1.6
## The title's theme (D-277), looping and fading in; the rooms' music fades it out.
const INTRO := "res://assets/music/intro.ogg"
const INTRO_DB := -10.0      # the file averages -16 dB, as loud as the rooms' themes

## Done: the controls are chosen (and saved); the game can load.
signal done

enum Step { LOGO, ASK, LEAVING }

var _step := Step.LOGO
var _t := 0.0
var _prev := 0
var _logo_page: Control
var _ask_page: Control
var _start: Control          # "(Start) Start", blinking
var _confirm: Control        # "(interact) Confirm"
var _options: Array = []     # [modern label, tank label]
var _about: Label            # what the chosen one means
var _tank := false
var _menu: Array = []        # with a saved game (D-288): [Continue, New game] labels
var _at := 0                 # the one chosen


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := TextureRect.new()   # dark, a little lighter behind the logo
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.06, 0.09, 0.12), Color(0.0, 0.0, 0.01)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.42)
	tex.fill_to = Vector2(1.1, 1.0)
	bg.texture = tex
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_tank = Settings.tank
	_build_logo()
	_build_ask()
	_ask_page.modulate.a = 0.0
	_ask_page.visible = false
	_logo_page.modulate.a = 0.0
	Audio.music(INTRO, false, INTRO_DB)


func _build_logo() -> void:
	_logo_page = _page()
	var logo := TextureRect.new()
	logo.texture = load(LOGO)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_fill(logo, 0.1, 0.9, 0.06, 0.74)
	_logo_page.add_child(logo)
	_start = _hint([[["start"], tr("GR_START_GAME")]], 0.84)
	_logo_page.add_child(_start)
	if SaveGame.exists():   # a saved game (D-288): Continue or New game, up / down
		_start.visible = false
		for i in 2:
			var l := UI.label(tr(["TITLE_CONTINUE", "TITLE_NEW_GAME"][i]), 44, SOFT)
			_fill(l, 0.0, 1.0, 0.78 + i * 0.07, 0.84 + i * 0.07)
			_logo_page.add_child(l)
			_menu.append(l)
		_show_menu()


func _build_ask() -> void:
	_ask_page = _page()
	var q := UI.label(tr("TITLE_CONTROLS_ASK"), 52, Color.WHITE)
	_fill(q, 0.0, 1.0, 0.26, 0.36)
	_ask_page.add_child(q)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 160)
	_fill(row, 0.0, 1.0, 0.42, 0.54)
	_ask_page.add_child(row)
	for key in ["SET_MODERN", "SET_TANK"]:
		var l := UI.label(tr(key), 64, SOFT)
		row.add_child(l)
		_options.append(l)
	_about = UI.label("", 30, SOFT)
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fill(_about, 0.2, 0.8, 0.58, 0.7)
	_ask_page.add_child(_about)
	_confirm = _hint([[["interact"], tr("TITLE_CONFIRM")]], 0.84)
	_ask_page.add_child(_confirm)
	var note := UI.label(tr("TITLE_CONTROLS_LATER"), 24, Color(SOFT, 0.6))
	_fill(note, 0.0, 1.0, 0.9, 0.95)
	_ask_page.add_child(note)
	_show_choice()


func _process(dt: float) -> void:
	_t += dt
	var m := PlayerInput.menu_mask(0)
	var pressed := m & ~_prev
	_prev = m
	var go := pressed & (Buttons.JUMP | Buttons.START) != 0
	match _step:
		Step.LOGO:
			_logo_page.modulate.a = minf(_t / FADE, 1.0)
			_start.modulate.a = 1.0 if int(_t * 2.0) % 2 == 0 else 0.2
			if not _menu.is_empty() and pressed & (Buttons.UP | Buttons.DOWN):
				_at = 1 if pressed & Buttons.DOWN else 0
				Audio.play_pool("beep", BEEP_DB - 7.0, 0.9)
				_show_menu()
			if go and _t > FADE * 0.5:
				Audio.play_pool("beep", BEEP_DB)
				SaveGame.continuing = not _menu.is_empty() and _at == 0
				_t = 0.0
				if Settings.TANK_OFFERED:
					_step = Step.ASK
					_ask_page.visible = true
				else:   # no question while tank controls are off (D-279)
					_step = Step.LEAVING
		Step.ASK:
			var k := minf(_t / FADE, 1.0)
			_logo_page.modulate.a = 1.0 - k
			_ask_page.modulate.a = k
			if pressed & (Buttons.LEFT | Buttons.RIGHT):
				var tank := pressed & Buttons.RIGHT != 0
				if tank != _tank:
					_tank = tank
					Audio.play_pool("beep", BEEP_DB - 7.0, 0.9)
					_show_choice()
			_place(_confirm)
			if go and k >= 1.0:
				Audio.play_pool("beep", BEEP_DB)
				Settings.tank = _tank
				Settings.save()
				_step = Step.LEAVING
				_t = 0.0
		Step.LEAVING:
			_ask_page.modulate.a = 1.0 - minf(_t / FADE, 1.0)
			if not _ask_page.visible:   # straight from the logo (D-279)
				_logo_page.modulate.a = _ask_page.modulate.a
			if _t >= FADE:
				set_process(false)
				done.emit()
	_place(_start)


func _show_menu() -> void:
	for i in _menu.size():
		UI.set_color(_menu[i], CHOSEN if i == _at else SOFT)


func _show_choice() -> void:
	for i in _options.size():
		var on := (i == 1) == _tank
		UI.set_color(_options[i], CHOSEN if on else SOFT)
		_options[i].text = ("> %s <" if on else "%s") % tr(["SET_MODERN", "SET_TANK"][i])
	_about.text = tr("TITLE_TANK_ABOUT" if _tank else "TITLE_MODERN_ABOUT")


## A full-screen layer the steps fade in and out.
func _page() -> Control:
	var p := Control.new()
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	return p


## Button hints (the device's glyphs, D-120), large, centred at that height.
func _hint(items: Array, y: float) -> Control:
	var h := ButtonHints.new()
	h.setup(items, 1, 30)
	h.scale = Vector2.ONE * HINT_SCALE
	h.set_meta("y", y)
	return h


func _place(h: Control) -> void:
	var view := get_viewport_rect().size
	h.position = Vector2(view.x / 2.0, view.y * float(h.get_meta("y"))) - h.size * HINT_SCALE / 2.0


static func _fill(c: Control, l: float, r: float, t: float, b: float) -> void:
	c.anchor_left = l
	c.anchor_right = r
	c.anchor_top = t
	c.anchor_bottom = b
	c.offset_left = 0
	c.offset_right = 0
	c.offset_top = 0
	c.offset_bottom = 0
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
