## A loose thing's body (D-341): one rigid box, cylinder or ball with a weight,
## moved by gravity and by what knocks it. It slides, turns, tips, tumbles,
## rolls and comes to rest on the floor; walls, props and other bodies stop it.
##
## Pure and deterministic (D-005): no nodes, no engine physics, no randomness.
## The room simulation owns the bodies and steps them at its fixed 60 Hz.
extends RefCounted

const Geom = preload("res://game/rooms/geom.gd")

const DT := 1.0 / 60.0
const GRAVITY := 9.8
const SUBSTEPS := 2           # steps of its own in each tick
const ITERS := 6              # passes over its points on the floor in each
const SLOP := 0.004           # m over the floor a point still counts as touching it
const REST_V := 0.7           # m/s: a touch slower than this doesn't bounce
const SLEEP_V := 0.06         # m/s and
const SLEEP_W := 0.3          # rad/s: slower than both, on a steady footing, for
const SLEEP_TICKS := 12       # this long, it has come to rest
const SETTLE := 0.7           # of its speed kept each tick as it settles
const CALM_V := 0.12          # ...or barely moving, on any footing (leaning on a wall), for
const CALM_W := 0.6
const CALM_TICKS := 90        # this long
const TEETER_TICKS := 10      # barely moving on an unsteady footing with nothing to lean on (balanced on an edge) this long, it goes over...
const TEETER_W := 0.5         # ...turned this fast (rad/s) about its footing, the way its weight pulls it
const MEET_V := 0.1           # m/s: coming at a standing body slower than this, it only rests against it
const BOX_DRAG := 1.5         # rad/s² a box's turning slows by while it touches the floor
const ROLL_SHARE := 3.0       # a rolling thing's turn carries about a third of its motion: slowed this much more, it slows by `roll`
const ROUND_POINTS := 8       # points round each end of a cylinder, against walls

## What it is made of: `grip` is its friction on the floor and on what it meets,
## `bounce` how much of a knock's speed it keeps, `roll` the m/s² a round one
## slows by as it rolls. "" is a thing with no material set.
const MATERIALS := {
	"": {"grip": 0.5, "bounce": 0.2, "roll": 0.8},
	"metal": {"grip": 0.4, "bounce": 0.3, "roll": 0.5},
	"plastic": {"grip": 0.4, "bounce": 0.4, "roll": 0.8},
	"wood": {"grip": 0.55, "bounce": 0.25, "roll": 0.9},
	"cardboard": {"grip": 0.65, "bounce": 0.05, "roll": 2.5},
	"rubber": {"grip": 0.9, "bounce": 0.6, "roll": 1.2},
}

var rag: RefCounted
var shape := "box"            # "box", "cylinder" or "ball"
var material := ""
var he := Vector3.ONE * 0.2   # half its size along its own x, y and z
var axis := 1                 # a cylinder's length runs along this one of its axes
var radius := 0.2             # a cylinder's or a ball's
var mass := 20.0
var inv_m := 0.05
var inv_i := Vector3.ONE      # 1 / its resistance to turning about each of its own axes
var grip := 0.5
var bounce := 0.2
var roll := 0.8
# A loose model draped over a fixed tabletop has contacts at two heights.
var fitted_core := false
var support: Array = []
var support_y := 0.0
var ground := 0.0             # the height of the floor under it
var pts: Array = []           # a box's own outline, from its middle, as modelled (D-343); none: its corners
var drop := 0.2               # how far its middle is over its base, standing as modelled (its weight may be low in it, D-345)
var origin := Vector3.ZERO    # where its model's origin is from its middle, in its own frame (for the view)

var p := Vector3.ZERO         # its middle
var q := Basis.IDENTITY       # how it is turned
var v := Vector3.ZERO         # m/s
var w := Vector3.ZERO         # rad/s
var asleep := true            # at rest: nothing to work out until something knocks it
var still := 0
var calm := 0
var contacts := 0             # how many of its points touch the floor
var leaning := false          # a wall or a prop holds it this tick
var teeter := 0
var firm := 0
var _footing := Vector3.ZERO  # the middle of its points on the floor, from its own middle
var knock := 0.0              # m/s: the hardest it met anything this tick (for its sound)


