## Visual sight only. Read the final wrist pose after skeleton modifiers run.
extends Node3D

const ItemView = preload("res://game/view/item_view.gd")
const Greybox = preload("res://game/view/greybox.gd")
const LIGHT = preload("res://game/view/shaders/handgun_laser.gdshader")
const LENS := Vector3(0, 0.040, 0.144)
const RANGE := 60.0
const LIMBS := [
	["Hips", "Spine2", 0.155], ["LeftArm", "RightArm", 0.115],
	["LeftArm", "LeftForeArm", 0.065], ["LeftForeArm", "LeftHand", 0.055],
	["RightArm", "RightForeArm", 0.065], ["RightForeArm", "RightHand", 0.055],
	["LeftUpLeg", "LeftLeg", 0.085], ["LeftLeg", "LeftFoot", 0.065],
	["RightUpLeg", "RightLeg", 0.085], ["RightLeg", "RightFoot", 0.065],
]
var _beam: MeshInstance3D
var _dot: MeshInstance3D
var _room: Node3D
var _props: Array[MeshInstance3D] = []
var _rigs: Array = []
var _curtains: Array = []
var _origin: Vector3
var _dir: Vector3
var _distance: float


func _ready() -> void:
	_beam = _quad(false)
	_dot = _quad(true)
	hide()


func _quad(spot: bool) -> MeshInstance3D:
	var q := MeshInstance3D.new()
	q.mesh = QuadMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = LIGHT
	mat.set_shader_parameter("spot", spot)
	q.material_override = mat
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.layers = 3
	add_child(q)
	return q


func clear_room() -> void:
	if _room != null:
		_room.free()
		_room = null
	_props.clear()
	_rigs.clear()
	_curtains.clear()
	hide()


func _exit_tree() -> void:
	clear_room()


func _collect(view: Node3D) -> void:
	for sk in view.find_children("*", "Skeleton3D", true, false):
		var links := []
		for pair in LIMBS:
			var a: int = sk.find_bone("mixamorig_" + pair[0])
			var b: int = sk.find_bone("mixamorig_" + pair[1])
			if a >= 0 and b >= 0:
				links.append([a, b, pair[2]])
		if not links.is_empty():
			_rigs.append([sk, sk.find_bone("mixamorig_Head"), links])
	for obj in view.find_children("*", "MeshInstance3D", true, false):
		var mi := obj as MeshInstance3D
		if mi.mesh != null and mi.skin == null and not (mi.mesh is QuadMesh):
			_props.append(mi)


func prepare(room: Dictionary, spec: Dictionary, views: Array) -> void:
	clear_room()
	# Painted rooms keep their collision geometry in the editor spec.
	_room = Greybox.build(room, spec)
	for v in views:
		if v is ItemView and v.curtain != null:
			_curtains.append(v)
		else:
			_collect(v)


func _mesh(mi: MeshInstance3D, pose: Transform3D) -> void:
	if is_zero_approx(pose.basis.determinant()):
		return  # hidden by scale during a pickup or swap
	var inv := pose.affine_inverse()
	var a := inv * _origin
	var b := inv * (_origin + _dir * _distance)
	if mi.get_aabb().intersects_segment(a, b) == null:
		return
	var surface := mi.mesh.generate_triangle_mesh()
	if surface == null:
		return
	var hit := surface.intersect_segment(a, b)
	if not hit.is_empty():
		_distance = _origin.distance_to(pose * hit.position)


func _sphere(center: Vector3, radius: float) -> void:
	var delta := center - _origin
	var along := delta.dot(_dir)
	var disc := radius * radius - (delta - _dir * along).length_squared()
	if disc >= 0.0 and along > 0.0:
		_distance = minf(_distance, maxf(0.0, along - sqrt(disc)))


func _body(rig: Array) -> void:
	var sk: Skeleton3D = rig[0]
	if not sk.is_visible_in_tree():
		return
	var world := sk.global_transform
	if rig[1] >= 0:
		var head := world * sk.get_bone_global_pose(rig[1])
		_sphere(head.origin + head.basis.y.normalized() * 0.085, 0.117)
	for link in rig[2]:
		var a := world * sk.get_bone_global_pose(link[0]).origin
		var b := world * sk.get_bone_global_pose(link[1]).origin
		var n := maxi(1, ceili(a.distance_to(b) / link[2]))
		for i in n + 1:
			_sphere(a.lerp(b, float(i) / n), link[2])


func trace(start: Vector3, direction: Vector3) -> float:
	_origin = start
	_dir = direction.normalized()
	_distance = RANGE
	for mi in _room.get_children():
		_mesh(mi, mi.transform)
	for mi in _props:
		if is_instance_valid(mi) and mi.is_visible_in_tree():
			_mesh(mi, mi.global_transform)
	for rig in _rigs:
		if is_instance_valid(rig[0]):
			_body(rig)
	for v in _curtains:
		if v.is_visible_in_tree():
			var inv: Transform3D = v.global_transform.affine_inverse()
			_distance = v.curtain.ray_distance(inv * start, inv.basis * _dir, _distance)
	return _distance


func shine(gun: Transform3D, camera: Camera3D) -> void:
	var start := gun * LENS
	var forward := gun.basis.z.normalized()
	var length := trace(start, forward)
	visible = length > 0.001
	if not visible:
		return
	var eye := camera.global_position
	var across := forward.cross(eye - start).normalized()
	_beam.visible = not across.is_zero_approx()
	if _beam.visible:
		_beam.global_transform = Transform3D(Basis(forward * length, across, forward.cross(across)), start + forward * length * 0.5)
	_dot.visible = length < RANGE
	if _dot.visible:
		var end := start + forward * length
		# Lift off the surface along the viewing ray without shifting the dot on screen.
		_dot.global_transform = Transform3D(camera.global_basis, end + end.direction_to(eye) * 0.045)
