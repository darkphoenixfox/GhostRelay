## Spent casings (D-141): each shot throws one out of the gun. It arcs to the
## floor, rings as it lands, bounces once or twice and stays where it comes to
## rest until she leaves the room. View only: nothing here touches the sim.
extends Node3D

const FIGHTER_LAYER := 2
const RADIUS := 0.005         # a 9 mm case: 9.6 mm across...
const LENGTH := 0.019         # ...and 19 mm long
const GRAVITY := 9.8
const BOUNCE := 0.35          # share of its fall speed it keeps at each bounce
const MAGAZINE := "res://assets/models/items/magazine.glb"   # the director's model, standing, 12 cm (D-164)
const MAG_LENGTH := 0.12
const MAG_THICK := 0.03
const KEEP := 40              # casings left lying at most

## One lands: the room view plays its sound.
signal landed

var _mesh: CylinderMesh
var _mat: StandardMaterial3D
var _live: Array = []         # {node, vel: Vector3, spin: Vector3, bounces, magazine}
var _lying: Array = []


func _ready() -> void:
	_mesh = CylinderMesh.new()
	_mesh.top_radius = RADIUS
	_mesh.bottom_radius = RADIUS
	_mesh.height = LENGTH
	_mesh.radial_segments = 10
	_mesh.rings = 1
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(0.72, 0.56, 0.26)
	_mat.metallic = 0.7
	_mat.roughness = 0.38


## A casing leaves the gun at `at`, thrown along `side` (a unit vector on the floor).
func eject(at: Vector3, side: Vector2, shell := false) -> void:
	var mi := MeshInstance3D.new()
	if shell:
		var hull := CylinderMesh.new()
		hull.top_radius = 0.010
		hull.bottom_radius = 0.011
		hull.height = 0.065
		hull.radial_segments = 12
		mi.mesh = hull
		var red := StandardMaterial3D.new()
		red.albedo_color = Color(0.75, 0.065, 0.04)
		mi.material_override = red
	else:
		mi.mesh = _mesh
		mi.material_override = _mat
	mi.layers = 1 | FIGHTER_LAYER
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = at
	mi.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
	var out := Vector3(side.x, 0.0, side.y)
	var back := Vector3(-side.y, 0.0, side.x)
	_live.append({"node": mi, "bounces": 0, "shell": shell,
		"vel": out * randf_range(1.2, 1.9) + back * randf_range(-0.5, 0.2) + Vector3.UP * randf_range(1.6, 2.3),
		"spin": Vector3(randf_range(-25, 25), randf_range(-25, 25), randf_range(-25, 25))})


## The magazine drops out of the gun at `at` (D-168), turned `yaw` like the
## gun: it falls, bounces once and lies flat. No sound: there is none for it yet.
## One with rounds left (D-172) falls to `to`, where the item it becomes lies:
## as it lands it is gone and `then` is called to show that item.
func drop_magazine(at: Vector3, yaw: float, to = null, then: Callable = Callable()) -> void:
	var m: Node3D = load(MAGAZINE).instantiate()
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).layers = 1 | FIGHTER_LAYER
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.global_position = at - Vector3.UP * MAG_LENGTH   # (the model's origin is its base)
	m.rotation = Vector3(0.0, yaw, 0.0)
	var vel := Vector3(randf_range(-0.15, 0.15), -0.4, randf_range(-0.15, 0.15))
	if to != null:   # so that it comes down on that spot
		var fall := maxf(m.position.y - to.y, 0.05)
		var secs := (-0.4 + sqrt(0.16 + 2.0 * GRAVITY * fall)) / GRAVITY
		vel.x = (to.x - m.position.x) / secs
		vel.z = (to.z - m.position.z) / secs
	_live.append({"node": m, "bounces": 0, "magazine": true, "vel": vel, "then": then, "item": to != null,
		"spin": Vector3(randf_range(-5.0, -2.0), 0.0, randf_range(-1.5, 1.5))})


func clear() -> void:
	for c in _live:
		c.node.queue_free()
		if c.get("item", false) and c.then.is_valid():
			c.then.call()
	for n in _lying:
		n.queue_free()
	_live.clear()
	_lying.clear()


func _process(delta: float) -> void:
	for c in _live.duplicate():
		var n: Node3D = c.node
		var mag: bool = c.get("magazine", false)
		var rest := MAG_THICK * 0.5 if mag else (0.011 if c.get("shell", false) else RADIUS)
		c.vel.y -= GRAVITY * delta
		n.position += c.vel * delta
		n.rotation += c.spin * delta
		if n.position.y > rest or c.vel.y > 0.0:
			continue
		n.position.y = rest
		c.bounces += 1
		if c.get("item", false):   # the item it has become is shown in its place
			_live.erase(c)
			n.queue_free()
			if c.then.is_valid():
				c.then.call()
			continue
		if c.bounces == 1 and not mag:
			landed.emit()
		if c.bounces >= (2 if mag else 3) or absf(c.vel.y) < 0.6:   # at rest, lying on its side
			n.rotation = Vector3(-PI / 2.0 if mag else PI / 2.0, n.rotation.y, 0.0)
			_live.erase(c)
			_lying.append(n)
			if _lying.size() > KEEP:
				_lying.pop_front().queue_free()
			continue
		c.vel = Vector3(c.vel.x * 0.45, -c.vel.y * BOUNCE, c.vel.z * 0.45)
		c.spin *= 0.6
