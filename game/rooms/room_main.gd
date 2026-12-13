## GHOST RELAY as a fixed-camera game (D-021): rooms seen from pre-rendered
## camera angles, the kunoichi walking through them in 3D. Steps the room rules
## at a fixed 60 a second and draws them: the 3D scene renders into a 16:9
## SubViewport the size of the backgrounds, shown letterboxed in the window.
## Each camera's background is a full-screen quad that writes the room's depth
## (backdrop.gdshader), so she goes behind the furniture in the picture.
extends Node

const DoorScene = preload("res://game/view/door_scene.gd")
const RoomSim = preload("res://game/rooms/room_sim.gd")
const RoomData = preload("res://game/rooms/room_data.gd")
const ActorView = preload("res://game/view/actor_view.gd")
const ZombieView = preload("res://game/view/zombie_view.gd")
const ItemView = preload("res://game/view/item_view.gd")
const PickupWindow = preload("res://game/view/pickup_window.gd")
const KeypadWindow = preload("res://game/view/keypad_window.gd")
const MessageWindow = preload("res://game/view/message_window.gd")
const TerminalScreen = preload("res://game/view/terminal_screen.gd")
const ItemKinds = preload("res://game/rooms/item_kinds.gd")
const Fx = preload("res://game/view/fx.gd")
const Blood = preload("res://game/view/blood.gd")
const Geom = preload("res://game/rooms/geom.gd")
const Synth = preload("res://core/util/synth.gd")
const Sounds = preload("res://game/view/sounds.gd")
const Dev = preload("res://core/dev.gd")
const Buttons = preload("res://game/sim/buttons.gd")
const BACKDROP = preload("res://game/view/shaders/backdrop.gdshader")
const GLASS = preload("res://game/view/shaders/glass.gdshader")
const CATCHER = preload("res://game/view/shaders/shadow_catcher.gdshader")
const Greybox = preload("res://game/view/greybox.gd")
const FIGHTER_LAYER := 2
const CATCHER_LAYER := 8       # the shadow catcher: lit only by the key light (D-033)
const LIGHT_LAYER := 16        # the lights' own layer, so the mirror camera (D-101) sees them: a camera drops lights off its layers
const PLAYER_BODY := "kunoichi"
const ROOM_LIGHT := 1.6        # how strongly a room light lights the characters, at full strength (D-034)
const STUDIO := 0.6            # the neutral studio rig under the room lights (D-023, toned down D-034)
const MAX_ROOM_LIGHTS := 4     # shadowed directional lights; Godot allows 8 directionals, the rig uses 3

var sim: RefCounted
var _vp: SubViewport
var _world: Node3D
var _cam: Camera3D
var _backdrop: ShaderMaterial
var _glass: MeshInstance3D     # see-through glass over the scene (D-042), when the view has any
var _lights: Node3D
var _actor: Node3D
var _fade: ColorRect
var _door_scene: CanvasLayer   # the door opening between rooms (D-053)
var _acc := 0.0
var _shown := ""             # room:camera on screen now
var _mirror_vp: SubViewport  # the characters seen from the camera's mirror image in the floor (D-101)
var _mirror_cam: Camera3D
var _input_label: Label      # --gr-input: what the game reads from the pad and keys
var _catcher: Node3D         # the room as invisible boxes that take character shadows
var _greybox: Node3D         # the room drawn live, for cameras not painted yet (D-065)
var _backdrop_quad: MeshInstance3D
var _fx: Node3D               # hit sparks (from the street slice), for machines
var _blood: Node3D            # hit blood, for organic enemies (D-039)
var _enemy_views: Array = []  # one per enemy in sim.enemies (D-037)
var _item_views: Array = []   # the room's items lying about (D-057)
var _pickup: CanvasLayer      # the pickup window (D-057), also for reading (D-085)
var _keypad: CanvasLayer      # a PIN lock's keypad (D-085)
var _message: CanvasLayer     # short messages: locks (D-085)
var _terminal: CanvasLayer    # the terminal screen: map, notes, inventory (D-089)
var _room_lights: Array = [] # [DirectionalLight3D, the room light's dictionary] (D-034)