## A body of `size` (m, along its own axes) and `weight` kg, standing at `at`
## (the middle of its base) on a floor at that height, turned `yaw` degrees.
func _init(shp: String, size: Vector3, weight: float, mat: String, at: Vector3, yaw: float) -> void:
	shape = shp if shp in ["box", "cylinder", "ball"] else "box"
	material = mat if MATERIALS.has(mat) else ""
	var m: Dictionary = MATERIALS[material]
	grip = m.grip
	bounce = m.bounce
	roll = m.roll
	mass = maxf(weight, 0.1)
	inv_m = 1.0 / mass
	he = (size / 2.0).max(Vector3.ONE * 0.01)
	var i := Vector3.ONE
	if shape == "ball":
		radius = (he.x + he.y + he.z) / 3.0
		he = Vector3.ONE * radius
		i = Vector3.ONE * 0.4 * mass * radius * radius
	elif shape == "cylinder":
		# Its length runs along the axis whose other two sizes are most alike:
		# upright for a barrel, along the floor for a pipe modelled lying down.
		var best := INF
		for k in [1, 0, 2]:
			var a: float = he[(k + 1) % 3]
			var b: float = he[(k + 2) % 3]
			var off := absf(a - b) / maxf(a, b)
			if off < best - 0.0001:
				best = off
				axis = k
		radius = (he[(axis + 1) % 3] + he[(axis + 2) % 3]) / 2.0
		var hl: float = he[axis]
		he = Vector3.ONE * radius
		he[axis] = hl
		i = Vector3.ONE * mass * (3.0 * radius * radius + 4.0 * hl * hl) / 12.0
		i[axis] = 0.5 * mass * radius * radius
	else:
		i = Vector3(he.y * he.y + he.z * he.z, he.x * he.x + he.z * he.z, he.x * he.x + he.y * he.y) * mass / 3.0
	inv_i = Vector3(1.0 / i.x, 1.0 / i.y, 1.0 / i.z)
	ground = at.y
	q = Basis(Vector3.UP, deg_to_rad(yaw))
	drop = he.y
	p = Vector3(at.x, at.y + he.y, at.z)


## Put as it was left: its middle and its turn [x, y, z, w].
func put(at: Array, turn: Array) -> void:
	if at.size() == 3 and turn.size() == 4:
		p = Vector3(at[0], at[1], at[2])
		q = Basis(Quaternion(turn[0], turn[1], turn[2], turn[3]).normalized())
	v = Vector3.ZERO
	w = Vector3.ZERO
	asleep = true


func wake() -> void:
	asleep = false
	still = 0
	calm = 0
	firm = 0


func state() -> Array:
	var t := q.get_rotation_quaternion()
	var result := [p.snappedf(0.0001), snappedf(t.x, 0.0001), snappedf(t.y, 0.0001), snappedf(t.z, 0.0001), snappedf(t.w, 0.0001), v.snappedf(0.0001), w.snappedf(0.0001), asleep]
	if rag != null:
		result.append([rag.ticks, rag.points, rag.previous])
	return result


## Its turn as [x, y, z, w], to keep.
func turn() -> Array:
	var t := q.get_rotation_quaternion()
	return [t.x, t.y, t.z, t.w]


## Half the box on the floor that holds all of it, x and z.
func half() -> Vector2:
	return Vector2(absf(q.x.x) * he.x + absf(q.y.x) * he.y + absf(q.z.x) * he.z,
		absf(q.x.z) * he.x + absf(q.y.z) * he.y + absf(q.z.z) * he.z)


## How far it reaches over and under its middle.
func reach_y() -> float:
	if shape == "ball":
		return radius
	return absf(q.x.y) * he.x + absf(q.y.y) * he.y + absf(q.z.y) * he.z


