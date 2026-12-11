## Stage 1's street, the Neon Gutter (D-008, D-010): placeholder scenery built
## in code. Sim depth z runs into the screen, so the view's z is -z: the
## pavement where the fight is spans 0 to -Sim.Z_MAX, the road lies in front
## and the buildings stand behind. The layout comes from a fixed seed, so the
## street looks the same every run.
extends Node3D

const FACADE = preload("res://game/view/shaders/facade.gdshader")
const GROUND = preload("res://game/view/shaders/ground.gdshader")

const FROM_X := -18.0
const TO_X := 66.0
const FRONT_Z := -3.7        # the buildings' fronts
const NEON := [Color(1.0, 0.15, 0.7), Color(0.15, 0.9, 1.0), Color(1.0, 0.75, 0.15), Color(0.6, 0.3, 1.0),
	Color(0.2, 1.0, 0.45), Color(1.0, 0.3, 0.2)]

var _rng := RandomNumberGenerator.new()
var _flicker: Array = []      # [material, base energy, rate, phase]
var _time := 0.0


func _ready() -> void:
	_rng.seed = 2077
	_ground(GROUND, 0, Vector3((FROM_X + TO_X) * 0.5, 0, -1.6), Vector2(TO_X - FROM_X, 4.4))
	_ground(GROUND, 2, Vector3((FROM_X + TO_X) * 0.5, 0.03, 0.75), Vector2(TO_X - FROM_X, 0.35))
	_ground(GROUND, 1, Vector3((FROM_X + TO_X) * 0.5, -0.02, 6.5), Vector2(TO_X - FROM_X, 11.0))
	var x := FROM_X
	while x < TO_X:
		var w := _rng.randf_range(4.0, 8.0)
		_building(x, w)
		x += w
	for lx in range(-10, 66, 11):
		_lamp(float(lx) + _rng.randf_range(-1.0, 1.0))
	_skyline()


func _process(delta: float) -> void:
	_time += delta
	for f in _flicker:
		var m: StandardMaterial3D = f[0]
		var on := sin(_time * f[2] + f[3]) > -0.85 or fmod(_time * 7.0 + f[3], 1.0) > 0.5
		m.emission_energy_multiplier = f[1] if on else f[1] * 0.12


func _ground(shader: Shader, kind: int, at: Vector3, size: Vector2) -> void:
	var mi := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = size
	mi.mesh = p
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("kind", kind)
	mi.material_override = m
	mi.position = at
	add_child(mi)


