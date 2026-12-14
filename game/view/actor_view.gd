## A character in the fixed-camera rooms (D-021): a part-built body (D-013)
## playing the shared moves (D-015 to D-020), turned to face any way on the floor.
extends Node3D

const Body = preload("res://game/view/body.gd")
const FighterView = preload("res://game/view/fighter_view.gd")
const StrikeTrail = preload("res://game/view/strike_trail.gd")
const HitFlinch = preload("res://game/view/hit_flinch.gd")
const GunGrip = preload("res://game/view/gun_grip.gd")
const RoomSim = preload("res://game/rooms/room_sim.gd")
## Crossfade seconds by what is changing (D-029). The strikes start and end
## in a boxing guard that neither idle uses, so blends out of them are longer.
const LOOP_BLEND := 0.25      # idle0 / walk / run into each other
const INTO_STRIKE := 0.05     # from a loop into a punch or kick: short, so the wind-up snaps (D-127)
const CHAIN_BLEND := 0.06     # one strike into the next
const OUT_OF_STRIKE := 0.22   # a strike back into idle0, walk or run
const RELAX_BLEND := 0.8      # idle0 settling into idle
const REACT_BLEND := 0.04     # into a hit reaction or the fall (D-109)
const SHAKE := 0.035          # m she jolts to and fro while a blow's hit-stop holds, dying away
const DRIFT := 0.05           # s the clip may be off the sim's place in it before it is put right
const COUGHS := [1.2, 3.3]     # s into idle_hurt she heaves furthest over: she coughs blood (D-115)
## When a foot lands, in seconds into each moving clip (measured from the
## baked clips: the tick each foot comes down), for the step sounds (D-117).
const STEPS := {"walk": [0.4, 1.067], "run": [0.25, 0.617],
	"walk_hurt": [0.067, 0.633, 1.017, 1.55], "run_hurt": [0.067, 0.433]}
## Without her armor (D-121): another model of her, with its own idle, walk and
## run. It is 1.9 m tall as built; BARE_SCALE brings its joints to her height (D-122).
const BARE := "res://assets/models/characters/kuno_bare/kuno_bare.glb"
const BARE_SCALE := 0.889
const BARE_STEPS := {"walk": [0.083, 0.633], "run": [0.2, 0.5]}
const FIGHTER_LAYER := 2
## The handgun in her hands (D-141): shown while she aims. It sits in her right
## hand (GRIP of the way from the wrist to the first knuckle, then GUN_AT) and
## always points level, the way she faces; a shot kicks it up RECOIL_DEG and it
## settles. Her hands close on it (GunGrip, D-144).
const GUN := "res://assets/models/items/handgun.glb"
const GUN_BLEND := 0.12       # into and out of the gun clips
const GUN_SHOWN := 5          # ticks into aiming before the gun is in her hands
const GRIP := 0.55
const GUN_AT := Vector3(0.0, -0.036, 0.024)   # m from that point: to her left, up, forward (set on close-ups, D-145; 2 cm lower, director)
const GUN_SCALE := 1.25       # her gauntlets are big: at its real 19 cm the gun is lost in them
const RECOIL_DEG := 16.0
const RECOIL_FALL := 9.0
const BARREL := Vector3(0.0, 0.075, 0.15)    # the muzzle, in the gun model's space
const PORT := Vector3(0.0, 0.085, 0.03)      # where casings leave it

## A foot lands (D-117).
signal stepped(running: bool)
## She coughs: where her mouth is, and the way she faces (on the floor, unit).
signal coughed(at: Vector3, dir: Vector2)

var body: Node3D
var _player: AnimationPlayer
var _anim := ""
var _action_n := 0
var _hurt_n := 0
var _cough_at := 0.0          # how far into idle_hurt she was last frame
var _step_at := -1.0          # how far into the moving clip she was last frame, -1 when not moving
var armor_shown = null        # the room view holds her old body through its fade (D-124); null = the sim's
var _bare: Node3D             # the unarmored model, built the first time it is needed
var _bare_player: AnimationPlayer
var _bare_anim := ""
var _bare_step := -1.0
var _strike := false          # the clip playing is a strike
var _trail: MeshInstance3D    # motion blur on punches and kicks (D-048)
var _flinch: SkeletonModifier3D   # a blow's jolt through her body (D-127)
var _hand: BoneAttachment3D   # her right hand, which holds the gun (D-141)
var _gun: Node3D
var _shot_n := 0
var _recoil := 0.0
var _grip: SkeletonModifier3D   # her fingers closed on it


