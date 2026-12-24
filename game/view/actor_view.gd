## A character in the fixed-camera rooms (D-021): a part-built body (D-013)
## playing the shared moves (D-015 to D-020), turned to face any way on the floor.
extends Node3D

const Body = preload("res://game/view/body.gd")
const FighterView = preload("res://game/view/fighter_view.gd")
const StrikeTrail = preload("res://game/view/strike_trail.gd")
const Afterimage = preload("res://game/view/afterimage.gd")
## In focus (D-243) she leaves an afterimage every GHOST_EVERY of her ticks
## while she moves, strikes or dodges.
const GHOST_EVERY := 3
const GHOST_MOVE := 0.18      # m she must have moved since the last one (strikes leave one every GHOST_EVERY regardless)
const HitFlinch = preload("res://game/view/hit_flinch.gd")
const GunGrip = preload("res://game/view/gun_grip.gd")
const ReloadReach = preload("res://game/view/reload_reach.gd")
const RoomSim = preload("res://game/rooms/room_sim.gd")
## Crossfade seconds by what is changing (D-029). The strikes start and end
## in a boxing guard that neither idle uses, so blends out of them are longer.
const LOOP_BLEND := 0.25      # idle0 / walk / run into each other
const INTO_STRIKE := 0.05     # from a loop into a punch or kick: short, so the wind-up snaps (D-127)
const CHAIN_BLEND := 0.06     # one strike into the next
const OUT_OF_STRIKE := 0.22   # a strike back into idle0, walk or run
const RELAX_BLEND := 0.8      # idle0 settling into idle
const REACT_BLEND := FacingBlend.HIT_BLEND     # into a hit reaction or the fall (D-109)
const SHAKE := 0.035          # m she jolts to and fro while a blow's hit-stop holds, dying away
const DRIFT := 0.05           # s the clip may be off the sim's place in it before it is put right
const COUGHS := [1.2, 3.3]     # s into idle_hurt she heaves furthest over: she coughs blood (D-115)
## When a foot lands, in seconds into each moving clip (measured from the
## baked clips: the tick each foot comes down), for the step sounds (D-117).
const STEPS := {"walk": [0.4, 1.067], "run": [0.25, 0.617],
	"walk_hurt": [0.067, 0.633, 1.017, 1.55], "run_hurt": [0.067, 0.433],
	"walk_back": [0.17, 0.63], "walk_back_hurt": [0.87, 1.15]}
## Without her armor (D-121): another model of her, with its own idle, walk and
## run. It is 1.9 m tall as built; BARE_SCALE brings its joints to her height (D-122).
const BARE := "res://assets/models/characters/kuno_bare/kuno_bare.glb"
const BARE_SCALE := Body.BARE_SCALE
const BARE_STEPS := {"walk": [0.083, 0.633], "run": [0.2, 0.5]}
const FIGHTER_LAYER := 2
const MIN_PACE := 0.35   # the slowest a walk or run clip plays while she gets up to pace (D-238)
## The handgun follows the right wrist. The spare slides through the left palm (D-372).
const GUN := "res://assets/models/items/handgun.glb"
const GUN_BLEND := 0.12       # into and out of the gun clips
const MAGAZINE := "res://assets/models/items/magazine.glb"
const MAG_FROM := 0.40        # she has the fresh magazine in hand from this part of the reload (at her waist)...
const MAG_TO := ReloadReach.BACK          # ...until it is in the gun
const GUN_SHOWN := 5          # ticks into aiming before the gun is in her hands
const AimPitch = preload("res://game/view/aim_pitch.gd")
const HIGH_MAX := deg_to_rad(45.0)
## Effective barrel heights in the level aiming pose, before body scaling.
const MUZZLE_Y := 1.25 * Body.NOOR_SCALE
const SHOTGUN_Y := 1.195 * Body.NOOR_SCALE
const LOW_MAX := deg_to_rad(65.0)   # the furthest down she bends her aim
const AIM_EASE := 20.0        # damp animation jitter while following fast changes in height
const GUN_SCALE := 1.25       # her gauntlets are big: at its real 19 cm the gun is lost in them
const RECOIL_DEG := 16.0
const RECOIL_FALL := 9.0
const BARREL := Vector3(0.0, 0.075, 0.15)    # the muzzle, in the gun model's space
const PORT := Vector3(0.0, 0.085, 0.03)      # where casings leave it

