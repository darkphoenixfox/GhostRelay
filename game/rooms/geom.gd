## Floor geometry for the room rules (D-021): polygons are arrays of [x, z].
extends RefCounted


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
