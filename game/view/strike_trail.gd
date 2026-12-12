## Motion blur for punches and kicks (D-048), faked as fighting games do: a
## short translucent smear swept behind the striking fist or foot. Each frame
## it samples every hand and foot (a short segment ending at the fist or toe);
## while a strike is under way, any limb moving faster than MIN_SPEED leaves
## that segment behind, and the samples of the last LIFE seconds are drawn as
## one ribbon that fades out toward its oldest end. Depth-tested, so the room's
## furniture hides it like it hides her.
extends MeshInstance3D

const LIFE := 0.075         # s a sample stays in the smear
const MIN_SPEED := 2.6      # m/s at the tip: only real strikes smear, not the guard
const ALPHA := 0.3          # at the newest end
const COLOR := Color(0.42, 0.42, 0.48)   # her suit, blurred: the room light tints it
# Limb: [joint the segment starts from, joint it runs through, reach past that
# joint as a share of the segment] -> the segment from a point between the two
# to the fist or toe tip.
const LIMBS := {
	"hand_l": ["LeftForeArm", "LeftHand", 0.45],
	"hand_r": ["RightForeArm", "RightHand", 0.45],
	"foot_l": ["LeftLeg", "LeftFoot", 0.4],
	"foot_r": ["RightLeg", "RightFoot", 0.4],
}

var active := false         # set by the actor: a strike is under way
var _skel: Skeleton3D
var _bones := {}            # limb -> [from bone, to bone]
var _hist := {}             # limb -> [{a, b, t}] newest last
var _last := {}             # limb -> last tip position
var _im := ImmediateMesh.new()
var _clock := 0.0


func setup(skeleton: Skeleton3D, prefix: String) -> void:
	_skel = skeleton
	for k in LIMBS:
		var a := skeleton.find_bone(prefix + LIMBS[k][0])
		var b := skeleton.find_bone(prefix + LIMBS[k][1])
		if a >= 0 and b >= 0:
			_bones[k] = [a, b]
			_hist[k] = []
	mesh = _im
	top_level = true                     # draws in world space
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	material_override = m
	process_priority = 100               # after the animation has posed her this frame


func _process(dt: float) -> void:
	if _skel == null:
		return
	_clock += dt
	var g := _skel.global_transform
	for k in _bones:
		var pa: Vector3 = g * _skel.get_bone_global_pose(_bones[k][0]).origin
		var pb: Vector3 = g * _skel.get_bone_global_pose(_bones[k][1]).origin
		var tip: Vector3 = pb + (pb - pa) * LIMBS[k][2]
		var base: Vector3 = pa.lerp(pb, 0.55)
		var speed := 0.0
		if _last.has(k) and dt > 0.0:
			speed = (tip - _last[k]).length() / dt
		_last[k] = tip
		var h: Array = _hist[k]
		if active and speed > MIN_SPEED:
			h.append({"a": base, "b": tip, "t": _clock})
		while not h.is_empty() and _clock - h[0].t > LIFE:
			h.pop_front()
	_draw()


func _draw() -> void:
	_im.clear_surfaces()
	var any := false
	for k in _hist:
		if _hist[k].size() >= 2:
			any = true
	if not any:
		return
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in _hist:
		var h: Array = _hist[k]
		for i in range(1, h.size()):
			var s0: Dictionary = h[i - 1]
			var s1: Dictionary = h[i]
			var a0 := _alpha(s0.t)
			var a1 := _alpha(s1.t)
			# Two triangles between consecutive segments; the root edge (by the
			# elbow or knee) thinner than the tip, as the tip moves most.
			_v(s0.a, a0 * 0.35); _v(s0.b, a0); _v(s1.b, a1)
			_v(s0.a, a0 * 0.35); _v(s1.b, a1); _v(s1.a, a1 * 0.35)
	_im.surface_end()


func _alpha(t: float) -> float:
	return ALPHA * clampf(1.0 - (_clock - t) / LIFE, 0.0, 1.0)


func _v(p: Vector3, a: float) -> void:
	_im.surface_set_color(Color(COLOR.r, COLOR.g, COLOR.b, a))
	_im.surface_add_vertex(p)