## A foot lands (D-117).
signal stepped(running: bool)
## Her feet come down from a leap: the running kick's flip (D-230).
signal landed
## Where in a move's clip (its ticks) her feet come back to the floor.
const LANDS := {"run_kick": 69.0, "drop_kick": 49.0}
## She coughs: where her mouth is, and the way she faces (on the floor, unit).
signal coughed(at: Vector3, dir: Vector2)

const ContactShadow = preload("res://game/view/contact_shadow.gd")
var _contact: Node3D
var body: Node3D
var _player: AnimationPlayer
var _anim := ""
var _action_n := 0
var _hurt_n := 0
var _cough_at := 0.0          # how far into idle_hurt she was last frame
const DODGE_BLEND := 0.05
const BLOCK_BLEND := 0.08     # into her block (D-349)
const BLOCK_AT := 0.0         # s into combat_idle: the frame her block holds
const KIP_BLEND := 0.12         # from lying into the kip up (D-362)
const FacingBlend = preload("res://game/view/facing_blend.gd")
var _facing := FacingBlend.new()
var _facing_room := ""
var _facing_frame := -1
var _dodge_n := 0
var _kip_n := 0
var _block_n := 0
var _blocked := false         # her block was shown last frame
var _block_t := 0.0           # s since her block began
var _step_at := -1.0          # how far into the moving clip she was last frame, -1 when not moving
var _land_was := -1.0   # the clip tick she was at last frame, in a move that lands (D-230)
var armor_shown = null        # the room view holds her old body through its fade (D-124); null = the sim's
var _bare: Node3D             # the unarmored model, built the first time it is needed
var _bare_player: AnimationPlayer
var _bare_anim := ""
var _bare_step := -1.0
var _strike := false          # the clip playing is a strike
var _trail: MeshInstance3D    # motion blur on punches and kicks (D-048)
var _ghost_tick := -1
var _ghost_at := Vector3.INF
var _flinch: SkeletonModifier3D   # a blow's jolt through her body (D-127)
var _hand: BoneAttachment3D   # her right hand, which holds the gun (D-141)
var _gun: Node3D
var _shotgun: Node3D
var _fore_end: Node3D
var _shell: Node3D
var _shot_n := 0
var _recoil := 0.0
var _grip: SkeletonModifier3D   # her fingers closed on it
var _off_hand: BoneAttachment3D   # her left hand
var _mag: Node3D              # the fresh magazine in it during a reload (D-169)
var _reload: SkeletonModifier3D   # her left hand to her waist and back (D-166)
var _low: SkeletonModifier3D      # signed pitch shared by both guns


var _default_body := ""
var _outfit := ""

