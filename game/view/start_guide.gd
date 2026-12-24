## New Game only. Draw the defaults over blank keycaps in the active layout.
extends Control

const UI = preload("res://core/ui/ui.gd")
const DEVICES := preload("res://assets/textures/ui/control_devices.png")
const WAIT := 5.0
const CYAN := Color("78edff")
const GOLD := Color("ffce66")
const PALE := Color("e8f4ff")
var elapsed := 0.0
var confirmed := false
var _layout := ""


func _ready() -> void:
	size = Vector2(1920,1080)


func _process(dt: float) -> void:
	if elapsed < WAIT or _layout != PlayerInput.keyboard_layout:
		_layout = PlayerInput.keyboard_layout
		elapsed = minf(WAIT, elapsed + dt)
		queue_redraw()


func _input(event: InputEvent) -> void:
	if accepts(event):
		confirmed = true
		get_viewport().set_input_as_handled()


func accepts(event: InputEvent) -> bool:
	if elapsed < WAIT or confirmed or not event.is_pressed() or event.is_echo():
		return false
	if event is InputEventKey:
		return not event.alt_pressed and event.keycode in [KEY_X, KEY_ENTER, KEY_KP_ENTER]
	return event is InputEventJoypadButton and event.button_index == JOY_BUTTON_A


func _text(x: float, y: float, value: String, px := 27, ink := PALE, width := -1) -> void:
	draw_string(UI.FONT, Vector2(x,y), value, HORIZONTAL_ALIGNMENT_CENTER if width > 0 else HORIZONTAL_ALIGNMENT_LEFT, width, px, ink)


func _pad(left: bool, y: int, code: String, action: String, target: Vector2) -> void:
	var x := 70 if left else 1460
	_text(x,y,code,24,CYAN)
	_text(x+136,y,action,26)
	var p := Vector2(572,79) + target * 0.62
	var a := Vector2(464 if left else 1442,y-9)
	draw_polyline(PackedVector2Array([a,Vector2(574 if left else 1346,a.y),p]),Color("70cee2"),2,true)
	draw_circle(p,5,GOLD)


func _draw() -> void:
	draw_rect(Rect2(0,0,1920,1080),Color.BLACK)
	draw_rect(Rect2(24,22,1872,1036),Color("245868"),false,2)
	_text(69,81,"DEFAULT CONTROLS",41)
	_text(1460,78,"01   /   GAMEPAD",24,CYAN)
	draw_texture_rect_region(DEVICES,Rect2(572,79,777.48,446.4),Rect2(0,0,1254,720))
	_pad(true,130,"L2","AIM",Vector2(323,38))
	_pad(true,194,"L1","BLOCK",Vector2(311,87))
	_pad(true,262,"D-PAD","SHORTCUTS",Vector2(320,227))
	_pad(true,400,"L STICK","MOVE",Vector2(449,405))
	_pad(false,123,"R2","RUN",Vector2(922,38))
	_pad(false,179,"R1","DODGE",Vector2(946,85))
	_pad(false,232,"TRIANGLE","KICK / RELOAD",Vector2(951,153))
	_pad(false,283,"CIRCLE","BACK",Vector2(1038,225))
	_pad(false,334,"CROSS","INTERACT",Vector2(969,302))
	_pad(false,397,"R STICK","TARGET",Vector2(813,419))
	_pad(true,329,"SQUARE","PUNCH / FIRE",Vector2(828,226))
	_text(0,460,"OPTIONS   /   INVENTORY",21,CYAN,1920)
	_text(0,498,"SHARE   /   MAP",21,CYAN,1920)
	draw_line(Vector2(70,548),Vector2(1850,548),Color("245868"),2)
	_text(70,605,"02   /   KEYBOARD",28,CYAN)
	_text(1450,605,_layout,28,CYAN)
	draw_texture_rect_region(DEVICES,Rect2(490,555,940.5,360),Rect2(0,744,1254,480))
	var keys := PlayerInput.default_keys(_layout)
	var positions := {
		"quick_l":[153,814],"quick_u":[233,814],"quick_r":[312,814],"quick_d":[392,814],
		"start":[91,898],"tab_l":[191,898],"up":[270,898],"tab_r":[351,898],"reload":[430,898],
		"left":[212,979],"down":[292,979],"right":[373,979],"jump":[452,979],"attack":[689,979],
		"run":[120,1061],"aim_l":[251,1061],"aim_r":[331,1061],"special":[412,1061],"block":[491,1061],
		"map":[1005,979] if _layout == "AZERTY" else [729,1061],"aim":[84,1144],"evade":[578,1144]}
	var names := {}
	for action in keys:
		names[action] = PlayerInput.physical_label(keys[action])
		if positions.has(action):
			var p: Array = positions[action]
			var x: float = 490 + p[0]*0.75
			var y: float = 555 + (p[1]-744)*0.75
			var ink := GOLD if action in ["up","down","left","right"] else CYAN
			_text(x-54,y+9,names[action],19 if names[action].length()>1 else 28,ink,108)
	var left := [[names.up+names.left+names.down+names.right,"MOVE"],[names.run,"RUN"],[names.jump,"INTERACT"],[names.evade,"DODGE"],[names.block,"BLOCK"],["1–4","SHORTCUTS"]]
	var right := [[names.aim,"AIM"],[names.attack,"PUNCH / FIRE"],[names.special,"KICK"],[names.reload,"RELOAD"],[names.start,"INVENTORY"],[names.map,"MAP"]]
	for i in left.size():
		var y := 659+i*46
		_text(70,y,left[i][0],26,GOLD if i==0 else CYAN)
		_text(230,y,left[i][1])
		_text(1450,y,right[i][0],26,CYAN)
		_text(1600,y,right[i][1])
	_text(0,949,"LEFT MOUSE   PUNCH / FIRE       RIGHT MOUSE   AIM       %s / %s   TARGET       %s / %s   TABS       ESC   SETTINGS" % [names.aim_l,names.aim_r,names.tab_l,names.tab_r],23,CYAN,1920)
	draw_line(Vector2(70,974),Vector2(1850,974),Color("245868"),3)
	draw_line(Vector2(70,974),Vector2(70+1780*elapsed/WAIT,974),CYAN,3)
	_text(0,1028,"PRESS  X  /  ENTER  TO CONTINUE" if elapsed >= WAIT else "CONTINUE IN  %d" % ceili(WAIT-elapsed),32,GOLD,1920)
