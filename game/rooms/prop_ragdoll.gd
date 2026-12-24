## World-space Verlet particles on a heavy DynBody pelvis, at the sim's 60 Hz.
## The staff export bakes the starting pose into independent skin bones.
extends RefCounted

const Geom = preload("res://game/rooms/geom.gd")
const NAMES := ["Hips","Neck","Head","LeftArm","LeftForeArm","LeftHand","RightArm","RightForeArm","RightHand","LeftUpLeg","LeftLeg","LeftFoot","LeftToeBase","RightUpLeg","RightLeg","RightFoot","RightToeBase"]
# Parent, child, cone half-angle in radians, child contact radius.
const LINKS := [[0,1,1.64,0.12],[1,2,0.72,0.12],[3,4,1.35,0.06],[4,5,1.42,0.04],[6,7,1.35,0.06],[7,8,1.42,0.04],[9,10,0.85,0.08],[10,11,0.95,0.025],[11,12,0.6,0.03],[13,14,0.85,0.08],[14,15,0.95,0.025],[15,16,0.6,0.03]]
var rest := PackedVector3Array()
var points := PackedVector3Array()
var previous := PackedVector3Array()
var ticks := 0
var changed := false
var joint_range := 1.0
var momentum := 0.921


func bind(path: String, xf: Transform3D, saved: Array) -> bool:
	var model: Node = load(path).instantiate()
	var rigs := model.find_children("*", "Skeleton3D", true, false)
	if not rigs.is_empty():
		var rig: Skeleton3D = rigs[0]
		for key in NAMES:
			var idx := rig.find_bone(key)
			if idx < 0 or rig.get_bone_parent(idx) != -1:
				break
			rest.append(rig.get_bone_global_rest(idx).origin)
	model.free()
	if rest.size() != NAMES.size():
		return false
	points = xf * rest
	if saved.size() == rest.size():
		for i in saved.size():
			var xyz: Array = saved[i]
			points[i] = Vector3(xyz[0], xyz[1], xyz[2])
		changed = true
	previous = points.duplicate()
	return true


func hit(at: Vector3, velocity: Vector3) -> void:
	ticks = 100
	var kick := (velocity * 4.0).limit_length(5.0) / 60.0
	for link in LINKS:
		var j: int = link[1]
		previous[j] -= kick / (1.0 + 10.0 * points[j].distance_squared_to(at))


func _wall(pt: Vector3, poly: Array, radius: float, inside: bool) -> Vector3:
	var edge := Geom.nearest_edge(poly, pt.x, pt.z)
	var delta := Vector3(pt.x - edge[0], 0, pt.z - edge[1])
	var d := delta.length()
	if Geom.inside(poly, pt.x, pt.z) != inside:
		return pt - delta - delta.normalized() * radius
	return pt + delta.normalized() * maxf(0, radius - d)


func step(xf: Transform3D, body, floor_poly: Array, solids: Array) -> void:
	changed = true
	ticks = maxi(0, ticks - 1) if body.asleep else 90
	var base := xf * rest
	for i in [0,9,13]:
		points[i] = base[i]
	for link in LINKS:
		var j: int = link[1]
		var p := points[j]
		points[j] += (p - previous[j]) * momentum + Vector3.DOWN * (9.81 / 3600.0)
		previous[j] = p
	for iteration in 7:
		var chest := Basis.IDENTITY
		for link in LINKS:
			var i: int = link[0]
			var j: int = link[1]
			var axis := chest * (base[j] - base[i])
			var delta := points[j] - points[i]
			var direction := delta.normalized() if delta.length_squared() > 0.000001 else axis.normalized()
			var angle := axis.angle_to(direction)
			var limit: float = link[2] * joint_range
			if angle > limit:
				direction = axis.normalized().slerp(direction, limit / angle)
			var error := delta - direction * axis.length()
			if i in [4,7,10,11,14,15]:
				points[i] += error * 0.45
			points[j] = points[i] + direction * axis.length()
			var p := points[j]
			var radius: float = link[3]
			if j in [4,5,7,8]:
				var spine := Geometry3D.get_closest_point_to_segment(p, points[0], points[1])
				var outward := p - spine
				if outward.length() < 0.145 + radius:
					p = spine + outward.normalized() * (0.145 + radius)
			if iteration in [1,4,6]:
				p = _wall(p, floor_poly, radius, true)
				for poly in solids:
					if poly != body.support:
						p = _wall(p, poly, radius, false)
			var ground: float = body.ground
			if not body.support.is_empty() and Geom.inside(body.support, p.x, p.z):
				ground = body.support_y
			p.y = maxf(p.y, ground + radius)
			# The neck can clear a pillar before the trailing shoulder does.
			# Transfer that contact back to the chest, keeping its width.
			if j == 1:
				var turn := Basis(Quaternion(axis.normalized(), (p - points[0]).normalized()))
				for k in [3,6]:
					var shoulder: Vector3 = p + turn * (base[k] - base[1])
					var corrected := _wall(shoulder, floor_poly, 0.095, true)
					for poly in solids:
						if poly != body.support:
							corrected = _wall(corrected, poly, 0.095, false)
					corrected.y = maxf(corrected.y, ground + 0.09)
					p += corrected - shoulder
			points[j] = p
			if j == 1:
				chest = Basis(Quaternion(axis.normalized(), (p - points[0]).normalized()))
				for k in [3,6]:
					points[k] = p + chest * (base[k] - base[1])
			elif j == 8:
				chest = Basis.IDENTITY


func pose(rig: Skeleton3D, xf: Transform3D) -> void:
	if not changed:
		return
	var local := xf.affine_inverse() * points
	for link in LINKS:
		var i: int = link[0]
		var j: int = link[1]
		var idx := rig.find_bone(NAMES[i])
		var turn := Quaternion((rest[j] - rest[i]).normalized(), (local[j] - local[i]).normalized())
		rig.set_bone_pose(idx, Transform3D(Basis(turn) * rig.get_bone_rest(idx).basis, local[i]))


func save() -> Array:
	var out := []
	for p in points:
		out.append([p.x, p.y, p.z])
	return out
