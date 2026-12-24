## A body assembled from parts (D-013): the torso's file brings the skeleton,
## and every other part's skinned mesh moves onto that skeleton. Parts made by
## scripts/tools/split_parts.py share one bone list, so any character's part
## fits any body of the same frame. The model faces +z (glTF); turn the node
## to face along the street.
extends Node3D

## D-485. All Noor outfits and clones share this scale, including future variants.
## Apply it once at the body root so weapons and cloth follow the rig.
const NOOR_SCALE := 1.04
const BARE_SCALE := 0.889 * NOOR_SCALE  # Match the separate tank rig (D-122).
const PARTS := ["torso", "head", "arm_l", "arm_r", "leg_l", "leg_r"]
const PATH := "res://assets/models/characters/%s/%s.gltf"
const BONE_PREFIX := "mixamorig_"

## The room's fake reflection on her black latex (D-160): one material for
## every body, so the room sets its environment map once (set_env).
const LATEX_ENV = preload("res://game/view/shaders/latex_env.gdshader")
const CHROME_ENV = preload("res://game/view/shaders/chrome_env.gdshader")
enum Finish { LATEX, CHROME, GOLD }
var finish := Finish.LATEX
static var _materials := {Finish.LATEX: {}, Finish.CHROME: {}, Finish.GOLD: {}}
const NO_LATEX := ["head"]   # her hair is black too, and is not latex
static var _reflection_passes: Array[ShaderMaterial] = []
static var _env: Texture2D
static var _shine_level := 0.6      # the reflection's strength (the settings menu)

var skeleton: Skeleton3D
var parts := {}             # part -> MeshInstance3D
var _knee_shapes := {}
var cloth: SkeletonModifier3D   # spring bones on the cloth chains (D-044), if the body has any

## Cloth chains (cloth_rig.py) swing as spring bones (D-044). By chain name
## prefix: how stiff, how much air drag, how hard gravity pulls, and how fat
## each joint is against the colliders.
const CLOTH := {
	"Band": {"stiffness": 0.5, "drag": 0.35, "gravity": 0.6, "radius": 0.015},
	"Sash": {"stiffness": 0.3, "drag": 0.7, "gravity": 1.6, "radius": 0.03},   # loose, but damped: no whip (D-045)
}
# Colliders: bone, radius, from the bone's head to its child's (capsule), or a sphere at the head.
const COLLIDERS := [
	["LeftUpLeg", 0.085, "LeftLeg"], ["RightUpLeg", 0.085, "RightLeg"],
	["LeftLeg", 0.06, "LeftFoot"], ["RightLeg", 0.06, "RightFoot"],
	["Hips", 0.13, ""], ["Spine1", 0.12, ""], ["Neck", 0.07, "Head"],
]


static func has_outfit(folder: String) -> bool:
	return folder.is_valid_identifier() and PARTS.all(func(p): return ResourceLoader.exists(PATH % [folder, p]))


## Missing parts come from the default character folder.
func build(from: Dictionary, default: String = "kunoichi") -> void:
	scale = Vector3.ONE * NOOR_SCALE
	var base: Node = load(PATH % [from.get("torso", default), "torso"]).instantiate()
	add_child(base)
	skeleton = _skeleton_in(base)
	parts["torso"] = _meshes_in(skeleton)[0]
	_shine("torso", from.get("torso", default))
	for p in PARTS:
		if p != "torso":
			swap(p, from.get(p, default))
	_cloth()


## A spring-bone chain for every cloth chain on the skeleton (bones named
## <chain>_0 .. <chain>_n), with the legs, hips and neck to collide with.
func _cloth() -> void:
	var chains := {}
	for i in skeleton.get_bone_count():
		var n := skeleton.get_bone_name(i)
		if n.begins_with(BONE_PREFIX) or not n.contains("_"):
			continue
		var base := n.substr(0, n.rfind("_"))
		chains[base] = maxi(chains.get(base, -1), int(n.substr(n.rfind("_") + 1)))
	if chains.is_empty():
		return
	var sim := SpringBoneSimulator3D.new()
	sim.name = "Cloth"
	skeleton.add_child(sim)
	var cols: Array = []
	for c in COLLIDERS:
		var b := bone(c[0])
		if b < 0:
			continue
		var col: SpringBoneCollision3D
		var head := skeleton.get_bone_global_rest(b).origin
		if c[2] != "" and bone(c[2]) >= 0:
			var cap := SpringBoneCollisionCapsule3D.new()
			var tail := skeleton.get_bone_global_rest(bone(c[2])).origin
			cap.radius = c[1]
			cap.height = head.distance_to(tail) + c[1] * 2.0
			cap.position_offset = Vector3(0, head.distance_to(tail) / 2.0, 0)   # along the bone (+Y)
			col = cap
		else:
			var sp := SpringBoneCollisionSphere3D.new()
			sp.radius = c[1]
			col = sp
		col.bone_name = BONE_PREFIX + c[0]
		sim.add_child(col)
		cols.append(col)
	sim.set_setting_count(chains.size())
	var i := 0
	for base in chains:
		var cfg: Dictionary = CLOTH["Band"]
		for k in CLOTH:
			if base.begins_with(k):
				cfg = CLOTH[k]
		var last: int = chains[base]
		sim.set_root_bone_name(i, "%s_0" % base)
		sim.set_end_bone_name(i, "%s_%d" % [base, last])
		sim.set_extend_end_bone(i, true)   # the last bone swings too, about its own length
		sim.set_end_bone_direction(i, SpringBoneSimulator3D.BONE_DIRECTION_FROM_PARENT)
		var lb := skeleton.find_bone("%s_%d" % [base, last])
		sim.set_end_bone_length(i, skeleton.get_bone_rest(lb).origin.length())
		sim.set_stiffness(i, cfg.stiffness)
		sim.set_drag(i, cfg.drag)
		sim.set_gravity(i, cfg.gravity)
		sim.set_gravity_direction(i, Vector3.DOWN)
		sim.set_radius(i, cfg.radius)
		sim.set_enable_all_child_collisions(i, true)
		i += 1
	cloth = sim


