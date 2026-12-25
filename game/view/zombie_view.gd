## A zombie on screen (D-037): the director's cyber zombie (D-046, built by
## scripts/tools/build_enemy.py), standing (idle) or shambling (walk) as the
## room rules say. Or the termininja (D-272): the same rules with its own body,
## set by its base.
extends Node3D

const SCENE := "res://assets/models/characters/cyberzombie/cyberzombie.glb"
const Zombie = preload("res://game/rooms/zombie.gd")
const IdleSway = preload("res://game/view/idle_sway.gd")
const HitFlinch = preload("res://game/view/hit_flinch.gd")
const ContactShadow = preload("res://game/view/contact_shadow.gd")
const RISE_HIT_BLEND := 0.2   # s: caught getting up, the stand clip eases into the hit reaction (D-304)
const FIGHTER_LAYER := 2      # lit by the room lights and casts shadows, like the player
const BLEND := 0.3
const METAL := 0.35           # scales its metal map (see _ready)
const SHAKE := 0.045          # m it jolts to and fro during hit-stop (D-056), dying away (D-127)
## When a foot comes down in its moving clips, in clip seconds (D-153), measured
## from the clip: the left foot drags forward and plants at 0.38 s, the right
## swings and plants at 2.35 s. Another enemy body gives its own times here.
const STEPS := {"walk": [0.38, 2.35]}
## The termininja's body (D-272): its model, its foot plants in its walk, and
## how much of its leap's rise is kept (the clip's leap would take its blades
## through the ceiling of most rooms).
const NINJA_SCENE := "res://assets/models/characters/termininja/termininja.glb"
const NINJA_STEPS := {"walk": [0.4, 1.08]}
const LEAP_KEEP := 0.45
## A defeated termininja smoulders (D-275): the Library's sparks and fire smoke,
## from its chest and its middle as it lies, once its body is down.
const EmitterView = preload("res://game/view/emitter_view.gd")
const WRECK := [
	{"preset": "sparks", "at": 0.35, "up": 0.3, "rate": 2.0, "size": 0.8},
	{"preset": "fire_smoke", "at": 0.0, "up": 0.2, "rate": 0.35, "size": 0.55},
]
const DRIFT := 0.05           # s the swipe's clip may be off the sim's place in it before it is put right
const HOLOGRAM = preload("res://game/view/shaders/hologram.gdshader")
const GREYWIRE = preload("res://game/view/shaders/greywire.gdshader")   # a corrupted body (D-289)
## The Tenant (D-289): her own armored body (Body + her clips), as an enemy.
## The rules name the zombie's clips; these are hers that play for them.
const Body = preload("res://game/view/body.gd")
const FighterView = preload("res://game/view/fighter_view.gd")
const TENANT_CLIPS := {"idle": "combat_idle", "walk": "walk_hurt", "hit": "react_high", "stand": "fall",
	"death": "fall", "kick_fall": "fall", "scream": "combat_idle"}
const TENANT_STEPS := {"walk": [0.45, 1.4]}
const TENANT_WALK_PLAY := 0.85
## AlterEgo (D-325): her body in blue, walking her own walk, in her stance.
const ALTER_BODY := "kunoichi_blue"
const ALTER_CLIPS := {"idle": "combat_idle", "walk": "walk", "hit": "react_high", "stand": "fall", "kick_fall": "fall",   # her own reaction to a blow, at her pace (D-327)
	"death": "fall", "scream": "combat_idle"}
const Afterimage = preload("res://game/view/afterimage.gd")
const SHADOW_EVERY := 0.05                  # s between them   # her getup clip, over the sim's rise (Zombie.ALTER_RISE_TICKS)
const ALTER_STEPS := {"walk": [0.4, 1.067]}   # her own walk's (actor_view STEPS)
const HOLO_GONE := [1.6, 1.0]  # a beaten hologram: s after the blow it starts to go, and s it takes (D-257)

