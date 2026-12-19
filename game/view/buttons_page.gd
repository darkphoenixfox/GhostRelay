## The settings menu's CONTROLS page (D-351, D-352): a drawing of the pad with what
## each of its buttons does now, and the list of the actions the player can
## move, each with its button. INTERACT on an action, then the new button: the
## action takes it, and the action that had it takes the old one (swapped), so
## no button does two things and none is lost. BACK (Esc / the pad's Back)
## while it waits keeps the old one. The last row puts the defaults back.
## The settings menu runs it (tick) while it is open; Settings.save keeps it.
extends Control

const UI = preload("res://core/ui/ui.gd")
const Buttons = preload("res://game/sim/buttons.gd")
const ButtonHints = preload("res://game/view/button_hints.gd")
const NeonPanel = preload("res://game/view/neon_panel.gd")
const PlayerInputScript = preload("res://core/player_input.gd")

const ON := Color(0.55, 0.95, 1.0)
const DIM := Color(1, 1, 1, 0.35)
const BEEP_DB := -8.0
const ACTION_KEYS := {"jump": "BTN_ACT_JUMP", "attack": "BTN_ACT_ATTACK", "special": "BTN_ACT_SPECIAL", "cancel": "BTN_ACT_CANCEL",
	"run": "BTN_ACT_RUN", "aim": "BTN_ACT_AIM", "block": "BTN_ACT_BLOCK", "evade": "BTN_ACT_EVADE"}
const ROW_TOP := 150.0
const ROW_STEP := 60.0
const LIST_X := 1080.0
const LIST_W := 520.0