## Puts character `who`'s version of `part` on this body.
func swap(part: String, who: String) -> void:
	if parts.has(part):
		parts[part].queue_free()
		parts.erase(part)
	var scene: Node = load(PATH % [who, part]).instantiate()
	var mesh: MeshInstance3D = _meshes_in(_skeleton_in(scene))[0]
	mesh.owner = null
	mesh.get_parent().remove_child(mesh)
	skeleton.add_child(mesh)
	mesh.skeleton = NodePath("..")
	parts[part] = mesh
	scene.free()
	if part in ["leg_l", "leg_r"]:
		_knee_shapes.erase(part)
		var shape := mesh.find_blend_shape_by_name("KneeFlex")
		if shape >= 0:
			var bone := skeleton.find_bone(BONE_PREFIX + ("LeftLeg" if part == "leg_l" else "RightLeg"))
			if bone >= 0:
				_knee_shapes[part] = [bone, shape, skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()]
		if _knee_shapes.is_empty():
			if skeleton.skeleton_updated.is_connected(_bend_knees):
				skeleton.skeleton_updated.disconnect(_bend_knees)
		elif not skeleton.skeleton_updated.is_connected(_bend_knees):
			skeleton.skeleton_updated.connect(_bend_knees)
	_shine(part, who)


## Linear skinning loses depth in proportion to the cosine of half the bend.
## Cap the correction beyond a right angle to keep deep crouches stable.
func _bend_knees() -> void:
	for part in _knee_shapes:
		var data: Array = _knee_shapes[part]
		var angle := skeleton.get_bone_pose_rotation(data[0]).angle_to(data[2])
		var amount := clampf((1.0 / cos(minf(angle, PI * .5) * .5) - 1.0) / .414214, 0.0, 1.0)
		parts[part].set_blend_shape_value(data[1], amount)


## Cache each finish independently, even when two outfits share a mesh.
func _shine(part: String, who: String) -> void:
	if part in NO_LATEX and finish == Finish.LATEX:
		return
	var mesh: MeshInstance3D = parts[part]
	var base := mesh.get_active_material(0)
	if not (base is BaseMaterial3D):
		return
	var cache: Dictionary = _materials[finish]
	var keep_latex := finish == Finish.GOLD and part not in NO_LATEX
	var use_roughness := who == "noor_third" and finish == Finish.LATEX
	var key := [base, keep_latex, use_roughness]
	if not cache.has(key):
		var material: BaseMaterial3D = base.duplicate()
		material.next_pass = _reflection(base, finish)
		if finish == Finish.LATEX:
			material.next_pass.set_shader_parameter("respect_roughness", use_roughness)
		if keep_latex:
			material.next_pass.next_pass = _reflection(base, Finish.LATEX)
		cache[key] = material
	mesh.set_surface_override_material(0, cache[key])


## A copy of a body material with the latex reflection pass over it (her other
## body uses it too, D-164).
static func with_latex(base: BaseMaterial3D) -> BaseMaterial3D:
	var material: BaseMaterial3D = base.duplicate()
	material.next_pass = _reflection(base, Finish.LATEX)
	return material


static func _reflection(base: BaseMaterial3D, mode: Finish) -> ShaderMaterial:
	var top := ShaderMaterial.new()
	top.shader = LATEX_ENV if mode == Finish.LATEX else CHROME_ENV
	if mode != Finish.LATEX:
		top.set_shader_parameter("gold", mode == Finish.GOLD)
	top.set_shader_parameter("albedo_tex", base.albedo_texture)
	top.set_shader_parameter("metal_tex", base.metallic_texture)
	_reflection_passes.append(top)
	_bind_env(top)
	top.set_shader_parameter("strength", _shine_level)
	return top


## How strongly her clothes reflect the room, 0 (not at all) to 1.
static func set_shine(level: float) -> void:
	_shine_level = level
	for m in _reflection_passes:
		m.set_shader_parameter("strength", level)


## Update cached passes and use the same maps for enemies spawned later.
static func set_env(tex: Texture2D) -> void:
	_env = tex
	for m in _reflection_passes:
		_bind_env(m)


static func _bind_env(m: ShaderMaterial) -> void:
	if m.shader == CHROME_ENV:
		m.set_shader_parameter("has_room", _env != null)
	m.set_shader_parameter("env", _env)


func bone(short_name: String) -> int:
	return skeleton.find_bone(BONE_PREFIX + short_name)


## Turns a bone from its rest by `degrees` about `axis` (in the bone's own space).
func turn(short_name: String, axis: Vector3, degrees: float) -> void:
	var i := bone(short_name)
	if i < 0:
		return
	var rest := skeleton.get_bone_rest(i).basis.get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(i, rest * Quaternion(axis.normalized(), deg_to_rad(degrees)))


func _skeleton_in(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var s := _skeleton_in(c)
		if s != null:
			return s
	return null


func _meshes_in(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		if c is MeshInstance3D:
			out.append(c)
	return out