var look := ""                  # its type's look, set before it is added: "hologram" for the neural training (D-257)
var base := "zombie"            # its body, set before it is added (D-272)
var model := ""                 # her body's model folder, "" for its base's (D-333)
var shadow := Afterimage.BLUE   # its shadow step's afterimages (D-333)
var _hips_bone := -1            # (the ninja: its hips, to flatten its leap)
var _hips_rest := 0.0
var _skel: Skeleton3D
var _shield: MeshInstance3D
var _baton: MeshInstance3D
var _gear_drop_from: Array[Transform3D] = []
var _gear_drop_to: Array[Transform3D] = []
var _head_bone := -1
var _alive_seen := false        # it was on its feet while shown (else it was dead when she came in)
var _dead_t := -1.0             # s since it was seen dead
var _wrecked := false           # its sparks and smoke are going
var _gone_t := -1.0             # s since a hologram was beaten, -1 while it stands

signal stepped

var _player: AnimationPlayer
var _step_at := -1.0            # how far into its moving clip it was last frame, -1 when not walking
const ALTER_LANDED := 90.0 / 60.0  # both boots back down after the fall recoil
const BLAST_RECOIL := 14.0 / 60.0  # end of the forward weight shift

var _anim := ""
const FacingBlend = preload("res://game/view/facing_blend.gd")
var _facing := FacingBlend.new()
var _hits := 0
var _attacks := 0
var _sway: SkeletonModifier3D   # life on top of its near-still idle (D-049)
var _flinch: SkeletonModifier3D # a blow's jolt through its body (D-127)
var _shadow_t := 0.0            # s to its next red afterimage (D-327)
var _stop := 1                  # the longest the hit-stop under way has been, for the shudder's fade
static var _pursuit: AnimationLibrary


## Keep the walk's planted feet. Phase-match the run's shoulders and arms
## to the walk's left foot contact, with one arm reaching more than the other.
static func _pursuit_moves(player: AnimationPlayer) -> AnimationLibrary:
	if _pursuit != null:
		return _pursuit
	var walk := player.get_animation("walk").duplicate() as Animation
	var run := player.get_animation("run")
	for i in walk.get_track_count():
		var path := walk.track_get_path(i)
		var bone := str(path.get_subname(0)).trim_prefix("mixamorig_")
		if bone == "Hips" and walk.track_get_type(i) == Animation.TYPE_POSITION_3D:
			var middle := Vector3.ZERO
			var count := walk.track_get_key_count(i)
			for j in count:
				middle += walk.track_get_key_value(i,j) as Vector3
			middle /= count
			for j in count:
				var pos: Vector3 = walk.track_get_key_value(i,j)
				pos.x = lerpf(middle.x,pos.x,.47)
				pos.y = lerpf(middle.y,pos.y,.78)
				walk.track_set_key_value(i,j,pos)
			continue
		if walk.track_get_type(i) != Animation.TYPE_ROTATION_3D:
			continue
		var weight := 0.0
		if bone.begins_with("Spine") or bone in ["Neck","Head"]:
			weight = .64
		elif bone.ends_with("Shoulder") or bone.ends_with("Arm") or bone.ends_with("Hand"):
			weight = .78 if bone.begins_with("Left") else .51
		var source := run.find_track(path,Animation.TYPE_ROTATION_3D)
		if weight == 0.0 or source < 0:
			continue
		for j in walk.track_get_key_count(i):
			var at := fposmod((walk.track_get_key_time(i,j)-.38)/walk.length*run.length+.27,run.length)
			var q: Quaternion = walk.track_get_key_value(i,j)
			walk.track_set_key_value(i,j,q.slerp(run.rotation_track_interpolate(source,at),weight))
	_pursuit = AnimationLibrary.new()
	_pursuit.add_animation("walk",walk)
	return _pursuit


static func zombie_scene(appearance: String) -> String:
	if appearance in Zombie.STAFF_BODIES:
		return "res://assets/models/characters/%s/%s.glb" % [appearance, appearance]
	return SCENE


