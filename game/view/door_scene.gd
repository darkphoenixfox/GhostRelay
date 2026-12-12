## The door sequence between rooms (D-053), as in the classic survival horror
## games: the room fades to black, the door she is going through stands in its
## frame on black, swings open toward the camera on its hinges while the camera
## pushes through the doorway into the dark, and the next room fades in.
## The director's paintings: <room>_door_<n>.png and <room>_door_<n>_frame.png,
## the same size, door and frame in register. The hinges are on the left.
##
## Driven by the sim's door clock (`show_door(t)`, t = ticks since the press),
## so it stays in step with the room change.
extends CanvasLayer

const HEIGHT := 2.3          # metres the painting's height stands for
const CAM_FROM := 5.4        # camera distance at the start of the push...
const CAM_TO := 4.2          # ...and at the end: the door stays small, black all round (director)
const OVERLAP := 0.015       # share of the opening the door overlaps the frame by on each side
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
	# The door laid over the frame's opening (its painted part fitted to the
	# opening, a little over its edges), in front of the frame, turning about
	# its left edge: the opening's left side.
	var fimg := frame_tex.get_image()
	if fimg.is_compressed():
		fimg.decompress()
	var hole := _opening(fimg)                      # pixels, in the frame painting
	var px := size.y / fimg.get_height()            # metres per pixel
	var grow := hole.size.x * OVERLAP
	hole = hole.grow(grow)
	var dimg := door_tex.get_image()
	if dimg.is_compressed():
		dimg.decompress()
	# Its body (not the hinge plates or handle sticking out of it) fills the
	# opening; whatever sticks out overlaps the frame.
	var body := _body(dimg)
	var k := Vector2(hole.size) / Vector2(body.size)   # door pixels -> frame pixels
	var whole := Vector2(dimg.get_size()) * k * px
	var body_at := Vector2(body.position) * k * px      # the body's top-left in the scaled door
	var left := -size.x / 2.0 + hole.position.x * px    # the hinge: the opening's left side
	var bottom := size.y - hole.end.y * px
	_hinge = Node3D.new()
	_hinge.position = Vector3(left, bottom, 0.01)
	_vp.add_child(_hinge)
	_door_mat = StandardMaterial3D.new()
	var body_h: float = body.size.y * k.y * px
	# The whole door painting, placed so its body's bottom-left sits on the hinge.
	var centre := Vector3(whole.x / 2.0 - body_at.x, body_h - (whole.y / 2.0 - body_at.y), 0)
	_hinge.add_child(_quad(door_tex, whole, centre, _door_mat))
	_view.texture = _vp.get_texture()
	_cam.position = Vector3(0, size.y * 0.5, CAM_FROM)
	_size = size
	return true


var _size := Vector2.ONE


## The frame's see-through opening: the clear run left, right, up and down
## from the painting's centre.
func _opening(img: Image) -> Rect2i:
	var cx := img.get_width() / 2
	var cy := img.get_height() / 2
	var l := cx
	while l > 0 and img.get_pixel(l - 1, cy).a < 0.5:
		l -= 1
	var r := cx
	while r < img.get_width() - 1 and img.get_pixel(r + 1, cy).a < 0.5:
		r += 1
	var t := cy
	while t > 0 and img.get_pixel(cx, t - 1).a < 0.5:
		t -= 1
	var b := cy
	while b < img.get_height() - 1 and img.get_pixel(cx, b + 1).a < 0.5:
		b += 1
	return Rect2i(l, t, r - l + 1, b - t + 1)


## The door's body: the columns its paint mostly fills (leaving out hinge
## plates and a handle that stick out of it), the painting's full height.
func _body(img: Image) -> Rect2i:
	var used := img.get_used_rect()
	var cols: Array[int] = []
	for x in range(used.position.x, used.end.x):
		var n := 0
		for y in range(used.position.y, used.end.y, 4):
			if img.get_pixel(x, y).a > 0.5:
				n += 1
		if n * 4 >= used.size.y * 0.85:
			cols.append(x)
	if cols.is_empty():
		return used
	# Height: the whole painting (chamfered corners would make the body look short).
	return Rect2i(cols[0], used.position.y, cols[-1] - cols[0] + 1, used.size.y)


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
