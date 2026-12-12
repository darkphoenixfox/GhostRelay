## A zombie in the room rules (D-037): stands until it can see the player,
## then shambles toward them at its walk clip's own stride, turning as it
## goes, and stops at arm's length. It sees along a straight line on the floor
## plan: the room's walls and anything taller than SIGHT_H block it, low props
## (crates, benches) don't. When it loses sight it stops where it is.
##
## Hits (D-038): each punch or kick that connects staggers it for STUN ticks
## (it turns to face the attacker and is pushed back); the HP-th hit drops it.
##
## Getting up (D-040): the first time it drops it lies DOWN ticks, then gets
## up (RISE ticks, its stand clip) with full HP. The next time it stays down,
## dead, and bleeds a pool under the body. Lying or rising it can't be hit and
## doesn't block.
extends RefCounted

const Geom = preload("res://game/rooms/geom.gd")

const SCALE := 0.88         # the cyber zombie (D-046) at about the kunoichi's height: head 1.31 m standing
const WALK := 0.351 * SCALE # m/s: the walk clip's stride (build_enemy.py prints it), so feet don't slide
const RADIUS := 0.3
const REACH := 0.75         # stops this far from the player (centre to centre)
const TURN := 0.06          # slower to turn than the player
const SIGHT_H := 1.2        # props at least this tall block its sight
const HP := 5               # hits to drop it (director)
const ORGANIC := true       # bleeds when hit (D-039); machines would spark
const STUN := 48            # ticks staggered by a hit (its hit clip at HIT_SPEED)
const HIT_SPEED := 1.6      # the hit clip plays this much faster than its own pace
const PUSH_TICKS := 8
const GETUPS := 1           # times it gets back up (director)
const DOWN := 200           # ticks lying before it starts to rise (death clip 2.67 s, landed by 2.0, then a beat)
const STAND_FROM := 1.2     # s into the stand clip it starts (it lies still until about 1.5 s)
const STAND_SPEED := 1.2
const RISE := 265           # ticks to get up: it is on its feet 6.5 s into the clip: (6.5 - STAND_FROM) / STAND_SPEED
# Where the fallen body lies, in its own frame (x its left... as the model's x, z ahead),
# measured from the clips (D-046), scaled:
const RISE_SHIFT := Vector2(-0.189, -0.192) * SCALE   # the stand clip's first hips sit here from the death clip's last
const BODY_AT := Vector2(-0.02, -1.275) * SCALE       # the middle of the lying body (for its blood pool)

var kind := "zombie"
var index := 0               # its place in the room's enemy list (the dead stay dead, D-043)
var x := 0.0
var z := 0.0
var fx := 0.0
var fz := 1.0
var moving := false
var sees := false
var hp := HP
var stun := 0                # ticks of stagger left
var hits := 0                # hits taken, so the view restarts the hit clip each time
var dead := false
var floor_t := 0             # ticks left down and getting up (0 when standing)
var getups := GETUPS
var push := 0.0              # metres still to be pushed back
var push_x := 0.0
var push_z := 0.0


func _init(spec: Dictionary) -> void:
	kind = spec.get("kind", "zombie")
	x = spec.pos[0]
	z = spec.pos[1]
	var yaw := int(spec.get("yaw", 0)) % 360
	var dirs := {0: [0.0, 1.0], 90: [1.0, 0.0], 180: [0.0, -1.0], 270: [-1.0, 0.0]}
	var f: Array = dirs.get((yaw + 360) % 360, [0.0, 1.0])
	fx = f[0]
	fz = f[1]


## A punch or kick from (from_x, from_z) connects; `push` metres of knockback.
func take_hit(from_x: float, from_z: float, push_m: float) -> void:
	if lying():
		return
	hits += 1
	hp -= 1
	var dx := from_x - x
	var dz := from_z - z
	var d := sqrt(dx * dx + dz * dz)
	if d > 0.001:   # face the attacker, so the reaction reads (and a death falls away from them)
		fx = dx / d
		fz = dz / d
	moving = false
	if hp <= 0:
		stun = 0
		push = 0.0
		if getups > 0:
			getups -= 1
			floor_t = DOWN + RISE
		else:
			dead = true
		return
	stun = STUN
	push = push_m
	push_x = -fx
	push_z = -fz


## Down, getting up, or dead: not hittable and not in the way.
func lying() -> bool:
	return dead or floor_t > 0


func rising() -> bool:
	return floor_t > 0 and floor_t <= RISE


## A point given in its own frame (model x, z ahead) on the floor.
func local_to_world(p: Vector2) -> Vector2:
	return Vector2(x + p.x * fz + p.y * fx, z - p.x * fx + p.y * fz)


func step(sim, dt: float) -> void:
	moving = false
	if dead:
		return
	if floor_t > 0:
		floor_t -= 1
		if floor_t == RISE:   # starts up from where the body lies (the death clip carried it back)
			var p := local_to_world(RISE_SHIFT)
			x = p.x
			z = p.y
		if floor_t == 0:
			hp = HP
		return
	if push > 0.0:
		var part := minf(push, maxf(push / 3.0, 0.01))   # eased out over a few ticks
		_slide(sim, push_x * part, push_z * part)
		push -= part
	if stun > 0:
		stun -= 1
		return
	sees = Geom.clear_line(sim.sight_walls, x, z, sim.x, sim.z)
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
	moving = _slide(sim, fx * step_len, fz * step_len)


## Moves by (dx, dz), kept on the floor and out of obstacles; false if it can't.
func _slide(sim, dx: float, dz: float) -> bool:
	var nx := x + dx
	var nz := z + dz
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
		return true
	return false


func state() -> Array:
	return [kind, snappedf(x, 0.0001), snappedf(z, 0.0001), snappedf(fx, 0.0001), snappedf(fz, 0.0001), moving, sees,
		hp, stun, hits, dead, snappedf(push, 0.0001), floor_t, getups]
