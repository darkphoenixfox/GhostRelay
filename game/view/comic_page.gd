## A comic page cinematic (D-227): its panels, each a video or a picture,
## come onto a dark page one after another. Each slides in from its side and
## settles from a tilt into place, and its video starts as it comes. A panel
## shows its whole picture, never cropped or zoomed: the videos carry their own
## camera moves (director). Everything follows `t` (ticks into it), so the sim
## decides the timing.
## A panel: {file, seconds, rect: [x, y, w, h] as shares of the screen: the
## box its picture fits in, in the picture's own shape, centred; tilt (degrees);
## from ("left", "right", "top" or "bottom")}.
## A still can instead be cut (D-229): "view": [x, y, width] is the point of the
## picture at the panel's middle and the share of the picture's width it shows,
## filling the panel's box; "view_to" is where that view has moved by the end
## of its seconds (a pan, a zoom or both). "page": true starts a new page: the
## page before fades out, then the panel comes.
## When a panel has played its seconds, its last frame turns to black-and-white
## comic ink over INK seconds (D-228), unless the page sets "ink": false. A video
## panel's "ink_still" (a picture in assets/scenes) is what turns to ink instead
## of its last frame (D-327): a frame from before the video's own ending. A
## panel's "ink_over" (a picture with transparency, the panel's size) comes in
## over it as it inks, itself never inked: words that must read whole (D-327).
## A panel's "at" (s from the start) times it to the video it was cut from
## (D-327): it comes then, whatever came before, and the cinematic's "sound"
## carries the whole soundtrack through it. A comic's "line" (a translation key)
## is said first over the dimmed room; X closes it and the page begins.
extends Control

const Library = preload("res://game/rooms/library.gd")
const DIR := "res://assets/scenes/"
const FRAME_SHADER := preload("res://game/view/shaders/comic_frame.gdshader")
const BORDER := 7.0                   # px of the panel's light border at 1080 high
const PAPER := Color(0.92, 0.9, 0.85)
const SHADOW := Color(0, 0, 0, 0.6)
const SPIN := 9.0                     # degrees of extra tilt it comes in with
const INK := 0.8                      # s the last frame takes to turn to ink (D-228)
const INK_SHADER := preload("res://game/view/shaders/comic_ink.gdshader")

