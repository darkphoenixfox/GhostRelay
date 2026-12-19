## A gunshot's muzzle flash (D-315): for two or three frames a plume of burning
## gas out of the barrel (two crossed sprites along it, so it reads from any
## camera) with a star of fire at the muzzle, and a warm light that lights the
## characters and the things nearby; then a few sparks of burning powder and a
## thin wisp of smoke that drifts up. Sprites: scripts/tools/gen_muzzle.py.
## View only.
extends Node3D

const SIDE_TEX = preload("res://assets/textures/fx/muzzle_side.png")
const FRONT_TEX = preload("res://assets/textures/fx/muzzle_front.png")
const SPARK_TEX = preload("res://assets/textures/fx/spark.png")
const SMOKE_TEX = preload("res://assets/textures/fx/smoke.png")
const FIGHTER_LAYER := 2
const FIXED_LAYER := 1024       # ItemView.FIXED_LAYER: the things that stand still are lit too
const LIFE := 0.055             # s: the flash itself, about three frames
const LENGTH := 0.6             # m: the plume, at its average
const LIGHT_COLOR := Color(1.0, 0.68, 0.32)
const LIGHT_ENERGY := 9.0
const LIGHT_RANGE := 4.5

const SHADER := """
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D tex : source_color, filter_linear;
uniform vec2 cell = vec2(0.0);    // which of the sheet's 2 x 2 variants
uniform float fade = 1.0;
uniform float boost = 1.6;        // brighter than white where it is white-hot
void fragment() {
	vec4 c = texture(tex, (UV + cell) * 0.5);
	ALBEDO = c.rgb * fade * boost;
	ALPHA = 1.0;
}
"""

var _shader: Shader
var _flashes: Array = []       # [Node3D, [ShaderMaterial...], OmniLight3D, age]


func _ready() -> void:
	_shader = Shader.new()
	_shader.code = SHADER


## A shot from the muzzle at `at`, the barrel pointing along `dir` (unit).
func fire(at: Vector3, dir: Vector3) -> void:
	var root := Node3D.new()
	add_child(root)
	var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	var side := dir.cross(up).normalized()
	var ups := side.cross(dir).normalized()
	var mats: Array = []
	var length := LENGTH * randf_range(0.75, 1.25)
	var roll := randf_range(-0.4, 0.4)
	# The plume: two sprites at right angles about the barrel's line, starting at the muzzle.
	for k in 2:
		var q := MeshInstance3D.new()
		var m := QuadMesh.new()
		m.size = Vector2(length, length * 0.62)
		m.center_offset = Vector3(length * 0.5, 0.0, 0.0)
		q.mesh = m
		var a := roll + k * PI * 0.5
		var y := ups.rotated(dir, a)
		var z := dir.cross(y).normalized()
		q.transform = Transform3D(Basis(dir, y, z), at)
		q.material_override = _material(SIDE_TEX, mats)
		_layer(q)
		root.add_child(q)
	# The star at the muzzle, facing the camera.
	var s := MeshInstance3D.new()
	var sm := QuadMesh.new()
	sm.size = Vector2.ONE * length * 0.62
	s.mesh = sm
	s.position = at + dir * 0.02
	var smat := _material(FRONT_TEX, mats)
	smat.shader = null
	var bill := Shader.new()
	bill.code = SHADER.replace("void fragment() {", "void vertex() {\n\tMODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);\n}\nvoid fragment() {")
	smat.shader = bill
	smat.set_shader_parameter("tex", FRONT_TEX)
	smat.set_shader_parameter("cell", Vector2(randi() % 2, randi() % 2))
	s.material_override = smat
	_layer(s)
	root.add_child(s)
	# The light it throws, a moment long.
	var l := OmniLight3D.new()
	l.position = at + dir * 0.15
	l.light_color = LIGHT_COLOR
	l.light_energy = LIGHT_ENERGY
	l.omni_range = LIGHT_RANGE
	l.omni_attenuation = 1.2
	l.light_cull_mask = FIGHTER_LAYER | FIXED_LAYER   # not the shadow catcher: it would darken the room
	l.shadow_enabled = false
	root.add_child(l)
	_flashes.append([root, mats, l, 0.0])
	_sparks(at, dir)
	_smoke(at + dir * 0.06, dir)


func _process(dt: float) -> void:
	for i in range(_flashes.size() - 1, -1, -1):
		var f: Array = _flashes[i]
		f[3] += dt
		var k := clampf(1.0 - f[3] / LIFE, 0.0, 1.0)
		for m in f[1]:
			(m as ShaderMaterial).set_shader_parameter("fade", k * k)
		(f[2] as OmniLight3D).light_energy = LIGHT_ENERGY * k
		if k <= 0.0:
			(f[0] as Node3D).queue_free()
			_flashes.remove_at(i)


