## The loading screen (D-148): before the game starts, shared assets it would
## otherwise load or compile in the middle of play is loaded here, a little
## each frame, behind a progress bar. That is the models, the sounds, the
## effect textures and the first room's pictures; then each model and effect
## is drawn once, out of sight, so its shaders are built. In a browser those
## loads and shader builds each stop the game for a moment the first time.
extends Control

const UI = preload("res://core/ui/ui.gd")
const RoomData = preload("res://game/rooms/room_data.gd")
const ItemKinds = preload("res://game/rooms/item_kinds.gd")
const Library = preload("res://game/rooms/library.gd")
const ActorView = preload("res://game/view/actor_view.gd")
const ZombieView = preload("res://game/view/zombie_view.gd")
const Blood = preload("res://game/view/blood.gd")
const Casings = preload("res://game/view/casings.gd")
const DIRS := ["res://assets/models", "res://assets/sfx", "res://assets/textures", "res://assets/scenes"]
const KINDS := ["glb", "gltf", "wav", "ogg", "mp3"]   # (a model brings its own textures)
const IMAGES := ["res://assets/textures", "res://assets/scenes"]   # whole folders of pictures
const BUDGET_MS := 12        # loading time spent a frame, so the bar keeps moving
const WARM_FRAMES := 10      # frames the warm-up scene is drawn
const BAR := Vector2(520.0, 6.0)
const FADE_OUT := 0.45       # s its words and bar fade to black at the end (D-211)

## All done: the game can start.
signal done

static var kept: Array = []   # what was loaded here stays loaded for the whole game

var _fill: ColorRect
var _box: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.add_theme_constant_override("separation", 18)
	add_child(box)
	_box = box
	box.add_child(UI.label(tr("GR_LOADING"), 36, Color(0.55, 0.95, 1.0)))
	var back := ColorRect.new()
	back.color = Color(0.55, 0.95, 1.0, 0.18)
	back.custom_minimum_size = BAR
	box.add_child(back)
	_fill = ColorRect.new()
	_fill.color = Color(0.55, 0.95, 1.0)
	_fill.size = Vector2(0.0, BAR.y)
	back.add_child(_fill)
	_run()


func _run() -> void:
	await get_tree().process_frame   # the screen is up before the first load
	await get_tree().process_frame
	var paths := _paths()
	var total := float(paths.size() + WARM_FRAMES)
	var i := 0
	while i < paths.size():
		var began := Time.get_ticks_msec()
		while i < paths.size() and Time.get_ticks_msec() - began < BUDGET_MS:
			var res = load(paths[i])
			if res != null:
				kept.append(res)
			i += 1
		_fill.size.x = BAR.x * i / total
		await get_tree().process_frame
	var warm := _warm_scene()
	for f in WARM_FRAMES:
		_fill.size.x = BAR.x * (paths.size() + f + 1) / total
		await get_tree().process_frame
	warm.queue_free()
	if not _test_run():   # the words and bar fade out, leaving black (D-211)
		var tw := create_tween()
		tw.tween_property(_box, "modulate:a", 0.0, FADE_OUT)
		await tw.finished
	done.emit()


## A test run (--press, --screenshot, not --gr-title) goes straight on, with no fades.
static func _test_run() -> bool:
	return (Config.flag("press") or Config.flag("screenshot")) and not Config.flag("gr-title")


## Desktop keeps opening models resident and streams later rooms at doors.
## Web preloads every model to avoid blocking its single-threaded loader.
func _paths() -> Array:
	var out := []
	for d in DIRS:
		_walk(d, d in IMAGES, out)
	if not OS.has_feature("web"):
		# Door streaming supplies later outfits and props. Pinning the entire
		# cast and every room's furniture here starves UHD render targets.
		var start := RoomData.load_room(RoomData.start_room())
		var initial := {}
		for obj in start.get("meshes", []):
			initial[ItemKinds.model(obj.type)] = true
		out = out.filter(func(path: String):
			if path.begins_with("res://assets/models/props/"):
				return initial.has(path)
			if path.begins_with("res://assets/models/characters/"):
				return path.get_slice("/", 5) in ["kuno_bare", "kunoichi", "cyberzombie"]
			return true)
	out.append_array(RoomData.room_images(RoomData.start_room()))
	return out


func _walk(dir: String, images: bool, out: Array) -> void:
	for n in ResourceLoader.list_directory(dir):
		if n.ends_with("/"):
			_walk(dir.path_join(n.trim_suffix("/")), images, out)
		elif n.get_extension() in KINDS or (images and n.get_extension() == "png"):
			out.append(dir.path_join(n))


## Every model and effect in front of a small camera, lit and shadowed as in a
## room, so the renderer builds their shaders now.
func _warm_scene() -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(320, 180)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	sun.shadow_enabled = true
	sun.light_cull_mask = 0xFFFFF
	vp.add_child(sun)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, 2.0, 1.0)
	lamp.light_cull_mask = 0xFFFFF
	vp.add_child(lamp)
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 1.4, 5.0), Vector3(0.0, 0.9, 0.0))
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(8.0, 8.0)
	floor_mesh.mesh = plane
	vp.add_child(floor_mesh)
	var her = ActorView.new()   # both her bodies, and the gun
	vp.add_child(her)
	her.setup("kunoichi")
	her.show_armor(false)
	her.body.visible = true
	her._gun.visible = true
	var zombie = ZombieView.new()
	zombie.position = Vector3(1.2, 0.0, 0.0)
	vp.add_child(zombie)
	var x := -1.2
	for kind in Library.ids("items") + Library.ids("meshes"):
		var path: String = ItemKinds.model(kind)
		if path != "" and ResourceLoader.exists(path) and (OS.has_feature("web") or ResourceLoader.has_cached(path)):
			var m: Node3D = load(path).instantiate()
			m.position = Vector3(x, 0.5, 1.0)
			vp.add_child(m)
			x -= 0.4
	var blood = Blood.new()
	vp.add_child(blood)
	blood.show_room("")
	var anywhere := func(_x: float, _z: float) -> bool: return true
	blood.hit(Vector3(0.5, 1.0, 1.0), Vector2(1.0, 0.0), true, anywhere)
	blood.hit(Vector3(-0.5, 1.0, 1.0), Vector2(-1.0, 0.0), true, anywhere, blood.NEON)
	blood.pool(Vector3(0.0, 0.0, 1.5), Vector2(1.0, 0.0))
	blood.cough(Vector3(0.0, 1.2, 1.0), Vector2(0.0, 1.0), anywhere, blood.NEON)
	var casings = Casings.new()
	vp.add_child(casings)
	casings.eject(Vector3(0.0, 1.0, 2.0), Vector2(1.0, 0.0))
	return vp
