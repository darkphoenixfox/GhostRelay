extends Control

const UI = preload("res://core/ui/ui.gd")
const Buttons = preload("res://game/sim/buttons.gd")
const CYAN := Color("71eaff")
const GOLD := Color("ffcd62")
const ROWS := [
	["up","MOVE FORWARD"], ["left","MOVE LEFT"], ["down","MOVE BACK"], ["right","MOVE RIGHT"],
	["run","RUN  /  HOLD"], ["jump","INTERACT  /  CONFIRM  /  USE"],
	["evade","DODGE + DIRECTION"], ["block","BLOCK  /  HOLD"],
	["attack","PUNCH  /  FIRE  /  EXAMINE"], ["special","KICK  /  DROP"],
	["aim","AIM  /  HOLD"], ["reload","RELOAD WHILE AIMING"],
	["aim_l","PREVIOUS TARGET"], ["aim_r","NEXT TARGET"],
	["start","INVENTORY"], ["map","MAP"], ["tab_l","PREVIOUS TAB"], ["tab_r","NEXT TAB"],
	["cancel","BACK"], ["quick_l","SHORTCUT 1"], ["quick_u","SHORTCUT 2"],
	["quick_r","SHORTCUT 3"], ["quick_d","SHORTCUT 4"], ["","RESET TO DEFAULTS"]
]
var at := 0
var waiting := false
var _release := false
var _status := ""
var _prev := 0
var _layout := ""


func _process(_delta: float) -> void:
	if visible and _layout != PlayerInput.keyboard_layout:
		_layout = PlayerInput.keyboard_layout
		queue_redraw()


func open() -> void:
	at = 0
	_prev = PlayerInput.menu_mask(0)
	waiting = false
	_release = false
	_status = ""
	show()
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not waiting or not event is InputEventKey or not event.pressed or event.echo:
		return
	get_viewport().set_input_as_handled()
	var code: int = event.physical_keycode
	if code == KEY_ESCAPE:
		_status = ""
	elif not PlayerInput.allowed_key(code):
		_status = "RESERVED KEY   /   CHOOSE ANOTHER"
		queue_redraw()
		return
	else:
		var action: String = ROWS[at][0]
		var other = PlayerInput.keyboard.find_key(code)
		PlayerInput.bind_key(action, code)
		_status = "KEYS SWAPPED" if other != null and other != action else "KEY SAVED"
		Settings.save()
	waiting = false
	_release = true
	queue_redraw()


func tick() -> void:
	var m := PlayerInput.menu_mask(0)
	var pressed := m & ~_prev
	_prev = m
	if waiting:
		return
	if _release:
		_release = m != 0 or Input.is_key_pressed(KEY_ESCAPE)
		return
	if PlayerInput.back_pressed() or pressed & Buttons.CANCEL:
		hide()
		return
	if pressed & (Buttons.UP | Buttons.DOWN | Buttons.LEFT | Buttons.RIGHT):
		_status = ""
		if pressed & (Buttons.LEFT | Buttons.RIGHT):
			at = (at + 12) % ROWS.size()
		else:
			at = posmod(at + (1 if pressed & Buttons.DOWN else -1), ROWS.size())
	elif pressed & Buttons.JUMP:
		if ROWS[at][0] == "":
			PlayerInput.set_keyboard({})
			Settings.save()
			_status = "DEFAULT KEYS RESTORED"
			_release = true
		else:
			waiting = true
			_status = "PRESS A NEW KEY   /   ESC TO CANCEL"
	else:
		return
	queue_redraw()


func _text(value: String, x: int, y: int, font_size: int, color: Color, width := -1) -> void:
	draw_string(UI.FONT, Vector2(x,y), value, HORIZONTAL_ALIGNMENT_CENTER if width > 0 else HORIZONTAL_ALIGNMENT_LEFT, width, font_size, color)


func _draw() -> void:
	draw_rect(Rect2(0,0,1920,1080), Color("031521"))
	draw_rect(Rect2(32,32,1856,1016), CYAN, false, 2)
	_text("GHOST RELAY   //   FIELD MANUAL   /   " + PlayerInput.keyboard_layout,80,88,26,CYAN)
	_text("KEYBOARD CONTROLS",78,154,56,Color.WHITE)
	_text("LEFT MOUSE   /   PUNCH OR FIRE        RIGHT MOUSE   /   AIM",900,141,25,CYAN)
	for i in ROWS.size():
		var x := 80 if i < 12 else 980
		var y := 202 + 57 * (i % 12)
		var action: String = ROWS[i][0]
		var ink := GOLD if at == i else CYAN
		draw_rect(Rect2(x,y-22,860,54), Color("16425b") if at == i else Color("082434"))
		if action != "":
			draw_rect(Rect2(x+12,y-15,210,40),ink,false,2)
			_text("..." if waiting and i == at else PlayerInput.key_label(action), x+12,y+14,23,ink,210)
		_text(ROWS[i][1],x+250,y+15,26,GOLD if at == i else Color.WHITE)
	_text("SELECT AN ITEM AND PRESS ITS SHORTCUT TO ASSIGN IT. PRESS THE SAME KEY DURING PLAY TO USE IT.",0,908,24,CYAN,1920)
	_text("ARROWS TO MOVE    /    %s TO CHANGE    /    ESC TO GO BACK    /    ALT + ENTER FOR FULLSCREEN" % PlayerInput.key_label("jump"),0,960,24,Color.WHITE,1920)
	_text(_status if _status != "" else "ASSIGNING A KEY ALREADY IN USE SWAPS THE TWO BINDINGS.",0,1011,23,GOLD,1920)