func setup(who: String) -> void:
	_default_body = who
	body = Body.new()
	add_child(body)
	body.build({}, who)
	_player = AnimationPlayer.new()
	body.get_child(0).add_child(_player)
	_player.root_node = NodePath("..")
	_player.add_animation_library("", FighterView._moves())
	for m: MeshInstance3D in body.parts.values():
		m.layers = 1 | FIGHTER_LAYER
	_contact = ContactShadow.new()   # under her feet, and under all of her when she is down (D-175)
	add_child(_contact)
	_contact.skeleton = body.skeleton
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
	_gun.transform = Transform3D(GunGrip.right_wrist().inverse(), Vector3.ZERO) * Transform3D(
		Basis.IDENTITY.scaled(Vector3.ONE * GUN_SCALE), -ReloadReach.PRIMARY)
	for m in _gun.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).layers = 1 | FIGHTER_LAYER
	_gun.visible = false
	_shotgun = load("res://assets/models/items/shotgun.glb").instantiate()
	_hand.add_child(_shotgun)
	_fore_end = _shotgun.get_node("ForeEnd")
	_shotgun.transform = Transform3D(GunGrip.right_wrist().inverse(), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -ReloadReach.STOCK_GRIP)
	_shotgun.visible = false
	_off_hand = BoneAttachment3D.new()
	body.skeleton.add_child(_off_hand)
	_off_hand.bone_name = Body.BONE_PREFIX + "LeftHand"
	_mag = load(MAGAZINE).instantiate()
	_off_hand.add_child(_mag)
	# Its long cross-section runs along the slide. The mesh origin is the base plate.
	_mag.transform = Transform3D(GunGrip.left_wrist().inverse(), Vector3.ZERO) * Transform3D(
		Basis(Vector3.UP, PI / 2.0).scaled(Vector3.ONE * ReloadReach.MAG_SCALE), ReloadReach.MAG_BASE)
	for m in _mag.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).layers = 1 | FIGHTER_LAYER
	_mag.visible = false
	_shell = load("res://assets/models/items/slug.glb").instantiate()
	_off_hand.add_child(_shell)
	_shell.transform = Transform3D(GunGrip.left_wrist().inverse(), Vector3.ZERO) * Transform3D(
		Basis(Vector3.RIGHT, PI / 2.0), ReloadReach.SHELL_OFFSET)
	_shell.visible = false
	for prop in [_shotgun, _shell]:
		for m in prop.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).layers = 1 | FIGHTER_LAYER
	_low = AimPitch.new()
	body.skeleton.add_child(_low)
	_low.character = self
	_low.setup(Body.BONE_PREFIX)
	_grip = GunGrip.new()
	body.skeleton.add_child(_grip)
	_grip.setup(Body.BONE_PREFIX)
	_reload = ReloadReach.new()
	body.skeleton.add_child(_reload)
	_reload.setup(Body.BONE_PREFIX)
	_play("idle", 0.0)


## Places and poses the body from the room rules: position, facing, and the
## move under way (an attack, else run, walk or an idle: idle0 after any
## move, idle once she has stood still IDLE_RELAX ticks with room round her:
## it sways, and near scenery it would clip, D-051).
func _dress(id: String) -> void:
	_outfit = id
	var folder := _default_body if id.is_empty() else id
	if not Body.has_outfit(folder):
		push_warning("Missing outfit parts in " + folder)
		folder = _default_body
	for part in Body.PARTS:
		body.swap(part,folder)
		body.parts[part].layers = 1 | FIGHTER_LAYER

