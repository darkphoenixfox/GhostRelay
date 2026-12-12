## The door sequence between rooms (D-053), as in the classic survival horror
## games: the room fades to black, the door she is going through stands in its
## frame on black, swings open toward the camera on its hinges while the camera
## pushes through the doorway into the dark, and the next room fades in.
## The director's paintings: <room>_door_<n>.png and <room>_door_<n>_frame.png,
## the same size, door and frame in register. The hinges are on the left; the
## door's <room>_door_<n>.json gives its "hinge" (the barrel's x) and an
## "offset" [x, y] to line its hinge up with the frame's, in door pixels.
##
## Driven by the sim's door clock (`show_door(t)`, t = ticks since the press),
## so it stays in step with the room change.
extends CanvasLayer

const HEIGHT := 2.3          # metres the painting's height stands for
const CAM_FROM := 5.4        # camera distance at the start of the push...
const CAM_TO := 4.2          # ...and at the end: the door stays small, black all round (director)
const FOV := 42.0
const OPEN_DEG := 100.0
# Timeline in ticks (RoomSim.DOOR_TICKS long; the room changes at DOOR_ENTER).
const IN := [18, 38]          # the door scene fades in over black
const SWING := [52, 140]      # the door swings open
const PUSH := [62, 196]       # the camera pushes in
const OUT := [166, 196]       # the scene fades back to black

var _vp: SubViewport
var _cam: Camera3D
var _hinge: Node3D
var _door_mat: StandardMaterial3D
var _cover: ColorRect
var _view: TextureRect


func _init() -> void:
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


## Loads the door (paths from RoomData.door_images); false if there is none.
func prepare(paths: Array) -> bool:
	if _vp != null:
		_vp.queue_free()
		_vp = null
	if paths.is_empty():
		return false
	var door_tex: Texture2D = load(paths[0])
	var frame_tex: Texture2D = load(paths[1])
	_vp = SubViewport.new()
	_vp.size = Vector2i(1920, 1080)
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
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
	var dsize := Vector2(door_tex.get_size()) * px
	var hinge_px: float = fit.get("hinge", 0.0)
	# The door canvas's top-left, in the frame's metres (frame top-left = (-size.x/2, size.y)).
	var top_left := Vector2(-size.x / 2.0 + off[0] * px, size.y - off[1] * px)
	_hinge = Node3D.new()
	_hinge.position = Vector3(top_left.x + hinge_px * px, 0, 0.01)
	_vp.add_child(_hinge)
	_door_mat = StandardMaterial3D.new()
	_hinge.add_child(_quad(door_tex, dsize, Vector3(dsize.x / 2.0 - hinge_px * px, top_left.y - dsize.y / 2.0, 0), _door_mat))
	_view.texture = _vp.get_texture()
	_cam.position = Vector3(0, size.y * 0.5, CAM_FROM)
	_size = size
	return true


var _size := Vector2.ONE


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
func show_door(t: float) -> void:
	visible = t >= 0.0 and _vp != null
	if not visible:
		return
	var swing := _ease(_span(t, SWING))
	# Opens toward the camera: the free edge swings out to +z.
	_hinge.rotation.y = -deg_to_rad(OPEN_DEG) * swing
	# Turning away from the light, the door darkens (its face goes edge-on).
	var lit := lerpf(1.0, 0.35, swing)
	_door_mat.albedo_color = Color(lit, lit, lit)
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
