extends Control
## Artwork in the reading window. Quoted passages come from the localized
## event text, so the transcription and the evidence change together.
const TYPE := preload("res://assets/fonts/oxanium.ttf")
const INK := Color("23323a")
const PAPER := Color("e1d6b8")
const RED := Color("a63025")
const CYAN := Color("63efe9")
var style := ""
var copy := ""
var photo: Texture2D


func present(kind: String, text: String) -> void:
	style = kind
	photo = null
	var path := "res://assets/scenes/%s.png" % kind
	if kind.is_valid_identifier() and ResourceLoader.exists(path):
		photo = load(path) as Texture2D
	var parts := text.split("_")
	var lines := PackedStringArray()
	for i in range(1, parts.size(), 2):
		lines.append(parts[i].strip_edges().trim_prefix('"').trim_suffix('"'))
	copy = "\n\n".join(lines) if not lines.is_empty() else text
	show()
	queue_redraw()


func _lettering(rect: Rect2, ink: Color, px: int) -> void:
	while px > 13 and TYPE.get_multiline_string_size(copy, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x, px).y > rect.size.y:
		px -= 1
	draw_multiline_string(TYPE, rect.position + Vector2(0,px), copy, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x, px, -1, ink)


func _draw() -> void:
	var scale_factor := minf(size.x / 800.0, size.y / 720.0)
	var tilt := -.065 if style != "screen" else .019
	draw_set_transform(size * .5 + Vector2(36,0)*scale_factor, tilt, Vector2.ONE*scale_factor)
	var sheet := Rect2(-238,-289,476,578)
	if photo:
		sheet = Rect2(-266,-287,532,574)
	elif style in ["sticky","card"]:
		sheet = Rect2(-231,-217,462,434)
	elif style in ["screen","plaque"]:
		sheet = Rect2(-302,-213,604,426)
	for i in range(6):
		draw_rect(Rect2(sheet.position+Vector2(9,17),sheet.size).grow(i*4), Color(0,.01,.03,.095))
	if photo:
		draw_rect(sheet,PAPER)
		draw_texture_rect(photo,Rect2(-249,-270,498,498),false)
		draw_rect(Rect2(-88,-302,176,35),Color(.8,.71,.47,.59))
		return
	if style == "screen":
		draw_rect(sheet,Color("111b24"))
		draw_rect(sheet.grow(-6),Color("455762"),false,3)
		draw_rect(sheet.grow(-24),Color("041c22"))
		draw_string(TYPE,Vector2(-244,-132),"SYS    /    LOG",HORIZONTAL_ALIGNMENT_LEFT,-1,22,CYAN)
		for i in 6:
			draw_rect(Rect2(164+i*14,-151,8,16),CYAN)
		draw_line(Vector2(-244,-113),Vector2(244,-113),CYAN,2)
		_lettering(Rect2(-244,-92,488,248),Color("adfff1"),27)
		for i in range(-186,188,4):
			draw_line(Vector2(-276,i),Vector2(276,i),Color(0,0,0,.13))
		return
	if style == "plaque":
		draw_rect(sheet,Color("997848"))
		draw_rect(sheet.grow(-14),INK,false,4)
		for x in [-270,270]:
			for y in [-178,178]:
				draw_circle(Vector2(x,y),8,INK)
		_lettering(sheet.grow(-60),INK,29)
		return
	if style == "clipboard":
		draw_rect(sheet.grow(21),Color("403733"))
		draw_rect(sheet.grow(14),Color("78533c"))
	draw_rect(sheet,Color("efd37b") if style == "sticky" else PAPER)
	var rng := RandomNumberGenerator.new()
	rng.seed = 528
	for i in 1400:
		var dot := sheet.position + Vector2(rng.randf(),rng.randf())*sheet.size
		draw_line(dot,dot+Vector2(rng.randf_range(1,7),0),Color(.28,.11,.04,.063))
	var area := sheet.grow(-43)
	if style == "sticky":
		draw_rect(Rect2(-231,-217,462,61),Color(.58,.34,.06,.12))
		draw_rect(Rect2(-98,-234,196,45),Color(.66,.56,.4,.66))
		_lettering(Rect2(-185,-133,370,288),INK,33)
		draw_colored_polygon(PackedVector2Array([Vector2(184,217),Vector2(184,170),Vector2(231,170)]),Color("fff0b0"))
		return
	if style == "card":
		for i in 24:
			draw_circle(Vector2(-209+i*18,-159+sin(i*.28)*21),6,[RED,INK,Color("168778")][i%3])
		_lettering(Rect2(-182,-100,364,266),RED,29)
		return
	if style == "clipboard":
		draw_rect(Rect2(-102,-317,204,62),INK)
		draw_rect(Rect2(-99,-311,198,45),Color("98a2a3"))
	else:
		draw_rect(Rect2(-83,-305,166,43),Color(.7,.57,.34,.61))
	draw_line(Vector2(-198,-211),Vector2(198,-211),RED,3)
	for i in 15:
		draw_line(Vector2(-198,-174+i*29),Vector2(198,-174+i*29),Color(.1,.23,.31,.16),1.5)
	if style == "map":
		for i in 3:
			var y := -173 + i*82
			draw_string(TYPE, Vector2(-188,y+33), "B%d" % (i+2), HORIZONTAL_ALIGNMENT_LEFT, -1, 25, INK)
			for j in 5:
				var x := -136+j*53
				draw_rect(Rect2(x,y,48,42 if (j+i)%2 else 56), Color("497781"),false,3)
			draw_line(Vector2(-112,y+23),Vector2(159,y+23),RED,4)
		draw_line(Vector2(159,-190),Vector2(159,15),RED,7)
		draw_line(Vector2(132,-144),Vector2(188,-86),INK,6)
		draw_line(Vector2(132,-86),Vector2(188,-144),INK,6)
		_lettering(Rect2(-192,94,384,146),RED,23)
	elif style == "diagram":
		for i in 3:
			var x := -144+i*144
			draw_line(Vector2(x,-152),Vector2(x,-42),INK,5)
			draw_rect(Rect2(x-33,-105,66,40),Color("518585"))
			draw_circle(Vector2(x,-153),14,RED)
		draw_line(Vector2(-144,-42),Vector2(144,-42),INK,5)
		_lettering(Rect2(-192,-14,384,252),RED,25)
	else:
		for i in 22:
			draw_rect(Rect2(-195+i*6,-245,2+i%3,19),INK)
		_lettering(Rect2(area.position.x,-195,area.size.x,411),INK,26)
