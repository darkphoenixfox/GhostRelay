## A placeholder fighter (D-008): a body of boxes on joints, posed from
## game/view/poses.gd and blended in code. One rig per sim Fighter; show() is
## called every frame with it. Rotations of the whole body come from the
## fighter's facing, the "tilt" of knockdowns and the special's spin.
extends Node3D

const Poses = preload("res://game/view/poses.gd")

const HIP_Y := 0.95
const WALK_FPS := 8.0        # walk frames a second (stepped, like sprite frames)
const TURN_YAW := 22.0       # a side-on body turns this far toward the camera

const STYLES := {
	"player": {"body": Color(0.13, 0.15, 0.2), "armour": Color(0.62, 0.68, 0.78), "skin": Color(0.62, 0.68, 0.78),
		"glow": Color(0.2, 0.95, 1.0), "boots": Color(0.08, 0.09, 0.12)},
	"punk": {"body": Color(0.24, 0.1, 0.22), "armour": Color(0.12, 0.1, 0.12), "skin": Color(0.78, 0.56, 0.46),
		"glow": Color(1.0, 0.18, 0.75), "boots": Color(0.1, 0.08, 0.08)},
}

var kind := "player"
var joints := {}
var _body: Node3D
var _hips: Node3D
var _shadow: MeshInstance3D
var _glow_mat: StandardMaterial3D
var _flash_mat: StandardMaterial3D
var _meshes: Array[MeshInstance3D] = []
var _cur := {}
var _flash_left := 0.0
var _glow_energy := 2.2


func setup(k: String) -> void:
	kind = k
	var st: Dictionary = STYLES[k]
	var body_mat := _mat(st.body)
	var armour_mat := _mat(st.armour)
	var skin_mat := _mat(st.skin)
	var boots_mat := _mat(st.boots)
	_glow_mat = StandardMaterial3D.new()
	_glow_mat.albedo_color = st.glow
	_glow_mat.emission_enabled = true
	_glow_mat.emission = st.glow
	_glow_mat.emission_energy_multiplier = _glow_energy
	_flash_mat = StandardMaterial3D.new()
	_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_mat.albedo_color = Color(1, 1, 1, 0.85)
	_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_shadow = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 0.55)
	_shadow.mesh = q
	_shadow.rotation_degrees.x = -90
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
	_shadow.material_override = sm
	add_child(_shadow)

	_body = Node3D.new()
	add_child(_body)
	_hips = _joint(_body, "hips", Vector3(0, HIP_Y, 0))
	_box(_hips, Vector3(0.22, 0.18, 0.36), Vector3.ZERO, body_mat)
	var waist := _joint(_hips, "waist", Vector3(0, 0.08, 0))
	_box(waist, Vector3(0.28, 0.44, 0.46), Vector3(0, 0.24, 0), body_mat)
	_box(waist, Vector3(0.3, 0.16, 0.5), Vector3(0, 0.4, 0), armour_mat)   # shoulders / collar
	_box(waist, Vector3(0.05, 0.05, 0.3), Vector3(0.15, 0.26, 0), _glow_mat)   # chest light
	var neck := _joint(waist, "neck", Vector3(0, 0.5, 0))
	_box(neck, Vector3(0.25, 0.27, 0.23), Vector3(0.01, 0.15, 0), skin_mat)
	if k == "player":
		_box(neck, Vector3(0.06, 0.06, 0.2), Vector3(0.12, 0.17, 0), _glow_mat)   # visor
		_box(neck, Vector3(0.2, 0.06, 0.25), Vector3(-0.02, 0.29, 0), armour_mat)
	else:
		_box(neck, Vector3(0.04, 0.04, 0.16), Vector3(0.13, 0.18, 0), _glow_mat)   # eyes
		_box(neck, Vector3(0.24, 0.12, 0.06), Vector3(-0.02, 0.33, 0), _glow_mat)   # mohawk
	for s in [-1, 1]:
		var side := "l" if s < 0 else "r"
		var sh := _joint(waist, "sh_" + side, Vector3(0, 0.42, 0.28 * s))
		_box(sh, Vector3(0.13, 0.3, 0.13), Vector3(0, -0.14, 0), armour_mat if k == "player" else body_mat)
		var el := _joint(sh, "el_" + side, Vector3(0, -0.29, 0))
		_box(el, Vector3(0.11, 0.27, 0.11), Vector3(0, -0.13, 0), skin_mat)
		_box(el, Vector3(0.15, 0.14, 0.15), Vector3(0, -0.31, 0), armour_mat if k == "player" else skin_mat)
		var hip := _joint(_hips, "hip_" + side, Vector3(0, -0.04, 0.11 * s))
		_box(hip, Vector3(0.16, 0.43, 0.16), Vector3(0, -0.21, 0), body_mat)
		var kn := _joint(hip, "kn_" + side, Vector3(0, -0.43, 0))
		_box(kn, Vector3(0.14, 0.42, 0.14), Vector3(0, -0.2, 0), armour_mat if k == "player" else body_mat)
		_box(kn, Vector3(0.27, 0.09, 0.15), Vector3(0.06, -0.43, 0), boots_mat)
	_cur = Poses.full("idle")


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	m.roughness = 0.55
	return m


