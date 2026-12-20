## Close-ups of your character for checking poses that the room cameras show
## too small: the hands on the gun, a clip at a given tick.
##   godot --path . --script res://tools/closeup.gd -- --out=<dir> [--hold=aim+left] [--ticks=60] [--views=right,left,front,top,wide] [--dist=0.5] [--floor] [--shotgun]
## --floor knocks you down first (hold special to kip up).
## Steps a training-room sim with `hold` held for `ticks`, then saves one PNG a
## view. The close views look at the gun; "wide" shows the whole body.
extends SceneTree

const RoomSim = preload("res://game/rooms/room_sim.gd")
const ActorView = preload("res://game/view/actor_view.gd")
const Buttons = preload("res://game/sim/buttons.gd")

var _sim
var _actor
var _cam: Camera3D
var _left := 0
var _mask := 0
var _views: Array = []
var _out := ""
var _wait := 0
var _dist := 0.5
var _floor := false


func _initialize() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	_out = args.get("out", "user://closeup")
	_left = int(args.get("ticks", "60"))
	for n in str(args.get("hold", "aim")).split("+"):
		_mask |= int(Buttons.NAMES.get(n, 0))
	_views = str(args.get("views", "right,left,front,top,wide")).split(",")
	_dist = float(args.get("dist", "0.5"))
	_floor = args.has("floor")
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.32, 0.34, 0.38)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.environment.ambient_light_energy = 1.0
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	root.add_child(sun)
	_sim = RoomSim.new("training", "practice", {"enemies": 1})
	_sim.armored = true
	_sim.equipped = "shotgun" if args.has("shotgun") else "handgun"
	_sim._store(_sim.equipped)
	if args.has("shotgun"):
		_sim.tube = 4
		_sim.slugs = 6
	_sim.step([0])
	for e in _sim.enemies:
		e.x = _sim.x + _sim.fx * 3.0
		e.z = _sim.z + _sim.fz * 3.0
		e.freeze = 999999
	_cam = Camera3D.new()
	_cam.fov = 30.0
	root.add_child(_cam)
	_cam.current = true


func _process(_dt: float) -> bool:
	if _actor == null:   # (once the tree runs: the body's modifiers look for their skeleton)
		_actor = ActorView.new()
		if _floor:
			_sim.take_hit(_sim.enemies[0], 5, RoomSim.FLOOR_SHARE)
		root.add_child(_actor)
		_actor.setup("kunoichi")
		_actor.armor_shown = true
		return false
	if _left > 0:
		_left -= 1
		_sim.step([_mask])
		_actor.show_sim(_sim)
		return false
	_actor.show_sim(_sim)
	if _wait > 0:
		_wait -= 1
		if _wait == 0:
			DirAccess.make_dir_recursive_absolute(_out)
			root.get_texture().get_image().save_png(_out.path_join(_views.pop_front() + ".png"))
		return false
	if _views.is_empty():
		return true
	var face := Vector3(_sim.fx, 0.0, _sim.fz)
	var right := Vector3(-_sim.fz, 0.0, _sim.fx)   # to her right
	var at: Vector3 = (_actor._shotgun if _actor._shotgun.visible else _actor._gun).global_position if _sim.aiming else _actor.position + Vector3(0, 1.0, 0)
	var from := at
	match str(_views[0]):
		"right": from = at + right * _dist + Vector3(0, 0.03, 0)
		"left": from = at - right * _dist + Vector3(0, 0.03, 0)
		"front": from = at + face * _dist + Vector3(0, 0.05, 0)
		"back": from = at - face * _dist + Vector3(0, 0.12, 0)
		"top": from = at + Vector3(0, _dist, 0) - face * 0.02
		"under": from = at - Vector3(0, _dist, 0) - face * 0.02
		_:
			at = _actor.position + Vector3(0, 0.95, 0)
			from = at + (right * 0.8 + face * 0.6).normalized() * 4.2 + Vector3(0, 0.5, 0)
	_cam.look_at_from_position(from, at, Vector3.UP)
	_wait = 3
	return false
