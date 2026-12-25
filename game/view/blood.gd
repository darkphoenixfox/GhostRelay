## Blood for hits on organic enemies (D-039): a spray of droplets thrown
## out from the impact side, a fine spatter of specks, and splatters landing on the floor a
## moment later (they stay until the room changes). A body that goes down
## bleeds a pool where it falls. CPUParticles3D, as PinGames learnt that small
## GPU emitters can stall in a SubViewport.
extends Node3D

const SPLATS := 6                 # assets/textures/fx/blood_splat_<n>.png (scripts/tools/gen_blood.py)
const MAX_SPLATS := 40
const SPLAT_SHADER = preload("res://game/view/shaders/blood_splat.gdshader")
const FIGHTER_LAYER := 2          # droplets are lit like the characters, by the room's lights
## What bleeds what (D-110): enemies bleed red, her cyborg body neon blue,
## which glows (its drops are unlit and its floor splatters brighter).
const RED := {"drop_a": Color(0.13, 0.004, 0.004), "drop_b": Color(0.26, 0.012, 0.01),
	"streak": [Color(0.62, 0.035, 0.025), Color(0.24, 0.0, 0.0)],
	"thick": Color(0.12, 0.0, 0.005), "glow": false}
# Floor marks are unshaded. Give the street fighters a readable red core
# and let the particles carry their own colour without a second red filter.
const FRESH := {"drop_a": Color(0.6, 0.015, 0.018), "drop_b": Color(0.88, 0.035, 0.027),
	"streak": [Color(0.85, 0.03, 0.02), Color(0.52, 0.01, 0.014)],
	"thick": Color(0.48, 0.005, 0.012), "glow": false}
const NEON := {"drop_a": Color(0.05, 0.55, 1.0), "drop_b": Color(0.35, 0.9, 1.0),
	"streak": [Color(0.5, 0.95, 1.0), Color(0.05, 0.45, 1.0)],
	"thin": Color(0.25, 0.85, 1.0), "thick": Color(0.02, 0.4, 1.0), "glow": true}
## The termininja bleeds black oil (director, D-274): near black, a faint
## blue-grey where it is thin, wet like blood.
const OIL := {"drop_a": Color(0.008, 0.008, 0.01), "drop_b": Color(0.03, 0.03, 0.036),
	"streak": [Color(0.09, 0.09, 0.11), Color(0.02, 0.02, 0.025)],
	"thin": Color(0.045, 0.046, 0.055), "thick": Color(0.004, 0.004, 0.006), "glow": false}

static func enemy_tint(base: String) -> Dictionary:
	match base:
		"boxer", "capoeira", "containment_officer": return FRESH
		"ninja": return OIL
		"tenant", "alter_ego": return NEON
		_: return RED


var _fresh_mat: StandardMaterial3D
var _drop_mat: StandardMaterial3D
var _streak_mat: StandardMaterial3D   # a bullet's spurt (D-303): unlit streaks, coloured by their ramp
var _glow_mat: StandardMaterial3D   # neon drops: unlit, so they glow in a dark room
var _masks: Array = []
var _splats: Array = []          # this room's hit splatters (oldest first; pools are never dropped)
var _rooms := {}                  # room id -> Node3D holding its blood, kept while away (D-043)
var _room: Node3D


func _ready() -> void:
	_drop_mat = StandardMaterial3D.new()
	_drop_mat.albedo_color = Color(0.3, 0.01, 0.01)
	_drop_mat.roughness = 0.4           # wet, but a dark drop must not read as metal (D-046)
	_drop_mat.metallic_specular = 0.35
	_drop_mat.vertex_color_use_as_albedo = true
	_fresh_mat = _drop_mat.duplicate()
	_fresh_mat.albedo_color = Color.WHITE
	_glow_mat = StandardMaterial3D.new()
	_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow_mat.vertex_color_use_as_albedo = true
	_streak_mat = StandardMaterial3D.new()
	_streak_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_streak_mat.vertex_color_use_as_albedo = true
	_streak_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in SPLATS:
		_masks.append(load("res://assets/textures/fx/blood_splat_%d.png" % i))