func _emissive(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c * 0.5
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m


func _dark(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.roughness = 0.9
	return m


func _box(at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.position = at
	mi.material_override = mat
	add_child(mi)
	return mi


func _facade(at: Vector3, size: Vector2, lit: float, ground_m: float, wall: Color) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = FACADE
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("seed", _rng.randf() * 100.0)
	m.set_shader_parameter("lit_share", lit)
	m.set_shader_parameter("ground", ground_m)
	m.set_shader_parameter("wall", wall)
	mi.material_override = m
	mi.position = at
	add_child(mi)


func _building(x: float, w: float) -> void:
	var h := _rng.randf_range(8.0, 17.0)
	var cx := x + w * 0.5
	var wall := Color(0.06, 0.06, 0.1).lerp(Color(0.12, 0.07, 0.12), _rng.randf())
	_box(Vector3(cx, h * 0.5, FRONT_Z - 3.0), Vector3(w, h, 6.0), _dark(wall * 0.7))
	_facade(Vector3(cx, h * 0.5, FRONT_Z + 0.01), Vector2(w, h), _rng.randf_range(0.25, 0.6), 3.2, wall)
	# The shop floor: a lit window or a shutter, a sign band above.
	var neon: Color = NEON[_rng.randi() % NEON.size()]
	if _rng.randf() < 0.7:
		var glass := _emissive(Color(1.0, 0.8, 0.55).lerp(neon, 0.35) * 0.6, 0.35)
		_box(Vector3(cx, 1.25, FRONT_Z + 0.03), Vector3(w * 0.62, 1.9, 0.04), glass)
		_box(Vector3(cx + w * 0.36, 1.1, FRONT_Z + 0.03), Vector3(0.9, 2.2, 0.05), _dark(Color(0.03, 0.03, 0.05)))
	else:
		_box(Vector3(cx, 1.2, FRONT_Z + 0.03), Vector3(w * 0.8, 2.4, 0.06), _dark(Color(0.2, 0.2, 0.24)))
		for i in 8:
			_box(Vector3(cx, 0.2 + i * 0.29, FRONT_Z + 0.07), Vector3(w * 0.8, 0.04, 0.02), _dark(Color(0.1, 0.1, 0.12)))
	var band := _emissive(neon, 3.0)
	_box(Vector3(cx, 2.75, FRONT_Z + 0.08), Vector3(w * 0.8, 0.32, 0.08), band)
	if _rng.randf() < 0.3:
		_flicker.append([band, 3.0, _rng.randf_range(1.0, 3.0), _rng.randf() * 10.0])
	# A vertical sign sticking out over the pavement.
	if _rng.randf() < 0.55:
		var c: Color = NEON[_rng.randi() % NEON.size()]
		var sign_mat := _emissive(c, 3.5)
		var sx := x + _rng.randf_range(0.6, w - 0.6)
		var sy := _rng.randf_range(4.2, minf(h - 2.5, 7.5))
		_box(Vector3(sx, sy, FRONT_Z + 0.45), Vector3(0.12, 2.6, 0.7), _dark(Color(0.05, 0.05, 0.07)))
		_box(Vector3(sx, sy, FRONT_Z + 0.45), Vector3(0.16, 2.3, 0.08), sign_mat)
		for i in 4:
			_box(Vector3(sx, sy - 0.9 + i * 0.6, FRONT_Z + 0.45), Vector3(0.18, 0.32, 0.5), sign_mat)
		if _rng.randf() < 0.35:
			_flicker.append([sign_mat, 3.5, _rng.randf_range(0.7, 2.0), _rng.randf() * 10.0])


func _lamp(x: float) -> void:
	var pole := _dark(Color(0.15, 0.15, 0.18))
	_box(Vector3(x, 2.4, 0.95), Vector3(0.12, 4.8, 0.12), pole)
	_box(Vector3(x, 4.75, 0.55), Vector3(0.12, 0.1, 0.9), pole)
	var c := Color(0.75, 0.85, 1.0) if _rng.randf() < 0.6 else Color(1.0, 0.45, 0.85)
	_box(Vector3(x, 4.66, 0.2), Vector3(0.4, 0.08, 0.26), _emissive(c, 4.0))
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = 2.2
	l.omni_range = 7.5
	l.omni_attenuation = 1.2
	l.position = Vector3(x, 4.3, 0.0)
	add_child(l)


## Towers far behind the street, dim, in the haze.
func _skyline() -> void:
	var x := FROM_X - 20.0
	while x < TO_X + 30.0:
		var w := _rng.randf_range(6.0, 14.0)
		var h := _rng.randf_range(25.0, 70.0)
		var z := _rng.randf_range(-32.0, -60.0)
		var wall := Color(0.05, 0.04, 0.09)
		_box(Vector3(x + w * 0.5, h * 0.5, z - 4.0), Vector3(w, h, 8.0), _dark(wall))
		_facade(Vector3(x + w * 0.5, h * 0.5, z + 0.01), Vector2(w, h), _rng.randf_range(0.15, 0.35), 0.0, wall)
		if _rng.randf() < 0.3:
			var c: Color = NEON[_rng.randi() % NEON.size()]
			_box(Vector3(x + w * 0.5, h + 0.6, z), Vector3(w * 0.7, 0.5, 0.3), _emissive(c, 5.0))
		x += w + _rng.randf_range(-2.0, 4.0)
