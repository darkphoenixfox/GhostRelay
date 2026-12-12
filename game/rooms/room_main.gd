## GHOST RELAY as a fixed-camera game (D-021): rooms seen from pre-rendered
## camera angles, the kunoichi walking through them in 3D. Steps the room rules
## at a fixed 60 a second and draws them: the 3D scene renders into a 16:9
## SubViewport the size of the backgrounds, shown letterboxed in the window.
## Each camera's background is a full-screen quad that writes the room's depth
## (backdrop.gdshader), so she goes behind the furniture in the picture.
extends Node

const RoomSim = preload("res://game/rooms/room_sim.gd")
const RoomData = preload("res://game/rooms/room_data.gd")
const ActorView = preload("res://game/view/actor_view.gd")
const Dev = preload("res://core/dev.gd")
const Buttons = preload("res://game/sim/buttons.gd")
const BACKDROP = preload("res://game/view/shaders/backdrop.gdshader")
const CATCHER = preload("res://game/view/shaders/shadow_catcher.gdshader")
const FIGHTER_LAYER := 2
const CATCHER_LAYER := 8       # the shadow catcher: lit only by the key light (D-033)
const PLAYER_BODY := "kunoichi"
const ROOM_LIGHT := 0.35       # the rooms' coloured lights, toned down under the studio rig (D-023)

var sim: RefCounted
var _vp: SubViewport
var _world: Node3D
var _cam: Camera3D
var _backdrop: ShaderMaterial
var _lights: Node3D
var _actor: Node3D
var _fade: ColorRect
var _acc := 0.0
var _shown := ""             # room:camera on screen now
var _input_label: Label      # --gr-input: what the game reads from the pad and keys
var _catcher: Node3D         # the room as invisible boxes that take character shadows
var _key: DirectionalLight3D # the camera's key light, aimed from its place at the character
var _key_pos := Vector3.ZERO


func _ready() -> void:
	_build_view()
	var dev := Dev.new()
	dev.world_viewport = _vp
	add_child(dev)
	sim = RoomSim.new(Config.value("gr-room", "hall"), Config.value("gr-spawn", "start"))


func _build_view() -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1920, 1080)
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_world = Node3D.new()
	_vp.add_child(_world)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	# Neutral studio light for the characters (D-023): a soft grey sky they
	# reflect and are lit by, so glossy armour shows its shape instead of black.
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	psm.sky_top_color = Color(0.42, 0.42, 0.44)
	psm.sky_horizon_color = Color(0.3, 0.3, 0.31)
	psm.ground_horizon_color = Color(0.22, 0.22, 0.23)
	psm.ground_bottom_color = Color(0.08, 0.08, 0.09)
	psm.sun_angle_max = 0.0
	sky.sky_material = psm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.7
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR   # the backgrounds are finished pictures
	we.environment = env
	_world.add_child(we)
	_cam = Camera3D.new()
	_cam.keep_aspect = Camera3D.KEEP_HEIGHT
	_cam.near = 0.05
	_cam.far = 200.0
	_world.add_child(_cam)
	var quad := MeshInstance3D.new()
	quad.mesh = QuadMesh.new()
	quad.custom_aabb = AABB(Vector3(-1e4, -1e4, -1e4), Vector3(2e4, 2e4, 2e4))   # never culled
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_backdrop = ShaderMaterial.new()
	_backdrop.shader = BACKDROP
	quad.material_override = _backdrop
	_cam.add_child(quad)
	# A three-light studio rig that turns with each camera: key from above
	# left, a soft fill from the right, a rim from behind for the silhouette.
	_studio_light(Vector3(-35, -30, 0), 1.3)
	_studio_light(Vector3(-15, 40, 0), 0.45)
	_studio_light(Vector3(-25, 165, 0), 0.9)
	_lights = Node3D.new()
	_world.add_child(_lights)
	_catcher = Node3D.new()
	_world.add_child(_catcher)
	# Shadows (D-033): a directional light that only casts the characters'
	# shadows onto the catcher. Re-aimed every frame from the key light's place
	# to the character, so it falls like the room's own light.
	_key = DirectionalLight3D.new()
	_key.shadow_enabled = true
	# Casters must be lit by a light to cast its shadow: it lights the fighters
	# too, at an energy too small to see (the catcher ignores energy).
	_key.light_cull_mask = CATCHER_LAYER | FIGHTER_LAYER
	_key.light_energy = 0.01
	_key.shadow_caster_mask = FIGHTER_LAYER
	_key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_key.directional_shadow_max_distance = 25.0
	_key.shadow_blur = 1.0              # soft edges (filtered, not the noisy angular size)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	_key.shadow_bias = 0.03
	_world.add_child(_key)
	_actor = ActorView.new()
	_world.add_child(_actor)
	_actor.setup(PLAYER_BODY)
	var layer := CanvasLayer.new()
	add_child(layer)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(black)
	var screen := TextureRect.new()
	screen.texture = _vp.get_texture()
	screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(screen)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fade)
	if Config.flag("gr-input"):
		_input_label = Label.new()
		_input_label.position = Vector2(20, 20)
		_input_label.add_theme_font_size_override("font_size", 24)
		layer.add_child(_input_label)


func _studio_light(rot_deg: Vector3, energy: float) -> void:
	var l := DirectionalLight3D.new()
	l.rotation_degrees = rot_deg
	l.light_energy = energy
	l.light_color = Color(1.0, 0.98, 0.95)
	l.light_cull_mask = FIGHTER_LAYER
	_cam.add_child(l)


