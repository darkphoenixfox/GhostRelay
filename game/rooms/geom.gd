## Floor geometry for the room rules (D-021): polygons are arrays of [x, z].
extends RefCounted

const PILL_SAMPLES := 4


static func inside(poly: Array, x: float, z: float) -> bool:
	var hit := false
	var n := poly.size()
	var j := n - 1
	for i in n:
		var xi: float = poly[i][0]
		var zi: float = poly[i][1]
		var xj: float = poly[j][0]
		var zj: float = poly[j][1]
		if (zi > z) != (zj > z) and x < (xj - xi) * (z - zi) / (zj - zi) + xi:
			hit = not hit
		j = i
	return hit


## How far (x, z) lies outside `poly`, in metres: 0 inside it (D-224).
static func outside_by(poly: Array, x: float, z: float) -> float:
	return 0.0 if inside(poly, x, z) else _edge_dist(poly, x, z)


## How far (x, z) lies inside `poly`, from its nearest edge: 0 outside it (D-292).
static func inside_by(poly: Array, x: float, z: float) -> float:
	return _edge_dist(poly, x, z) if inside(poly, x, z) else 0.0


static func _edge_dist(poly: Array, x: float, z: float) -> float:
	var best := INF
	var n := poly.size()
	for i in n:
		var ax: float = poly[i][0]
		var az: float = poly[i][1]
		var ex: float = poly[(i + 1) % n][0] - ax
		var ez: float = poly[(i + 1) % n][1] - az
		var ln := ex * ex + ez * ez
		var t := 0.0 if ln < 0.000001 else clampf(((x - ax) * ex + (z - az) * ez) / ln, 0.0, 1.0)
		var dx := x - (ax + t * ex)
		var dz := z - (az + t * ez)
		best = minf(best, dx * dx + dz * dz)
	return sqrt(best)


## Pushes a circle at (x, z) out of every edge of `poly` it overlaps; returns the new [x, z].
static func push_out(poly: Array, x: float, z: float, r: float) -> Array:
	var n := poly.size()
	for i in n:
		var ax: float = poly[i][0]
		var az: float = poly[i][1]
		var bx: float = poly[(i + 1) % n][0]
		var bz: float = poly[(i + 1) % n][1]
		var ex := bx - ax
		var ez := bz - az
		var len2 := ex * ex + ez * ez
		var t := 0.0
		if len2 > 0.0:
			t = clampf(((x - ax) * ex + (z - az) * ez) / len2, 0.0, 1.0)
		var cx := ax + ex * t
		var cz := az + ez * t
		var dx := x - cx
		var dz := z - cz
		var d2 := dx * dx + dz * dz
		if d2 < r * r and d2 > 0.0000001:
			var d := sqrt(d2)
			x = cx + dx / d * r
			z = cz + dz / d * r
	return [x, z]


## Pushes a pill (a capsule seen from above: the segment from (x+ax, z+az) to
## (x+bx, z+bz), `r` round it) inside `floor` and out of every obstacle by
## moving its centre (x, z); returns the new [x, z]. Bodies use it so the parts
## that lean out in their moves keep clear of scenery (D-050). A point of it
## right through a wall or deep in a prop comes back to the right side too.
static func push_pill(floor: Array, obstacles: Array, x: float, z: float, ax: float, az: float, bx: float, bz: float, r: float) -> Array:
	for k in 4:
		for i in PILL_SAMPLES:
			var s := float(i) / (PILL_SAMPLES - 1)
			var px := x + lerpf(ax, bx, s)
			var pz := z + lerpf(az, bz, s)
			var q: Array
			if not inside(floor, px, pz):
				q = _back_across(floor, px, pz, r)
			else:
				q = push_out(floor, px, pz, r)
			for o in obstacles:
				q = _back_across(o, q[0], q[1], r) if inside(o, q[0], q[1]) else push_out(o, q[0], q[1], r)
			x += q[0] - px
			z += q[1] - pz
	return [x, z]