func _joint(parent: Node3D, n: String, at: Vector3) -> Node3D:
	var j := Node3D.new()
	j.name = n
	j.position = at
	parent.add_child(j)
	joints[n] = j
	return j


func _box(parent: Node3D, size: Vector3, at: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.position = at
	mi.material_override = mat
	parent.add_child(mi)
	_meshes.append(mi)


## A white flash over the whole body: it was just hit.
func flash() -> void:
	_flash_left = 0.07
	for m in _meshes:
		m.material_overlay = _flash_mat


## Shows sim Fighter `f` this frame. `time` is the view's clock in seconds.
func show_fighter(f, a: Dictionary, dt: float, time: float) -> void:
	position = Vector3(f.x, f.y, -f.z)
	var yaw := (-TURN_YAW if f.facing > 0 else 180.0 + TURN_YAW)
	var pick := _pose(f, a, time)
	var target := Poses.full(pick[0])
	var k := 1.0 - exp(-float(pick[1]) * dt)
	if f.hitstop > 0:
		k = 0.0     # the impact pause freezes the body too
	for key in target:
		_cur[key] = lerp(_cur[key], target[key], k)
	for key in joints:
		if _cur.has(key):
			joints[key].rotation_degrees = _cur[key]
	_hips.position.y = HIP_Y + float(_cur.lift)
	_body.rotation_degrees = Vector3(0, yaw, float(_cur.tilt) * (1.0 if f.facing > 0 else 1.0))
	if f.state == "special" and a.has("special"):
		var s: Dictionary = a.special
		var u := clampf(float(f.t - s.start) / float(s.active), 0.0, 1.0)
		_body.rotation_degrees.y += 720.0 * u * f.facing
	# The shadow stays on the ground and shrinks as the body rises.
	_shadow.position = Vector3(0, -f.y + 0.02, 0)
	var sh := clampf(1.0 - f.y * 0.25, 0.4, 1.0)
	_shadow.scale = Vector3(sh, sh, sh)
	# The punch's telegraph: the eyes flare white while it winds up.
	var telegraph: bool = f.state == "punk_punch" and f.t < a.punk_punch.start
	_glow_mat.emission = Color(1, 1, 1) if telegraph and int(time * 20.0) % 2 == 0 else STYLES[kind].glow
	_glow_mat.emission_energy_multiplier = 4.0 if telegraph else _glow_energy
	# Blinks: getting up (can't be hurt), and a KO fading out.
	var blink := false
	if f.state == "getup" or (f.invuln > 0 and f.state == "idle" and f.team == 0):
		blink = int(time * 15.0) % 2 == 0
	if f.state == "dead":
		blink = f.t > 30 and int(time * 12.0) % 2 == 0
	_body.visible = not blink
	if _flash_left > 0.0:
		_flash_left -= dt
		if _flash_left <= 0.0:
			for m in _meshes:
				m.material_overlay = null


## [pose name, blend rate] for the fighter's state.
func _pose(f, a: Dictionary, time: float) -> Array:
	match f.state:
		"idle":
			return ["idle" if int(time * 1.6) % 2 == 0 else "idle_b", 5.0]
		"walk":
			var frame := int(time * WALK_FPS) % 4
			return [["walk_a", "walk_mid", "walk_b", "walk_mid"][frame], 18.0]
		"jab1", "jab2", "hook", "kick1", "kick2", "kick3", "punk_punch":
			var at: Dictionary = a[f.state]
			var base: String = {"jab1": "jab1", "jab2": "jab2", "hook": "hook", "punk_punch": "punch",
				"kick1": "jab1", "kick2": "jab2", "kick3": "hook"}[f.state]   # the box rig has no kicks
			if f.t < at.start:
				return [base + "_wind", 30.0]
			if f.t < at.start + at.active + at.rec / 2:
				return [base + "_hit", 55.0]
			return ["idle", 12.0]
		"jump":
			return ["jump", 14.0]
		"jump_kick":
			return ["jump_kick", 30.0]
		"special":
			return ["special_wind" if f.t < a.special.start else "special", 30.0]
		"hurt":
			return ["hurt" if f.last_hurt % 2 == 0 else "hurt_b", 40.0]
		"knock":
			return ["knock", 14.0]
		"down", "dead":
			return ["down", 16.0]
		"getup":
			return ["getup", 10.0]
	return ["idle", 8.0]