func _process(delta: float) -> void:
	if PlayerInput.back_pressed():
		get_tree().quit()
		return
	_acc += minf(delta, 0.1)
	while _acc >= RoomSim.DT:
		_acc -= RoomSim.DT
		sim.step([PlayerInput.mask(0)])
	_draw()


func _draw() -> void:
	var key := "%s:%d" % [sim.room_id, sim.cam]
	if key != _shown:
		_show_camera()
		_shown = key
	_actor.show_sim(sim)
	var target := Vector3(sim.x, 1.0, sim.z)
	if _key_pos.distance_to(target) > 0.01:
		_key.look_at_from_position(_key_pos, target)
	var a := 0.0
	if sim.door_t > 0:
		var half := RoomSim.DOOR_TICKS / 2.0
		a = 1.0 - absf(sim.door_t - half) / half
	_fade.color.a = a
	if _input_label != null:
		var held := []
		var m: int = PlayerInput.mask(0)
		for n in Buttons.NAMES:
			if m & Buttons.NAMES[n]:
				held.append(n)
		var pads := []
		for d in Input.get_connected_joypads():
			var down := []
			for b in 16:
				if Input.is_joy_button_pressed(d, b):
					down.append(b)
			pads.append("%s buttons %s" % [Input.get_joy_name(d), down])
		_input_label.text = "held %s  running %s  %s\n%s" % [held, sim.running, "run" if sim.running else ("walk" if sim.moving else "idle"), "\n".join(pads)]


## Cuts to the sim's camera: its position, lens, background and depth.
func _show_camera() -> void:
	var room: Dictionary = sim.room
	var c: Dictionary = room.cameras[sim.cam]
	_cam.fov = c.fov
	_cam.position = Vector3(c.pos[0], c.pos[1], c.pos[2])
	_cam.look_at(Vector3(c.look[0], c.look[1], c.look[2]))
	_backdrop.set_shader_parameter("backdrop", load(RoomData.image(sim.room_id, c.id, false)))
	_backdrop.set_shader_parameter("depth_map", load(RoomData.image(sim.room_id, c.id, true)))
	_backdrop.set_shader_parameter("depth_far", room.get("depth_far", 64.0))
	var kl = c.get("light")
	_key_pos = Vector3(kl[0], kl[1], kl[2]) if kl != null else _cam.position + Vector3(0, 1, 0)
	if not _shown.begins_with(sim.room_id + ":"):
		for l in _lights.get_children():
			l.queue_free()
		for li in room.lights:
			var o := OmniLight3D.new()
			o.position = Vector3(li.pos[0], li.pos[1], li.pos[2])
			o.light_color = Color(li.color[0], li.color[1], li.color[2])
			o.light_energy = li.energy * ROOM_LIGHT   # a hint of the room's colour
			o.omni_range = li.range
			o.light_cull_mask = FIGHTER_LAYER
			_lights.add_child(o)
		_build_catcher(room)


## The room as boxes for the shadows (D-033): floor, a face up each wall,
## every prop. They draw nothing themselves; see shadow_catcher.gdshader.
func _build_catcher(room: Dictionary) -> void:
	for n in _catcher.get_children():
		n.queue_free()
	var mat := ShaderMaterial.new()
	mat.shader = CATCHER
	var floor_pts := PackedVector2Array()
	for p in room.floor:
		floor_pts.append(Vector2(p[0], p[1]))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var tris := Geometry2D.triangulate_polygon(floor_pts)
	var ccw := _area(floor_pts) > 0.0
	for i in range(0, tris.size(), 3):
		var idx := [tris[i], tris[i + 1], tris[i + 2]]
		if ccw:   # wind so the face looks up
			idx.reverse()
		for k in idx:
			st.add_vertex(Vector3(floor_pts[k].x, 0.0, floor_pts[k].y))
	# Walls: a face along each edge, facing into the room.
	var h: float = room.get("wall_h", 3.2)
	for i in floor_pts.size():
		var a := floor_pts[i]
		var b := floor_pts[(i + 1) % floor_pts.size()]
		var e := (b - a).normalized()
		var n2 := Vector2(-e.y, e.x) if ccw else Vector2(e.y, -e.x)   # inward
		st.set_normal(Vector3(n2.x, 0.0, n2.y))
		var q := [Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, h, b.y), Vector3(a.x, h, a.y)]
		var order := [0, 1, 2, 0, 2, 3]
		if Vector3(e.x, 0, e.y).cross(Vector3.UP).dot(Vector3(n2.x, 0, n2.y)) > 0.0:
			order = [0, 2, 1, 0, 3, 2]
		for k in order:
			st.add_vertex(q[k])
	_catcher_mesh(st.commit(), mat, Vector3.ZERO)
	for pr in room.get("props", []):
		var bm := BoxMesh.new()
		bm.size = Vector3(pr.size[0], pr.size[1], pr.size[2])
		_catcher_mesh(bm, mat, Vector3(pr.pos[0], pr.pos[1] + pr.size[1] / 2.0, pr.pos[2]))


func _catcher_mesh(mesh: Mesh, mat: Material, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.layers = CATCHER_LAYER
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_catcher.add_child(mi)


static func _area(pts: PackedVector2Array) -> float:
	var s := 0.0
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		s += a.x * b.y - b.x * a.y
	return s / 2.0