func _ready() -> void:
	for s in Sounds.SOUNDS:
		Audio.register_sfx(s, Synth.make(Sounds.SOUNDS[s]))
	_build_view()
	var dev := Dev.new()
	dev.world_viewport = _vp
	add_child(dev)
	var rid: String = Config.value("gr-room", RoomData.start_room())
	var spawn: String = Config.value("gr-spawn", "start")
	var spawns: Dictionary = RoomData.load_room(rid).get("spawns", {})
	if not spawns.has(spawn) and not spawns.is_empty():
		spawn = spawns.keys()[0]   # dev: a room without a "start" spawn starts at its first
	sim = RoomSim.new(rid, spawn)
	for k in str(Config.value("gr-give", "")).split(",", false):   # dev: --gr-give=blodex,keycard puts items in her inventory (D-089)
		sim._store(k)
	var at: String = Config.value("gr-pos", "")   # dev: --gr-pos=x,z[,yaw] puts her there (D-042)
	if at != "":
		var xz := at.split(",")
		sim.x = float(xz[0])
		sim.z = float(xz[1])
		if xz.size() > 2:   # dev: a third value turns her (degrees, 0 = toward +z)
			sim.fx = sin(deg_to_rad(float(xz[2])))
			sim.fz = cos(deg_to_rad(float(xz[2])))


func _build_view() -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1920, 1080)
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	# Reflections (D-101): a second view of the same world from the camera's
	# mirror image in the floor, showing only the characters and other live
	# things, on a clear background. The backdrop shows it where the director's
	# mask says the picture is reflective. It only runs for such cameras.
	_mirror_vp = SubViewport.new()
	_mirror_vp.size = _vp.size
	_mirror_vp.world_3d = _vp.find_world_3d()
	_mirror_vp.transparent_bg = true
	_mirror_vp.msaa_3d = Viewport.MSAA_2X
	_mirror_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_mirror_vp)
	move_child(_mirror_vp, _vp.get_index())   # drawn before the room, so it is never a frame behind
	_mirror_cam = Camera3D.new()
	_mirror_cam.cull_mask = FIGHTER_LAYER | LIGHT_LAYER
	_mirror_vp.add_child(_mirror_cam)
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
	_backdrop_quad = quad
	_glass = MeshInstance3D.new()
	_glass.mesh = QuadMesh.new()
	_glass.custom_aabb = quad.custom_aabb
	_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var gm := ShaderMaterial.new()
	gm.shader = GLASS
	gm.render_priority = 100   # over every other see-through thing
	_glass.material_override = gm
	_glass.visible = false
	_cam.add_child(_glass)
	# A three-light studio rig that turns with each camera: key from above
	# left, a soft fill from the right, a rim from behind for the silhouette.
	_studio_light(Vector3(-35, -30, 0), 1.3 * STUDIO)
	_studio_light(Vector3(-15, 40, 0), 0.45 * STUDIO)
	_studio_light(Vector3(-25, 165, 0), 0.9 * STUDIO)
	_lights = Node3D.new()
	_world.add_child(_lights)
	_catcher = Node3D.new()
	_world.add_child(_catcher)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	_fx = Fx.new()
	_world.add_child(_fx)
	_blood = Blood.new()
	_world.add_child(_blood)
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
	_door_scene = DoorScene.new()
	add_child(_door_scene)
	_pickup = PickupWindow.new()
	add_child(_pickup)
	_keypad = KeypadWindow.new()
	add_child(_keypad)
	_message = MessageWindow.new()
	add_child(_message)
	_terminal = TerminalScreen.new()
	add_child(_terminal)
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
	l.layers = 1 | LIGHT_LAYER
	_cam.add_child(l)


func _process(delta: float) -> void:
	if PlayerInput.back_pressed():
		get_tree().quit()
		return
	_acc += minf(delta, 0.1)
	while _acc >= RoomSim.DT:
		_acc -= RoomSim.DT
		sim.step([PlayerInput.mask(0)])
		_on_events()
	_draw()


## Where blood may land: on the room's floor, not in an obstacle.
func _floor_ok(x: float, z: float) -> bool:
	if not Geom.inside(sim.room.floor, x, z):
		return false
	for o in sim.room.obstacles:
		if Geom.inside(o, x, z):
			return false
	return true


