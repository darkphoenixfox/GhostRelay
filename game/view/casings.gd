## Spent casings (D-141): each shot throws one out of the gun. It arcs to the
## floor, rings as it lands, bounces once or twice and stays where it comes to
## rest until she leaves the room. View only: nothing here touches the sim.
extends Node3D

const FIGHTER_LAYER := 2
const RADIUS := 0.005         # a 9 mm case: 9.6 mm across...
const LENGTH := 0.019         # ...and 19 mm long
const GRAVITY := 9.8
const BOUNCE := 0.35          # share of its fall speed it keeps at each bounce
const KEEP := 40              # casings left lying at most

## One lands: the room view plays its sound.
signal landed

var _mesh: CylinderMesh
var _mat: StandardMaterial3D
var _live: Array = []         # {node, vel: Vector3, spin: Vector3, bounces}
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
func eject(at: Vector3, side: Vector2) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh
	mi.material_override = _mat
	mi.layers = 1 | FIGHTER_LAYER
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = at
	mi.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
	var out := Vector3(side.x, 0.0, side.y)
	var back := Vector3(-side.y, 0.0, side.x)
	_live.append({"node": mi, "bounces": 0,
		"vel": out * randf_range(1.2, 1.9) + back * randf_range(-0.5, 0.2) + Vector3.UP * randf_range(1.6, 2.3),
		"spin": Vector3(randf_range(-25, 25), randf_range(-25, 25), randf_range(-25, 25))})


func clear() -> void:
	for c in _live:
		c.node.queue_free()
	for n in _lying:
		n.queue_free()
	_live.clear()
	_lying.clear()


func _process(delta: float) -> void:
	for c in _live.duplicate():
		var n: MeshInstance3D = c.node
		c.vel.y -= GRAVITY * delta
		n.position += c.vel * delta
		n.rotation += c.spin * delta
		if n.position.y > RADIUS or c.vel.y > 0.0:
			continue
		n.position.y = RADIUS
		c.bounces += 1
		if c.bounces == 1:
			landed.emit()
		if c.bounces >= 3 or absf(c.vel.y) < 0.6:   # at rest, lying on its side
			n.rotation = Vector3(PI / 2.0, n.rotation.y, 0.0)
			_live.erase(c)
			_lying.append(n)
			if _lying.size() > KEEP:
				_lying.pop_front().queue_free()
			continue
		c.vel = Vector3(c.vel.x * 0.45, -c.vel.y * BOUNCE, c.vel.z * 0.45)
		c.spin *= 0.6