const OFFICER_SCENE := "res://assets/models/characters/containment_officer/containment_officer.glb"


func _ready() -> void:
	var ninja := base == "ninja"
	var body: Node3D
	if base == "tenant" or base == "alter_ego":   # her own body (D-289), or in blue (D-325)
		var her := Body.new()
		add_child(her)
		if base == "alter_ego" and look == "":
			if model == "kunoichi_uber":
				her.finish = Body.Finish.GOLD
			elif model in ["", ALTER_BODY, "kunoichi_white"]:
				her.finish = Body.Finish.CHROME
		her.build({}, model if model != "" else (ALTER_BODY if base == "alter_ego" else "kunoichi"))
		_player = AnimationPlayer.new()
		her.get_child(0).add_child(_player)
		_player.root_node = NodePath("..")
		_player.add_animation_library("", FighterView._moves())
		for n in ["combat_idle", "walk_hurt", "walk"]:
			if _player.has_animation(n):
				_player.get_animation(n).loop_mode = Animation.LOOP_LINEAR
		body = her
	else:
		var scene := NINJA_SCENE if ninja else zombie_scene(model)
		if base == "boxer":
			scene = "res://assets/models/characters/boxer/boxer.glb"
		elif base == "capoeira":
			scene = "res://assets/models/characters/capoeira/capoeira.glb"
		elif base == "containment_officer":
			scene = OFFICER_SCENE
		body = load(scene).instantiate()
		var body_scale := Zombie.NINJA_SCALE if ninja else Zombie.SCALE
		if base == "capoeira":
			body_scale = Zombie.Capoeira.BODY_SCALE
		elif base in ["boxer", "containment_officer"]:
			body_scale = 1.0
		body.scale = Vector3.ONE * body_scale
		add_child(body)
		_player = body.find_child("AnimationPlayer", true, false)
		if base == "containment_officer":
			_shield = body.find_child("Riot shield", true, false) as MeshInstance3D
			_baton = body.find_child("Baton", true, false) as MeshInstance3D
		for n in ["idle", "walk", "run", "crawl", "running_crawl", "ginga_forward", "ginga_variation_1", "ginga_variation_2", "ginga_variation_3", "capoeira_demo", "shield_hold"]:
			if _player.has_animation(n):   # (the ninja has no crawls)
				_player.get_animation(n).loop_mode = Animation.LOOP_LINEAR
		if base == "zombie":
			_player.add_animation_library("pursuit",_pursuit_moves(_player))
	for m in body.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).layers = 1 | FIGHTER_LAYER
		# A staff badge can use a separate UV atlas. Keep each surface's texture.
		var mesh := m as MeshInstance3D
		for surface in mesh.get_surface_override_material_count():
			var src := mesh.get_active_material(surface) as BaseMaterial3D
			if look in ["greywire", "hologram"]:
				var fx := ShaderMaterial.new()
				fx.shader = GREYWIRE if look == "greywire" else HOLOGRAM
				if src:
					fx.set_shader_parameter("albedo_tex", src.albedo_texture)
					if look == "greywire":
						fx.set_shader_parameter("tint", src.albedo_color)
					if look == "greywire" and src.normal_texture != null:
						fx.set_shader_parameter("normal_tex", src.normal_texture)
						fx.set_shader_parameter("has_normal", true)
				mesh.set_surface_override_material(surface, fx)
			elif base not in ["alter_ego", "capoeira", "boxer", "containment_officer"] and src and (surface == 0 or src.metallic_texture != null):
				# D-046: damp the generated metal map on skin.
				var mat := src.duplicate() as BaseMaterial3D
				mat.metallic = METAL
				mesh.set_surface_override_material(surface, mat)
		if look in ["greywire", "hologram"]:
			mesh.set_instance_shader_parameter("seed", randf())
			if look == "hologram":
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sk: Skeleton3D = (body as Body).skeleton if body is Body else body.find_child("Skeleton3D", true, false)
	_skel = sk
	_head_bone = sk.find_bone("mixamorig_Head")
	if ninja:
		_hips_bone = sk.find_bone("mixamorig_Hips")
		if _hips_bone >= 0:
			_hips_rest = sk.get_bone_global_rest(_hips_bone).origin.y
	_sway = IdleSway.new()
	sk.add_child(_sway)
	_sway.setup("mixamorig_", randf())
	_flinch = HitFlinch.new()
	sk.add_child(_flinch)
	_flinch.character = self
	_flinch.setup("mixamorig_")
	_play("idle", 0.0)
	if look == "hologram":   # nothing to shade the floor
		return
	var contact := ContactShadow.new()   # so that it stands and lies on the floor (D-174)
	add_child(contact)
	contact.skeleton = sk