func show_sim(sim, head := Vector3.INF) -> void:
	if sim.costume != _outfit:
		_dress(sim.costume)
	position = Vector3(sim.x, 0.0, sim.z)
	if sim.focus_t > 0 and body.visible and sim.tick - _ghost_tick >= GHOST_EVERY:
		if sim.action != "" or position.distance_to(_ghost_at) > GHOST_MOVE:
			_ghost_tick = sim.tick
			_ghost_at = position
			Afterimage.of(body, get_parent())
	var yaw := atan2(sim.fx, sim.fz)   # the body faces +z at rest
	# Muzzle and magazine events can request multiple poses in one frame.
	var frame := Engine.get_process_frames()
	var dt := 0.0 if frame == _facing_frame or sim.freeze > 0 else get_process_delta_time()
	_facing_frame = frame
	var hit: bool = sim.hurt_n != _hurt_n
	var reacting: bool = hit or sim.hurt > 0 or sim.dead_t > 0 or sim.floored > 0
	var reset: bool = _facing_room != sim.room_id or (sim.aiming and not reacting)
	rotation.y = _facing.step(yaw, dt, hit, sim.dead_t > 0 or sim.floored > 0, reset)
	_facing_room = sim.room_id
	var worn: bool = sim.armored if armor_shown == null else armor_shown
	show_armor(worn)
	_show_gun(sim, head)
	if not worn:
		_show_bare(sim)
		return
	_trail.active = sim.action != ""
	_player.speed_scale = 0.0 if sim.freeze > 0 else 1.0   # hit-stop (D-056)
	if sim.moving and sim.freeze == 0 and sim.action == "":   # getting up to pace or skidding: the stride keeps up with her (D-238)
		_player.speed_scale = maxf(sim.pace, MIN_PACE)
	_flinch.hold = sim.freeze > 0
	if sim.hurt_n != _hurt_n:   # a blow landed (D-109): she reels, or falls when her life is out
		_hurt_n = sim.hurt_n
		_play("fall" if sim.dead_t > 0 or sim.floored > 0 else "react_high", REACT_BLEND)   # (floored by a heavy blow too, D-331)
		_player.seek(0.0, true)
		_flinch.jolt(1.3, 1.0 if _hurt_n % 2 == 0 else -1.0)
		_strike = true   # blends out like a strike
	if sim.kip_t > 0:   # the kip up (D-362): its clip from the top, at the sim's place in it
		if sim.kip_n != _kip_n:
			_kip_n = sim.kip_n
			_play("kip_up", KIP_BLEND)
			_player.seek(0.0, true)
			_strike = true   # blends out like a strike
		if sim.freeze == 0:
			_follow(float(sim.kip_t), 1.0)
		return
	if sim.floored > 0:   # floored (D-331): her fall, a beat down, then the fall played back, at the sim's place in it
		if _anim != "fall":
			_play("fall", REACT_BLEND)
		var c: float = RoomSim.floor_clip(sim.floored)
		_player.speed_scale = 0.0 if sim.freeze > 0 else (RoomSim.floor_clip(sim.floored + 1) - c) * 60.0
		if absf(_player.current_animation_position - c) > DRIFT:
			_player.seek(c, true)
		return
	if sim.hurt > 0 or sim.dead_t > 0:
		if sim.freeze > 0:
			position += Vector3(sim.fx, 0.0, sim.fz) * SHAKE * (float(sim.freeze) / RoomSim.HURT_STOP) * (1.0 if sim.freeze % 2 == 0 else -1.0)
		elif sim.hurt > 0:   # the stagger at the sim's pace: a quick snap back, then the rest (D-127)
			var ht: int = RoomSim.HURT_TICKS - sim.hurt
			_follow(RoomSim.hurt_pos(ht), RoomSim.hurt_pos(ht + 1) - RoomSim.hurt_pos(ht))
		return
	if sim.dodge != "":   # a dodge (D-159): its clip from the top, at the sim's place in it
		if sim.dodge_n != _dodge_n:
			_dodge_n = sim.dodge_n
			_play(sim.dodge, DODGE_BLEND)
			_player.seek(0.0, true)
			_strike = true   # blends out like a strike
		if sim.freeze == 0:
			_follow(float(sim.dodge_t), 1.0)
		return
	if sim.blocking:   # her block (D-349): the fight stance, fists up, held still; a blocked blow jolts her
		if sim.block_n != _block_n:
			_block_n = sim.block_n
			_flinch.jolt(0.6, 1.0 if _block_n % 2 == 0 else -1.0)
		if _anim != "combat_idle" or not _blocked:
			_play("combat_idle", BLOCK_BLEND)
			_player.seek(BLOCK_AT, true)
			_block_t = 0.0
		_blocked = true
		_block_t += get_process_delta_time()
		_player.speed_scale = 1.0 if _block_t < BLOCK_BLEND + 0.03 else 0.0   # (held still once blended in: the blend runs at the player's speed)
		_strike = false
		return
	_blocked = false
	if sim.action != "":
		if sim.action_n != _action_n:
			_action_n = sim.action_n
			_play(sim.action, CHAIN_BLEND if _strike else INTO_STRIKE)
			_player.seek(0.0, true)
			_strike = true
			_land_was = -1.0
		var at: float = RoomSim.clip_pos(sim.action, sim.action_t, sim.attacks)
		if LANDS.has(sim.action):
			if _land_was >= 0.0 and _land_was < LANDS[sim.action] and at >= LANDS[sim.action]:
				landed.emit()
			_land_was = at
		if sim.freeze > 0:
			# Hold the actual contact frame even if the last render was early.
			if not is_equal_approx(_player.current_animation_position, at / 60.0):
				_player.seek(at / 60.0, true)
		else:
			_follow(at, RoomSim.clip_pos(sim.action, sim.action_t + 1, sim.attacks) - at)
		return
	var want: String
	if sim.moving:
		want = "run" if sim.running else "walk"
	else:
		want = "idle" if sim.relaxed else "idle0"
	if sim.moving and sim.back and sim.strafe != 2:   # backing away from an opponent: its own clips (D-159)
		want = "walk_back"
	if sim.injured():   # the injured set, when her status is DANGER (D-112)
		want += "_hurt"
	elif sim.stop_t > 0:   # pulling up from a run (D-247)
		want = "run_stop"
	elif sim.moving and sim.strafe != 0:   # sidestepping round an opponent (D-247)
		want = ["sidestep_left", "", "sidestep_right", "step_back"][sim.strafe + 1]   # or backing off in the stance (D-255)
	elif want == "idle0" and sim.guard_index >= 0:   # squared up to an opponent (D-247)
		want = "combat_idle"
	if sim.aiming:   # the gun is up (D-141)
		want = ["gun_left", "gun_back", "gun_aim", "gun_walk", "gun_right"][sim.aim_move + 2]   # (sideways: D-364)
		if sim.equipped == "shotgun":
			want = want.replace("gun_", "gun_slug_")
	elif sim.think_t > 0:   # X three times with nothing to use: she stops to think (D-269)
		want = "think"
	if STEPS.has(_anim) and want == _anim:   # a foot came down since last frame
		var now := _player.current_animation_position
		if _step_at >= 0.0:
			for t in STEPS[_anim]:
				if _passed(_step_at, now, t, _player.speed_scale < 0.0):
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
	if _anim == "run_stop" and want == _anim and sim.freeze == 0:   # in step with its travel in the game (D-247)
		_follow(float(sim.stop_t - 1) * RoomSim.STOP_RATE, RoomSim.STOP_RATE)
	elif (_anim.begins_with("sidestep") or _anim == "step_back") and want == _anim and sim.freeze == 0:
		_follow(sim.strafe_pos, sim.strafe_rate)
	elif _anim in ["gun_left", "gun_right", "gun_slug_left", "gun_slug_right"] and want == _anim and sim.freeze == 0:   # in step with her sideways travel (D-364)
		_follow(sim.aim_pos, sim.aim_rate)


