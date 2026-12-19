## A model's outline for its loose body (D-343): the few points of it that
## reach furthest each way, in the model's own frame and units. A thing that
## has fallen over then lies on what it is made of (a chair on its back and
## its arms), not on the box around it.
##
## Read once from the model's file and kept; the same file gives the same
## points, so the simulation stays deterministic (D-005).
extends RefCounted

const REACH := 2              # the ways looked along: every (i, j, k) with each from -REACH to REACH
const MERGE := 0.01           # m: points closer than this (on each axis) are one

static var _kept: Dictionary = {}


## The outline points of the model at `path` ([] when it has none, or can't be read).
static func points(path: String) -> Array:
	return _of(path).points


## Where its weight is (D-345): the middle of the model's surface. Models are
## shells, and so are most loose things (a chair, a cart, a bucket), so more
## surface is more weight: a chair's is nearer its seat and base than its top.
static func middle(path: String) -> Vector3:
	return _of(path).middle


static func _of(path: String) -> Dictionary:
	if not _kept.has(path):
		var got := {"points": [], "middle": Vector3.ZERO}
		if path != "":
			got.points = _read(path, got)
		_kept[path] = got
	return _kept[path]


static func _read(path: String, got: Dictionary) -> Array:
	if not ResourceLoader.exists(path):
		return []
	var scene = load(path)
	if not scene is PackedScene:
		return []
	var root: Node = scene.instantiate()
	var all: PackedVector3Array = []
	var sum: Array = [Vector3.ZERO, 0.0]   # each face's middle by its area, and the area
	_gather(root, Transform3D.IDENTITY, all, sum)
	root.free()
	if all.size() < 4:
		return []
	if sum[1] > 0.0:
		got.middle = sum[0] / sum[1]
	var out: Array = []
	var seen: Dictionary = {}
	for i in range(-REACH, REACH + 1):
		for j in range(-REACH, REACH + 1):
			for k in range(-REACH, REACH + 1):
				if i == 0 and j == 0 and k == 0:
					continue
				var d := Vector3(i, j, k)
				var best := all[0]
				var most := best.dot(d)
				for pt in all:
					var along := pt.dot(d)
					if along > most:
						most = along
						best = pt
				var key := Vector3i((best / MERGE).round())
				if not seen.has(key):
					seen[key] = true
					out.append(best)
	return out


## The corners of each mesh under `n`, as they stand in the model's frame.
static func _gather(n: Node, above: Transform3D, into: PackedVector3Array, sum: Array) -> void:
	var here := above
	if n is Node3D:
		here = above * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var hull = (n as MeshInstance3D).mesh.create_convex_shape(true, false)
		if hull is ConvexPolygonShape3D:
			for pt in (hull as ConvexPolygonShape3D).points:
				into.append(here * pt)
		var faces: PackedVector3Array = (n as MeshInstance3D).mesh.get_faces()
		for f in range(0, faces.size() - 2, 3):
			var a := here * faces[f]
			var b := here * faces[f + 1]
			var c := here * faces[f + 2]
			var area := (b - a).cross(c - a).length()
			sum[0] += (a + b + c) * (area / 3.0)
			sum[1] += area
	for c in n.get_children():
		_gather(c, here, into, sum)