## The point of `poly`'s outline nearest (x, z), as [x, z] (D-341).
static func nearest_edge(poly: Array, x: float, z: float) -> Array:
	var best := INF
	var cx := x
	var cz := z
	var n := poly.size()
	for i in n:
		var ax: float = poly[i][0]
		var az: float = poly[i][1]
		var ex: float = poly[(i + 1) % n][0] - ax
		var ez: float = poly[(i + 1) % n][1] - az
		var len2 := ex * ex + ez * ez
		var t := 0.0
		if len2 > 0.0:
			t = clampf(((x - ax) * ex + (z - az) * ez) / len2, 0.0, 1.0)
		var px := ax + ex * t
		var pz := az + ez * t
		var d2 := (x - px) * (x - px) + (z - pz) * (z - pz)
		if d2 < best:
			best = d2
			cx = px
			cz = pz
	return [cx, cz]


## The nearest points of two segments on the floor, a0-a1 and b0-b1: [on a, on b] (D-341).
static func segments_nearest(a0: Vector2, a1: Vector2, b0: Vector2, b1: Vector2) -> Array:
	var d1 := a1 - a0
	var d2 := b1 - b0
	var r := a0 - b0
	var a := d1.dot(d1)
	var e := d2.dot(d2)
	var f := d2.dot(r)
	var s := 0.0
	var t := 0.0
	if a <= 0.0000001 and e <= 0.0000001:
		return [a0, b0]
	if a <= 0.0000001:
		t = clampf(f / e, 0.0, 1.0)
	else:
		var c := d1.dot(r)
		if e <= 0.0000001:
			s = clampf(-c / a, 0.0, 1.0)
		else:
			var b := d1.dot(d2)
			var den := a * e - b * b
			if den > 0.0000001:
				s = clampf((b * f - c * e) / den, 0.0, 1.0)
			t = (b * s + f) / e
			if t < 0.0:
				t = 0.0
				s = clampf(-c / a, 0.0, 1.0)
			elif t > 1.0:
				t = 1.0
				s = clampf((b - c) / a, 0.0, 1.0)
	return [a0 + d1 * s, b0 + d2 * t]


## (x, z) on the wrong side of the nearest edge of `poly`: back across it, `r` past.
static func _back_across(poly: Array, x: float, z: float, r: float) -> Array:
	var best := INF
	var cx := x
	var cz := z
	var n := poly.size()
	for i in n:
		var ax: float = poly[i][0]
		var az: float = poly[i][1]
		var ex: float = poly[(i + 1) % n][0] - ax
		var ez: float = poly[(i + 1) % n][1] - az
		var len2 := ex * ex + ez * ez
		var t := 0.0
		if len2 > 0.0:
			t = clampf(((x - ax) * ex + (z - az) * ez) / len2, 0.0, 1.0)
		var px := ax + ex * t
		var pz := az + ez * t
		var d2 := (x - px) * (x - px) + (z - pz) * (z - pz)
		if d2 < best:
			best = d2
			cx = px
			cz = pz
	var d := sqrt(best)
	if d < 0.000001:
		return [x, z]
	return [cx + (cx - x) / d * r, cz + (cz - z) / d * r]


## True when segment a-b crosses segment c-d (touching ends count as crossing).
static func segments_cross(ax: float, az: float, bx: float, bz: float, cx: float, cz: float, dx: float, dz: float) -> bool:
	var d1 := _orient(cx, cz, dx, dz, ax, az)
	var d2 := _orient(cx, cz, dx, dz, bx, bz)
	var d3 := _orient(ax, az, bx, bz, cx, cz)
	var d4 := _orient(ax, az, bx, bz, dx, dz)
	return ((d1 > 0.0) != (d2 > 0.0)) and ((d3 > 0.0) != (d4 > 0.0))


static func _orient(ax: float, az: float, bx: float, bz: float, px: float, pz: float) -> float:
	return (bx - ax) * (pz - az) - (bz - az) * (px - ax)


## True when the straight line from (ax, az) to (bx, bz) crosses no edge of any polygon in `polys`.
static func clear_line(polys: Array, ax: float, az: float, bx: float, bz: float) -> bool:
	for poly in polys:
		var n: int = poly.size()
		for i in n:
			var p: Array = poly[i]
			var q: Array = poly[(i + 1) % n]
			if segments_cross(ax, az, bx, bz, p[0], p[1], q[0], q[1]):
				return false
	return true