## Slowed by her focus (D-243) it steps less often than she does: its place
## on screen eases after the sim's at this rate a second, so it glides.
const SLOWED_EASE := 30.0
const KICK_FROM := 20.0 / 30.0   # s into the kick fall clip: the fling under way, so the blow reads at once (D-248, D-250)


## Aim a limb from the bind pose, retaining the rig's own twist and lengths.
func _suspend_limb(side: String, joint: String, tip: String, axis: Vector3) -> void:
	var bone := _skel.find_bone("mixamorig_" + side + joint)
	var end := _skel.find_bone("mixamorig_" + side + tip)
	if bone < 0 or end < 0:
		return
	var frame := _skel.get_bone_global_pose(bone)
	var dir := _skel.get_bone_global_pose(end).origin - frame.origin
	if not dir.is_zero_approx():
		frame.basis = Basis(Quaternion(dir.normalized(), axis.normalized())) * frame.basis
		_skel.set_bone_global_pose(bone, frame)


func _suspend(phase: float) -> void:
	_skel.reset_bone_poses()
	for side in ["Left", "Right"]:
		var sign_x := 1.0 if side == "Left" else -1.0
		var drift := .045 * sin(phase + sign_x)
		_suspend_limb(side, "UpLeg", "Leg", Vector3(.02 * sign_x, -1, .035))
		_suspend_limb(side, "Leg", "Foot", Vector3(.015 * sign_x, -1, -.045))
		_suspend_limb(side, "Foot", "ToeBase", Vector3(.09 * sign_x, -1, .23))
		_suspend_limb(side, "Arm", "ForeArm", Vector3((.46 + drift) * sign_x, -1, -.07))
		_suspend_limb(side, "ForeArm", "Hand", Vector3((.33 + drift) * sign_x, -1, .11))


## A suspended Relapse strikes the pane twice, then springs through it.
## Sample the same rig and move library as the live combatant.
func show_contained(t: float, phase: float) -> void:
	_sway.active = false
	if t < 0:
		_player.pause()
		_suspend(phase)
		return
	var clip := "idle"
	var at := .4
	if t >= 2.08:
		clip = "combat_idle"
		at = t-2.08
	elif t >= 1.06:
		clip = "run_kick"
		at = remap(t,1.06,2.08,.08,1.43)
	elif t >= .67:
		clip = "punch2"
		at = (t-.67)*.79
	elif t >= .21:
		clip = "punch1"
		at = (t-.21)*.46
	# Other editor-selected occupants use their own attack library.
	if not _player.has_animation(clip):
		clip = "attack" if t >= .21 and t < 2.08 and _player.has_animation("attack") else "idle"
	if not _player.is_playing() or _player.current_animation != clip:
		_player.play(clip,.07 if t >= 0 else 0.0)
	_player.speed_scale = 1.0
	_player.seek(at,true)
	# Ease from suspension into the windup before the first blow.
	if t < .21:
		_player.pause()
		var pose: Array[Transform3D] = []
		for i in _skel.get_bone_count():
			pose.append(_skel.get_bone_pose(i))
		_suspend(phase)
		for i in pose.size():
			_skel.set_bone_pose(i, _skel.get_bone_pose(i).interpolate_with(pose[i], smoothstep(0, .21, t)))


