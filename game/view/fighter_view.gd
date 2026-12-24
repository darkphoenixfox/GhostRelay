## A fighter drawn as a part-built body (D-013) playing the moves made by
## scripts/tools/make_anims.py (D-015). It has the same show_fighter() / flash()
## as the placeholder rig, so the main view can use either. A move starts when
## the sim's state starts and runs at the sim's pace: it freezes in hitstop, and
## the moves were keyed on the sim's ticks, so a punch lands when the sim hits.
## With sprite_look (--gr-sprite, D-016) it is shaded in flat toon bands with an
## ink outline, and its pose changes only SPRITE_FPS times a second with no
## blending, as a sprite's frames do.
extends Node3D

const Body = preload("res://game/view/body.gd")
const ANIMS := "res://assets/models/anims/fighter.glb"
const LOOPS := ["idle", "idle0", "walk", "run", "idle_hurt", "idle0_hurt", "walk_hurt", "run_hurt", "gun_aim", "gun_walk", "gun_back", "walk_back", "walk_back_hurt", "gun_left", "gun_right", "combat_idle", "sidestep_left", "sidestep_right", "step_back"]
const BLEND := 0.07
const LOOP_BLEND := 0.25      # idle <-> walk eases over this long (D-020)
const TURN_YAW := 80.0        # facing along the street, 10 degrees toward the camera (D-019)
const WALK_TURN := 50.0       # walking up or down the street turns the body this far at most
const TURN_RATE := 14.0
const WALK_SPEED := 2.6       # the walk's stride matches this speed (Sim.WALK_X)
const SPRITE_FPS := 15.0      # the sprite look's frame rate: every 4th sim tick
const FIGHTER_LAYER := 2     # render layer 2: the fighters, lit by their own lights
const OUTLINE = preload("res://game/view/shaders/outline.gdshader")

static var _library: AnimationLibrary

var sprite_look := false

var body: Node3D
var _player: AnimationPlayer
var _turn: Node3D
var _shadow: MeshInstance3D
var _flash_mat: StandardMaterial3D
var _flash_left := 0.0
var _anim := ""
var _last_t := 0
var _last_hurt := -1
var _pending := 0.0           # animation time not yet shown
var _frame_t := 0.0           # time since the last shown frame (sprite look)
var _yaw := TURN_YAW


func setup(who: String) -> void:
	_turn = Node3D.new()
	add_child(_turn)
	body = Body.new()
	_turn.add_child(body)
	body.build({}, who)
	_player = AnimationPlayer.new()
	var root: Node = body.get_child(0)   # the torso's scene: Armature/Skeleton3D below it
	root.add_child(_player)
	_player.root_node = NodePath("..")
	_player.add_animation_library("", _moves())
	_player.playback_default_blend_time = 0.0 if sprite_look else BLEND
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	if sprite_look:
		_toon()
	_shadow = _make_shadow()
	add_child(_shadow)
	_flash_mat = StandardMaterial3D.new()
	_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_mat.albedo_color = Color(1, 1, 1, 0.75)
	_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Its own lights, on its own render layer so they light only the body, not
	# the street: a soft key from the camera's side, so dark outfits read at
	# night, and a cool rim from behind that cuts the silhouette out.
	for m: MeshInstance3D in body.parts.values():
		m.layers = 1 | FIGHTER_LAYER
	_light(Color(0.8, 0.85, 1.0), 1.8, 3.4, Vector3(-0.6, 2.0, 1.6))
	_light(Color(0.45, 0.9, 1.0), 3.0, 2.4, Vector3(0.5, 1.9, -1.0))
	_play("idle")