## True while it stands the way it was modelled, on the floor.
func upright() -> bool:
	return q.y.y > 0.96 and p.y - drop - ground < 0.05


## What it covers of the floor, as a box: [u, length along u, length across];
## u is a unit direction on the floor, along its longest side as it lies.
func rect() -> Array:
	if shape == "ball":
		return [Vector2.RIGHT, radius * 2.0, radius * 2.0]
	var hs: Array = [Vector2(q.x.x, q.x.z) * he.x, Vector2(q.y.x, q.y.z) * he.y, Vector2(q.z.x, q.z.z) * he.z]
	var u := Vector2.RIGHT
	var most := 0.0001
	for h in hs:
		if (h as Vector2).length() > most:
			most = (h as Vector2).length()
			u = (h as Vector2) / most
	var side := Vector2(-u.y, u.x)
	var along := 0.0
	var across := 0.0
	for h in hs:
		along += absf((h as Vector2).dot(u))
		across += absf((h as Vector2).dot(side))
	return [u, along * 2.0, across * 2.0]


## Its core against walls, props and other bodies: a pill inside what it covers.
## [ax, az, r]: the segment runs from -(ax, az) to (ax, az) about its middle.
func pill() -> Array:
	var r := rect()
	var u: Vector2 = r[0]
	if r[1] >= r[2]:
		return [u.x * (r[1] - r[2]) / 2.0, u.y * (r[1] - r[2]) / 2.0, r[2] / 2.0]
	return [-u.y * (r[2] - r[1]) / 2.0, u.x * (r[2] - r[1]) / 2.0, r[1] / 2.0]


## A push `j` (kg·m/s) at `r` from its middle: it moves and turns it.
func punch(j: Vector3, r: Vector3) -> void:
	if rag != null:
		rag.hit(p + r, j * inv_m)
	v += j * inv_m
	w += _ii(r.cross(j))
	wake()


## A blow that would send it off at `speed` (m/s) along `dir` if it landed on
## its middle, landing at `at`: off its middle it turns or tips it as well.
func blow(at: Vector3, dir: Vector3, speed: float) -> void:
	punch(dir * speed * mass, at - p)


## Something moving at `speed` (m/s) along `n` meets it at `at`: it is knocked
## on at least that fast there, bouncing by `e`, with no more than `most`
## kg·m/s. Returns how fast they met.
func knocked(at: Vector3, n: Vector3, speed: float, e := 0.0, most := INF) -> float:
	var r := at - p
	var vn := (v + w.cross(r)).dot(n) - speed
	if vn >= 0.0:
		return 0.0
	var k := inv_m + _ii(r.cross(n)).cross(r).dot(n)
	punch(n * minf(-(1.0 + e) * vn / k, most), r)
	return -vn


