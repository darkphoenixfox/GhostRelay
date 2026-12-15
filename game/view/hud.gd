## The HUD and the big messages (D-008), on the 1920x1080 base canvas (wider
## screens widen it). Things that come and go fade with modulate.a and keep
## their place, so nothing else on screen moves (a PinGames lesson).
extends Control

const UI = preload("res://core/ui/ui.gd")
const ButtonHints = preload("res://game/view/button_hints.gd")
const START_SCALE := 2.2     # the title's "(button) Start", large (D-207)

const BAR_W := 480.0
const BAR_H := 30.0
const ENEMY_SHOW := 2.0      # seconds the enemy bar stays after a hit

var _p1: Label
var _score: Label
var _bar_back: ColorRect
var _bar_fill: ColorRect
var _bar_lag: ColorRect
var _enemy_box: Control
var _enemy_name: Label
var _enemy_fill: ColorRect
var _enemy_left := 0.0
var _msg: Label
var _sub: Label
var _msg_left := 0.0
var _msg_blink := false
var _go: Control
var _go_left := 0.0
var _title: Control
var _press: Control          # the title's "(button) Start": the device's glyph and the action (D-207)
var _play: Control
var _lag := 1.0
var _time := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play = Control.new()
	_play.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_play.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_play)
	_p1 = UI.label(tr("GR_P1"), 48, UI.CYAN, HORIZONTAL_ALIGNMENT_LEFT)
	_p1.position = Vector2(56, 34)
	_play.add_child(_p1)
	_bar_back = UI.rect(Color(0, 0, 0, 0.7), Vector2(140, 42), Vector2(BAR_W + 12, BAR_H + 12))
	_play.add_child(_bar_back)
	_bar_lag = UI.rect(Color(1, 1, 1, 0.8), Vector2(146, 48), Vector2(BAR_W, BAR_H))
	_play.add_child(_bar_lag)
	_bar_fill = UI.rect(UI.CYAN, Vector2(146, 48), Vector2(BAR_W, BAR_H))
	_play.add_child(_bar_fill)
	_score = UI.label("0", 36, UI.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	_score.position = Vector2(140, 96)
	_play.add_child(_score)

	_enemy_box = Control.new()
	_play.add_child(_enemy_box)
	_enemy_name = UI.label("", 36, UI.MAGENTA, HORIZONTAL_ALIGNMENT_RIGHT)
	_enemy_name.position = Vector2(-BAR_W - 12, 0)
	_enemy_name.size = Vector2(BAR_W + 12, 40)
	_enemy_box.add_child(_enemy_name)
	_enemy_box.add_child(UI.rect(Color(0, 0, 0, 0.7), Vector2(-BAR_W - 12, 48), Vector2(BAR_W + 12, 24)))
	_enemy_fill = UI.rect(UI.MAGENTA, Vector2(-BAR_W - 6, 54), Vector2(BAR_W, 12))
	_enemy_box.add_child(_enemy_fill)
	_enemy_box.modulate.a = 0.0

	_msg = UI.label("", 96, UI.YELLOW)
	_play.add_child(_msg)
	_sub = UI.label("", 48, UI.WHITE)
	_play.add_child(_sub)
	_msg.modulate.a = 0.0
	_sub.modulate.a = 0.0

	_go = Control.new()
	_play.add_child(_go)
	var go_label := UI.label(tr("GR_GO"), 96, UI.YELLOW, HORIZONTAL_ALIGNMENT_RIGHT)
	go_label.position = Vector2(-330, -60)
	go_label.size = Vector2(200, 110)
	_go.add_child(go_label)
	var arrow := Polygon2D.new()
	arrow.polygon = PackedVector2Array([Vector2(-110, -36), Vector2(-50, 0), Vector2(-110, 36), Vector2(-110, 14),
		Vector2(-150, 14), Vector2(-150, -14), Vector2(-110, -14)])
	arrow.color = UI.YELLOW
	_go.add_child(arrow)
	_go.modulate.a = 0.0

	_title = Control.new()
	_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title)
	var t := UI.label(tr("GR_TITLE"), 168, UI.CYAN, HORIZONTAL_ALIGNMENT_CENTER, UI.MAGENTA)
	t.add_theme_constant_override("shadow_offset_x", 10)
	t.add_theme_constant_override("shadow_offset_y", 8)
	t.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	t.position.y = 170
	t.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_title.add_child(t)
	var tag := UI.label(tr("GR_TAGLINE"), 48, UI.MAGENTA)
	tag.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	tag.position.y = 390
	tag.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_title.add_child(tag)
	var at := Control.new()   # the middle of the screen, a little low; the hint is centred on it each frame
	at.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	at.position.y += 120
	at.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_child(at)
	var hint := ButtonHints.new()
	hint.setup([[["start"], tr("GR_START_GAME")]], 1, 30)
	hint.scale = Vector2.ONE * START_SCALE
	at.add_child(hint)
	_press = hint
	for i in 2:
		var c := UI.label(tr("GR_CONTROLS_KEYS" if i == 0 else "GR_CONTROLS_PAD"), 24, UI.GREY)
		c.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		c.grow_horizontal = Control.GROW_DIRECTION_BOTH
		c.grow_vertical = Control.GROW_DIRECTION_BEGIN
		c.position.y -= 110 - i * 44
		_title.add_child(c)
	var demo := UI.label(tr("GR_DEMO"), 36, UI.GREY, HORIZONTAL_ALIGNMENT_LEFT)
	demo.position = Vector2(56, 40)
	_title.add_child(demo)
	resized.connect(_layout)
	_layout()
	show_title(true)