## The head joint is at the base of the skull. Follow the skull's local up
## axis even when its owner rolls or lies flat.
func shield_face_point() -> Vector3:
	if not is_instance_valid(_shield):
		return Vector3.INF
	var bounds := _shield.get_aabb()
	var center := bounds.get_center()
	center.z = bounds.end.z
	return _shield.to_global(center)


func aim_head() -> Vector3:
	if _head_bone < 0:
		return Vector3.INF
	var head := _skel.global_transform * _skel.get_bone_global_pose(_head_bone)
	return head.origin + head.basis.y.normalized() * 0.085


## Drive the existing hierarchical skin from the same world joints as props.
## Always rotate from the last authored frame, never from last tick's result.
var _landing: Array[Transform3D] = []
var _bones: Array[int] = []


func _show_remains(e) -> void:
	var b = e.remains.body
	transform = Transform3D(b.q, b.p + b.q * b.origin)
	var rag = b.rag
	if _landing.is_empty():
		_sway.active = false
		_flinch.active = false
		_play(e.fell, 0)
		_player.seek(_player.current_animation_length, true)
		_player.pause()
		for key in rag.NAMES:
			var idx := _skel.find_bone("mixamorig_" + key)
			_bones.append(idx)
			_landing.append(_skel.get_bone_global_pose(idx))
		if base == "ninja":
			_dead_t = 100.0
			_smoulder(e)
	if not rag.changed or (_resting and b.asleep and rag.ticks == 0):
		return
	_resting = b.asleep and rag.ticks == 0
	var model := global_transform.affine_inverse() * _skel.global_transform
	var local: PackedVector3Array = transform.affine_inverse() * rag.points
	for link in rag.LINKS:
		var i: int = link[0]
		var j: int = link[1]
		var start: Vector3 = rag.rest[j] - rag.rest[i]
		var finish := local[j] - local[i]
		if finish.length_squared() < 0.000001:
			continue
		var frame := model * _landing[i]
		frame.basis = Basis(Quaternion(start.normalized(), finish.normalized())) * frame.basis
		frame.origin = local[i]
		_skel.set_bone_global_pose(_bones[i], model.affine_inverse() * frame)


var _resting := false


## Keep dropped gear in world space so the fall and corpse rig cannot pull it along.
func _drop_officer_gear(e) -> void:
	var gear := [_shield, _baton]
	if _gear_drop_to.is_empty():
		var yaw := atan2(float(e.fx), float(e.fz))
		var sides := [Vector2(-0.75, -0.22), Vector2(0.57, -0.43)]
		for i in gear.size():
			var prop: MeshInstance3D = gear[i]
			var start := prop.global_transform
			var flat := Basis(Vector3.UP, yaw + (-0.23 if i == 0 else 0.82)) * Basis(Vector3.RIGHT, -PI / 2.0)
			var basis := flat.scaled(start.basis.get_scale())
			var bounds := Transform3D(basis, Vector3.ZERO) * prop.get_aabb()
			var spot: Vector2 = e.local_to_world(sides[i]) + e.settle
			var origin := Vector3(spot.x - bounds.get_center().x, 0.006 - bounds.position.y, spot.y - bounds.get_center().z)
			_gear_drop_from.append(start)
			_gear_drop_to.append(Transform3D(basis, origin))
			prop.reparent(self, true)
			prop.top_level = true
	var t := 1.0 if not e.remains.is_empty() else clampf(float(e.down_age) / 24.0, 0.0, 1.0)
	for i in gear.size():
		var pose := _gear_drop_from[i].interpolate_with(_gear_drop_to[i], t)
		pose.origin.y += sin(PI * t) * 0.13
		var prop: MeshInstance3D = gear[i]
		# A tilted edge can touch down before the centre settles.
		var bottom := (pose * prop.get_aabb()).position.y
		pose.origin.y += maxf(0.0, 0.006 - bottom)
		prop.global_transform = pose