## One tick. `floor` is the room's outline and `solids` the outlines near it
## that it can't enter (props, fixed things).
func step(floor: Array, solids: Array) -> void:
	knock = 0.0
	if asleep:
		return
	leaning = false
	var walls := not solids.is_empty() or Geom.inside_by(floor, p.x, p.z) < he.length() + 0.3
	var h := DT / SUBSTEPS
	for i in SUBSTEPS:
		p += v * h
		var turned := w.length()
		if turned > 0.000001:
			q = Basis(w / turned, turned * h) * q
		if walls:
			_walls(floor, solids)
		v.y -= GRAVITY * h
		_floor()
	q = q.orthonormalized()
	if contacts > 0:   # rolling and turning on the floor wear off
		if shape == "cylinder":   # (its roll about its length only: tipping over is not rolling)
			var a: Vector3 = q[axis]
			var about := w.dot(a)
			w += a * (move_toward(about, 0.0, ROLL_SHARE * roll / radius * DT) - about)
			w = w.move_toward(Vector3.ZERO, BOX_DRAG * DT)
		else:
			w = w.move_toward(Vector3.ZERO, (BOX_DRAG if shape == "box" else ROLL_SHARE * roll / radius) * DT)
	firm = 3 if contacts >= (3 if shape == "box" else (2 if shape == "cylinder" else 1)) else maxi(firm - 1, 0)
	var steady := firm > 0   # (on a footing that holds it, give or take a tick)
	if steady and v.length() < SLEEP_V and w.length() < SLEEP_W:   # settling: the last of its motion dies away
		v *= SETTLE
		w *= SETTLE
	var slow := contacts > 0 and v.length() < CALM_V and w.length() < CALM_W
	still = still + 1 if steady and v.length() < SLEEP_V and w.length() < SLEEP_W else 0
	calm = calm + 1 if slow and (steady or leaning) else 0
	teeter = teeter + 1 if slow and not steady and not leaning else 0
	if teeter >= TEETER_TICKS:   # balanced on an edge or a rim: nothing stays so
		teeter = 0
		var pull := _footing.cross(Vector3.UP)
		var over := (pull.normalized() if pull.length() > 0.0005 else q.x) * TEETER_W
		w += over
		v += over.cross(-_footing)
	if still >= SLEEP_TICKS or calm >= CALM_TICKS:
		asleep = true
		v = Vector3.ZERO
		w = Vector3.ZERO


## Two bodies that overlap part: each is knocked by the other, by their
## weights. Returns how fast they met (0 when they don't touch).
static func collide(a, b) -> float:
	if a.asleep and b.asleep:
		return 0.0
	var lo := maxf(a.p.y - a.reach_y(), b.p.y - b.reach_y())
	var hi := minf(a.p.y + a.reach_y(), b.p.y + b.reach_y())
	if hi - lo < 0.02:   # one is over the other
		return 0.0
	var pa: Array = a.pill()
	var pb: Array = b.pill()
	var ca := Vector2(a.p.x, a.p.z)
	var cb := Vector2(b.p.x, b.p.z)
	var da := Vector2(pa[0], pa[1])
	var db := Vector2(pb[0], pb[1])
	var near: Array = Geom.segments_nearest(ca - da, ca + da, cb - db, cb + db)
	var gap: Vector2 = near[1] - near[0]
	var d := gap.length()
	var depth: float = pa[2] + pb[2] - d
	if depth <= 0.0:
		return 0.0
	var n2 := gap / d if d > 0.0001 else ((cb - ca).normalized() if cb != ca else Vector2.RIGHT)
	var n := Vector3(n2.x, 0.0, n2.y)
	var c2: Vector2 = near[0] + n2 * (pa[2] - depth / 2.0)
	var c := Vector3(c2.x, (lo + hi) / 2.0, c2.y)
	var ra: Vector3 = c - a.p
	var rb: Vector3 = c - b.p
	var rel: Vector3 = b.v + b.w.cross(rb) - a.v - a.w.cross(ra)
	var vn := rel.dot(n)
	var met := 0.0
	if vn < 0.0:
		met = -vn
		var e: float = minf(a.bounce, b.bounce) if met > REST_V else 0.0
		var k: float = a.inv_m + b.inv_m + a._ii(ra.cross(n)).cross(ra).dot(n) + b._ii(rb.cross(n)).cross(rb).dot(n)
		var j := (1.0 + e) * met / k
		var stir_a: bool = j * a.inv_m > 0.03
		var stir_b: bool = j * b.inv_m > 0.03
		a._push(n * -j, ra, stir_a)
		b._push(n * j, rb, stir_b)
		# They rub: what is left of their speed across each other.
		rel = b.v + b.w.cross(rb) - a.v - a.w.cross(ra)
		var slip := rel - n * rel.dot(n)
		var s := slip.length()
		if s > 0.0001:
			var t := slip / s
			var kt: float = a.inv_m + b.inv_m + a._ii(ra.cross(t)).cross(ra).dot(t) + b._ii(rb.cross(t)).cross(rb).dot(t)
			var jt := minf(s / kt, sqrt(a.grip * b.grip) * j)
			a._push(t * jt, ra, stir_a)
			b._push(t * -jt, rb, stir_b)
		a.knock = maxf(a.knock, met)
		b.knock = maxf(b.knock, met)
	# Apart: the lighter gives more way; one at rest only when the other is well into it.
	var wa: float = a.inv_m if not a.asleep or depth > 0.02 else 0.0
	var wb: float = b.inv_m if not b.asleep or depth > 0.02 else 0.0
	if wa + wb > 0.0:
		a.p -= n * depth * wa / (wa + wb)
		b.p += n * depth * wb / (wa + wb)
		if depth > 0.02:
			a.wake()
			b.wake()
	return met