## Sounds and sparks for what happened this tick (D-038).
func _on_events() -> void:
	for ev in sim.events:
		match ev.type:
			"pickup_open":
				_pickup.open(ev.kind)
			"pickup_take", "pickup_leave", "read_close":
				_pickup.close()
			"read_open":
				_pickup.open_read(ev.kind, tr(ev.key) if ev.has("key") else ev.text)
			"keypad_open":
				_keypad.open(ev.length)
			"keypad_wrong":
				_keypad.wrong()
			"keypad_ok", "keypad_close":
				_keypad.close()
			"message":   # the arg is an item kind, said by its name
				var arg: String = tr(ItemKinds.name_key(ev.arg)) if ev.arg != "" else ""
				_message.open(tr(ev.key) % arg if "%s" in tr(ev.key) else tr(ev.key))
			"message_close":
				_message.close()
			"menu_open":
				_terminal.open(sim)
			"menu_close":
				_terminal.close()
			"menu_say":
				_terminal.say(tr(ev.key) % tr(ItemKinds.name_key(ev.arg)))
			"examine_open":   # the item turns, its description beside it
				_pickup.open_read(ev.kind, tr(ItemKinds.desc_key(ev.kind)))
			"examine_close":
				_pickup.close()
			"door":   # the room she leaves is still sim.room_id here
				var dr: Dictionary = sim.room.doors[ev.index - 1]
				_door_scene.prepare(RoomData.door_images(sim.room_id, ev.index, dr), RoomData.door_back(sim.room_id, dr))
			"swing":
				Audio.play("gr_swing_heavy" if ev.move in ["kick3", "run_kick"] else "gr_swing", -6.0)
			"hit":
				var at := Vector3(ev.x - ev.dx * 0.15, 1.15, ev.z - ev.dz * 0.15)   # on the body's near side
				if ev.organic:
					_blood.hit(at, Vector2(ev.dx, ev.dz), ev.heavy or ev.ko, _floor_ok)
					if ev.dead:   # down for good: a pool spreads under the body once it lands (D-040)
						_blood.pool(Vector3(ev.body_x, 0.0, ev.body_z), Vector2(-ev.fx, -ev.fz))
				else:
					_fx.hit(at, ev.heavy, Color(1.0, 0.85, 0.5))
				Audio.play("gr_hit_heavy" if ev.heavy or ev.ko else "gr_hit", 0.0, randf_range(0.95, 1.05))
				if ev.ko:
					Audio.play("gr_ko", -2.0)


func _draw() -> void:
	var key := "%s:%d" % [sim.room_id, sim.cam]
	if key != _shown:
		_show_camera()
		_shown = key
	_aim_mirror()
	_actor.show_sim(sim)
	for i in _enemy_views.size():
		_enemy_views[i].show_enemy(sim.enemies[i])
	var lying: Array = sim.items.map(func(it): return it.index)
	for v in _item_views:
		v.visible = lying.has(v.index)
	_pickup.show_choice(sim.pick_yes, get_process_delta_time())
	_keypad.show_state(sim.pin, sim.pad_at, get_process_delta_time())
	_aim_room_lights(Vector3(sim.x, 1.0, sim.z))
	# Through a door (D-053): the room fades to black, the door sequence plays
	# over it, and the next room fades in. A door without paintings just fades.
	var a := 0.0
	var t := -1.0
	if sim.door_t > 0:
		t = RoomSim.DOOR_TICKS - sim.door_t
		var out := clampf(t / 18.0, 0.0, 1.0)
		var back := clampf((RoomSim.DOOR_TICKS - t) / float(RoomSim.DOOR_TICKS - RoomSim.DOOR_ENTER), 0.0, 1.0)
		a = minf(out, back)
	_fade.color.a = a
	_door_scene.show_door(t if t < RoomSim.DOOR_ENTER else -1.0)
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
		# Whose directions the stick follows (D-099): the camera on screen, or the one a cut left.
		var dirs := "-" if sim.hold_cam < 0 else str(sim.room.cameras[sim.hold_cam].id)
		_input_label.text = "held %s  running %s  %s\ncamera %s  directions %s%s\n%s" % [held, sim.running, "run" if sim.running else ("walk" if sim.moving else "idle"),
			sim.room.cameras[sim.cam].id, dirs, "  turning" if sim.ease else "", "\n".join(pads)]