func show_enemy(e) -> void:
	if base == "containment_officer" and e.dead and _shield != null and _baton != null:
		_drop_officer_gear(e)
	if not e.remains.is_empty():
		_show_remains(e)
		return
	var was := position
	_show_enemy(e)
	if _hips_bone >= 0 and _anim == "jump_attack":   # its leap, lower (LEAP_KEEP of its rise, D-272)
		var rise := _skel.get_bone_pose_position(_hips_bone).y - _hips_rest
		if rise > 0.0:
			position.y -= rise * (1.0 - LEAP_KEEP) * Zombie.NINJA_SCALE
	if look == "hologram" and e.dead:   # beaten: it fades out once it is down (D-257)
		_gone_t = maxf(_gone_t, 0.0) + get_process_delta_time()
		var f := 1.0 - clampf((_gone_t - HOLO_GONE[0]) / HOLO_GONE[1], 0.0, 1.0)
		for m in find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).set_instance_shader_parameter("fade", f)
		visible = f > 0.0
	if base == "ninja" and look != "hologram":   # (a beaten hologram fades out instead, D-257)
		_smoulder(e)
	_player.speed_scale *= e.pace
	if base == "alter_ego" and e.shadowing():
		_shadow_t -= get_process_delta_time()
		if _shadow_t <= 0.0:
			_shadow_t = SHADOW_EVERY
			Afterimage.of(self, get_parent(), shadow)
	else:
		_shadow_t = 0.0
	if e.pace > 0.0 and e.pace < 1.0 and e.freeze == 0:
		var k := 1.0 - exp(-SLOWED_EASE * get_process_delta_time())
		position = was.lerp(position, k)


## Lead with the torso recoil, then ease back into the regular landing pose.
static func blast_pose(ticks_left: int) -> float:
	var contact := Zombie.TENANT_FALL_TICKS / 60.0
	if ticks_left <= Zombie.NOOR_SLIDE_TICKS:
		return lerpf(ALTER_LANDED, contact, float(ticks_left) / Zombie.NOOR_SLIDE_TICKS)
	var left := float(ticks_left - Zombie.NOOR_SLIDE_TICKS) / (Zombie.TENANT_FALL_TICKS - Zombie.NOOR_SLIDE_TICKS)
	return lerpf(BLAST_RECOIL, contact, (1.0 - left) * (1.0 + left * left * left))