## Use the projected model outline for a fallen or rotated prop. Reuse its
## local hull while it translates, including for sleeping props.
var _plan_basis := Basis.IDENTITY
var _plan: Array = []


func footprint() -> Array:
	if _plan.is_empty() or q != _plan_basis:
		_plan_basis = q
		var points := PackedVector2Array()
		if shape == "ball":
			for i in 12:
				points.append(Vector2.from_angle(i * TAU / 12.0) * radius)
		else:
			for corner in _hull():
				points.append(Vector2(corner.x, corner.z))
		var hull := Geometry2D.convex_hull(points)
		_plan = []
		for i in hull.size() - 1:   # closed ring
			_plan.append(hull[i])
	var poly: Array = []
	for v2 in _plan:
		poly.append([p.x + v2.x, p.z + v2.y])
	return poly


func penetration(at: Vector2, rad: float) -> Vector2:
	var delta := Vector2(p.x, p.z) - at
	if delta.length_squared() > pow(he.length() + rad, 2) or p.y - reach_y() - ground > 1.6:
		return Vector2.ZERO
	var poly := footprint()
	var near := Geom.nearest_edge(poly, at.x, at.y)
	var gap := Vector2(near[0], near[1]) - at
	var dist := gap.length()
	if dist < 0.00001:
		return delta.normalized() * rad
	if Geom.inside(poly, at.x, at.y):
		return -gap * ((rad + dist) / dist)
	return gap * (maxf(rad - dist, 0.0) / dist)


func meet_round(cx: float, cz: float, rad: float) -> float:
	var pen := penetration(Vector2(cx, cz), rad)
	if pen == Vector2.ZERO:
		return 0.0
	var depth := pen.length()
	var n2 := pen / depth
	var n := Vector3(n2.x, 0.0, n2.y)
	p += n * depth
	var at := Vector3(cx + n2.x * rad, clampf(p.y, ground + 0.2, ground + 1.4), cz + n2.y * rad)
	if (v + w.cross(at - p)).dot(n) > -MEET_V:   # resting against it, or leaving
		return 0.0
	var met := knocked(at, n, 0.0, bounce * 0.5)
	knock = maxf(knock, met)
	return met


## Moves it by `d` on the floor if walls and props let it; returns how far it went.
func nudge(d: Vector2, floor: Array, solids: Array) -> Vector2:
	var from := Vector2(p.x, p.z)
	p += Vector3(d.x, 0.0, d.y)
	var hold_v := v
	var hold_w := w
	_walls(floor, solids)
	v = hold_v
	w = hold_w
	return Vector2(p.x, p.z) - from


# --- Its own workings ----------------------------------------------------------

## 1 / its resistance to turning, as it is turned now, applied to `x`.
func _ii(x: Vector3) -> Vector3:
	return q * ((x * q) * inv_i)


func _push(j: Vector3, r: Vector3, stir: bool) -> void:
	if asleep and not stir:
		return
	v += j * inv_m
	w += _ii(r.cross(j))
	if stir:
		wake()


