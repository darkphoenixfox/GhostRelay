## The door sequence between rooms (D-053), as in the classic survival horror
## games: the room fades to black, the door she is going through stands in its
## frame on black, swings open toward or away from the camera on its hinges while the camera
## pushes through the doorway into the dark, and the next room fades in.
## The director's paintings: door_<id>.png and door_<id>_frame.png (or the
## older <room>_door_<n>.png), the same size, door and frame in register. The
## door's look (D-075) gives its "type" (swing, slide_up/down/left/right), an
## "offset" [x, y] placing it on the frame and, swinging, the "hinge" barrel's
## x, all in door pixels. Hinged right of its middle, it swings the other way.
##
## A filmed door (D-300, look type "video"): door_<id>.ogv plays full screen
## instead, with its own sound; the sequence lasts as long as the video (its look's
## "length"), so a door can be a cinematic on the way into a room.
##
## Driven by the sim's door clock (`show_door(t)`, t = ticks since the press),
## so it stays in step with the room change.
extends CanvasLayer

const HEIGHT := 2.3          # metres the painting's height stands for
const CAM_FROM := 5.4        # camera distance at the start of the push...
const CAM_TO := 4.2          # ...and at the end: the door stays small, black all round (director)
const FOV := 42.0
const VIDEO_IN := 18          # as RoomSim.VIDEO_IN: a filmed door starts once the room has faded out (D-300)
const OPEN_DEG := 100.0
# Timeline in ticks (RoomSim.DOOR_TICKS long; the room changes at DOOR_ENTER).
const IN := [18, 38]          # the door scene fades in over black
const SWING := [52, 140]      # the door swings open
const PUSH := [62, 196]       # the camera pushes in
const OUT := [166, 196]       # the scene fades back to black

var _vp: SubViewport
var _type := "swing"
var _hinge_sign := 1.0          # right hinge and pushing each reverse rotation
var _door_quad: MeshInstance3D
var _door_size := Vector2.ONE
var _cam: Camera3D
var _hinge: Node3D
var _door_mat: ShaderMaterial
const DOOR_SHADER := preload("res://game/view/shaders/door_quad.gdshader")
var _cover: ColorRect
var _view: TextureRect


func _refresh_graphics() -> void:
	if _vp != null:
		_vp.size = Settings.render_size(true)
		Settings.apply_aa(_vp)


func _init() -> void:
	Settings.graphics_changed.connect(_refresh_graphics)
	layer = 5
	_view = TextureRect.new()
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_view)
	_cover = ColorRect.new()
	_cover.color = Color.BLACK
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_cover)
	visible = false


var _video: VideoStreamPlayer
var _passage: Control

# D-493. The short take has a quieter motor. Slow it slightly on the
# longer room doors, leaving the lift's faster opening at recorded speed.
const SLIDE_DB := [-12.0, -2.0]
var _slide_take := 0

func sliding() -> bool:
	return _type.begins_with("slide_") or (_passage != null and _passage.kind == "split")

func sound_tick(t: int) -> void:
	if sliding():
		if t == SWING[0]:
			Audio.play("slide_%d" % _slide_take, SLIDE_DB[_slide_take], 1.0 if _slide_take == 0 else 0.8)
			_slide_take = (_slide_take + 1) % SLIDE_DB.size()
		return
	if not _passage:
		return
	if _passage.kind.begins_with("ladder"):
		if t in [54,76,96,116,136,158]:
			Audio.play_pool("step", -6, .78 if t%4 == 0 else .86)
	elif _passage.kind.begins_with("lift"):
		if t == 40:
			Audio.play("door_1", -10, .78)
		if t == 100:
			Audio.play_pool("beep", -9, 1.18)
		if t == 105:
			Audio.play("slide_1", SLIDE_DB[1])

func clear_passage() -> void:
	if _passage:
		_passage.hide()
		_passage.queue_free()
		_passage = null

func prepare_passage(door: Dictionary, images: Array = []) -> void:
	prepare([])
	_type = "passage"
	_view.hide()
	_passage = preload("res://game/view/passage.gd").new(door, images)
	add_child(_passage)
	move_child(_passage, _cover.get_index())



## Loads a filmed door (RoomData.door_video); false if there is none.
func prepare_video(path: String) -> bool:
	clear_passage()
	if path == "":
		return false
	var res = load(path)
	if not res is VideoStream:
		return false
	if _vp != null:
		_vp.queue_free()
		_vp = null
	if _video == null:
		_video = VideoStreamPlayer.new()
		_video.expand = true
		_video.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_video.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_video.bus = &"Sfx"
		add_child(_video)
		move_child(_video, _cover.get_index())
	_video.stream = res
	_video.visible = true
	_view.visible = false
	_type = "video"
	return true