## Both grips rotate with the spine and arms about the shooter.
static func target_pitch(distance: float, height: float, shotgun := false) -> float:
	var level := SHOTGUN_Y if shotgun else MUZZLE_Y
	return clampf(atan2(level - height, maxf(distance, 0.3)), -HIGH_MAX, LOW_MAX)


func _show_gun(sim, head: Vector3) -> void:
	var shotgun: bool = sim.equipped == "shotgun"
	var raised: bool = sim.aiming and sim.aim_t >= GUN_SHOWN and body.visible
	_gun.visible = raised and not shotgun
	_shotgun.visible = raised and shotgun
	_reload.shotgun = shotgun
	_grip.shotgun = shotgun
	_reload.pump_offset = ReloadReach.pump_travel(sim.shot_cool) if shotgun else 0.0
	_fore_end.position.z = _reload.pump_offset
	if sim.shot_n != _shot_n:
		_shot_n = sim.shot_n
		_recoil = 1.0
		_flinch.jolt(0.3, 0.0)
	_recoil = maxf(_recoil - RECOIL_FALL * get_process_delta_time(), 0.0)
	_grip.amount = move_toward(_grip.amount, 1.0 if sim.aiming else 0.0, get_process_delta_time() / GUN_BLEND)
	_reload.at = 1.0 - float(sim.reload_t) / (RoomSim.LOAD_SLUG if shotgun else RoomSim.RELOAD_TICKS) if sim.reload_t > 0 else 0.0
	var want := 0.0
	if sim.aiming and sim.aim_at >= 0:
		if not head.is_finite():
			var fallback = sim.aim_low()
			if fallback != null:
				head = fallback
		if head.is_finite():
			want = target_pitch(Vector2(head.x - sim.x, head.z - sim.z).length(), head.y, shotgun)
	_low.pitch = lerpf(_low.pitch, want, 1.0 - exp(-AIM_EASE * get_process_delta_time()))
	var face := Basis(Vector3.UP, atan2(sim.fx, sim.fz))
	_grip.frame = face * Basis(Vector3.RIGHT, _low.pitch - deg_to_rad(RECOIL_DEG) * _recoil * _recoil)
	_grip.trigger = smoothstep(0.0, 0.5, _recoil)
	_grip.reload_at = _reload.at
	_reload.frame = _grip.frame
	_reload.amount = _grip.amount
	_reload.kick = _recoil
	_mag.visible = _gun.visible and _reload.at >= MAG_FROM and _reload.at < MAG_TO
	_shell.visible = _shotgun.visible and _reload.at >= 0.34 and _reload.at < float(RoomSim.SLUG_SEAT) / RoomSim.LOAD_SLUG
	if _mag.visible:
		_mag.position = GunGrip.left_wrist().inverse() * ReloadReach.magazine_offset(_reload.at)


