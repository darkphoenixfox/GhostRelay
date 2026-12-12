## The live greybox (D-065): a room drawn from its spec in the editor's
## colours, for cameras the director hasn't painted yet. Floor (a plain colour, D-071),
## walls facing in, ceiling, and every prop that isn't a live model (those are
## drawn anyway, D-058). See-through props are faint glass.
extends RefCounted

const SHADER = preload("res://game/view/shaders/greybox.gdshader")
const CYL_SIDES := 12   # as the editor and build_room.py make cylinders


static func build(room: Dictionary, spec: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Greybox"
	var cols: Dictionary = spec.get("colors", {})
	var h: float = room.get("wall_h", 3.2)
	var pts := PackedVector2Array()
	for p in room.floor:
		pts.append(Vector2(p[0], p[1]))
	var ccw := _area(pts) > 0.0
	var tris := Geometry2D.triangulate_polygon(pts)
	root.add_child(_mi(_flat(pts, tris, 0.0, ccw, true), _mat(cols.get("floor", [0.12, 0.12, 0.15]), 0.0, false)))
	root.add_child(_mi(_flat(pts, tris, h, ccw, false), _mat(cols.get("ceiling", [0.05, 0.05, 0.06]), 0.0, false)))
	root.add_child(_mi(_walls(pts, h, ccw), _mat(cols.get("wall", [0.18, 0.17, 0.22]), 0.0, false)))
	for pr in spec.get("props", []):
		if pr.has("model"):
			continue
		var mesh: Mesh
		if pr.get("shape", "box") == "cylinder":
			var cm := CylinderMesh.new()
			cm.top_radius = pr.size[0] / 2.0
			cm.bottom_radius = pr.size[0] / 2.0
			cm.height = pr.size[1]
			cm.radial_segments = CYL_SIDES
			cm.rings = 1
			mesh = cm
		else:
			var bm := BoxMesh.new()
			bm.size = Vector3(pr.size[0], pr.size[1], pr.size[2])
			mesh = bm
		var mat: Material
		if pr.get("glass", false):
			var g := StandardMaterial3D.new()
			g.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			g.albedo_color = Color(0.6, 0.85, 0.9, 0.18)
			mat = g
		else:
			mat = _mat(pr.get("color", [0.3, 0.3, 0.3]), float(pr.get("emit", 0.0)), false)
		var mi := _mi(mesh, mat)
		mi.position = Vector3(pr.pos[0], pr.pos[1] + pr.size[1] / 2.0, pr.pos[2])
		mi.rotation.y = deg_to_rad(float(pr.get("rot", 0.0)))
		root.add_child(mi)
	return root


## Gradient shading for the camera at `cam_pos` (D-081): every surface's
## shader gets the distance to the room's farthest corner from there.
static func aim(root: Node3D, room: Dictionary, cam_pos: Vector3) -> void:
	var h: float = room.get("wall_h", 3.2)
	var far := 0.0
	for p in room.floor:
		for y in [0.0, h]:
			far = maxf(far, cam_pos.distance_to(Vector3(p[0], y, p[1])))
	for mi in root.get_children():
		var m := (mi as MeshInstance3D).material_override as ShaderMaterial if mi is MeshInstance3D else null
		if m != null and m.shader == SHADER:
			m.set_shader_parameter("far", maxf(far, 2.5))


static func _mat(c: Array, emit: float, checker: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("color", Vector3(c[0], c[1], c[2]))
	m.set_shader_parameter("emit", emit)
	m.set_shader_parameter("checker", checker)
	return m


static func _mi(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## The floor (facing up) or ceiling (facing down) polygon at height y.
static func _flat(pts: PackedVector2Array, tris: PackedInt32Array, y: float, ccw: bool, up: bool) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP if up else Vector3.DOWN)
	for i in range(0, tris.size(), 3):
		var idx := [tris[i], tris[i + 1], tris[i + 2]]
		if ccw == up:   # wound like room_main's shadow catcher floor
			idx.reverse()
		for k in idx:
			st.add_vertex(Vector3(pts[k].x, y, pts[k].y))
	return st.commit()


## A face along each floor edge, facing into the room (as the shadow catcher's).
static func _walls(pts: PackedVector2Array, h: float, ccw: bool) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var e := (b - a).normalized()
		var n2 := Vector2(-e.y, e.x) if ccw else Vector2(e.y, -e.x)
		st.set_normal(Vector3(n2.x, 0.0, n2.y))
		var q := [Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, h, b.y), Vector3(a.x, h, a.y)]
		var order := [0, 1, 2, 0, 2, 3]
		if Vector3(e.x, 0, e.y).cross(Vector3.UP).dot(Vector3(n2.x, 0, n2.y)) > 0.0:
			order = [0, 2, 1, 0, 3, 2]
		for k in order:
			st.add_vertex(q[k])
	return st.commit()


static func _area(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		s += a.x * b.y - b.x * a.y
	return s / 2.0