## A hit at `at`, the blow travelling along `dir` (on the floor, unit).
## `floor_ok(x, z)` says whether a splat may land there.
## `tint` selects RED, FRESH, NEON or OIL.
func hit(at: Vector3, dir: Vector2, heavy: bool, floor_ok: Callable, tint: Dictionary = RED) -> void:
	if dir.is_zero_approx():
		return
	var outward := -dir.normalized()
	# Bias each burst to one side, keeping the entire cone outside the wound.
	var spray := outward.rotated(randf_range(-0.55, 0.55))
	_spray(at, Vector3(spray.x, 0.0, spray.y), heavy, tint)
	_mist(at, Vector3(outward.x, 0.0, outward.y), heavy, tint)
	# Few and small, so the pool under a fallen body still reads (director, D-041).
	var n := 1 if heavy else randi() % 2
	for i in n:
		var dist := randf_range(0.35, 1.3 if heavy else 0.9)
		var side := randf_range(-0.35, 0.35)
		var p := Vector2(at.x, at.z) + spray * dist + Vector2(-spray.y, spray.x) * side
		if floor_ok.call(p.x, p.y):
			var size := randf_range(0.3, 0.5) * (1.25 if heavy else 1.0)
			_splat(Vector3(p.x, 0.0, p.y), spray, size, 0.18 + dist * 0.12, 0.2, false, tint)


## A bullet goes in at `at` (D-303), flying along `dir` (on the floor, unit): a
## quick spurt of thin streaks, like sparks but blood and much shorter, mostly
## back out of the wound and up. Only a point-blank shotgun gets exit streaks.
func bullet(at: Vector3, dir: Vector2, tint: Dictionary = RED, point_blank_blast := false) -> void:
	var d3 := Vector3(dir.x, 0.0, dir.y)
	_streaks(at, (-d3 + Vector3(0, 0.45, 0)).normalized(), 42.0, 26, tint)
	if point_blank_blast:
		_streaks(at + d3 * 0.3, (d3 + Vector3(0, 0.2, 0)).normalized(), 35.0, 10, tint)


func _streaks(at: Vector3, d: Vector3, spread: float, n: int, tint: Dictionary) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = n
	p.lifetime = 0.24
	p.lifetime_randomness = 0.45
	p.direction = d
	p.spread = spread
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 3.0      # with the drag, under 0.4 m of travel (sparks fly metres)
	p.damping_min = 9.0
	p.damping_max = 13.0
	p.gravity = Vector3(0, -5.0, 0)
	p.particle_flag_align_y = true    # each one a streak along its flight
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	var sc := Curve.new()             # thinning to nothing
	sc.add_point(Vector2(0, 1.0))
	sc.add_point(Vector2(1, 0.1))
	p.scale_amount_curve = sc
	var ramp := Gradient.new()        # fresh to dark, fading out at the end
	var c0: Color = tint.streak[0]
	var c1: Color = tint.streak[1]
	ramp.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	ramp.colors = PackedColorArray([c0, c1, Color(c1, 0.0)])
	p.color_ramp = ramp
	var m := CylinderMesh.new()
	m.top_radius = 0.0035
	m.bottom_radius = 0.0035
	m.height = 0.075
	m.radial_segments = 4
	m.rings = 1
	m.material = _streak_mat
	p.mesh = m
	p.layers = 1 | FIGHTER_LAYER
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = at
	add_child(p)
	p.emitting = true
	get_tree().create_timer(0.6).timeout.connect(p.queue_free)


## She coughs blood (D-115): a small, slow spray from her mouth at `at`, thrown
## ahead along `dir` and down, and a little splatter on the floor in front of her.
func cough(at: Vector3, dir: Vector2, floor_ok: Callable, tint: Dictionary = RED) -> void:
	var d3 := Vector3(dir.x, -1.1, dir.y)
	_spray(at, d3, false, tint, 0.4)
	_mist(at, d3, false, tint)
	var p := Vector2(at.x, at.z) + dir * randf_range(0.15, 0.4) + Vector2(-dir.y, dir.x) * randf_range(-0.12, 0.12)
	if floor_ok.call(p.x, p.y):
		_splat(Vector3(p.x, 0.0, p.y), dir, randf_range(0.16, 0.3), 0.35, 0.2, false, tint)


## The body went down for good: once it has landed (its death clip, ~2 s) a
## pool spreads slowly under it.
func pool(at: Vector3, dir: Vector2, tint: Dictionary = RED) -> void:
	_splat(at, dir, 1.7, 2.1, 6.0, true, tint)


## Dev (D-137): a room's blood is wiped, as if nothing had happened there.
func clear_room(id: String) -> void:
	if _rooms.has(id):
		_rooms[id].queue_free()
		_rooms.erase(id)


