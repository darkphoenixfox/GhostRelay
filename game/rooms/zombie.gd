## A zombie in the room rules (D-037): stands until it can see the player,
## then shambles toward them at its walk clip's own stride, turning as it
## goes, and stops at arm's length. It sees along a straight line on the floor
## plan: the room's walls and anything taller than SIGHT_H block it, low props
## (crates, benches) don't. When it loses sight it stops where it is.
extends RefCounted

const Geom = preload("res://game/rooms/geom.gd")

const SCALE := 0.93         # the model's size in the game: about the kunoichi's height (director, D-037)
const WALK := 0.64 * SCALE  # m/s: the walk clip's stride (0.64 m/s at full size), so feet don't slide
const RADIUS := 0.3
const REACH := 0.75         # stops this far from the player (centre to centre)
const TURN := 0.06          # slower to turn than the player
const SIGHT_H := 1.2        # props at least this tall block its sight

var kind := "zombie"
var x := 0.0
var z := 0.0
var fx := 0.0
var fz := 1.0
var moving := false
var sees := false


func _init(spec: Dictionary) -> void:
	kind = spec.get("kind", "zombie")
	x = spec.pos[0]
	z = spec.pos[1]
	var yaw := int(spec.get("yaw", 0)) % 360
	var dirs := {0: [0.0, 1.0], 90: [1.0, 0.0], 180: [0.0, -1.0], 270: [-1.0, 0.0]}
	var f: Array = dirs.get((yaw + 360) % 360, [0.0, 1.0])
	fx = f[0]
	fz = f[1]


func step(sim, dt: float) -> void:
	sees = Geom.clear_line(sim.sight_walls, x, z, sim.x, sim.z)
	moving = false
	if not sees:
		return
	var dx: float = sim.x - x
	var dz: float = sim.z - z
	var d := sqrt(dx * dx + dz * dz)
	if d < 0.001:
		return
	var wx := dx / d
	var wz := dz / d
	# Straight behind it turns through the side first (blending into the exact
	# opposite never turns).
	if fx * wx + fz * wz < -0.9:
		var t := fx
		fx = -fz
		fz = t
	fx += (wx - fx) * TURN
	fz += (wz - fz) * TURN
	var fl := sqrt(fx * fx + fz * fz)
	fx /= fl
	fz /= fl
	if d <= REACH or fx * wx + fz * wz < 0.5:   # turns on the spot until it roughly faces her
		return
	# It walks the way it faces, so it curves round as it turns.
	var step_len: float = minf(WALK * dt, d - REACH)
	var nx := x + fx * step_len
	var nz := z + fz * step_len
	for i in 2:
		var p: Array = Geom.push_out(sim.room.floor, nx, nz, RADIUS)
		nx = p[0]
		nz = p[1]
		for o in sim.room.obstacles:
			p = Geom.push_out(o, nx, nz, RADIUS)
			nx = p[0]
			nz = p[1]
	if Geom.inside(sim.room.floor, nx, nz):
		x = nx
		z = nz
		moving = true


func state() -> Array:
	return [kind, snappedf(x, 0.0001), snappedf(z, 0.0001), snappedf(fx, 0.0001), snappedf(fz, 0.0001), moving, sees]