## Barrel direction before the recoil kicks in.
func aim_direction(fx: float, fz: float) -> Vector3:
	return Vector3(fx * cos(_low.pitch), -sin(_low.pitch), fz * cos(_low.pitch)).normalized()


## Where the gun's muzzle is, in world space.
func muzzle() -> Vector3:
	if _shotgun.visible:
		return _shotgun.global_transform * Vector3(0, 0.022, 0.595)
	return _gun.global_transform * BARREL


## Where its casings come out.
func port() -> Vector3:
	if _shotgun.visible:
		return _shotgun.global_transform * Vector3(-0.032, 0.014, 0.145)
	return _gun.global_transform * PORT


## The foot of the gun's grip, where its magazine drops out (D-168).
func mag_well() -> Vector3:
	return _gun.global_position + _gun.global_basis.orthonormalized() * ReloadReach.WELL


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
			for i in (m as MeshInstance3D).get_surface_override_material_count():   # her latex reflects the room on this body too
				var mat := (m as MeshInstance3D).get_active_material(i)
				if mat is BaseMaterial3D:
					(m as MeshInstance3D).set_surface_override_material(i, Body.with_latex(mat))
		_bare_player.play("idle")
		_bare_anim = "idle"
	if _bare != null:
		_bare.visible = not on
	_contact.skeleton = _bare.find_child("Skeleton3D", true, false) if _bare != null and _bare.visible else body.skeleton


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
	if sim.think_t > 0 and _bare_player.has_animation("think"):   # (D-269)
		want = "think"
	if want != _bare_anim:
		_bare_player.play(want, LOOP_BLEND)
		_bare_anim = want
		_bare_step = -1.0
	_bare_player.speed_scale = maxf(sim.pace, MIN_PACE) if sim.moving else 1.0
	if BARE_STEPS.has(want):   # her steps sound here too (D-117)
		var now := _bare_player.current_animation_position
		if _bare_step >= 0.0:
			for t in BARE_STEPS[want]:
				if _passed(_bare_step, now, t, _bare_player.speed_scale < 0.0):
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


## Whether a looping clip went past time `t` between `was` and `now`, playing
## forward or (`backward`) in reverse; either way it may have looped.
static func _passed(was: float, now: float, t: float, backward: bool) -> bool:
	if backward:
		return (now <= t and t < was) if now <= was else (t < was or t >= now)
	return (was < t and now >= t) if now >= was else (t > was or t <= now)


func _play(n: String, blend: float) -> void:
	_player.play(n, blend if _anim != "" else 0.0)
	_anim = n