var _def := {}
var _times: Array = []
var _panels: Array = []               # {shadow, frame, inner, media, video, started}
var _page_from: Array = []            # for each panel, the panel that began its page
var _pages := {}                      # first panel -> its page: a Control holding its sheet and panels


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func build(def: Dictionary) -> void:
	stop()
	for c in get_children():
		c.queue_free()
	_panels.clear()
	_pages.clear()
	_def = def
	_times = Library.comic_times(def)
	_page_from.clear()
	var first := 0
	for i in def.get("panels", []).size():
		if i > 0 and def.panels[i].get("page", false):
			first = i
		_page_from.append(first)
	var firsts: Array = []
	for f in _page_from:
		if not firsts.has(f):
			firsts.append(f)
	firsts.reverse()   # an earlier page on top of the later, so it turns over to show it
	for f in firsts:
		var page := Control.new()
		page.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.visible = false
		add_child(page)
		_pages[f] = page
	var i := -1
	for p in def.get("panels", []):
		i += 1
		var shadow := ColorRect.new()
		shadow.color = SHADOW
		var frame := ColorRect.new()
		frame.color = PAPER
		var edge := ShaderMaterial.new()
		edge.shader = FRAME_SHADER
		frame.material = edge
		var inner := ColorRect.new()
		inner.color = Color.BLACK
		inner.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
		frame.add_child(inner)
		var path := DIR + str(p.get("file", ""))
		var video := str(p.get("file", "")).ends_with(".ogv")
		var media: Control
		if video:
			var v := VideoStreamPlayer.new()
			v.expand = true
			if ResourceLoader.exists(path):
				v.stream = load(path)
			media = v
		else:
			var r := TextureRect.new()
			r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			r.stretch_mode = TextureRect.STRETCH_SCALE
			if ResourceLoader.exists(path):
				r.texture = load(path)
			media = r
		var mat := ShaderMaterial.new()
		mat.shader = INK_SHADER
		media.material = mat
		inner.add_child(media)
		for c in [shadow, frame]:
			(c as Control).visible = false
			(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
			var pg: Control = _pages[_page_from[i]]
			pg.add_child(c)
		_panels.append({"shadow": shadow, "frame": frame, "edge": edge, "inner": inner, "media": media, "video": video, "started": false})


func stop() -> void:
	for p in _panels:
		if p.video:
			(p.media as VideoStreamPlayer).stop()


## `t` ticks into it, on a screen this size.
func show_at(t: int, screen: Vector2, _dt: float) -> void:
	size = screen
	var unit := screen.y / 1080.0
	var slide := Library.COMIC_SLIDE * 60.0
	var defs: Array = _def.get("panels", [])
	_turn_pages(t, screen)
	for i in _panels.size():
		var p: Dictionary = _panels[i]
		var d: Dictionary = defs[i]
		var k := (t - int(_times[i])) / slide
		var on := k >= 0.0
		p.shadow.visible = on
		p.frame.visible = on
		if not on:
			continue
		if p.video and not p.started:
			p.started = true
			(p.media as VideoStreamPlayer).play()
		var b := BORDER * unit
		var r: Array = d.get("rect", [0.1, 0.1, 0.8, 0.8])
		var cut: bool = d.has("view") and not p.video   # a still cut to a moving view; a video is always whole
		var rect := Rect2(screen.x * r[0], screen.y * r[1], screen.x * r[2], screen.y * r[3]) if cut else _fit(p.media, r, screen, b)
		var e := _back_out(minf(k, 1.0))
		var away := _away(str(d.get("from", "right")), rect, screen)
		var at := rect.position + away * (1.0 - e)
		var tilt := float(d.get("tilt", 0.0)) + SPIN * (1.0 - e) * (-1.0 if str(d.get("from", "right")) in ["left", "top"] else 1.0)
		for c in [p.frame, p.shadow]:
			(c as Control).size = rect.size
			(c as Control).pivot_offset = rect.size / 2.0
			(c as Control).rotation_degrees = tilt
		p.frame.position = at
		p.shadow.position = at + Vector2(10, 14) * unit
		p.edge.set_shader_parameter("panel_size", rect.size)
		p.edge.set_shader_parameter("border", b)
		p.inner.position = Vector2(b, b)
		p.inner.size = rect.size - Vector2(b, b) * 2.0
		p.media.position = Vector2.ZERO
		p.media.size = p.inner.size
		if cut:
			var m := clampf((t - int(_times[i])) / maxf(float(d.get("seconds", 5.0)) * 60.0, 1.0), 0.0, 1.0)
			_view(p.media, d.view, d.get("view_to", d.view), m * m * (3.0 - 2.0 * m), p.inner.size)
		var ink := 0.0
		if _def.get("ink", true):   # its picture has played: the last frame turns to ink
			ink = clampf((t - int(_times[i]) - float(d.get("seconds", 5.0)) * 60.0) / (INK * 60.0), 0.0, 1.0)
		if ink > 0.0 and p.video and str(d.get("ink_still", "")) != "" and not p.has("stilled"):
			_still_for_ink(p, DIR + str(d.ink_still))
		if ink > 0.0 and not p.has("exposure"):   # once, from the frame it stops on
			p.exposure = _exposure(p.media)
			(p.media.material as ShaderMaterial).set_shader_parameter("exposure", p.exposure)
		var ink_weight := ink * ink * (3.0 - 2.0 * ink)
		p.edge.set_shader_parameter("ink", ink_weight)
		(p.media.material as ShaderMaterial).set_shader_parameter("ink", ink_weight)
		if ink > 0.0 and str(d.get("ink_over", "")) != "":
			if not p.has("over"):
				p.over = _overlay(p, DIR + str(d.ink_over))
			if p.over != null:
				(p.over as TextureRect).size = p.inner.size
				(p.over as TextureRect).modulate.a = ink


## A video panel's picture becomes its ink still (D-327): it stops, and the
## still takes its place, with its ink material.
func _still_for_ink(p: Dictionary, path: String) -> void:
	p.stilled = true
	if not ResourceLoader.exists(path):
		return
	var v := p.media as VideoStreamPlayer
	v.stop()
	var r := TextureRect.new()
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.texture = load(path)
	r.material = v.material
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.inner.add_child(r)
	v.visible = false
	p.media = r
	p.video = false


## The picture laid over a panel as it inks (D-327), or null.
func _overlay(p: Dictionary, path: String) -> TextureRect:
	if not ResourceLoader.exists(path):
		return null
	var r := TextureRect.new()
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.texture = load(path)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.inner.add_child(r)
	return r


## Each page shows from the start until the next page begins, then fades out
## over COMIC_FLIP seconds before that page's first panel comes.
func _turn_pages(t: int, _screen: Vector2) -> void:
	var firsts: Array = _pages.keys()
	firsts.sort()
	var out := Library.COMIC_FLIP * 60.0
	for k in firsts.size():
		var page: Control = _pages[firsts[k]]
		var f := 0.0   # how far it has faded
		if k + 1 < firsts.size():   # (a panel timed "at" its moment fades the page before as it comes, D-327)
			var by := float(_times[firsts[k + 1]]) + (out if (_def.panels[firsts[k + 1]] as Dictionary).has("at") else 0.0)
			f = clampf((t - (by - out)) / out, 0.0, 1.0)
		page.visible = f < 1.0
		page.modulate.a = 1.0 - f


## A cut still: its view `m` of the way from `a` to `b`, each [x, y, width]
## in shares of the picture, filling `box` and never showing past its edges.
func _view(media: Control, a: Array, b: Array, m: float, box: Vector2) -> void:
	var tex := (media as TextureRect).texture
	if tex == null:
		return
	var pic := Vector2(tex.get_width(), tex.get_height())
	var w := lerpf(float(a[2]), float(b[2]), m)
	var at := Vector2(lerpf(float(a[0]), float(b[0]), m), lerpf(float(a[1]), float(b[1]), m)) * pic
	var scale := maxf(box.x / (w * pic.x), box.y / pic.y)   # at least as tall as the box
	var shown := pic * scale
	var pos := box / 2.0 - at * scale
	pos.x = clampf(pos.x, box.x - shown.x, 0.0)
	pos.y = clampf(pos.y, box.y - shown.y, 0.0)
	media.size = shown
	media.position = pos


## Where a panel starts from: just off the screen on its side.
func _away(from: String, rect: Rect2, screen: Vector2) -> Vector2:
	match from:
		"left":
			return Vector2(-rect.end.x - 40.0, 0.0)
		"top":
			return Vector2(0.0, -rect.end.y - 40.0)
		"bottom":
			return Vector2(0.0, screen.y - rect.position.y + 40.0)
	return Vector2(screen.x - rect.position.x + 40.0, 0.0)


## The panel's frame: the largest the picture fits in its box, in the
## picture's own shape, centred in the box, with the border round it.
func _fit(media: Control, r: Array, screen: Vector2, border: float) -> Rect2:
	var box := Rect2(screen.x * r[0], screen.y * r[1], screen.x * r[2], screen.y * r[3])
	var shape := 0.0
	if media is VideoStreamPlayer:
		var tex := (media as VideoStreamPlayer).get_video_texture()
		if tex != null and tex.get_height() > 0:
			shape = float(tex.get_width()) / tex.get_height()
	elif media is TextureRect and (media as TextureRect).texture != null:
		var tex := (media as TextureRect).texture
		shape = float(tex.get_width()) / tex.get_height()
	media.visible = shape > 0.0
	if shape <= 0.0:
		return box
	var inner := box.size - Vector2(border, border) * 2.0
	var s := Vector2(inner.x, inner.x / shape)
	if s.y > inner.y:
		s = Vector2(inner.y * shape, inner.y)
	s += Vector2(border, border) * 2.0
	return Rect2(box.position + (box.size - s) / 2.0, s)


## How much to brighten the picture so its average sits at MID_GREY: dark
## shots ink as cleanly as bright ones (D-228).
const MID_GREY := 0.42
func _exposure(media: Control) -> float:
	var tex: Texture2D = (media as VideoStreamPlayer).get_video_texture() if media is VideoStreamPlayer else (media as TextureRect).texture
	if tex == null:
		return 1.0
	var img := tex.get_image()
	if img == null or img.is_empty():
		return 1.0
	if img.is_compressed():
		img.decompress()
	img.resize(24, 40, Image.INTERPOLATE_BILINEAR)
	var sum := 0.0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			sum += 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
	var mean := sum / (img.get_width() * img.get_height())
	return clampf(MID_GREY / maxf(mean, 0.05), 0.7, 3.0)


## Eases in with a little overshoot, as a panel slapped down onto the page.
func _back_out(k: float) -> float:
	var c := 1.2
	var u := k - 1.0
	return 1.0 + (c + 1.0) * u * u * u + c * u * u
