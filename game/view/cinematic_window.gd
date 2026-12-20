## A cinematic (D-125, D-152): a picture or a video of the Library shown over
## the room by an event, while the room waits. Its entry says how:
##   kind     "scroll": a tall picture across the whole screen, panned from its
##            foot to its top over its seconds, then held until the interact
##            button (the glyph shows at its foot once it has stopped);
##            "still": a picture that stays for its seconds;
##            "video": an Ogg Theora video (.ogv);
##            "comic": a comic page whose panels come in one after another (D-227, comic_page.gd).
##   file     in assets/scenes
##   x, y, w  where a still or a video sits: its middle and its width, as shares
##            of the screen (0.5, 0.5, 1 = centred, as wide as the screen)
##   back     how dark the room behind it is, 0 to 1 (1: black)
##   loop     a video starts again when it ends; with a still, it stays until the button
##   skip     the interact button closes it
##   sound    a file in assets/sfx played as it opens
##   then     (scroll) a second picture: after the pan up the picture blurs
##            out, changes to this one, sharpens and pans back down (D-226)
##   blur     seconds each way of that blur (0.35); down: seconds of the pan down (1.5)
## A scrolling picture fills the screen's width (D-126): the director's
## pictures are 2160 x 3840, so at 1920 wide they are still sharper than the screen.
extends CanvasLayer

const ButtonHints = preload("res://game/view/button_hints.gd")
const DIR := "res://assets/scenes/"
const FADE := 0.25            # s it takes to come in and to go
const Library = preload("res://game/rooms/library.gd")
const ComicPage = preload("res://game/view/comic_page.gd")
const BLUR_LOD := 6.0         # the backbuffer mip level at full blur: heavy (D-226)
const BLUR_SHADER := """
shader_type canvas_item;
// The picture under it, blurred (D-226). The screen texture's mipmaps are
// Gaussian-filtered; a few taps around each pixel smooth their steps.
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform float lod = 0.0;
void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * exp2(lod) * 0.75;
	vec4 sum = textureLod(screen, SCREEN_UV, lod) * 4.0;
	sum += textureLod(screen, SCREEN_UV + vec2(px.x, 0.0), lod) * 2.0;
	sum += textureLod(screen, SCREEN_UV - vec2(px.x, 0.0), lod) * 2.0;
	sum += textureLod(screen, SCREEN_UV + vec2(0.0, px.y), lod) * 2.0;
	sum += textureLod(screen, SCREEN_UV - vec2(0.0, px.y), lod) * 2.0;
	sum += textureLod(screen, SCREEN_UV + px, lod);
	sum += textureLod(screen, SCREEN_UV - px, lod);
	sum += textureLod(screen, SCREEN_UV + vec2(px.x, -px.y), lod);
	sum += textureLod(screen, SCREEN_UV + vec2(-px.x, px.y), lod);
	COLOR = vec4(sum.rgb / 16.0, 1.0);
}
"""

var _root: Control
var _black: ColorRect
var _curtain: ColorRect
var _pic: TextureRect
var _video: VideoStreamPlayer
var _blur: ColorRect          # over the picture while it changes (D-226)
var _comic: ComicPage         # a comic page (D-227)
var _first: Texture2D         # the picture it opens on, and the one it changes to
var _then: Texture2D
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
	_comic = ComicPage.new()
	_comic.visible = false
	_root.add_child(_comic)
	_blur = ColorRect.new()
	_blur.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_blur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = BLUR_SHADER
	_blur.material = mat
	_blur.visible = false
	_root.add_child(_blur)
	_video = VideoStreamPlayer.new()
	_video.expand = true
	_video.visible = false
	_root.add_child(_video)
	var hints := ButtonHints.new()
	hints.setup([[["interact"], ""]], 1)
	_hint = hints
	_root.add_child(hints)
	_curtain = ColorRect.new()
	_curtain.color = Color(0, 0, 0, 0)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_curtain)
	visible = false


