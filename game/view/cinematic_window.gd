## A cinematic (D-125, D-152): a picture or a video of the Library shown over
## the room by an event, while the room waits. Its entry says how:
##   kind     "scroll": a tall picture across the whole screen, panned from its
##            foot to its top over its seconds, then held until the interact
##            button (the glyph shows at its foot once it has stopped);
##            "still": a picture that stays for its seconds;
##            "video": an Ogg Theora video (.ogv).
##   file     in assets/scenes
##   x, y, w  where a still or a video sits: its middle and its width, as shares
##            of the screen (0.5, 0.5, 1 = centred, as wide as the screen)
##   back     how dark the room behind it is, 0 to 1 (1: black)
##   loop     a video starts again when it ends; with a still, it stays until the button
##   skip     the interact button closes it
##   sound    a file in assets/sfx played as it opens
## A scrolling picture fills the screen's width (D-126): the director's
## pictures are 2160 x 3840, so at 1920 wide they are still sharper than the screen.
extends CanvasLayer

const ButtonHints = preload("res://game/view/button_hints.gd")
const DIR := "res://assets/scenes/"
const FADE := 0.25            # s it takes to come in and to go

var _root: Control
var _black: ColorRect
var _pic: TextureRect
var _video: VideoStreamPlayer
var _hint: Control
var _def := {}
var _open := false
var _a := 0.0


func _ready() -> void:
	layer = 20
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.modulate.a = 0.0
	add_child(_root)
	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_black)
	_pic = TextureRect.new()
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_SCALE
	_root.add_child(_pic)
	_video = VideoStreamPlayer.new()
	_video.expand = true
	_video.visible = false
	_root.add_child(_video)
	var hints := ButtonHints.new()
	hints.setup([[["interact"], ""]], 1)
	_hint = hints
	_root.add_child(hints)
	visible = false


func open(def: Dictionary) -> void:
	_def = def
	var path := DIR + str(def.get("file", ""))
	var video: bool = def.get("kind", "scroll") == "video"
	_pic.texture = null
	_video.stop()
	_video.stream = null
	if ResourceLoader.exists(path):
		var res = load(path)
		if video and res is VideoStream:
			_video.stream = res
			_video.loop = def.get("loop", false)
			_video.play()
		elif not video and res is Texture2D:
			_pic.texture = res
	_pic.visible = not video
	_video.visible = video
	_black.color.a = 1.0 if def.get("kind", "scroll") == "scroll" else clampf(float(def.get("back", 1.0)), 0.0, 1.0)
	var snd := "res://assets/sfx/" + str(def.get("sound", ""))
	if str(def.get("sound", "")) != "" and ResourceLoader.exists(snd):
		Audio.register_sfx("cine:" + snd, load(snd))
		Audio.play("cine:" + snd)
	_open = true
	visible = true


func close() -> void:
	_open = false
	_video.stop()


## Whether it hides the room entirely (so looks can change unseen).
func covers() -> bool:
	return _open and _a >= 1.0 and _black.color.a >= 1.0


## `t` of `total` ticks into it.
func show_at(t: int, total: int, dt: float) -> void:
	_a = move_toward(_a, 1.0 if _open else 0.0, dt / FADE)
	_root.modulate.a = _a
	if not _open and _a <= 0.0:
		visible = false
	var screen := get_viewport().get_visible_rect().size   # (wider or taller than 1920 x 1080 on other shapes)
	var kind: String = _def.get("kind", "scroll")
	_hint.position = Vector2(screen.x - 96.0, screen.y - 96.0)
	if kind == "scroll":
		_hint.modulate.a = 1.0 if t >= total else 0.0
		if _pic.texture == null:
			return
		var k := clampf(float(t) / maxf(total, 1), 0.0, 1.0)
		k = k * k * (3.0 - 2.0 * k)   # eased at both ends
		_pic.size = Vector2(screen.x, screen.x * _pic.texture.get_height() / _pic.texture.get_width())
		var travel := maxf(_pic.size.y - screen.y, 0.0)
		_pic.position = Vector2(0.0, -travel * (1.0 - k))
		return
	_hint.modulate.a = 1.0 if _def.get("loop", false) and kind == "still" else 0.0
	# A still or a video: `w` of the screen wide, its middle at (x, y), in its own shape.
	var shape := 16.0 / 9.0
	if kind == "video" and _video.get_video_texture() != null and _video.get_video_texture().get_height() > 0:
		shape = float(_video.get_video_texture().get_width()) / _video.get_video_texture().get_height()
	elif _pic.texture != null:
		shape = float(_pic.texture.get_width()) / _pic.texture.get_height()
	var w := screen.x * clampf(float(_def.get("w", 1.0)), 0.05, 1.0)
	var h := w / shape
	if h > screen.y:   # never taller than the screen
		h = screen.y
		w = h * shape
	var at := Vector2(screen.x * float(_def.get("x", 0.5)), screen.y * float(_def.get("y", 0.5))) - Vector2(w, h) / 2.0
	for c in [_pic, _video]:
		(c as Control).size = Vector2(w, h)
		(c as Control).position = at