## The room on screen: its blood shows again as it was left; other rooms' hides.
func show_room(id: String) -> void:
	for k in _rooms:
		_rooms[k].visible = k == id
	if not _rooms.has(id):
		var n := Node3D.new()
		n.set_meta("splats", [])
		add_child(n)
		_rooms[id] = n
	_room = _rooms[id]
	_splats = _room.get_meta("splats")


func _spray(at: Vector3, d: Vector3, heavy: bool, tint: Dictionary, power: float = 1.0) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = int((110 if heavy else 55) * power)
	p.lifetime = 0.9
	p.direction = (d + Vector3(0, 0.35, 0)).normalized()
	p.spread = 26.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = (6.5 if heavy else 4.5) * power
	p.gravity = Vector3(0, -9.8, 0)
	p.damping_min = 0.3
	p.damping_max = 1.0
	p.particle_flag_align_y = true      # droplets stretch along their flight
	p.scale_amount_min = 0.3
	p.scale_amount_max = 1.0
	p.color = Color(1, 1, 1)
	var ramp := Gradient.new()            # each droplet's shade, dark to fresh red
	ramp.set_color(0, tint.drop_a)   # red: dark, like the floor splatters (the room lights brighten them)
	ramp.set_color(1, tint.drop_b)
	p.color_initial_ramp = ramp
	var m := SphereMesh.new()
	m.radius = 0.009
	m.height = 0.06              # stretched along the flight
	m.radial_segments = 6
	m.rings = 3
	m.material = _glow_mat if tint.glow else (_fresh_mat if tint == FRESH else _drop_mat)
	p.mesh = m
	p.layers = 1 | FIGHTER_LAYER
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = at
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.5).timeout.connect(p.queue_free)


## A fine spatter: many tiny drops in a wide, quick burst. It replaces the
## round puffs of mist, which did not read as blood (director, D-111).
func _mist(at: Vector3, d: Vector3, heavy: bool, tint: Dictionary) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = 90 if heavy else 50
	p.lifetime = 0.45
	p.direction = (d + Vector3(0, 0.2, 0)).normalized()
	p.spread = 55.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 3.6 if heavy else 2.6
	p.gravity = Vector3(0, -7.0, 0)
	p.damping_min = 2.0
	p.damping_max = 4.0
	p.particle_flag_align_y = true
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.0
	var sc := Curve.new()                  # each speck thins away as it flies
	sc.add_point(Vector2(0, 1.0))
	sc.add_point(Vector2(1, 0.15))
	p.scale_amount_curve = sc
	var ramp := Gradient.new()
	ramp.set_color(0, tint.drop_a)
	ramp.set_color(1, tint.drop_b)
	p.color_initial_ramp = ramp
	var m := SphereMesh.new()
	m.radius = 0.004
	m.height = 0.022
	m.radial_segments = 5
	m.rings = 2
	m.material = _glow_mat if tint.glow else (_fresh_mat if tint == FRESH else _drop_mat)
	p.mesh = m
	p.layers = 1 | FIGHTER_LAYER
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = at
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)


## A splatter on the floor at `at`, landing after `delay` s and spreading over `grow` s.
func _splat(at: Vector3, dir: Vector2, size: float, delay: float, grow: float = 0.2, on_top: bool = false, tint: Dictionary = RED) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.orientation = PlaneMesh.FACE_Y
	mi.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = SPLAT_SHADER
	mat.set_shader_parameter("mask", _masks[randi() % _masks.size()])
	mat.set_shader_parameter("fade", 0.0)
	# Red splats fade by opacity alone to avoid a bright rim. Oil and neon override the edge.
	mat.set_shader_parameter("thin_color", tint.get("thin", tint.thick))
	mat.set_shader_parameter("thick_color", tint.thick)
	mat.set_shader_parameter("glow", 1.0 if tint.glow else 0.0)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at + Vector3(0, 0.004 + 0.0005 * (_splats.size() % 8), 0)   # stacked, never fighting
	if on_top:   # a body's pool covers the hit splatters under it
		mi.position.y = at.y + 0.009
		mat.render_priority = 1
	# Turned so its thrown side points the way the blow went (the masks throw along +u at angle 0
	# in a random direction: a random turn reads as natural).
	mi.rotation.y = randf_range(0.0, TAU)
	_room.add_child(mi)
	if not on_top:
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
