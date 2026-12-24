## Independent damped bends. Impacts move vinyl without blocking combat.
extends RefCounted

const PVC = preload("res://game/view/shaders/pvc_strips.gdshader")
var strips: Array[MeshInstance3D] = []
const LINKS := 8
const LENGTH := 2.34 / LINKS
var _ends := PackedVector3Array()
var offsets := PackedVector2Array()
var velocity := PackedVector2Array()
var joints: Array[StringName] = []
var contacts := {}
const RoomSim = preload("res://game/rooms/room_sim.gd")
var _last_action := -1
var _last_blow := -1


func _init(model: Node3D, light_frost := false, stained := false, blue_vinyl := false) -> void:
	var material := ShaderMaterial.new()
	material.shader = PVC
	material.set_shader_parameter("blue_vinyl", blue_vinyl)
	if stained:
		material.set_shader_parameter("blood_mask", load("res://assets/textures/fx/wash_blood.png"))
		material.set_shader_parameter("stained", true)
	if light_frost:
		material.set_shader_parameter("frost_px", 2.2)
		material.set_shader_parameter("opacity", 0.35 if blue_vinyl else 0.42)
	for panel in model.find_children("Strip_*", "MeshInstance3D", true, false):
		panel.material_override = material
		if stained:
			panel.set_instance_shader_parameter("strip_x", panel.position.x)
		panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		panel.extra_cull_margin = 1.0
		strips.append(panel)
	offsets.resize(strips.size() * LINKS)
	velocity.resize(offsets.size())
	_ends.resize(offsets.size())
	for j in LINKS:
		joints.append("joint%d" % j)


# Called on simulation ticks so a skipped render or hit-stop cannot lose or repeat a blow.
func strike(view: Node3D, sim, blow: int) -> void:
	if _last_action == sim.action_n and _last_blow == blow:
		return
	_last_action = sim.action_n
	_last_blow = blow
	var move: String = sim.action
	var spec: Dictionary = RoomSim.STRIKE[move]
	var low := move in ["sweep", "hammer"]
	var kick := move.contains("kick") or move == "sweep"
	var height := 0.32 if low else (0.95 if kick else 1.35)
	var strength := 13.0 if kick else 9.0
	_impulse(view, sim, Vector3(sim.x, height, sim.z), Vector3(sim.fx, 0, sim.fz),
		spec.reach, 0.42 if kick else 0.30, strength * (1.2 if spec.heavy else 1.0))


func shot(view: Node3D, sim, ev: Dictionary) -> void:
	var start := Vector3(ev.x - ev.fz * RoomSim.GUN_SIDE, RoomSim.BULLET_Y, ev.z + ev.fx * RoomSim.GUN_SIDE)
	var slope := -0.85 / maxf(ev.travel, 0.1) if ev.low else 0.0
	_impulse(view, sim, start, Vector3(ev.fx, slope, ev.fz), ev.travel,
		0.46 if ev.shotgun else 0.20, 17.0 if ev.shotgun else 8.0)


func _impulse(view: Node3D, sim, start: Vector3, direction: Vector3, reach: float, radius: float, power: float) -> void:
	var inv := view.global_transform.affine_inverse()
	var origin := inv * start
	var ray := inv.basis * direction
	if absf(ray.z) < 0.0001:
		return
	var distance := -origin.z / ray.z
	if distance < 0.0 or distance > reach:
		return
	var hit := origin + ray * distance
	var world := start + direction * distance
	if not RoomSim.Geom.clear_line(sim.sight_walls, start.x, start.z, world.x, world.z):
		return
	var push := Vector2(ray.x, ray.z).normalized()
	for i in strips.size():
		var panel := strips[i]
		var bounds := panel.get_aabb()
		if hit.y < bounds.position.y or hit.y > bounds.end.y:
			continue  # torn strips stop above the missing section
		var dx := panel.position.x - hit.x
		var weight := 1.0 - smoothstep(0.08, radius, absf(dx))
		if weight <= 0.0:
			continue
		var impulse := (push + Vector2(signf(dx) * 0.38, 0)) * power * weight
		for j in LINKS:
			var k := i * LINKS + j
			var y := 2.4 - (j + 1) * LENGTH
			var falloff := 1.0 - smoothstep(0.05, 0.95, absf(y - hit.y))
			velocity[k] = (velocity[k] + impulse * falloff).limit_length(22.0)


