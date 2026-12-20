## A registered front view of the same steel and threshold atlas as the room.
## All motion follows the simulation clock, including the floor indicator.
extends Control

const SHEET := preload("res://assets/scenes/threshold.png")
const FONT := preload("res://assets/fonts/oxanium.ttf")
const INK := Color("0c151c")
const LIGHT := Color("76f2ff")
const STEEL := Color("647580")
var kind: String
var show_bolt: bool
var caption: String
var ticks := 0.0
var tint := Color.WHITE

func _init(door: Dictionary) -> void:
	kind = door.passage
	show_bolt = preload("res://game/view/door_bolt.gd").fits(door)
	caption = door.get("sign","")
	tint = Color("c9b8ff") if door.get("violet",false) else Color("b0d7e3")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func pose(t: float) -> void:
	ticks = t
	queue_redraw()

func _steel(rect: Rect2, tone: Color) -> void:
	draw_texture_rect_region(SHEET,rect,Rect2(18,657,531,239),tone)
	draw_line(rect.position,Vector2(rect.end.x,rect.position.y),STEEL,2)

func _tile(dst: Rect2, uv: Rect2) -> void:
	draw_texture_rect_region(SHEET,dst,Rect2(627+uv.position.x,uv.position.y,uv.size.x,uv.size.y),tint)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color.BLACK)
	var push := smoothstep(56,196,ticks)
	var zoom := size.y / 1080.0 * (1.0 + .35*push)
	draw_set_transform(size*.5,0,Vector2.ONE*zoom)
	if kind.begins_with("ladder"):
		_ladder()
		return
	var lift := kind.begins_with("lift")
	var travel := smoothstep(40,103,ticks) if lift else 0.0
	var opened := smoothstep(105 if lift else 52,166 if lift else 140,ticks)
	# Reveal the opening by clipping each sliding leaf to its jamb.
	var w := 186.0 if lift else 151.0
	var rem := 1.0-opened
	if lift:
		_steel(Rect2(-w-36,-393,2*w+72,74),Color.WHITE)
		draw_rect(Rect2(-91,-381,182,48),INK)
		var up := kind=="lift_up"
		for j in 5:
			var lit := j <= roundi(travel*4)
			var cy := -357.0 + (j-2)*7.0*(-1 if up else 1)
			draw_line(Vector2(-12,cy),Vector2(12,cy),LIGHT if lit else STEEL,4)
		for a in [-1,1]:
			draw_line(Vector2(54*a-10,-357),Vector2(54*a,-367 if up else -347),LIGHT,4)
			draw_line(Vector2(54*a+10,-357),Vector2(54*a,-367 if up else -347),LIGHT,4)
	if rem>.001:
		for side in [-1,1]:
			var x := -w if side<0 else w*opened
			if lift:
				_steel(Rect2(x,-286,w*rem,586),Color("8da5a9"))
				var edge: float = (w*opened+3)*side
				draw_line(Vector2(edge,-286),Vector2(edge,300),INK,6)
				for j in 3:
					draw_rect(Rect2(x,171+j*13,w*rem,6),Color("c29135"))
			else:
				var u := 313.5-245*rem if side<0 else 313.5
				_tile(Rect2(x,-286,w*rem,586),Rect2(u,62,245*rem,534))
			if show_bolt:
				var width := minf(w*rem,107)
				var bx := x+w*rem-width if side<0 else x
				draw_rect(Rect2(bx,6,width,44),INK)
				_steel(Rect2(bx,16,width,20),Color.WHITE)
				if side<0 and width>60:
					draw_rect(Rect2(bx+8,11,15,32),Color.ORANGE)
			if not caption.is_empty() and not lift and opened<.42:
				var half := floori(caption.length()*.5)
				var part := caption.left(half) if side<0 else caption.substr(half)
				draw_string(FONT,Vector2(w*opened*side-(FONT.get_string_size(part,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x if side<0 else 0),-8),part,HORIZONTAL_ALIGNMENT_LEFT,-1,22,Color(INK,1.0-smoothstep(.15,.42,opened)))
	_tile(Rect2(-w-38,-350,2*w+76,64),Rect2(1,1,625,61))
	_tile(Rect2(-w-38,-286,38,586),Rect2(1,62,67,534))
	_tile(Rect2(w,-286,38,586),Rect2(559,62,67,534))
	_tile(Rect2(-w-38,300,2*w+76,39),Rect2(1,596,625,30))
	draw_rect(Rect2(-53,-328,106,13),Color("81ffbd") if ticks>50 else LIGHT)

func _ladder() -> void:
	var dir := 1 if kind=="ladder_up" else -1
	for side in [-1,1]:
		var start := Vector2((126-410*.111*dir)*side,-410)
		var end := Vector2((126+410*.111*dir)*side,410)
		draw_line(start,end,INK,26)
		draw_line(start,end,Color("66777b"),18)
		draw_line(start+Vector2(7,0),end+Vector2(7,0),Color("bec7bd"),3)
	var phase := smoothstep(33,183,ticks)*6.0
	# Perspective foreshortening toward the far end of the shaft.
	for i in range(-13,14):
		var y := (i+phase*dir)*86
		if absf(y)>410: continue
		var span := 126.0 + dir*y*.111
		var fade := 1.0-smoothstep(245,410,absf(y))
		for side in [-1,1]:
			var x: float = span*side
			_steel(Rect2(x-14,y-14,28,28),Color(tint,fade))
			draw_rect(Rect2(x-9,y-9,18,19),Color(Color.ORANGE,fade))
		_steel(Rect2(-span,y-7,span*2,16),Color(Color.WHITE,fade))
		for j in range(-5,6):
			draw_line(Vector2(j*14,y-6),Vector2(j*14,y+7),Color(INK,fade),3)
