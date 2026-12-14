## A blow's jolt through a body (D-127): the spine, neck and head snap back
## from the blow and to one side, hold through the hit-stop, then spring back.
## Laid over whatever clip is playing, so the same reaction clip never looks
## the same twice and the blow shows on the very frame it lands.
extends SkeletonModifier3D

# bone, share of the lean (degrees at strength 1), share of the twist
const BONES := [["Spine", 7.0, 4.0], ["Spine1", 7.0, 4.0], ["Spine2", 6.0, 3.0], ["Neck", 7.0, 3.0], ["Head", 13.0, 6.0]]
const RISE := 0.03           # s to the full jolt
const FALL := 9.0            # per second: how fast it springs back
const WOBBLE := 5.5          # Hz: it overshoots a little on the way back

var character: Node3D        # the node the game places and turns (it faces +z)
var hold := false            # the hit-stop is on: stay at the peak
var _bones: Array = []       # [bone index, lean, twist]
var _strength := 0.0
var _side := 1.0
var _t := 99.0


func setup(prefix: String) -> void:
	var sk := get_skeleton()
	for b in BONES:
		var i := sk.find_bone(prefix + b[0])
		if i >= 0:
			_bones.append([i, b[1], b[2]])


## A blow lands: `strength` 1 is a solid kick; `side` -1 or 1 is the way the body twists.
func jolt(strength: float, side: float) -> void:
	_strength = strength
	_side = side
	_t = 0.0


func _process_modification() -> void:
	if _strength <= 0.0:
		return
	if not hold or _t < RISE:
		_t += get_process_delta_time()
	var k := _t / RISE if _t < RISE else exp(-FALL * (_t - RISE)) * cos(TAU * WOBBLE * (_t - RISE))
	if _t > 1.2:
		_strength = 0.0
		return
	var sk := get_skeleton()
	# The body faces +z and stands along +y in the node above the skeleton's
	# scene; leaning back turns about (forward x up), the twist about up.
	var to_sk := sk.global_transform.basis.orthonormalized().inverse() * _body_basis()
	var lean_axis := (to_sk * Vector3(-1, 0, 0)).normalized()
	var twist_axis := (to_sk * Vector3(0, 1, 0)).normalized()
	for b in _bones:
		var g := sk.get_bone_global_pose(b[0]).basis.get_rotation_quaternion()
		var turn := Quaternion(twist_axis, deg_to_rad(b[2] * _side * _strength * k)) * Quaternion(lean_axis, deg_to_rad(b[1] * _strength * k))
		sk.set_bone_pose_rotation(b[0], sk.get_bone_pose_rotation(b[0]) * (g.inverse() * turn * g))


## The basis of the character's own node (the one the game turns to face).
func _body_basis() -> Basis:
	return character.global_transform.basis.orthonormalized() if character != null else Basis.IDENTITY