## The points it can touch the floor with, from its middle: a box's corners (or
## its model's outline, D-343); a
## cylinder's lowest point round each end, the one opposite and the two between
## (lying, the line under it; standing, four round its base); a ball's lowest.
func _floor_points() -> Array:
	if shape == "ball":
		return [Vector3(0.0, -radius, 0.0)]
	if shape == "cylinder":
		var a: Vector3 = q[axis]
		var d := a * a.y - Vector3.UP   # down, as far as its ends' rims go
		var e: Vector3
		if d.length_squared() < 0.000001:
			d = q[(axis + 1) % 3]
			e = q[(axis + 2) % 3]
		else:
			d = d.normalized()
			e = a.cross(d)
		var out: Array = []
		for s in [1.0, -1.0]:
			var c: Vector3 = a * (he[axis] * s)
			out.append_array([c + d * radius, c - d * radius, c + e * radius, c - e * radius])
		return out
	return _corners()


func _corners() -> Array:
	if not pts.is_empty():
		var out: Array = []
		for r in pts:
			out.append(q * (r as Vector3))
		return out
	var x := q.x * he.x
	var y := q.y * he.y
	var z := q.z * he.z
	return [x + y + z, x + y - z, x - y + z, x - y - z, -x + y + z, -x + y - z, -x - y + z, -x - y - z]


## The points it can touch walls and props with: a box's corners, points round
## a cylinder's ends. A ball has its pill alone, which is its own shape.
func _hull() -> Array:
	if shape == "box":
		return _corners()
	if shape == "ball":
		return []
	var a: Vector3 = q[axis]
	var d: Vector3 = q[(axis + 1) % 3]
	var e: Vector3 = q[(axis + 2) % 3]
	var out: Array = []
	for i in ROUND_POINTS:
		var t := TAU * i / ROUND_POINTS
		var rim := (d * cos(t) + e * sin(t)) * radius
		out.append(a * he[axis] + rim)
		out.append(a * -he[axis] + rim)
	return out


## The part of it furthest against `n` (what it meets a wall facing `n` with),
## from its middle: the middle of a face, of an edge, or a corner.
func _support(n: Vector3) -> Vector3:
	if shape == "ball":
		return n * -radius
	if shape == "cylinder":
		var a: Vector3 = q[axis]
		var an := a.dot(n)
		var out := Vector3.ZERO
		if absf(an) > 0.02:
			out = a * (he[axis] * -signf(an))
		var d := a * an - n
		if d.length() > 0.02:
			out += d.normalized() * radius
		return out
	var r := Vector3.ZERO
	for i in 3:
		var along: float = (q[i] as Vector3).dot(n)
		if absf(along) > 0.02:
			r += (q[i] as Vector3) * (he[i] * -signf(along))
	return r


## It meets something that doesn't move, facing `n`, with the part of it at `r`.
func _bump(n: Vector3, r: Vector3) -> void:
	var vn := (v + w.cross(r)).dot(n)
	if vn >= 0.0:
		return
	knock = maxf(knock, -vn)
	var k := inv_m + _ii(r.cross(n)).cross(r).dot(n)
	var j := -(1.0 + (bounce if -vn > REST_V else 0.0)) * vn / k
	v += n * j * inv_m
	w += _ii(r.cross(n * j))
	var vel := v + w.cross(r)
	var slip := vel - n * vel.dot(n)
	var s := slip.length()
	if s > 0.0001:
		var t := slip / s
		var kt := inv_m + _ii(r.cross(t)).cross(r).dot(t)
		var jt := minf(s / kt, grip * j)
		v -= t * jt * inv_m
		w -= _ii(r.cross(t * jt))