func setup(who: String) -> void:
	body = Body.new()
	add_child(body)
	body.build({}, who)
	_player = AnimationPlayer.new()
	body.get_child(0).add_child(_player)
	_player.root_node = NodePath("..")
	_player.add_animation_library("", FighterView._moves())
	for m: MeshInstance3D in body.parts.values():
		m.layers = 1 | FIGHTER_LAYER
	add_child(_shadow())
	_trail = StrikeTrail.new()
	add_child(_trail)
	_trail.setup(body.skeleton, Body.BONE_PREFIX)
	_flinch = HitFlinch.new()
	body.skeleton.add_child(_flinch)
	_flinch.character = self
	_flinch.setup(Body.BONE_PREFIX)
	_hand = BoneAttachment3D.new()
	body.skeleton.add_child(_hand)
	_hand.bone_name = Body.BONE_PREFIX + "RightHand"
	_gun = load(GUN).instantiate()
	_hand.add_child(_gun)
	var knuckle: int = body.skeleton.find_bone(Body.BONE_PREFIX + "RightHandIndex1")
	_gun.position = body.skeleton.get_bone_rest(knuckle).origin * GRIP
	for m in _gun.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).layers = 1 | FIGHTER_LAYER
	_gun.visible = false
	_grip = GunGrip.new()
	body.skeleton.add_child(_grip)
	_grip.setup(Body.BONE_PREFIX)
	_play("idle", 0.0)


## Places and poses the body from the room rules: position, facing, and the
## move under way (an attack, else run, walk or an idle: idle0 after any
## move, idle once she has stood still IDLE_RELAX ticks with room round her:
## it sways, and near scenery it would clip, D-051).
func show_sim(sim) -> void:
	position = Vector3(sim.x, 0.0, sim.z)
	rotation.y = atan2(sim.fx, sim.fz)   # the body faces +z at rest
	var worn: bool = sim.armored if armor_shown == null else armor_shown
	show_armor(worn)
	_show_gun(sim)
	if not worn:
		_show_bare(sim)
		return
	_trail.active = sim.action != ""
	_player.speed_scale = 0.0 if sim.freeze > 0 else 1.0   # hit-stop (D-056)
	_flinch.hold = sim.freeze > 0
	if sim.hurt_n != _hurt_n:   # a blow landed (D-109): she reels, or falls when her life is out
		_hurt_n = sim.hurt_n
		_play("fall" if sim.dead_t > 0 else "react_high", REACT_BLEND)
		_player.seek(0.0, true)
		_flinch.jolt(1.3, 1.0 if _hurt_n % 2 == 0 else -1.0)
		_strike = true   # blends out like a strike
	if sim.hurt > 0 or sim.dead_t > 0:
		if sim.freeze > 0:
			position += Vector3(sim.fx, 0.0, sim.fz) * SHAKE * (float(sim.freeze) / RoomSim.HURT_STOP) * (1.0 if sim.freeze % 2 == 0 else -1.0)
		elif sim.hurt > 0:   # the stagger at the sim's pace: a quick snap back, then the rest (D-127)
			var ht: int = RoomSim.HURT_TICKS - sim.hurt
			_follow(RoomSim.hurt_pos(ht), RoomSim.hurt_pos(ht + 1) - RoomSim.hurt_pos(ht))
		return
	if sim.action != "":
		if sim.action_n != _action_n:
			_action_n = sim.action_n
			_play(sim.action, CHAIN_BLEND if _strike else INTO_STRIKE)
			_player.seek(0.0, true)
			_strike = true
		if sim.freeze == 0:   # each part of the clip at the pace the sim plays it (D-127)
			var at: float = RoomSim.clip_pos(sim.action, sim.action_t)
			_follow(at, RoomSim.clip_pos(sim.action, sim.action_t + 1) - at)
		return
	var want: String
	if sim.moving:
		want = "run" if sim.running else "walk"
	else:
		want = "idle" if sim.relaxed else "idle0"
	if sim.injured():   # the injured set, when her status is DANGER (D-112)
		want += "_hurt"
	if sim.aiming:   # the gun is up (D-141)
		want = ["gun_back", "gun_aim", "gun_walk"][sim.aim_move + 1]
	if STEPS.has(_anim) and want == _anim:   # a foot came down since last frame
		var now := _player.current_animation_position
		if _step_at >= 0.0:
			for t in STEPS[_anim]:
				if (_step_at < t and now >= t) if now >= _step_at else (t > _step_at or t <= now):   # the clip may have looped
					stepped.emit(sim.running)
		_step_at = now
	else:
		_step_at = -1.0
	if _anim == "idle_hurt" and want == _anim:
		var at := _player.current_animation_position
		for c in COUGHS:
			if _cough_at < c and at >= c:
				var sk: Skeleton3D = body.skeleton
				var mouth: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(Body.BONE_PREFIX + "Head")).origin
				coughed.emit(mouth + Vector3(sim.fx, 0.0, sim.fz) * 0.1, Vector2(sim.fx, sim.fz))
		_cough_at = at
	else:
		_cough_at = 0.0
	if want != _anim:
		var blend := LOOP_BLEND
		if _strike:
			blend = OUT_OF_STRIKE
		elif want.begins_with("gun") or _anim.begins_with("gun"):
			blend = GUN_BLEND
		elif want.begins_with("idle") and not want.begins_with("idle0") and _anim.begins_with("idle0"):
			blend = RELAX_BLEND
		_play(want, blend)
		_strike = false