func _material(tex: Texture2D, mats: Array) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("tex", tex)
	m.set_shader_parameter("cell", Vector2(randi() % 2, randi() % 2))
	mats.append(m)
	return m


func _layer(g: GeometryInstance3D) -> void:
	g.layers = 1 | FIGHTER_LAYER
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A blow turned aside on her armour (D-367): at `at` a shower of white-hot
## sparks off the metal, thrown up and out to both sides of the blow's line
## `dir` (unit, level), falling as they cool, and a moment of their light.
func clash(at: Vector3, dir: Vector3) -> void:
	var root := Node3D.new()
	add_child(root)
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = LIGHT_COLOR
	l.light_energy = LIGHT_ENERGY
	l.omni_range = 3.0
	l.omni_attenuation = 1.2
	l.light_cull_mask = FIGHTER_LAYER | FIXED_LAYER
	l.shadow_enabled = false
	root.add_child(l)
	_flashes.append([root, [], l, 0.0])
	var side := dir.cross(Vector3.UP).normalized()
	for k in 3:   # to each side, and back toward the attacker
		var p := CPUParticles3D.new()
		p.one_shot = true
		p.explosiveness = 0.95
		p.amount = 16
		p.lifetime = 0.45
		p.lifetime_randomness = 0.6
		p.direction = ((side if k == 0 else (-side if k == 1 else dir)) + Vector3(0, 0.7, 0)).normalized()
		p.spread = 38.0
		p.initial_velocity_min = 2.0
		p.initial_velocity_max = 7.5
		p.damping_min = 3.0
		p.damping_max = 7.0
		p.gravity = Vector3(0, -9.0, 0)
		p.particle_flag_align_y = true
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		ramp.colors = PackedColorArray([Color(1.8, 1.6, 1.2), Color(1.3, 0.6, 0.15), Color(0.5, 0.1, 0.0, 0.0)])
		p.color_ramp = ramp
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		var m := CylinderMesh.new()
		m.top_radius = 0.004
		m.bottom_radius = 0.004
		m.height = 0.09
		m.radial_segments = 4
		m.rings = 1
		m.material = mat
		p.mesh = m
		_layer(p)
		p.position = at
		add_child(p)
		p.emitting = true
		get_tree().create_timer(1.0).timeout.connect(p.queue_free)


## Burning grains of powder: a few white-hot sparks thrown on ahead, quickly gone.
func _sparks(at: Vector3, dir: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 7
	p.lifetime = 0.22
	p.lifetime_randomness = 0.5
	p.direction = dir
	p.spread = 14.0
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 9.0
	p.damping_min = 12.0
	p.damping_max = 18.0
	p.gravity = Vector3(0, -3.0, 0)
	p.particle_flag_align_y = true
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	ramp.colors = PackedColorArray([Color(1.6, 1.3, 0.8), Color(1.2, 0.5, 0.12), Color(0.5, 0.1, 0.0, 0.0)])
	p.color_ramp = ramp
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var m := CylinderMesh.new()
	m.top_radius = 0.003
	m.bottom_radius = 0.003
	m.height = 0.06
	m.radial_segments = 4
	m.rings = 1
	m.material = mat
	p.mesh = m
	_layer(p)
	p.position = at
	add_child(p)
	p.emitting = true
	get_tree().create_timer(0.5).timeout.connect(p.queue_free)


## A thin wisp of smoke that drifts on a little and rises, thinning out.
func _smoke(at: Vector3, dir: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = 5
	p.lifetime = 1.3
	p.lifetime_randomness = 0.3
	p.direction = dir
	p.spread = 18.0
	p.initial_velocity_min = 0.25
	p.initial_velocity_max = 0.7
	p.damping_min = 0.6
	p.damping_max = 1.0
	p.gravity = Vector3(0, 0.22, 0)
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.06
	p.scale_amount_max = 0.1
	var sc := Curve.new()          # it spreads as it thins
	sc.add_point(Vector2(0, 0.6))
	sc.add_point(Vector2(1, 2.6))
	p.scale_amount_curve = sc
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	ramp.colors = PackedColorArray([Color(0.55, 0.53, 0.5, 0.0), Color(0.55, 0.53, 0.5, 0.22), Color(0.5, 0.5, 0.5, 0.0)])
	p.color_ramp = ramp
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = SMOKE_TEX
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.uv1_scale = Vector3(0.5, 0.5, 1.0)   # one of the sheet's four puffs
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var m := QuadMesh.new()
	m.size = Vector2.ONE
	m.material = mat
	p.mesh = m
	_layer(p)
	p.position = at
	add_child(p)
	p.emitting = true
	get_tree().create_timer(2.0).timeout.connect(p.queue_free)