func _layout() -> void:
	var s := size
	_enemy_box.position = Vector2(s.x - 56, 40)
	_msg.position = Vector2(0, s.y * 0.36)
	_msg.size = Vector2(s.x, 110)
	_sub.position = Vector2(0, s.y * 0.36 + 120)
	_sub.size = Vector2(s.x, 60)
	_go.position = Vector2(s.x - 40, s.y * 0.42)


func show_title(on: bool) -> void:
	_title.visible = on
	_play.visible = not on


## A big message in the middle: `seconds` < 0 keeps it up until replaced.
func message(text: String, sub: String = "", seconds: float = 2.0, blink: bool = false) -> void:
	_msg.text = text
	_sub.text = sub
	_msg_left = seconds if seconds > 0.0 else INF
	_msg_blink = blink
	_msg.modulate.a = 1.0
	_sub.modulate.a = 1.0 if not sub.is_empty() else 0.0


func clear_message() -> void:
	_msg_left = 0.0


func go(on: bool) -> void:
	_go_left = 4.0 if on else 0.0


func enemy(name_key: String, hp: int, hp_max: int) -> void:
	_enemy_name.text = tr(name_key)
	_enemy_fill.size.x = BAR_W * clampf(float(hp) / float(hp_max), 0.0, 1.0)
	_enemy_left = ENEMY_SHOW


func update_player(hp: int, hp_max: int, score: int, dt: float) -> void:
	var share := clampf(float(hp) / float(hp_max), 0.0, 1.0)
	_bar_fill.size.x = BAR_W * share
	_bar_fill.color = UI.CYAN if share > 0.3 else (UI.RED if int(_time * 6.0) % 2 == 0 else UI.YELLOW)
	_lag = maxf(share, _lag - dt * 0.4)   # the white shows what the last hits took
	_bar_lag.size.x = BAR_W * _lag
	_score.text = str(score)


func _process(delta: float) -> void:
	_time += delta
	_press.modulate.a = 1.0 if int(_time * 2.0) % 2 == 0 else 0.15
	_press.position = -_press.size * START_SCALE / 2.0   # centred, whichever device's glyph it shows
	if _msg_left > 0.0:
		_msg_left -= delta
		_msg.modulate.a = (1.0 if int(_time * 4.0) % 2 == 0 else 0.25) if _msg_blink else 1.0
	else:
		_msg.modulate.a = 0.0
		_sub.modulate.a = 0.0
	if _go_left > 0.0:
		_go_left -= delta
		_go.modulate.a = 1.0 if int(_time * 3.0) % 2 == 0 else 0.0
	else:
		_go.modulate.a = 0.0
	if _enemy_left > 0.0:
		_enemy_left -= delta
		_enemy_box.modulate.a = clampf(_enemy_left * 3.0, 0.0, 1.0)
	else:
		_enemy_box.modulate.a = 0.0