## The gun in her hands while she aims (D-141), level and pointing the way she faces.
func _show_gun(sim) -> void:
	_gun.visible = sim.aiming and sim.aim_t >= GUN_SHOWN and body.visible
	if sim.shot_n != _shot_n:
		_shot_n = sim.shot_n
		_recoil = 1.0
		_flinch.jolt(0.3, 0.0)
	_recoil = maxf(_recoil - RECOIL_FALL * get_process_delta_time(), 0.0)
	_grip.amount = move_toward(_grip.amount, 1.0 if sim.aiming else 0.0, get_process_delta_time() / GUN_BLEND)
	if not _gun.visible:
		return
	var b := Basis(Vector3.UP, atan2(sim.fx, sim.fz)) * Basis(Vector3.RIGHT, -deg_to_rad(RECOIL_DEG) * _recoil * _recoil)
	_gun.global_basis = b.scaled(Vector3.ONE * GUN_SCALE)
	var face := Basis(Vector3.UP, atan2(sim.fx, sim.fz))
	_gun.global_position = _hand.global_transform * (body.skeleton.get_bone_rest(body.skeleton.find_bone(Body.BONE_PREFIX + "RightHandIndex1")).origin * GRIP) + face * GUN_AT


## Where the gun's muzzle is, in world space.
func muzzle() -> Vector3:
	return _gun.global_transform * BARREL


## Where its casings come out.
func port() -> Vector3:
	return _gun.global_transform * PORT


## Which of her two bodies shows (D-121).
func show_armor(on: bool) -> void:
	body.visible = on
	if not on and _bare == null:
		_bare = load(BARE).instantiate()
		_bare.scale = Vector3.ONE * BARE_SCALE
		add_child(_bare)
		_bare_player = _bare.find_child("AnimationPlayer", true, false)
		for n in ["idle", "walk", "run"]:
			_bare_player.get_animation(n).loop_mode = Animation.LOOP_LINEAR
		for m in _bare.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).layers = 1 | FIGHTER_LAYER
		_bare_player.play("idle")
		_bare_anim = "idle"
	if _bare != null:
		_bare.visible = not on


## The head joint of whichever body shows, in world space (the terminal's portrait looks at it).
func head_position() -> Vector3:
	var sk: Skeleton3D = body.skeleton
	if _bare != null and _bare.visible:
		sk = _bare.find_child("Skeleton3D", true, false)
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(Body.BONE_PREFIX + "Head")).origin


func _show_bare(sim) -> void:
	_trail.active = false
	var want := "idle"
	if sim.moving:
		want = "run" if sim.running else "walk"
	if want != _bare_anim:
		_bare_player.play(want, LOOP_BLEND)
		_bare_anim = want
		_bare_step = -1.0
	if BARE_STEPS.has(want):   # her steps sound here too (D-117)
		var now := _bare_player.current_animation_position
		if _bare_step >= 0.0:
			for t in BARE_STEPS[want]:
				if (_bare_step < t and now >= t) if now >= _bare_step else (t > _bare_step or t <= now):
					stepped.emit(sim.running)
		_bare_step = now


## Keeps the clip where the sim is in it: `at` in the clip's ticks, moving on
## `rate` clip ticks a sim tick. It plays on smoothly at that pace and is only
## put right when it has drifted.
func _follow(at: float, rate: float) -> void:
	_player.speed_scale = rate
	var want := minf(at / 60.0, _player.current_animation_length)
	if absf(_player.current_animation_position - want) > DRIFT:
		_player.seek(want, true)


func _play(n: String, blend: float) -> void:
	_player.play(n, blend if _anim != "" else 0.0)
	_anim = n


func _shadow() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.8, 0.8)
	mi.mesh = q
	mi.rotation_degrees.x = -90
	mi.position.y = 0.01
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	var grad := Gradient.new()
	grad.set_color(0, Color(0, 0, 0, 0.35))   # a contact shadow under the cast one (D-033)
	grad.set_color(1, Color(0, 0, 0, 0))
	g.gradient = grad
	sm.albedo_texture = g
	mi.material_override = sm
	return mi
