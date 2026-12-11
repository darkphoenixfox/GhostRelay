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
const BACKDROP = preload("res://game/view/shaders/backdrop.gdshader")
const PLAYER_BODY := "kunoichi"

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
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.48, 0.6)
	env.ambient_light_energy = 0.5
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
	_lights = Node3D.new()
	_world.add_child(_lights)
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
	_actor.show_actor(sim.x, sim.z, sim.fx, sim.fz, sim.moving, sim.running)
	var a := 0.0
	if sim.door_t > 0:
		var half := RoomSim.DOOR_TICKS / 2.0
		a = 1.0 - absf(sim.door_t - half) / half
	_fade.color.a = a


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
	if not _shown.begins_with(sim.room_id + ":"):
		for l in _lights.get_children():
			l.queue_free()
		for li in room.lights:
			var o := OmniLight3D.new()
			o.position = Vector3(li.pos[0], li.pos[1], li.pos[2])
			o.light_color = Color(li.color[0], li.color[1], li.color[2])
			o.light_energy = li.energy
			o.omni_range = li.range
			_lights.add_child(o)