## The moves, loaded once and shared by every fighter view.
static func _moves() -> AnimationLibrary:
	if _library == null:
		var scene: Node = load(ANIMS).instantiate()
		var src: AnimationPlayer = scene.find_child("AnimationPlayer", true, false)
		_library = AnimationLibrary.new()
		var evade: Node = load("res://assets/models/anims/evade.glb").instantiate()
		var followups: AnimationPlayer = evade.find_child("AnimationPlayer", true, false)
		for n in src.get_animation_list():
			if followups.has_animation(n):
				continue
			var a: Animation = src.get_animation(n).duplicate()
			a.loop_mode = Animation.LOOP_LINEAR if n in LOOPS else Animation.LOOP_NONE
			_library.add_animation(n, a)
		for n in followups.get_animation_list():
			var clip := followups.get_animation(n).duplicate() as Animation
			clip.loop_mode = Animation.LOOP_NONE
			_library.add_animation(n, clip)
		evade.free()
		var hammer: Node = load("res://assets/models/anims/hammer.glb").instantiate()
		var ground: AnimationPlayer = hammer.find_child("AnimationPlayer", true, false)
		_library.add_animation("hammer", ground.get_animation("hammer").duplicate())
		hammer.free()
		scene.free()
		for side in ["left", "right"]:   # stepping sideways with the gun up (D-364)
			if _library.has_animation("sidestep_" + side) and _library.has_animation("gun_aim"):
				_library.add_animation("gun_" + side, _gun_step(_library.get_animation("sidestep_" + side), _library.get_animation("gun_aim")))
		var rifle: Node = load("res://assets/models/anims/shotgun.glb").instantiate()
		var clips: AnimationPlayer = rifle.find_child("AnimationPlayer", true, false)
		var aim := clips.get_animation("shotgun_aim").duplicate() as Animation
		aim.loop_mode = Animation.LOOP_LINEAR
		_library.add_animation("gun_slug_aim", aim)
		for step in ["walk", "back", "left", "right"]:
			_library.add_animation("gun_slug_" + step, _gun_step(_library.get_animation("gun_" + step), aim))
		rifle.free()
	return _library


## Stepping sideways with the gun up (D-364): the sidestep's hips and legs
## under the aiming pose's body, arms and head. No clip was made for it.
static func _gun_step(step: Animation, aim: Animation) -> Animation:
	var out: Animation = step.duplicate()
	out.loop_mode = Animation.LOOP_LINEAR
	var lower := func(path: NodePath) -> bool:
		var bone := str(path.get_concatenated_subnames())
		return bone.contains("Leg") or bone.contains("Foot") or bone.contains("Toe") or bone.ends_with("Hips")
	for i in range(out.get_track_count() - 1, -1, -1):
		if not lower.call(out.track_get_path(i)):
			out.remove_track(i)
	for i in aim.get_track_count():
		if lower.call(aim.track_get_path(i)) or aim.track_get_key_count(i) == 0:
			continue
		var t := out.add_track(aim.track_get_type(i))
		out.track_set_path(t, aim.track_get_path(i))
		out.track_insert_key(t, 0.0, aim.track_get_key_value(i, 0))
	return out


func flash() -> void:
	_flash_left = 0.07
	for m in body.parts.values():
		m.material_overlay = _flash_mat