func open(def: Dictionary) -> void:
	_stop_sound()
	_def = def
	var path := DIR + str(def.get("file", ""))
	var video: bool = def.get("kind", "scroll") == "video"
	_pic.texture = null
	_first = null
	_then = null
	_blur.visible = false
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
			_first = res
	var then := DIR + str(def.get("then", ""))
	if str(def.get("then", "")) != "" and ResourceLoader.exists(then):
		_then = load(then)
	var comic: bool = def.get("kind", "") == "comic"
	_comic.visible = comic
	if comic:
		_comic.build(def)
	_pic.visible = not video and not comic
	_video.visible = video
	_black.color.a = 1.0 if def.get("kind", "scroll") == "scroll" else clampf(float(def.get("back", 1.0)), 0.0, 1.0)   # a comic page may leave the room showing through (D-327)
	if str(def.get("line", "")) == "":   # (with an opening line, the sound waits for it to close, D-327)
		start()
	_open = true
	visible = true


## Its sound plays: as it opens, or once its opening line is closed (D-327).
func start() -> void:
	var snd := "res://assets/sfx/" + str(_def.get("sound", ""))
	if str(_def.get("sound", "")) != "" and ResourceLoader.exists(snd):
		Audio.register_sfx("cine:" + snd, load(snd))
		Audio.play("cine:" + snd)


func _stop_sound() -> void:
	var sound := str(_def.get("sound", ""))
	if sound != "":
		Audio.stop("cine:res://assets/sfx/" + sound)


## Fully in at once, with no fade: a cinematic the game opens on must not
## let the room show through first (D-227).
func snap() -> void:
	_a = 1.0
	_root.modulate.a = 1.0


func close() -> void:
	_open = false
	_stop_sound()
	_video.stop()
	_comic.stop()


## Whether it hides the room entirely (so looks can change unseen).
func covers() -> bool:
	return _open and _a >= 1.0 and _black.color.a >= 1.0


## `t` of `total` ticks into it.
func show_at(t: int, total: int, dt: float, blackout: float = 0.0) -> void:
	if blackout > 0.0:
		visible = true
		_curtain.color.a = smoothstep(0.0, 0.8, blackout)
	else:
		if _curtain.color.a >= 1.0 and _open:
			snap()
		_curtain.color.a = move_toward(_curtain.color.a, 0.0, dt / FADE)
	_a = move_toward(_a, 1.0 if _open else 0.0, dt / FADE)
	_root.modulate.a = _a
	if not _open and _a <= 0.0 and _curtain.color.a <= 0.0:
		visible = false
	var screen := get_viewport().get_visible_rect().size   # (wider or taller than 1920 x 1080 on other shapes)
	var kind: String = _def.get("kind", "scroll")
	_hint.position = Vector2(screen.x - 96.0, screen.y - 96.0)
	if kind == "comic":
		_hint.modulate.a = 1.0 if _def.get("skip", true) and t >= 0 else 0.0   # X skips it (its opening line has its own, D-327)
		_blur.visible = false
		_comic.show_at(t, screen, dt)
		return
	if kind == "scroll":
		_hint.modulate.a = 1.0 if t >= total else 0.0
		if _pic.texture == null:
			return
		var p: Array = Library.cine_phases(_def)
		var pan: int = p[0]
		var blur: int = p[1]
		var k := clampf(float(t) / maxf(pan, 1), 0.0, 1.0)
		k = k * k * (3.0 - 2.0 * k)   # eased at both ends
		var amount := 0.0
		var second := false
		if blur > 0 and _then != null and t > pan:   # then blurs out, changes picture, sharpens and pans down (D-226)
			var b := float(t - pan) / blur
			second = b >= 1.0
			if b < 2.0:
				amount = b * b if b < 1.0 else (2.0 - b) * (2.0 - b)   # quick to build at the change, quick to clear after
			var d := clampf(float(t - pan - 2 * blur) / maxf(p[2], 1), 0.0, 1.0)
			k = 1.0 - d * d * (3.0 - 2.0 * d)
		_pic.texture = _then if second else _first
		_blur.visible = amount > 0.001
		(_blur.material as ShaderMaterial).set_shader_parameter("lod", BLUR_LOD * amount)
		_pic.size = Vector2(screen.x, screen.x * _pic.texture.get_height() / _pic.texture.get_width())
		var travel := maxf(_pic.size.y - screen.y, 0.0)
		_pic.position = Vector2(0.0, -travel * (1.0 - k))
		return
	_blur.visible = false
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
