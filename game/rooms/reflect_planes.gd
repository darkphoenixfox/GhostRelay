## Finds the flat surfaces a camera's reflection masks lie on (D-105), from
## its depth image: the floor, walls, tabletops. Each is a plane the game then
## mirrors the characters in. Pure: images and numbers in, planes out.
extends RefCounted

const STEP := 12          # looks at every STEP-th pixel each way
const REACH := 3          # pixels to a sample's neighbours, for its facing
const MASK_MIN := 0.08    # a mask lighter than this counts as reflective
const NEAR := 0.04        # metres from a plane within which a point is on it
const MIN_SHARE := 0.02   # a surface needs this share of the masked samples...
const MIN_COUNT := 24     # ...and at least this many


## The planes under the masks, biggest first, at most `most`. Each is a
## Vector4: the normal (x, y, z), facing the camera, and the offset w, so that
## dot(normal, point) = w on the plane.
## `depth` is the camera's packed depth image, `masks` its reflection masks
## (the same size), `cam` its room.json entry ({pos, look, fov}).
static func find(depth: Image, masks: Array, cam: Dictionary, far: float, most: int = 3) -> Array:
	var w := depth.get_width()
	var h := depth.get_height()
	var eye := Vector3(cam.pos[0], cam.pos[1], cam.pos[2])
	var fwd := (Vector3(cam.look[0], cam.look[1], cam.look[2]) - eye).normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	var up := right.cross(fwd)
	var t := tan(deg_to_rad(float(cam.get("fov", 50.0))) / 2.0)
	var aspect := float(w) / float(h)
	# Where a pixel's surface is in the room.
	var at := func(px: int, py: int) -> Vector3:
		var c := depth.get_pixel(px, py)
		var d := (roundf(c.r * 255.0) * 65536.0 + roundf(c.g * 255.0) * 256.0 + roundf(c.b * 255.0)) / 16777215.0 * far
		var sx := ((px + 0.5) / w * 2.0 - 1.0) * t * aspect
		var sy := (1.0 - (py + 0.5) / h * 2.0) * t
		return eye + (fwd + right * sx + up * sy) * d
	# The masked samples, and a vote for the plane each seems to lie on.
	var points: Array = []
	var facings: Array = []
	var votes := {}
	for py in range(STEP / 2, h - REACH, STEP):
		for px in range(STEP / 2, w - REACH, STEP):
			var lit := 0.0
			for m in masks:
				lit = maxf(lit, (m as Image).get_pixel(px, py).r)
			if lit < MASK_MIN:
				continue
			var p: Vector3 = at.call(px, py)
			var n: Vector3 = ((at.call(px, py + REACH) as Vector3) - p).cross((at.call(px + REACH, py) as Vector3) - p)
			if n.length() < 1e-9:
				continue
			n = n.normalized()
			points.append(p)
			facings.append(n if n.dot(eye - p) >= 0.0 else -n)
			if n.dot(eye - p) < 0.0:
				n = -n
			var key := Vector4i(roundi(n.x * 6.0), roundi(n.y * 6.0), roundi(n.z * 6.0), roundi(n.dot(p) * 8.0))
			if not votes.has(key):
				votes[key] = [0, Vector3.ZERO, 0.0]
			votes[key][0] += 1
			votes[key][1] += n
			votes[key][2] += n.dot(p)
	if points.is_empty():
		return []
	# Shallow water has tiny height changes at the rim. Neighbour samples
	# there can vote for tilted mirrors even when every hit is on the floor.
	if most > 0 and points.size() >= MIN_COUNT and points.all(func(p: Vector3): return absf(p.y) < 0.03):
		return [Vector4(0, 1, 0, 0)]
	# The best-voted planes, each counted again over every sample: a sample
	# is on a plane if it is within NEAR of it and faces its way (floor along
	# the foot of a wall is near the wall's plane, but is not wall).
	var keys := votes.keys()
	keys.sort_custom(func(a, b): return votes[a][0] > votes[b][0])
	var found: Array = []
	for key in keys.slice(0, 12):
		var v: Array = votes[key]
		var n: Vector3 = (v[1] as Vector3).normalized()
		var plane := _tidy(Vector4(n.x, n.y, n.z, float(v[2]) / float(v[0])))
		var same := false
		for f in found:
			var q: Vector4 = f[0]
			if Vector3(q.x, q.y, q.z).dot(Vector3(plane.x, plane.y, plane.z)) > 0.98 and absf(q.w - plane.w) < NEAR * 2.0:
				same = true
		if same:
			continue
		var pn := Vector3(plane.x, plane.y, plane.z)
		var count := 0
		for i in points.size():
			if absf(pn.dot(points[i]) - plane.w) < NEAR and pn.dot(facings[i]) > 0.95:
				count += 1
		if count >= MIN_COUNT and count >= points.size() * MIN_SHARE:
			found.append([plane, count])
	found.sort_custom(func(a, b): return a[1] > b[1])
	return found.slice(0, most).map(func(f): return f[0])


## A plane with a normal a hair off an axis set straight on it (the rooms are
## built of upright boxes), and the floor exactly the floor.
static func _tidy(p: Vector4) -> Vector4:
	var n := Vector3(p.x, p.y, p.z)
	for i in 3:
		if absf(n[i]) > 0.999:
			var s := signf(n[i])
			n = Vector3.ZERO
			n[i] = s
		elif absf(n[i]) < 0.02:
			n[i] = 0.0
	n = n.normalized()
	var d := p.w
	if n == Vector3.UP and absf(d) < 0.03:
		d = 0.0
	return Vector4(n.x, n.y, n.z, d)