func show_fighter(f, a: Dictionary, dt: float, time: float) -> void:
	position = Vector3(f.x, f.y, -f.z)
	var want := _anim_for(f)
	var restart: bool = f.t < _last_t and not (want in LOOPS)   # the same state began again (hit again)
	if f.state == "hurt" and f.last_hurt != _last_hurt:
		restart = true
	_last_hurt = f.last_hurt
	_last_t = f.t
	if want != _anim or restart:
		var blend := BLEND
		if f.state in ["hurt", "knock"]:
			blend = 0.03
		elif want in LOOPS and _anim in LOOPS:
			blend = LOOP_BLEND
		_play(want, 0.0 if sprite_look else blend)
	# Pace: frozen in hitstop, walk cycles at the speed the body moves.
	var speed := 1.0
	if f.hitstop > 0:
		speed = 0.0
	elif _anim == "walk":
		speed = clampf(Vector2(f.vx, f.vz).length() / WALK_SPEED, 0.6, 1.3)
	_pending += dt * speed
	_frame_t += dt
	if not sprite_look or _frame_t >= 1.0 / SPRITE_FPS:
		_frame_t = fmod(_frame_t, 1.0 / SPRITE_FPS) if sprite_look else 0.0
		_player.advance(_pending)
		_pending = 0.0
	# Facing left is the whole fighter mirrored across the street, as a sprite
	# would be: the same side faces the camera, the lead hand swaps (D-015).
	# The mirror is outside the turn, so the turn is always worked out facing right.
	scale.x = 1.0 if f.facing > 0 else -1.0
	# The body faces where it walks: along the street, turning toward the
	# camera or away when it also moves in depth (D-019).
	var target := TURN_YAW
	if f.state == "walk":
		var along := absf(f.vx)
		if along > 0.05 or absf(f.vz) > 0.05:
			var heading := rad_to_deg(atan2(along, f.vz))   # 90 = along the street; less = away from the camera
			target = TURN_YAW + clampf(90.0 - heading, -WALK_TURN, WALK_TURN)
	_yaw = lerpf(_yaw, target, 1.0 - exp(-TURN_RATE * dt))
	var spin := 0.0
	if f.state == "special" and a.has("special"):
		var s: Dictionary = a.special
		spin = 720.0 * clampf(float(f.t - s.start) / float(s.active), 0.0, 1.0)
		if sprite_look:
			spin = snappedf(spin, 45.0)   # eight views round, as a sprite's spin frames
	_turn.rotation_degrees.y = _yaw + spin
	_shadow.position = Vector3(0, -f.y + 0.02, 0)
	var sh := clampf(1.0 - f.y * 0.25, 0.4, 1.0)
	_shadow.scale = Vector3(sh, sh, sh)
	var blink := false
	if f.state == "getup" or (f.invuln > 0 and f.state == "idle" and f.team == 0):
		blink = int(time * 15.0) % 2 == 0
	if f.state == "dead":
		blink = f.t > 30 and int(time * 12.0) % 2 == 0
	_turn.visible = not blink
	if _flash_left > 0.0:
		_flash_left -= dt
		if _flash_left <= 0.0:
			for m in body.parts.values():
				m.material_overlay = null


func _anim_for(f) -> String:
	match f.state:
		"idle":
			return "idle"
		"walk":
			return "walk"
		"jab1", "jab2", "hook", "kick1", "kick2", "kick3", "jump", "jump_kick", "special", "knock", "getup":
			return f.state
		"hurt":
			return "hurt" if f.last_hurt % 2 == 0 else "hurt_b"
		"down", "dead":
			return "down"
	return "idle"


func _play(n: String, blend: float = BLEND) -> void:
	_anim = n
	_pending = 0.0
	_frame_t = 0.0   # a new move shows its first frame at once
	_player.play(n, blend)
	_player.seek(0.0, true)


func _light(color: Color, energy: float, reach: float, at: Vector3) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.position = at
	l.light_cull_mask = FIGHTER_LAYER
	add_child(l)


## Flat toon bands and an ink outline on every part (the sprite look).
func _toon() -> void:
	var ink := ShaderMaterial.new()
	ink.shader = OUTLINE
	for m: MeshInstance3D in body.parts.values():
		for i in m.mesh.get_surface_count():
			var src := m.get_active_material(i)
			if not (src is BaseMaterial3D):
				continue
			var mat: BaseMaterial3D = src.duplicate()
			mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
			mat.specular_mode = BaseMaterial3D.SPECULAR_TOON
			mat.roughness = maxf(mat.roughness, 0.6)
			mat.next_pass = ink
			m.set_surface_override_material(i, mat)


func _make_shadow() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 0.55)
	mi.mesh = q
	mi.rotation_degrees.x = -90
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	var grad := Gradient.new()
	grad.set_color(0, Color(0, 0, 0, 0.6))
	grad.set_color(1, Color(0, 0, 0, 0))
	g.gradient = grad
	g.width = 32
	g.height = 32
	sm.albedo_texture = g
	mi.material_override = sm
	return mi