## Kept inside the room and out of props: each of its points that is through a
## wall or in a prop is knocked back, and it moves clear by the deepest; then
## its core (its pill) is pushed clear of what its points missed.
func _walls(floor: Array, solids: Array) -> void:
	var deepest := 0.0
	var out := Vector3.ZERO
	for r in _hull():
		var x: float = p.x + r.x
		var z: float = p.z + r.z
		var c: Array = []
		if not Geom.inside(floor, x, z):
			c = Geom.nearest_edge(floor, x, z)
		else:
			for o in solids:
				if not support.is_empty() and o == support and p.y + r.y >= support_y - 0.045:
					continue
				if Geom.inside(o, x, z):
					c = Geom.nearest_edge(o, x, z)
					break
		if c.is_empty():
			continue
		var n := Vector3(c[0] - x, 0.0, c[1] - z)
		var depth := n.length()
		if depth < 0.000001:
			continue
		n /= depth
		leaning = true
		_bump(n, r)
		if depth > deepest:
			deepest = depth
			out = n * depth
	p += out
	# An asymmetric pose has a long reach on only one side. Its sampled
	# hull handles the extremities. A full symmetric pill dislodges the back.
	var pl := [0.0, 0.0, minf(0.16, he.x)] if fitted_core else pill()
	# The plan-view pill cannot distinguish the chest from the legs.
	var sides := solids
	if not support.is_empty():
		sides = solids.filter(func(o): return o != support)
	var got: Array = Geom.push_pill(floor, sides, p.x, p.z, -pl[0], -pl[1], pl[0], pl[1], pl[2])
	var d := Vector3(got[0] - p.x, 0.0, got[1] - p.z)
	if d.length() > 0.00001:
		p += d
		leaning = true
		var n := d.normalized()
		_bump(n, _support(n))


func _on_top(r: Vector3) -> bool:
	return p.y + r.y >= support_y - 0.045 and Geom.inside(support, p.x + r.x, p.z + r.z)


## Resolve simultaneous floor and tabletop contacts with friction.
func _floor() -> void:
	var pts := _floor_points()
	var low := INF
	for r in pts:
		var lift := support_y - ground if not support.is_empty() and _on_top(r) else 0.0
		low = minf(low, (r as Vector3).y - lift)
	if p.y + low < ground:
		p.y = ground - low
	var rs: Array = []
	var bias: Array = []
	var kn: Array = []
	var kx: Array = []
	var kz: Array = []
	for r in pts:
		var surface := support_y if not support.is_empty() and _on_top(r) else ground
		if p.y + r.y - surface >= SLOP:
			continue
		var vn: float = v.y + w.cross(r).y
		rs.append(r)
		bias.append(-bounce * vn if vn < -REST_V else 0.0)
		knock = maxf(knock, -vn - GRAVITY * DT)
		kn.append(inv_m + _ii(r.cross(Vector3.UP)).cross(r).y)
		kx.append(inv_m + _ii(r.cross(Vector3.RIGHT)).cross(r).x)
		kz.append(inv_m + _ii(r.cross(Vector3.BACK)).cross(r).z)
	contacts = rs.size()
	if contacts == 0:
		return
	_footing = Vector3.ZERO
	for r in rs:
		_footing += (r as Vector3) / contacts
	var jn: Array = []
	var jt: Array = []
	jn.resize(contacts)
	jn.fill(0.0)
	jt.resize(contacts)
	jt.fill(Vector2.ZERO)
	for it in ITERS:
		for i in contacts:
			var r: Vector3 = rs[i]
			var vel := v + w.cross(r)
			var held := maxf(jn[i] + (bias[i] - vel.y) / kn[i], 0.0)
			var dj: float = held - jn[i]
			jn[i] = held
			if dj != 0.0:
				v.y += dj * inv_m
				w += _ii(r.cross(Vector3.UP * dj))
				vel = v + w.cross(r)
			var want: Vector2 = jt[i] + Vector2(-vel.x / kx[i], -vel.z / kz[i])
			var most: float = grip * jn[i]
			if want.length() > most:
				want = want.normalized() * most
			var d: Vector2 = want - jt[i]
			jt[i] = want
			if d != Vector2.ZERO:
				var j := Vector3(d.x, 0.0, d.y)
				v += j * inv_m
				w += _ii(r.cross(j))
