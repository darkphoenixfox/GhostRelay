## A particle emitter in a room (D-202): smoke, gas or fire leaving a surface,
## built from a Library particle preset. CPUParticles3D, as everywhere in the
## world SubViewport. Soft particles (proximity fade) melt into what they touch,
## the painted backdrop included, since it writes the room's depth.
## A preset's "with" adds a second system at the same spot (fire's smoke), and
## its "light" a flickering light that lights the characters.
extends Node3D

const Library = preload("res://game/rooms/library.gd")
const SPRITES := {"smoke": "res://assets/textures/fx/smoke.png", "flame": "res://assets/textures/fx/flame.png"}
const FIGHTER_LAYER := 2     # the characters' layer: a fire's light lights them
const SOFT := 0.35           # m: how far from a surface a particle fades into it

var lit := true              # emitting now (an event can switch it off)
var _warm := true            # already going when she comes in (set in setup)
var _systems: Array = []     # CPUParticles3D
var _light: OmniLight3D
var _light_energy := 0.0
var _t := 0.0


## `spec`: the room's emitter {preset, pos, normal, rate, size, cold}. Set `lit` first:
## lit as she comes in, it is already going, unless `cold` (then it builds up).
func setup(spec: Dictionary) -> void:
	_warm = lit and not bool(spec.get("cold", false))
	position = _v3(spec.get("pos", [0, 0, 0]))
	var n := _v3(spec.get("normal", [0, 1, 0]))
	n = n.normalized() if n.length() > 0.01 else Vector3.UP
	var def: Dictionary = Library.particles(str(spec.get("preset", "")))
	if def.is_empty():
		return
	var rate := float(spec.get("rate", 1.0))
	var size := float(spec.get("size", 1.0))
	_systems.append(_system(def, n, rate, size))
	var w := str(def.get("with", ""))
	if w != "" and not Library.particles(w).is_empty():
		_systems.append(_system(Library.particles(w), n, rate, size))
	if float(def.get("light", 0.0)) > 0.0:
		_light = OmniLight3D.new()
		var c: Array = def.get("light_color", [1.0, 0.6, 0.3])
		_light.light_color = Color(c[0], c[1], c[2])
		_light_energy = float(def.get("light", 0.0)) * sqrt(size)
		_light.light_energy = _light_energy
		_light.omni_range = 3.5 * sqrt(size)
		_light.light_cull_mask = FIGHTER_LAYER
		_light.shadow_enabled = false
		_light.position = n * 0.3 * size
		add_child(_light)


## On or off (an event): switched off, the particles in the air finish their lives;
## switched on, it starts from nothing and builds up at its rate.
func set_lit(on: bool) -> void:
	if on == lit:
		return
	lit = on
	for p in _systems:
		if on:
			(p as CPUParticles3D).preprocess = 0.0
		(p as CPUParticles3D).emitting = on
	if _light:
		_light.visible = on


func _process(dt: float) -> void:
	if _light and lit:   # a flame's light wavers: two slow waves and a quick one
		_t += dt
		_light.light_energy = _light_energy * (0.82 + 0.1 * sin(_t * 7.3) + 0.06 * sin(_t * 13.1 + 1.3) + 0.04 * sin(_t * 31.0))


func _system(def: Dictionary, n: Vector3, rate: float, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var life := clampf(float(def.get("lifetime", 3.0)), 0.1, 30.0)
	p.amount = maxi(roundi(float(def.get("amount", 30)) * rate), 1)
	p.lifetime = life
	p.preprocess = life if _warm else 0.0   # already going when she comes in
	p.randomness = 0.4
	p.local_coords = false
	p.draw_order = CPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	# They leave a disc on the surface, out along its normal.
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = n
	p.emission_ring_radius = maxf(float(def.get("area", 0.1)) * size, 0.001)
	p.emission_ring_inner_radius = 0.0
	p.emission_ring_height = 0.0
	p.direction = n
	p.spread = float(def.get("spread", 15.0))
	var speed := float(def.get("speed", 0.3)) * sqrt(size)
	p.initial_velocity_min = speed * 0.6
	p.initial_velocity_max = speed
	p.gravity = Vector3(0.0, float(def.get("rise", 0.0)), 0.0)
	p.damping_min = float(def.get("drag", 0.0)) * 0.7
	p.damping_max = float(def.get("drag", 0.0))
	var turn := float(def.get("turn", 0.0))
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -turn
	p.angular_velocity_max = turn
	# Size over its life: start to end (the curve is a share of the larger).
	var sz: Array = def.get("size", [0.3, 1.0])
	var big := maxf(float(sz[0]), float(sz[1])) * size
	p.scale_amount_min = big * 0.8
	p.scale_amount_max = big
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, float(sz[0]) * size / big))
	curve.add_point(Vector2(1.0, float(sz[1]) * size / big))
	p.scale_amount_curve = curve
	# Colour over its life: the preset's stops, evenly spread.
	var ramp := Gradient.new()
	var cols: Array = def.get("colors", [[1, 1, 1, 1], [1, 1, 1, 0]])
	var offsets := PackedFloat32Array()
	var colors := PackedColorArray()
	for i in cols.size():
		offsets.append(float(i) / maxf(cols.size() - 1, 1))
		colors.append(Color(cols[i][0], cols[i][1], cols[i][2], cols[i][3]))
	ramp.offsets = offsets
	ramp.colors = colors
	p.color_ramp = ramp
	# One of the sheet's four variants each.
	p.anim_offset_min = 0.0
	p.anim_offset_max = 1.0
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var m := StandardMaterial3D.new()
	var glow := str(def.get("blend", "mix")) == "add"
	# Smoke and gas are lit by the room's lights, as the characters are, so they are
	# as bright as the painting around them; a glowing preset (fire) is its own light.
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if glow else BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.particles_anim_h_frames = 2
	m.particles_anim_v_frames = 2
	m.particles_anim_loop = false
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true   # the preset's colours are what shows, as in the editor's preview
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if str(def.get("blend", "mix")) == "add" else BaseMaterial3D.BLEND_MODE_MIX
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.proximity_fade_enabled = true
	m.proximity_fade_distance = SOFT * size
	var sprite := str(def.get("sprite", "smoke"))
	m.albedo_texture = load(SPRITES.get(sprite, SPRITES.smoke))
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	quad.material = m
	p.mesh = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not glow:
		p.layers = 1 | FIGHTER_LAYER
	# Switched off before it is in the room: a switched-off emitter shows nothing,
	# not a first puff that blows away (the prefill, D-204).
	if not lit:
		p.emitting = false
	add_child(p)
	return p


static func _v3(a) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2])) if a is Array and a.size() >= 3 else Vector3.ZERO