var at := 0
var waiting := ""             # the action waiting for its new button
var _need_release := false    # (the press that chose it is let go first)
var _prev := 0
var _say_t := 0.0
var _rows: Array[Label] = []
var _glyphs: Array = []
var _status: Label
var _pad: PadDrawing


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := NeonPanel.new()
	box.position = Vector2(110, 60)
	box.size = Vector2(1700, 960)
	add_child(box)
	var title := UI.label(tr("BTN_TITLE"), 48, ON)
	title.position = Vector2(0, 40)
	title.size = Vector2(1700, 60)
	box.add_child(title)
	_pad = PadDrawing.new()
	_pad.position = Vector2(40, 130)
	_pad.size = Vector2(1000, 700)
	box.add_child(_pad)
	for i in PlayerInputScript.BINDABLE.size() + 1:
		var reset := i == PlayerInputScript.BINDABLE.size()
		var l := UI.label(tr("BTN_RESET") if reset else tr(ACTION_KEYS[PlayerInputScript.BINDABLE[i]]), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.position = Vector2(LIST_X, ROW_TOP + i * ROW_STEP + (24.0 if reset else 0.0))
		l.size = Vector2(LIST_W, ROW_STEP)
		box.add_child(l)
		_rows.append(l)
		if not reset:
			var g := ButtonHints.Glyph.new()
			box.add_child(g)
			_glyphs.append(g)
	_status = UI.label("", 26, ON)
	_status.position = Vector2(0, 790)
	_status.size = Vector2(1700, 40)
	box.add_child(_status)
	var note := UI.label(tr("BTN_TABS_NOTE"), 20, Color(1, 1, 1, 0.5))
	note.position = Vector2(0, 836)
	note.size = Vector2(1700, 30)
	box.add_child(note)
	var hints := ButtonHints.new()
	hints.setup([[["interact"], tr("BTN_HINT_CHANGE")], [["cancel"], tr("INV_HINT_BACK")]], 2)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.position = Vector2(0, 880)
	row.size = Vector2(1700, 40)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(hints)
	box.add_child(row)
	visible = false


func open() -> void:
	at = 0
	waiting = ""
	_say_t = 0.0
	_prev = PlayerInput.menu_mask(0)
	visible = true
	_show()


## One frame while it is open; false once it closes (back to the settings rows).
func tick(delta: float) -> bool:
	_say_t = maxf(_say_t - delta, 0.0)
	if waiting != "":
		if PlayerInput.back_pressed():
			waiting = ""
			_prev = PlayerInput.menu_mask(0)
			_show()
			return true
		var held: Array = PlayerInput.held_controls()
		if _need_release:
			_need_release = not held.is_empty()
		elif not held.is_empty():
			_choose(waiting, held[0])
		_show()
		return true
	if PlayerInput.back_pressed():
		visible = false
		return false
	var m := PlayerInput.menu_mask(0)
	var pressed := m & ~_prev
	_prev = m
	if pressed & Buttons.CANCEL:
		visible = false
		return false
	var n := _rows.size()
	if pressed & (Buttons.UP | Buttons.DOWN):
		at = posmod(at + (1 if pressed & Buttons.DOWN else -1), n)
		Audio.play_pool("beep", BEEP_DB - 7.0, 0.9)
	if pressed & Buttons.JUMP:
		if at == n - 1:
			PlayerInput.pad = PlayerInputScript.PAD_DEFAULT.duplicate()
			_say(tr("BTN_RESET_DONE"))
			Audio.play_pool("beep", BEEP_DB)
		elif Input.get_connected_joypads().is_empty():
			_say(tr("BTN_NO_PAD"))
			Audio.play_pool("beep", BEEP_DB - 4.0, 0.7)
		else:
			waiting = PlayerInputScript.BINDABLE[at]
			_need_release = true
			Audio.play_pool("beep", BEEP_DB)
	_show()
	return true


## Puts `control` on `action`, swapping with the action that had it.
func _choose(action: String, control: int) -> void:
	var other := ""
	for a in PlayerInput.pad:
		if a != action and PlayerInput.pad[a] == control:
			other = a
	PlayerInput.bind(action, control)
	waiting = ""
	_prev = PlayerInput.menu_mask(0)   # (the button just chosen is not a press here)
	if other != "":
		_say(tr("BTN_SWAPPED") % [tr(ACTION_KEYS[action]), tr(ACTION_KEYS[other])])
	else:
		_say(tr("BTN_SET") % tr(ACTION_KEYS[action]))
	Audio.play_pool("beep", BEEP_DB, 1.2)


func _say(text: String) -> void:
	_status.text = text
	_say_t = 2.5


func _show() -> void:
	var st := PadDrawing.pad_style()
	for i in _rows.size():
		var lit := i == at
		UI.set_color(_rows[i], ON if lit else Color.WHITE)
		_rows[i].modulate.a = 1.0 if lit else 0.6
	for i in _glyphs.size():
		var g: Control = _glyphs[i]
		g.set_name_shown(ButtonHints.control_name(PlayerInput.pad[PlayerInputScript.BINDABLE[i]], st))
		g.size = g.custom_minimum_size
		g.position = Vector2(LIST_X + LIST_W - g.size.x, ROW_TOP + i * ROW_STEP + (ROW_STEP - g.size.y) / 2.0)
		var waits: bool = waiting == PlayerInputScript.BINDABLE[i]
		g.modulate.a = (0.35 + 0.65 * absf(sin(Time.get_ticks_msec() / 160.0))) if waits else (1.0 if i == at else 0.6)
	if waiting != "":
		_status.text = tr("BTN_PRESS") % tr(ACTION_KEYS[waiting])
	elif _say_t <= 0.0:
		_status.text = ""
	_pad.lit = PlayerInput.pad[PlayerInputScript.BINDABLE[at]] if at < PlayerInputScript.BINDABLE.size() else -1
	_pad.waiting = waiting != ""
	_pad.refresh(st)


## The pad, drawn in the terminal's lines: its outline, each button where it
## sits (with its glyph), and a label beside it saying what it does now. The
## selected action's button is lit.
class PadDrawing extends Control:
	const LINE := Color(0.36, 0.78, 0.92)
	const BODY := Color(0.02, 0.08, 0.12, 0.6)
	const C := Vector2(500, 330)   # the pad's middle
	## control -> [where it sits (from C), label side (-1 left, 1 right), label y]
	const SPOTS := {
		104: [Vector2(-165, -200), -1, 110], 105: [Vector2(165, -200), 1, 110],
		JOY_BUTTON_LEFT_SHOULDER: [Vector2(-165, -150), -1, 178], JOY_BUTTON_RIGHT_SHOULDER: [Vector2(165, -150), 1, 178],
		JOY_BUTTON_Y: [Vector2(185, -78), 1, 245], JOY_BUTTON_B: [Vector2(237, -26), 1, 304],
		JOY_BUTTON_A: [Vector2(185, 26), 1, 362], JOY_BUTTON_X: [Vector2(133, -26), 1, 420],
		JOY_BUTTON_LEFT_STICK: [Vector2(-95, 70), -1, 560], JOY_BUTTON_RIGHT_STICK: [Vector2(95, 70), 1, 560],
	}
	## The fixed ones: [where, side, label y (0: a caption under it), what it does (a key)]
	const FIXED := [[Vector2(-185, -26), -1, 304, "BTN_ACT_SHORTCUTS"], [Vector2(-105, -105), 0, 0, "BTN_ACT_SETTINGS"],
		[Vector2(105, -105), 0, 0, "BTN_ACT_INVENTORY"]]
	const LABEL_W := 230.0

	var lit := -1
	var waiting := false
	var _style := ""
	var _labels := {}          # control (or "f<i>") -> Label
	var _glyphs := {}          # control -> Glyph
	var _fixed_glyphs: Array = []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for c in SPOTS:
			_labels[c] = _label(SPOTS[c][1], SPOTS[c][2])
			if c != JOY_BUTTON_LEFT_STICK and c != JOY_BUTTON_RIGHT_STICK:
				var g := ButtonHints.Glyph.new()
				add_child(g)
				_glyphs[c] = g
		for i in FIXED.size():
			var l: Label
			if FIXED[i][1] == 0:
				l = UI.label(tr(FIXED[i][3]), 16, Color.WHITE)
				l.size = Vector2(160, 24)
				l.position = C + FIXED[i][0] + Vector2(-80, 18)
				add_child(l)
			else:
				l = _label(FIXED[i][1], FIXED[i][2])
			l.text = tr(FIXED[i][3])
			_labels["f%d" % i] = l
			var g := ButtonHints.Glyph.new()
			add_child(g)
			_fixed_glyphs.append(g)

	func _label(side: int, y: float) -> Label:
		var l := UI.label("", 24, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT if side < 0 else HORIZONTAL_ALIGNMENT_LEFT)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.size = Vector2(LABEL_W, 36)
		l.position = Vector2(0.0 if side < 0 else 1000.0 - LABEL_W, y - 18.0)
		add_child(l)
		return l

	## The glyphs of the pad in use ("ps" or "xbox"): a keyboard player sees the pad connected, else Xbox's.
	static func pad_style() -> String:
		var st := ButtonHints.current()
		if st == "keys":
			var pads := Input.get_connected_joypads()
			st = ButtonHints.style_of(Input.get_joy_name(pads[0])) if not pads.is_empty() else "xbox"
		return st

	func refresh(st: String) -> void:
		_style = st
		var by := {}
		for a in PlayerInput.pad:
			by[PlayerInput.pad[a]] = a
		for c in SPOTS:
			var l: Label = _labels[c]
			var what := tr(ACTION_KEYS[by[c]]) if by.has(c) else ""
			if c == JOY_BUTTON_LEFT_STICK or c == JOY_BUTTON_RIGHT_STICK:
				var base := tr("BTN_ACT_MOVE" if c == JOY_BUTTON_LEFT_STICK else "BTN_ACT_TARGET")
				what = base if what == "" else "%s\n%s %s" % [base, ButtonHints.control_name(c, st), what]
				l.size.y = 36.0 if not by.has(c) else 64.0
			l.text = what if what != "" else tr("BTN_NONE")
			UI.set_color(l, ON if c == lit else Color.WHITE)
			l.modulate.a = 1.0 if c == lit else (0.8 if by.has(c) else 0.35)
			if _glyphs.has(c):
				var g: Control = _glyphs[c]
				g.set_name_shown(ButtonHints.control_name(c, st))
				g.size = g.custom_minimum_size
				g.position = C + SPOTS[c][0] - g.size / 2.0
		var names := ["dpad", "BACK" if st == "xbox" else "SHARE", "MENU" if st == "xbox" else "OPTIONS"]
		for i in FIXED.size():
			var g: Control = _fixed_glyphs[i]
			g.set_name_shown(names[i])
			g.size = g.custom_minimum_size
			g.position = C + FIXED[i][0] - g.size / 2.0
			var l: Label = _labels["f%d" % i]
			l.modulate.a = 0.6
		queue_redraw()

	func _draw() -> void:
		# The body: a smooth outline round two grips.
		var pts := PackedVector2Array()
		for p in [Vector2(-215, -125), Vector2(0, -132), Vector2(215, -125), Vector2(280, -70), Vector2(305, 40), Vector2(300, 160),
				Vector2(250, 215), Vector2(190, 185), Vector2(130, 105), Vector2(0, 95), Vector2(-130, 105), Vector2(-190, 185),
				Vector2(-250, 215), Vector2(-300, 160), Vector2(-305, 40), Vector2(-280, -70)]:
			pts.append(C + p)
		var body := _smooth(pts, 10)
		draw_colored_polygon(body, BODY)
		body.append(body[0])
		draw_polyline(body, LINE, 2.5, true)
		# Triggers and shoulders, the touchpad, the stick wells.
		for s in [-1, 1]:
			_box(C + Vector2(165 * s, -200), Vector2(110, 52), 104 if s < 0 else 105)
			_box(C + Vector2(165 * s, -150), Vector2(130, 30), JOY_BUTTON_LEFT_SHOULDER if s < 0 else JOY_BUTTON_RIGHT_SHOULDER)
		draw_rect(Rect2(C + Vector2(-75, -120), Vector2(150, 80)), LINE * Color(1, 1, 1, 0.5), false, 1.5)
		for c in [JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK]:
			var at: Vector2 = C + SPOTS[c][0]
			if c == lit:
				draw_circle(at, 46.0, ON * Color(1, 1, 1, _glow()))
			draw_arc(at, 40.0, 0.0, TAU, 40, LINE, 2.0, true)
			draw_arc(at, 26.0, 0.0, TAU, 32, LINE, 1.5, true)
		for c in _glyphs:
			if c == lit and c != 104 and c != 105 and c != JOY_BUTTON_LEFT_SHOULDER and c != JOY_BUTTON_RIGHT_SHOULDER:
				draw_circle(C + SPOTS[c][0], 26.0, ON * Color(1, 1, 1, _glow()))
		# Leaders: from each button to its label.
		for c in SPOTS:
			_leader(C + SPOTS[c][0], SPOTS[c][1], SPOTS[c][2], c == lit)
		for f in FIXED:
			if f[1] != 0:
				_leader(C + f[0], f[1], f[2], false)

	func _glow() -> float:
		return (0.3 + 0.4 * absf(sin(Time.get_ticks_msec() / 160.0))) if waiting else 0.45

	func _box(at: Vector2, sz: Vector2, c: int) -> void:
		var r := Rect2(at - sz / 2.0, sz)
		if c == lit:
			draw_rect(r.grow(5.0), ON * Color(1, 1, 1, _glow()))
		draw_rect(r, BODY)
		draw_rect(r, LINE, false, 2.0)

	func _leader(from: Vector2, side: int, y: float, on: bool) -> void:
		var end := Vector2(LABEL_W + 12.0 if side < 0 else 1000.0 - LABEL_W - 12.0, y)
		var off := Vector2(26.0 * side, 0.0)
		var col := ON if on else LINE * Color(1, 1, 1, 0.55)
		var knee := Vector2(from.x + off.x, y) if absf(from.y - y) > 4.0 else from + off
		draw_polyline(PackedVector2Array([from + off, knee, end]), col, 1.5, true)
		draw_circle(end, 3.0, col)

	## A closed Catmull-Rom curve through `pts`.
	static func _smooth(pts: PackedVector2Array, steps: int) -> PackedVector2Array:
		var out := PackedVector2Array()
		var n := pts.size()
		for i in n:
			var p0 := pts[(i - 1 + n) % n]
			var p1 := pts[i]
			var p2 := pts[(i + 1) % n]
			var p3 := pts[(i + 2) % n]
			for k in steps:
				var t := float(k) / steps
				var t2 := t * t
				var t3 := t2 * t
				out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
		return out

