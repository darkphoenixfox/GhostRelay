## Contact shadows (D-174 to D-178): the dark a body leaves on the floor right
## where it touches it. Each part of the body has its outline on the floor (a
## foot's is foot-shaped, a shin's runs from knee to ankle), and its shadow is
## two things, as in a rendered picture: a thin, nearly black line hugging
## that outline, where no light gets under it, and a wide faint darkening
## round it. Both fade out as the part lifts off the floor. Standing, that is
## each sole; fallen or lying, the whole body, so it rests on the floor
## instead of floating over it. Add it to the character and give it the
## skeleton that shows.
extends Node3D

## [from bone, to bone, m the part is wide, m it reaches past each bone, the line's dark, the wide shadow's dark]
const PARTS := [
	["LeftFoot", "LeftToeBase", 0.11, 0.07, 0.55, 0.22], ["RightFoot", "RightToeBase", 0.11, 0.07, 0.55, 0.22],
	["LeftLeg", "LeftFoot", 0.13, 0.03, 0.5, 0.2], ["RightLeg", "RightFoot", 0.13, 0.03, 0.5, 0.2],
	["LeftUpLeg", "LeftLeg", 0.17, 0.04, 0.5, 0.2], ["RightUpLeg", "RightLeg", 0.17, 0.04, 0.5, 0.2],
	["Hips", "Spine2", 0.34, 0.1, 0.55, 0.26], ["Spine2", "Head", 0.34, 0.04, 0.55, 0.26], ["Neck", "Head", 0.19, 0.1, 0.5, 0.2],
	["LeftArm", "LeftForeArm", 0.1, 0.03, 0.45, 0.16], ["RightArm", "RightForeArm", 0.1, 0.03, 0.45, 0.16],
	["LeftForeArm", "LeftHand", 0.09, 0.07, 0.45, 0.16], ["RightForeArm", "RightHand", 0.09, 0.07, 0.45, 0.16]]
const LINE := 0.02            # m from the outline at which the dark by it has fallen to about a third
const WIDE := 0.2             # m the faint shadow reaches
const LEAN := 0.14            # m the faint shadow is pushed away from the room's lights, at most (D-179)
const FROM := 0.13            # m off the floor (the middle of the part) with its shadow still at full strength
const FADE := 0.22            # m more and it is gone
const Y := 0.011
const PREFIX := "mixamorig_"

## The skeleton it follows (hers changes with her body, D-121).
var skeleton: Skeleton3D:
	set(v):
		if v == skeleton:
			return
		skeleton = v
		_bones.clear()
		for p in PARTS:
			_bones.append([v.find_bone(PREFIX + p[0]), v.find_bone(PREFIX + p[1])] if v != null else [-1, -1])
## The room's lights ([position, energy, range]), set by the room view. Each
## part's faint shadow leans away from them, as seen from where it is (D-314).
static var lights: Array = []


## Which way the room's lights throw shadows over the floor at `at` (x, z), 0 to
## 1 long: 0 with the light overhead or all round, 1 with it all from one side.
## Each light weighs as much as it lights that spot.
static func lean_at(at: Vector3) -> Vector2:
	var sum := Vector3.ZERO
	var total := 0.0
	for l in lights:
		var from: Vector3 = l[0]
		var d := at - from
		var k := clampf(1.0 - d.length() / float(l[2]), 0.0, 1.0)
		var w := float(l[1]) * pow(k, 1.5)
		if w > 0.0 and d.length() > 0.01:
			sum += d.normalized() * w
			total += w
	return Vector2(sum.x, sum.z) / total if total > 0.001 else Vector2.ZERO
static var strength := 1.0    # the room's shadow strength (D-263), set by the room view
var _bones: Array = []
var _quads: Array = []        # [MeshInstance3D, ShaderMaterial] for each of PARTS
static var _shader: Shader


func _ready() -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec2 quad = vec2(1.0);    // m: the quad, across and along
uniform vec2 part = vec2(0.1);    // m: the part's outline, across and along
uniform float line = 0.03;
uniform float wide = 0.2;
uniform float line_dark = 0.0;
uniform float wide_dark = 0.0;
uniform vec2 lean = vec2(0.0);    // m, across and along: the faint shadow is pushed this way
void fragment() {
	vec2 p = (UV - 0.5) * quad;
	float r = part.x * 0.5;
	// How far outside the outline (a rounded bar): 0 under the part.
	float d = max(length(vec2(p.x, max(abs(p.y) - (part.y * 0.5 - r), 0.0))) - r, 0.0);
	// Darkest at the outline, falling away smoothly: no edge anywhere (D-179).
	float a = line_dark * exp(-d / line);
	vec2 q = p - lean;
	float dw = max(length(vec2(q.x, max(abs(q.y) - (part.y * 0.5 - r), 0.0))) - r, 0.0);
	float w = 1.0 - smoothstep(0.0, wide, dw);
	float dark = 1.0 - (1.0 - a) * (1.0 - wide_dark * w * w);
	ALBEDO = vec3(0.0);
	// (the picture is mixed in linear light: this makes `dark` the share of brightness taken as the eye sees it)
	ALPHA = 1.0 - pow(1.0 - dark, 2.2);
}
"""
	for p in PARTS:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.orientation = PlaneMesh.FACE_Y
		mi.mesh = q
		mi.top_level = true
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sm := ShaderMaterial.new()
		sm.shader = _shader
		sm.set_shader_parameter("line", LINE)
		sm.set_shader_parameter("wide", WIDE)
		mi.material_override = sm
		add_child(mi)
		_quads.append([mi, sm])


func _process(_dt: float) -> void:
	for i in _quads.size():
		var mi: MeshInstance3D = _quads[i][0]
		var sm: ShaderMaterial = _quads[i][1]
		var pair: Array = _bones[i] if i < _bones.size() else [-1, -1]
		if skeleton == null or pair[0] < 0 or pair[1] < 0 or not is_visible_in_tree():
			sm.set_shader_parameter("line_dark", 0.0)
			sm.set_shader_parameter("wide_dark", 0.0)
			continue
		var a: Vector3 = (skeleton.global_transform * skeleton.get_bone_global_pose(pair[0])).origin
		var b: Vector3 = (skeleton.global_transform * skeleton.get_bone_global_pose(pair[1])).origin
		var along := Vector2(b.x - a.x, b.z - a.z)
		var p: Array = PARTS[i]
		# The part's outline as it lies over the floor: as long as it is seen from above, and no shorter than it is wide.
		var part := Vector2(p[2], maxf(along.length() + p[3] * 2.0, p[2]))
		var quad := part + Vector2.ONE * (WIDE + LEAN) * 2.0
		var turn := Basis(Vector3.UP, atan2(along.x, along.y))
		var lean := lean_at((a + b) * 0.5)
		var push: Vector3 = turn.inverse() * Vector3(lean.x, 0.0, lean.y) * LEAN   # the lean, across and along the part
		sm.set_shader_parameter("lean", Vector2(push.x, push.z))
		mi.global_transform = Transform3D(turn.scaled(Vector3(quad.x, 1.0, quad.y)),
			Vector3((a.x + b.x) * 0.5, Y, (a.z + b.z) * 0.5))
		var k := clampf(1.0 - ((a.y + b.y) * 0.5 - FROM) / FADE, 0.0, 1.0) * strength
		sm.set_shader_parameter("quad", quad)
		sm.set_shader_parameter("part", part)
		sm.set_shader_parameter("line_dark", p[4] * k)
		sm.set_shader_parameter("wide_dark", p[5] * k)
