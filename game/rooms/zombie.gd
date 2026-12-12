## A zombie in the room rules (D-037): stands until it can see the player,
## then shambles toward them at its walk clip's own stride, turning as it
## goes, and stops at arm's length. It sees along a straight line on the floor
## plan: the room's walls and anything taller than SIGHT_H block it, low props
## (crates, benches) don't.
##
## Pursuit (D-049): the first time it sees her it screams (ROAR ticks, turning
## to her), then it is aggroed for good: when she slips out of sight it follows
## the trail of where she walked (a crumb every CRUMB metres), cutting to the
## newest crumb it can walk straight to. Rooms are joined by closed doors and
## each zombie belongs to its room, so it never follows her through one.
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
const WALK_PLAY := 1.9      # the walk clip plays this much faster (director: far too slow at its own pace)
const WALK := 0.351 * SCALE * WALK_PLAY   # m/s: the clip's stride at that pace (build_enemy.py prints it), so feet don't slide
const ROAR := 120           # ticks screaming when it first spots her: the scream clip (2.8 s) at ROAR_SPEED
const ROAR_SPEED := 1.4
const CRUMB := 0.35         # m between the crumbs of her trail it follows out of sight
const CRUMBS := 64          # crumbs kept (the oldest drop off)
const RADIUS := 0.3         # its footprint: a pill this wide (D-050), PILL_FRONT ahead to PILL_BACK behind
const PILL_FRONT := 0.2
const PILL_BACK := 0.1
const FALL_LEN := 1.45 * SCALE   # its fall carries the body this far back: kept clear of scenery
const FALL_R := 0.32
const SETTLE := 0.12             # share of its shift toward room for the fall made each tick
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
var aggro := false           # has seen her (or been hit): hunts her from now on
var roar := 0                # ticks of its first scream left
var settle := Vector2.ZERO   # still to slide (m) so the fall lands clear of scenery
var trail: Array = []        # Vector2: where she went since it last saw her (oldest first)
var freeze := 0              # hit-stop ticks left (D-056): it holds, then reels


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
	aggro = true
	roar = 0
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
	if freeze > 0:   # hit-stop: the blow's push, stagger and fall all wait
		freeze -= 1
		return
	if settle.length() > 0.0005:   # eases out of the way before it lands
		var part := settle * SETTLE if settle.length() > 0.01 else settle
		x += part.x
		z += part.y
		settle -= part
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
	var her := Vector2(sim.x, sim.z)
	if sees:
		if not aggro:
			aggro = true
			roar = ROAR
		trail = [her]   # where it last saw her
	elif aggro and (trail.is_empty() or (trail[-1] as Vector2).distance_to(her) > CRUMB):
		trail.append(her)
		if trail.size() > CRUMBS:
			trail.pop_front()
	if not aggro:
		return
	if roar > 0:   # screams, turning to her, before the chase
		roar -= 1
		_turn_to(sim.x, sim.z)
		return
	if sees:
		_head(sim, sim.x, sim.z, REACH, dt)
		return
	# Out of sight: cut to the newest crumb it can walk straight to.
	var me := Vector2(x, z)
	for i in range(trail.size() - 1, 0, -1):
		if _walkable(sim, me, trail[i]):
			trail = trail.slice(i)
			break
	if trail.size() > 1 and me.distance_to(trail[0]) < 0.25:
		trail.pop_front()
	var t: Vector2 = trail[0]
	_head(sim, t.x, t.y, REACH if trail.size() == 1 else 0.0, dt)


## A straight walk from a to b: no wall and no prop (low ones too) in the way.
func _walkable(sim, a: Vector2, b: Vector2) -> bool:
	return Geom.clear_line(sim.sight_walls, a.x, a.y, b.x, b.y) and Geom.clear_line(sim.room.obstacles, a.x, a.y, b.x, b.y)


## Turns a little toward (tx, tz); returns how well it now faces that way
## (1 = straight at it), or -2 if it is on the spot.
func _turn_to(tx: float, tz: float) -> float:
	var dx: float = tx - x
	var dz: float = tz - z
	var d := sqrt(dx * dx + dz * dz)
	if d < 0.001:
		return -2.0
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
	return fx * wx + fz * wz


## Turns toward (tx, tz) and walks there, stopping `stop` metres short.
func _head(sim, tx: float, tz: float, stop: float, dt: float) -> void:
	var facing := _turn_to(tx, tz)
	var d := Vector2(tx - x, tz - z).length()
	if d <= stop or facing < 0.5:   # turns on the spot until it roughly faces it
		return
	# It walks the way it faces, so it curves round as it turns.
	var step_len: float = minf(WALK * dt, d - stop)
	moving = _slide(sim, fx * step_len, fz * step_len)


## Knocked down: where must it be so its whole fall (the body carried back
## FALL_LEN) clears walls and props? It slides there as it falls.
func make_room(sim) -> void:
	var p: Array = Geom.push_pill(sim.room.floor, sim.room.obstacles, x, z,
		0.0, 0.0, -fx * FALL_LEN, -fz * FALL_LEN, FALL_R)
	settle = Vector2(p[0] - x, p[1] - z)


## Where the middle of its lying body ends up (for the blood pool).
func body_at() -> Vector2:
	return local_to_world(BODY_AT) + settle


## Moves by (dx, dz), kept on the floor and out of obstacles; false if it can't.
func _slide(sim, dx: float, dz: float) -> bool:
	var p: Array = Geom.push_pill(sim.room.floor, sim.room.obstacles, x + dx, z + dz,
		-fx * PILL_BACK, -fz * PILL_BACK, fx * PILL_FRONT, fz * PILL_FRONT, RADIUS)
	var nx: float = p[0]
	var nz: float = p[1]
	if Geom.inside(sim.room.floor, nx, nz):
		x = nx
		z = nz
		return true
	return false


func state() -> Array:
	return [kind, snappedf(x, 0.0001), snappedf(z, 0.0001), snappedf(fx, 0.0001), snappedf(fz, 0.0001), moving, sees,
		hp, stun, hits, dead, snappedf(push, 0.0001), floor_t, getups, aggro, roar, trail.size(), settle.snappedf(0.0001),
		(trail[-1] as Vector2).snappedf(0.0001) if not trail.is_empty() else Vector2.ZERO, freeze]