func update(view: Node3D, sim, eye: Vector3, dt: float) -> void:
	var inv := view.global_transform.affine_inverse()
	# Keep the reverse view readable without erasing the vinyl on a camera cut.
	var fade := lerpf(0.38, 1.0, smoothstep(0.45, 1.8, absf((inv * eye).z)))
	var nearby := []
	var sides := {}
	for actor in [sim] + sim.enemies:
		if actor != sim and actor.lying():
			continue
		var p := inv * Vector3(actor.x, view.global_position.y, actor.z)
		if absf(p.z) > 0.47 or absf(p.x) > 1.61:
			continue
		var direction: float = contacts.get(actor, -1.0 if p.z > 0 else 1.0)
		sides[actor] = direction
		nearby.append(Vector3(p.x, direction, p.z))
	contacts = sides
	var h := minf(dt, 0.033)
	for i in strips.size():
		var panel := strips[i]
		var target := Vector2.ZERO
		for p in nearby:
			var dx: float = panel.position.x - p.x
			var weight := (1.0 - smoothstep(0.15,0.415,absf(dx))) * (1.0 - smoothstep(0.15,0.47,absf(p.z)))
			target += Vector2(0.34 if dx >= 0 else -0.34, p.y * 0.54) * weight
		panel.set_instance_shader_parameter("clearance", fade)
		# Follow the shoulders first. The free ends lag, then swing back.
		var parent := Vector2.ZERO
		var lift := 0.0
		for j in LINKS:
			var k := i * LINKS + j
			var t := float(j + 1) / LINKS
			var contact: float = 1.0 - pow(maxf(0.0, 1.0 - t / 0.58), 1.65)
			var follow := smoothstep(0.48, 1.0, t)
			var goal := target.limit_length(0.85) * contact
			goal = goal.lerp(parent, 0.35 * follow)
			var spring := lerpf(255.0, 137.0, t)
			velocity[k] += (goal - offsets[k]) * h * spring
			velocity[k] *= exp(-h * (17.0 - 4.0 * t if not target.is_zero_approx() else 8.5))
			var next := offsets[k] + velocity[k] * h
			# Preserve link lengths. Only lift the hem by the lost vertical drop.
			var delta := (next - parent).limit_length(LENGTH * 0.90)
			parent += delta
			lift += LENGTH - sqrt(LENGTH * LENGTH - delta.length_squared())
			if not next.is_equal_approx(parent):
				velocity[k] *= 0.5
			offsets[k] = parent
			_ends[k] = Vector3(parent.x, lift, parent.y)
			panel.set_instance_shader_parameter(joints[j], _ends[k])


# Test each bent link in curtain space, leaving gaps where strips have parted.
func ray_distance(start: Vector3, ray: Vector3, limit: float) -> float:
	for i in strips.size():
		var panel := strips[i]
		var bounds := panel.get_aabb()
		var a := panel.position + Vector3.UP * bounds.end.y
		var length := bounds.size.y / LINKS
		for j in LINKS:
			var b := panel.position + Vector3.UP * (bounds.end.y - (j + 1) * length) + _ends[i * LINKS + j]
			var edge := b - a
			var normal := Vector3.RIGHT.cross(edge)
			var denom := ray.dot(normal)
			if absf(denom) > 0.00001:
				var t := (a - start).dot(normal) / denom
				if t > 0.0 and t < limit:
					var hit := start + ray * t - a
					var along := hit.y / edge.y if absf(edge.y) > 0.00001 else hit.z / edge.z
					if along >= 0.0 and along <= 1.0 and absf(hit.x - along * edge.x) <= 0.101:
						limit = t
			a = b
	return limit