## Puts the mirror camera (D-101) at the room camera's mirror image in the
## floor (y = 0). A mirrored view is left-handed, which a camera can't be, so
## its right is turned round: its picture comes out flipped left to right, and
## the backdrop shader reads it flipped back.
func _aim_mirror() -> void:
	if _mirror_vp.render_target_update_mode == SubViewport.UPDATE_DISABLED:
		return
	var n := Vector3.UP
	var t := _cam.global_transform
	var b := t.basis
	_mirror_cam.global_transform = Transform3D(
		Basis(-(b.x - 2.0 * n.dot(b.x) * n), b.y - 2.0 * n.dot(b.y) * n, b.z - 2.0 * n.dot(b.z) * n),
		t.origin - 2.0 * n.dot(t.origin) * n)
	_mirror_cam.fov = _cam.fov
	_mirror_cam.keep_aspect = _cam.keep_aspect
	_mirror_cam.near = _cam.near
	_mirror_cam.far = _cam.far


## Cuts to the sim's camera: its position, lens, background and depth.
func _show_camera() -> void:
	var room: Dictionary = sim.room
	var c: Dictionary = room.cameras[sim.cam]
	_cam.fov = c.fov
	_cam.position = Vector3(c.pos[0], c.pos[1], c.pos[2])
	_cam.look_at(Vector3(c.look[0], c.look[1], c.look[2]))
	# A painted camera shows its picture with the depth image; an unpainted one
	# shows the room drawn live (D-065), which needs no exported images.
	var painted := RoomData.painted(sim.room_id, c.id)
	_backdrop_quad.visible = painted
	if _greybox == null or _greybox.get_meta("room", "") != sim.room_id:
		if _greybox != null:
			_greybox.queue_free()
		_greybox = Greybox.build(room, RoomData.spec(sim.room_id))
		_greybox.set_meta("room", sim.room_id)
		_world.add_child(_greybox)
	_greybox.visible = not painted
	if not painted:
		Greybox.aim(_greybox, room, _cam.position)   # gradient shading from this camera (D-081)
	if painted:
		_backdrop.set_shader_parameter("backdrop", load(RoomData.image(sim.room_id, c.id, false)))
		_backdrop.set_shader_parameter("depth_map", load(RoomData.image(sim.room_id, c.id, true)))
		_backdrop.set_shader_parameter("depth_far", room.get("depth_far", 64.0))
	var glass := RoomData.glass(sim.room_id, c.id) if painted else []
	var glass_paint := RoomData.glass_paint(sim.room_id, c.id) if painted else ""   # the director's own mask (D-100)
	var gm: ShaderMaterial = _glass.material_override
	_backdrop.set_shader_parameter("has_glass", not glass.is_empty())
	_backdrop.set_shader_parameter("has_glass_paint", glass_paint != "")
	gm.set_shader_parameter("has_glass", not glass.is_empty())
	gm.set_shader_parameter("has_glass_paint", glass_paint != "")
	_glass.visible = not glass.is_empty() or glass_paint != ""
	if glass_paint != "":
		_backdrop.set_shader_parameter("glass_paint", load(glass_paint))
		gm.set_shader_parameter("glass_paint", load(glass_paint))
	if not glass.is_empty():
		_backdrop.set_shader_parameter("glass_mask", load(glass[0]))
		_backdrop.set_shader_parameter("behind_map", load(glass[1]))
		gm.set_shader_parameter("glass_mask", load(glass[0]))
		gm.set_shader_parameter("behind_map", load(glass[1]))
	if _glass.visible:
		gm.set_shader_parameter("backdrop", load(RoomData.image(sim.room_id, c.id, false)))
		gm.set_shader_parameter("depth_map", load(RoomData.image(sim.room_id, c.id, true)))
		gm.set_shader_parameter("depth_far", room.get("depth_far", 64.0))
	var reflect := RoomData.reflect(sim.room_id, c.id) if painted else ""   # the director's reflection mask (D-101)
	_backdrop.set_shader_parameter("has_reflect", reflect != "")
	_mirror_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if reflect != "" else SubViewport.UPDATE_DISABLED
	if reflect != "":
		_backdrop.set_shader_parameter("reflect_mask", load(reflect))
		_backdrop.set_shader_parameter("mirror_tex", _mirror_vp.get_texture())
		_aim_mirror()
	if not _shown.begins_with(sim.room_id + ":"):
		_blood.show_room(sim.room_id)
		for v in _enemy_views:
			v.queue_free()
		_enemy_views.clear()
		for e in sim.enemies:
			var v := ZombieView.new()
			_world.add_child(v)
			_enemy_views.append(v)
		for v in _item_views:
			v.queue_free()
		_item_views.clear()
		for it in sim.items:
			var iv := ItemView.new()
			_world.add_child(iv)
			iv.setup(it)
			_item_views.append(iv)
		_make_room_lights(room)
		_build_catcher(room)