func _show_enemy(e) -> void:
	_sway.target = 0.0
	position = Vector3(e.x, e.blast_height(), e.z)
	var yaw := atan2(e.fx, e.fz)
	if base == "capoeira" and e.moving and e.gait == "ginga_forward":
		yaw += 0.657  # align the diagonal (-1.23, 1.59 m) stride with pursuit
	var dt: float = 0.0 if e.freeze > 0 else get_process_delta_time() * e.pace
	rotation.y = _facing.step(yaw, dt, e.hits != _hits, e.lying())
	_player.speed_scale = 0.0 if e.freeze > 0 else 1.0
	_flinch.hold = e.freeze > 0 or e.pace == 0.0
	_sway.hold = e.pace == 0.0
	_stop = maxi(_stop, e.freeze) if e.freeze > 0 else 1
	if e.freeze > 0:   # holds its pose and shudders along the blow, less each tick
		position -= Vector3(e.fx, 0.0, e.fz) * SHAKE * (float(e.freeze) / _stop) * (1.0 if e.freeze % 2 == 0 else -1.0)
	if e.rising() and base in ["capoeira", "boxer", "containment_officer"]:
		if _anim != "stand":
			_play("stand", 0.15, (292.0 if base == "capoeira" else 250.0) / e.rise_t)
		return
	if e.rising() and e.her_body():   # her fall played back, from where it lies (D-330)
		if _anim != "stand":
			_player.play("fall", 0.0)
			_anim = "stand"
		# Both states use the same clip. Drive it from the landed pose,
		# including when a camera cut or hit-stop interrupts the rise.
		_player.speed_scale = 0.0
		var progress: float = 1.0 - float(e.floor_t) / e.rise_t
		_player.seek(lerpf(ALTER_LANDED, Zombie.ALTER_RISE_FROM, progress), true)
		_hits = e.hits
		return
	if e.rising():   # gets up where the body lies (D-040)
		if _anim != "stand":
			var elapsed: int = maxi(0, e.rise_t - e.floor_t)
			_play("stand", 0.0 if elapsed > 0 else Zombie.RISE_BLEND / 60.0, Zombie.STAND_SPEED)
			_player.seek(Zombie.STAND_FROM + elapsed * Zombie.STAND_SPEED / 60.0, true)
		return
	if e.lying():   # falls back (and, the last time, stays down: D-038)
		_hits = e.hits   # (the blow that dropped it is not a fresh hit when it is up again)
		if e.her_body() and e.blast_left > 0:
			# The simulation clock carries both the position and pose through hit-stop.
			if _anim != e.fell:
				_play(e.fell, 0.05)
			_player.seek(blast_pose(e.blast_left), true)
			return
		if _anim != e.fell:
			_play(e.fell, 0.0 if e.asleep else FacingBlend.HIT_BLEND, 2.0 if base in ["capoeira", "boxer", "containment_officer"] and e.fell == "kick_fall" else 1.0)
			if e.fell == "kick_fall" and not e.her_body() and base not in ["capoeira", "boxer", "containment_officer"]:   # from where the blow lands (D-248)
				_player.seek(KICK_FROM, true)
			if e.asleep:   # lying in wait (D-197): already down, as the fall ends
				_player.seek(_player.current_animation_length, true)
		if e.her_body() and not e.dead and not e.asleep:
			# Fit the recoil into the fall, then hold the pose the reverse clip starts from.
			if e.grounded():
				_player.speed_scale = 0.0
				_player.seek(ALTER_LANDED, true)
			elif e.freeze <= 0:
				_player.speed_scale = ALTER_LANDED * 60.0 / e.fall_ticks()
		return
	if e.shield_recoil_t > 0 and e.stun > 0:
		if _anim != "shield_recoil":
			_play("shield_recoil", 0.0)
		if e.hits != _hits:
			_hits = e.hits
			_flinch.jolt(1.35, -1.0)
		_player.speed_scale = 0.0
		var elapsed: float = (Zombie.Officer.BREAK_STUN - e.shield_recoil_t) / 60.0
		_player.seek(minf(elapsed * Zombie.Officer.RECOIL_CLIP_SPEED, Zombie.Officer.RECOIL_CLIP_END), true)
		return
	if e.hits != _hits:   # a fresh hit: the reaction from the top
		_hits = e.hits
		_play("hit", RISE_HIT_BLEND if _anim == "stand" else FacingBlend.HIT_BLEND, 1.0 if e.her_body() else (2.0 if base == "capoeira" else Zombie.HIT_SPEED))
		_player.seek(0.0, true)
		# The harder the blow (the longer its stagger), the bigger the jolt; it twists a different way each time.
		_flinch.jolt(clampf(e.stun / 36.0, 0.7, 1.7), 1.0 if _hits % 2 == 0 else -1.0)
		return
	if e.stun > 0:
		return
	if e.shield_t > 0:
		_attacks = e.attacks
		var elapsed: int = Zombie.Officer.BLOCK_TICKS - e.shield_t
		if elapsed < Zombie.Officer.BLOCK_CLIP_TICKS:
			if _anim != "shield_block":
				_play("shield_block", 0.0)
			_player.speed_scale = 0.0
			_player.seek(elapsed / 60.0, true)
		elif _anim != "shield_hold":
			_play("shield_hold", 0.10)
		return
	if e.attacks != _attacks:   # a swipe (or its move, D-272), from the top (D-109)
		_attacks = e.attacks
		if e.attack_t > 0:
			_play(e.move_clip(), 0.05 if e.move.name == "shield_bash" else 0.12)
			_player.seek(0.0, true)
	if e.attack_t > 0:   # each part of the move at the pace the sim plays it (D-127)
		var baton_contact: bool = _anim == "baton_strike" and e.move.name == "baton_strike" \
			and e.attack_t >= Zombie.Officer.BATON_FIRST_TICK - 1 and e.attack_t <= Zombie.Officer.BATON_LAST_TICK
		if baton_contact:
			_player.speed_scale = 0.0
			_player.seek(e.clip_pos(e.attack_t), true)
		elif e.freeze == 0 and _anim == e.move_clip():
			var at: float = e.clip_pos(e.attack_t)
			_player.speed_scale = (e.clip_pos(e.attack_t + 1) - at) * 60.0
			if absf(_player.current_animation_position - at) > (0.017 if base == "capoeira" else DRIFT):
				_player.seek(at, true)
		return
	if base == "capoeira" and (e.roar > 0 or not e.moving):
		var stance: String = Zombie.Capoeira.STANCES[e.attacks % Zombie.Capoeira.STANCES.size()] if e.aggro else "capoeira_demo"
		if _anim != stance:
			_play(stance, BLEND)
		return
	if e.roar > 0 and base in ["boxer", "containment_officer"]:
		if _anim != "idle":
			_play("idle", BLEND)
		return
	if e.roar > 0:   # its first scream on spotting her (D-049)
		if _anim != "scream":
			_play("scream", 0.25, Zombie.NINJA_ROAR_SPEED if base == "ninja" else Zombie.ROAR_SPEED)
			_player.seek(0.0, true)
		return
	if e.moving:
		if base in ["capoeira", "boxer", "containment_officer"]:
			if _anim != e.gait:
				_play(e.gait, 0.14, e.speed)
				_step_at = -1.0
		elif _anim != "walk":
			if base == "zombie":
				_player.play("pursuit/walk",.18,Zombie.WALK_PLAY*e.speed)
				_anim = "walk"
			else:
				_play("walk", BLEND, Zombie.NINJA_WALK_PLAY if base == "ninja" else (TENANT_WALK_PLAY if base == "tenant" else 1.0))
			_step_at = -1.0
		var now := _player.current_animation_position
		if _step_at >= 0.0:
			for t in (NINJA_STEPS if base == "ninja" else (TENANT_STEPS if base == "tenant" else (ALTER_STEPS if base == "alter_ego" else STEPS))).get(_anim, []):
				if (_step_at < t and now >= t) if now >= _step_at else (t > _step_at or t <= now):   # the clip may have looped
					stepped.emit()
		_step_at = now
	elif _anim != "idle":
		_play("idle", 0.10 if _anim in ["shield_block", "shield_hold"] else BLEND)
	_sway.target = 1.0 if _anim == "idle" else 0.0


## A defeated termininja's sparks and smoke (D-275): once its body is down; at
## once, already going, if it was dead when she came in.
func _smoulder(e) -> void:
	if not e.dead:
		_alive_seen = true
		return
	if _wrecked:
		return
	_dead_t = maxf(_dead_t, 0.0) + get_process_delta_time()
	var fresh := _alive_seen
	if fresh and _dead_t < e.fall_ticks() / 60.0:
		return
	_wrecked = true
	var body: Vector2 = e.body_at()
	var along := Vector2(-e.fx, -e.fz)   # the way it lies: head furthest back
	for w in WRECK:
		var at := body + along * float(w.at)
		var em := EmitterView.new()
		em.lit = true
		add_child(em)
		em.setup({"preset": w.preset, "pos": [0, 0, 0], "rate": w.rate, "size": w.size, "cold": fresh})
		em.global_position = Vector3(at.x, float(w.up), at.y)


func _play(n: String, blend: float, speed: float = 1.0) -> void:
	_player.play(TENANT_CLIPS.get(n, n) if base == "tenant" else (ALTER_CLIPS.get(n, n) if base == "alter_ego" else n), blend, speed)
	_anim = n