## Loads the door (paths from RoomData.door_images); false if there is none.
func prepare(paths: Array, back := "") -> bool:
	clear_passage()
	_type = "swing"
	if _video != null:
		_video.stop()
		_video.visible = false
	_view.visible = true
	if _vp != null:
		_vp.queue_free()
		_vp = null
	if paths.is_empty():
		return false
	var door_tex: Texture2D = load(paths[0])
	var frame_tex: Texture2D = load(paths[1])
	_vp = SubViewport.new()
	# The source is a narrow 1240-line painting occupying part of the screen.
	_vp.size = Settings.render_size(true)
	_vp.own_world_3d = true
	Settings.apply_aa(_vp)   # the player's antialiasing (D-342)
	add_child(_vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	_cam = Camera3D.new()
	_cam.fov = FOV
	_vp.add_child(_cam)
	var size := Vector2(frame_tex.get_size()) / frame_tex.get_height() * HEIGHT
	# The frame, centred on x = 0 with its foot on y = 0.
	_vp.add_child(_quad(frame_tex, size, Vector3(0, size.y / 2.0, 0), null))
	# The door laid over the frame as painted (the two paintings in register),
	# shifted by the door's offset, just in front of the frame, turning about
	# its hinge barrel (D-055). Offset and hinge come from the door's JSON,
	# in the door painting's pixels.
	var px := size.y / frame_tex.get_height()          # metres per pixel
	var fit: Dictionary = paths[2] if paths.size() > 2 else {}
	var off: Array = fit.get("offset", [0, 0])
	var dscale: float = fit.get("scale", 1.0)   # the door's size over the frame (D-080)
	var dsize := Vector2(door_tex.get_size()) * px * dscale
	var hinge_px: float = fit.get("hinge", 0.0) * dscale   # in frame pixels from here on
	# The door canvas's top-left, in the frame's metres (frame top-left = (-size.x/2, size.y)).
	var top_left := Vector2(-size.x / 2.0 + off[0] * px, size.y - off[1] * px)
	_type = str(fit.get("type", "swing"))
	_hinge_sign = -1.0 if hinge_px > door_tex.get_width() * dscale / 2.0 else 1.0
	if fit.get("push", false):
		_hinge_sign *= -1.0
	# A swinging door sits just in front of the frame; a sliding one just
	# behind it, so it slides away behind the wall.
	_hinge = Node3D.new()
	_hinge.position = Vector3(top_left.x + hinge_px * px, 0, 0.01 if _type == "swing" else -0.01)
	_vp.add_child(_hinge)
	_door_mat = ShaderMaterial.new()
	_door_mat.shader = DOOR_SHADER
	_door_mat.set_shader_parameter("tex", door_tex)
	# The other side's painting on the back face, seen as it swings past edge-on (D-082).
	_door_mat.set_shader_parameter("has_back", back != "" and _type == "swing")
	if back != "" and _type == "swing":
		_door_mat.set_shader_parameter("back_tex", load(back))
	# Only a sliding door is clipped to the frame painting, to vanish behind the
	# wall; a swinging door opens out past the frame's edge (D-080 fix).
	if _type != "swing":
		_door_mat.set_shader_parameter("clip", Vector4(-size.x / 2.0, 0.0, size.x / 2.0, size.y))
	_door_size = dsize
	_door_quad = MeshInstance3D.new()
	var dq := QuadMesh.new()
	dq.size = dsize
	_door_quad.mesh = dq
	_door_quad.position = Vector3(dsize.x / 2.0 - hinge_px * px, top_left.y - dsize.y / 2.0, 0)
	_door_quad.material_override = _door_mat
	_door_rest = _door_quad.position
	_hinge.add_child(_door_quad)
	_view.texture = _vp.get_texture()
	_cam.position = Vector3(0, size.y * 0.5, CAM_FROM)
	_size = size
	return true


var _size := Vector2.ONE
var _door_rest := Vector3.ZERO


func _quad(tex: Texture2D, size: Vector2, at: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.position = at
	var m := mat if mat != null else StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = tex
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mi.material_override = m
	return mi


## Poses the sequence `t` ticks after the press (or hides it, t < 0).
func show_door(t: float, end := 200.0) -> void:
	if _passage:
		visible = t >= 0.0
		if visible:
			_passage.pose(t)
			_cover.color.a = 1.0 - _span(t, IN) + _span(t, OUT)
		return
	if _type == "video":
		visible = t >= 0.0
		if not visible:
			_video.stop()
			return
		# The whole video from when the room has faded out to black, a short fade each end (D-300).
		if not _video.is_playing() and t >= VIDEO_IN and t < VIDEO_IN + 6:
			_video.play()
		_cover.color.a = 1.0 - _span(t, [VIDEO_IN, VIDEO_IN + 8]) + _span(t, [end - 10, end])
		return
	visible = t >= 0.0 and _vp != null
	if not visible:
		if _vp != null:
			_view.texture = null
			_door_mat = null
			_vp.queue_free()
			_vp = null
		return
	var swing := _ease(_span(t, SWING))
	var lit := 1.0
	match _type:
		"slide_up", "slide_down", "slide_left", "slide_right":
			# Slides its own size along, behind the frame.
			var dir := {"slide_up": Vector3.UP, "slide_down": Vector3.DOWN, "slide_left": Vector3.LEFT, "slide_right": Vector3.RIGHT}[_type] as Vector3
			var run := _door_size.y if dir.y != 0.0 else _door_size.x
			_door_quad.position = _door_rest + dir * run * 1.02 * swing
		_:
			# Pull exposes the hinge barrels. From the other room the same leaf recedes.
			_hinge.rotation.y = -deg_to_rad(OPEN_DEG) * swing * _hinge_sign
			# Turning away from the light, the door darkens (its face goes edge-on).
			lit = lerpf(1.0, 0.35, swing)
	_door_mat.set_shader_parameter("lit", lit)
	var push := _ease(_span(t, PUSH))
	push = push * push * (3.0 - 2.0 * push) * 0.5 + push * 0.5   # slow start, steady push
	_cam.position.z = lerpf(CAM_FROM, CAM_TO, push)
	_cam.position.y = lerpf(_size.y * 0.5, _size.y * 0.45, push)
	_cover.color.a = 1.0 - _span(t, IN) + _span(t, OUT)


func _span(t: float, w: Array) -> float:
	return clampf((t - w[0]) / float(w[1] - w[0]), 0.0, 1.0)


## Slow out of rest, like a heavy door: an ease-in-out weighted to the start.
func _ease(u: float) -> float:
	return u * u * u * (u * (u * 6.0 - 15.0) + 10.0)