## The room's lights, for the characters only (D-034): the scenery has its
## light painted in. Each is a directional light re-aimed every frame from the
## light's place to the character, so it lights her in its colour from the
## right side and casts her shadow away from it onto the shadow catcher. Its
## strength falls off with her distance from it, like the point light it
## stands for.
func _make_room_lights(room: Dictionary) -> void:
	for l in _lights.get_children():
		l.queue_free()
	_room_lights.clear()
	for li in room.lights.slice(0, MAX_ROOM_LIGHTS):
		var d := DirectionalLight3D.new()
		d.light_color = Color(li.color[0], li.color[1], li.color[2])
		d.light_cull_mask = CATCHER_LAYER | FIGHTER_LAYER
		d.layers = 1 | LIGHT_LAYER
		d.shadow_enabled = true
		d.shadow_caster_mask = FIGHTER_LAYER
		d.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		d.directional_shadow_max_distance = 25.0
		d.shadow_blur = 1.0
		d.shadow_bias = 0.03
		_lights.add_child(d)
		_room_lights.append([d, li])


func _aim_room_lights(target: Vector3) -> void:
	for pair in _room_lights:
		var d: DirectionalLight3D = pair[0]
		var li: Dictionary = pair[1]
		var from := Vector3(li.pos[0], li.pos[1], li.pos[2])
		var dist := from.distance_to(target)
		var k := clampf(1.0 - dist / float(li.get("range", 8.0)), 0.0, 1.0)
		d.light_energy = float(li.get("energy", 1.0)) * k * k * ROOM_LIGHT
		d.visible = d.light_energy > 0.001
		if dist > 0.01:
			d.look_at_from_position(from, target)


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
		var mesh: Mesh
		if pr.get("shape", "box") == "cylinder":   # D-058
			var cm := CylinderMesh.new()
			cm.top_radius = pr.size[0] / 2.0
			cm.bottom_radius = pr.size[0] / 2.0
			cm.height = pr.size[1]
			mesh = cm
		else:
			var bm := BoxMesh.new()
			bm.size = Vector3(pr.size[0], pr.size[1], pr.size[2])
			mesh = bm
		var mi := _catcher_mesh(mesh, mat, Vector3(pr.pos[0], pr.pos[1] + pr.size[1] / 2.0, pr.pos[2]))
		mi.rotation.y = deg_to_rad(float(pr.get("rot", 0.0)))
		if pr.has("model"):   # drawn live over the backdrop (D-058), lit like the characters
			var m: Node3D = load("res://" + pr.model).instantiate()
			m.position = Vector3(pr.pos[0], pr.pos[1], pr.pos[2])
			m.rotation.y = mi.rotation.y
			for n in m.find_children("*", "MeshInstance3D", true, false):
				(n as MeshInstance3D).layers = 1 | FIGHTER_LAYER
			_catcher.add_child(m)


func _catcher_mesh(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.layers = CATCHER_LAYER
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_catcher.add_child(mi)
	return mi


static func _area(pts: PackedVector2Array) -> float:
	var s := 0.0
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		s += a.x * b.y - b.x * a.y
	return s / 2.0
