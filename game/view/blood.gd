## Blood for hits on organic enemies (D-039): a spray of droplets thrown the
## way the blow went, a brief red mist, and splatters landing on the floor a
## moment later (they stay until the room changes). A body that goes down
## bleeds a pool where it falls. CPUParticles3D, as PinGames learnt that small
## GPU emitters can stall in a SubViewport.
extends Node3D

const SPLATS := 6                 # assets/textures/fx/blood_splat_<n>.png (scripts/tools/gen_blood.py)
const MAX_SPLATS := 40
const SPLAT_SHADER = preload("res://game/view/shaders/blood_splat.gdshader")
const FIGHTER_LAYER := 2          # droplets are lit like the characters, by the room's lights

var _drop_mat: StandardMaterial3D
var _mist_mat: StandardMaterial3D
var _masks: Array = []
var _splats: Array = []


func _ready() -> void:
	_drop_mat = StandardMaterial3D.new()
	_drop_mat.albedo_color = Color(0.3, 0.01, 0.01)
	_drop_mat.roughness = 0.15          # wet
	_drop_mat.metallic_specular = 0.8
	_drop_mat.vertex_color_use_as_albedo = true
	_mist_mat = StandardMaterial3D.new()
	_mist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mist_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_mist_mat.vertex_color_use_as_albedo = true
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	g.gradient = grad
	_mist_mat.albedo_texture = g
	for i in SPLATS:
		_masks.append(load("res://assets/textures/fx/blood_splat_%d.png" % i))


## A hit at `at`, the blow travelling along `dir` (on the floor, unit).
## `floor_ok(x, z)` says whether a splat may land there.
func hit(at: Vector3, dir: Vector2, heavy: bool, floor_ok: Callable) -> void:
	var d3 := Vector3(dir.x, 0.0, dir.y)
	_spray(at, d3, heavy)
	_mist(at, d3, heavy)
	var n := 3 if heavy else 1 + randi() % 2
	for i in n:
		var dist := randf_range(0.35, 1.3 if heavy else 0.9)
		var side := randf_range(-0.35, 0.35)
		var p := Vector2(at.x, at.z) + dir * dist + Vector2(-dir.y, dir.x) * side
		if floor_ok.call(p.x, p.y):
			var size := randf_range(0.5, 0.95) * (1.3 if heavy else 1.0)
			_splat(Vector3(p.x, 0.0, p.y), dir, size, 0.18 + dist * 0.12)


## The body went down for good: once it has landed (its death clip, ~2 s) a
## pool spreads slowly under it.
func pool(at: Vector3, dir: Vector2) -> void:
	_splat(at, dir, 1.7, 2.1, 6.0)


func clear() -> void:
	for s in _splats:
		if is_instance_valid(s):
			s.queue_free()
	_splats.clear()


func _spray(at: Vector3, d: Vector3, heavy: bool) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = 110 if heavy else 55
	p.lifetime = 0.9
	p.direction = (d + Vector3(0, 0.35, 0)).normalized()
	p.spread = 26.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 6.5 if heavy else 4.5
	p.gravity = Vector3(0, -9.8, 0)
	p.damping_min = 0.3
	p.damping_max = 1.0
	p.particle_flag_align_y = true      # droplets stretch along their flight
	p.scale_amount_min = 0.25
	p.scale_amount_max = 1.2
	p.color = Color(1, 1, 1)
	var ramp := Gradient.new()            # each droplet's shade, dark to fresh red
	ramp.set_color(0, Color(0.45, 0.02, 0.02))
	ramp.set_color(1, Color(0.9, 0.06, 0.05))
	p.color_initial_ramp = ramp
	var m := SphereMesh.new()
	m.radius = 0.016             # readable at the fixed cameras' distance
	m.height = 0.11              # stretched along the flight
	m.radial_segments = 6
	m.rings = 3
	m.material = _drop_mat
	p.mesh = m
	p.layers = 1 | FIGHTER_LAYER
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = at
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.5).timeout.connect(p.queue_free)


func _mist(at: Vector3, d: Vector3, heavy: bool) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 16 if heavy else 9
	p.lifetime = 0.5
	p.direction = d
	p.spread = 60.0
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 1.2
	p.gravity = Vector3(0, -0.6, 0)
	p.damping_min = 1.5
	p.damping_max = 2.5
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var sc := Curve.new()                  # puffs out, then thins away
	sc.add_point(Vector2(0, 0.5))
	sc.add_point(Vector2(1, 1.6))
	p.scale_amount_curve = sc
	var cr := Gradient.new()
	cr.set_color(0, Color(0.75, 0.05, 0.04, 0.9))
	cr.set_color(1, Color(0.3, 0.0, 0.0, 0.0))
	p.color_ramp = cr
	var q := QuadMesh.new()
	q.size = Vector2(0.45, 0.45) * (1.4 if heavy else 1.0)
	q.material = _mist_mat
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = at
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)


## A splatter on the floor at `at`, landing after `delay` s and spreading over `grow` s.
func _splat(at: Vector3, dir: Vector2, size: float, delay: float, grow: float = 0.2) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.orientation = PlaneMesh.FACE_Y
	mi.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = SPLAT_SHADER
	mat.set_shader_parameter("mask", _masks[randi() % _masks.size()])
	mat.set_shader_parameter("fade", 0.0)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at + Vector3(0, 0.004 + 0.0005 * (_splats.size() % 8), 0)   # stacked, never fighting
	# Turned so its thrown side points the way the blow went (the masks throw along +u at angle 0
	# in a random direction: a random turn reads as natural).
	mi.rotation.y = randf_range(0.0, TAU)
	add_child(mi)
	_splats.append(mi)
	while _splats.size() > MAX_SPLATS:
		var old = _splats.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	mi.scale = Vector3.ONE * 0.5
	var tw := mi.create_tween()
	tw.tween_interval(delay)
	tw.tween_method(func(v: float): mat.set_shader_parameter("fade", v), 0.0, 1.0, minf(grow, 0.25))
	tw.parallel().tween_property(mi, "scale", Vector3.ONE, grow).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
