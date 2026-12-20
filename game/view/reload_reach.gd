## Two-bone arm placement after the aim and finger poses (D-371).
extends SkeletonModifier3D

const RoomSim = preload("res://game/rooms/room_sim.gd")
const DOWN := 0.34
const HOLD := 0.48
const BACK := float(RoomSim.RELOAD_SEAT) / RoomSim.RELOAD_TICKS
const ALIGN := BACK - 0.11
# Wrist and prop centres in metres in the pistol frame (+X is her left).
const PRIMARY := Vector3(-0.025, 0.026, -0.087)
const SUPPORT := Vector3(0.048, 0.008, -0.069)
const WELL := Vector3(0, -0.050, -0.009)
const MAG_SCALE := 0.88
const MAG_BASE := Vector3(-0.032, -0.034, 0.095)
const WAIST := Vector3(0.38, 0.30, 0.42)

const STOCK_GRIP := Vector3(-0.033, -0.061, -0.071)
const FORE_END := Vector3(0.068, -0.059, 0.312)
const SHELL_OFFSET := Vector3(-0.038, 0.036, 0.073)
var shotgun := false
var pump_offset := 0.0
var at := 0.0
var frame := Basis.IDENTITY
var amount := 0.0
var kick := 0.0
var _right: Array[int] = []
var _left: Array[int] = []
var _hip := -1


func setup(prefix: String) -> void:
	var sk := get_skeleton()
	for part in ["Arm", "ForeArm", "Hand"]:
		_right.append(sk.find_bone(prefix + "Right" + part))
		_left.append(sk.find_bone(prefix + "Left" + part))
	_hip = sk.find_bone(prefix + "LeftUpLeg")


# Slide the last part through the loosening fingers so they stay below the well.
static func magazine_offset(t: float) -> Vector3:
	return MAG_BASE + Vector3(0, 0.058, 0.012) * smoothstep(ALIGN, BACK, t)


func _support_target(gun: Vector3, axes: Basis, waist: Vector3) -> Vector3:
	var grip := gun + axes * SUPPORT
	if at <= 0.0:
		return grip
	if at < DOWN:
		var t := smoothstep(0.0, DOWN, at)
		return grip.lerp(waist, t) + axes.x * (0.055 * sin(PI * t))
	var seated := gun + axes * (WELL - magazine_offset(BACK))
	var below := gun + axes * (WELL - MAG_BASE - Vector3(0, 0.118, 0.024) * MAG_SCALE)
	if at < ALIGN:
		var t := smoothstep(HOLD, ALIGN, at)
		return waist.lerp(below, t) + axes.x * (0.04 * sin(PI * t))
	if at < BACK:
		return below.lerp(seated, smoothstep(ALIGN, BACK, at))
	var t := smoothstep(BACK, 1.0, at)
	return seated.lerp(grip, t) + axes.x * (0.045 * sin(PI * t))


# Local +Z points toward the muzzle. Both the grip and mesh travel toward
# the receiver, leaving clearance at the back of the stroke.
static func pump_travel(cooldown: int) -> float:
	var cycle := 1.0 - float(cooldown) / RoomSim.SLUG_TICKS
	return -0.066 * (smoothstep(0.15, 0.42, cycle) - smoothstep(0.42, 0.66, cycle))


# Wrist roll, finger curl and forearm twist release together for shell loading.
static func pump_hold(progress: float) -> float:
	return 1.0 - smoothstep(0.0, 0.34, progress) + smoothstep(0.78, 1.0, progress)


func _shotgun_support(gun: Vector3, axes: Basis, waist: Vector3) -> Vector3:
	var grip := gun + axes * (FORE_END + Vector3.BACK * pump_offset)
	var port := gun + axes * (Vector3(0, -0.032, 0.078) - SHELL_OFFSET)
	if at < 0.34:
		return grip.lerp(waist, smoothstep(0.0, 0.34, at))
	if at < 0.75:
		return waist.lerp(port, smoothstep(0.38, 0.75, at))
	return port.lerp(grip, smoothstep(0.78, 1.0, at))


func _process_modification() -> void:
	if amount <= 0.001 or _hip < 0 or -1 in _left or -1 in _right:
		return
	var sk := get_skeleton()
	var axes := sk.global_basis.orthonormalized().inverse() * frame
	var wrist := sk.get_bone_global_pose(_right[2]).origin
	var chest := sk.get_bone_global_pose(_right[0]).origin
	var reload_pull := smoothstep(0.0, DOWN, at) * (1.0 - smoothstep(BACK, 1.0, at))
	var waist := sk.get_bone_global_pose(_hip).origin + axes * WAIST * 0.20
	var primary: Vector3
	var support: Vector3
	if shotgun:
		# Anchor the butt against the shoulder and carry the fore-end with it.
		var gun := chest + axes * Vector3(0.055, 0.002 - 0.045 * reload_pull, 0.266 - 0.035 * kick)
		primary = gun + axes * STOCK_GRIP
		support = _shotgun_support(gun, axes, waist)
	else:
		# Keep some elbow travel for recoil, even in the fully extended clips.
		var reach := 0.397 - 0.032 * kick - 0.065 * reload_pull
		primary = chest + (wrist - chest).limit_length(reach)
		primary += axes.y * (0.011 * kick - 0.018 * reload_pull)
		support = _support_target(primary - axes * PRIMARY, axes, waist)
	var pole := Vector3(-0.65, -1, -0.15) if shotgun else Vector3(-1, -0.42, 0)
	_solve(sk, _right, primary, axes * pole)
	_solve(sk, _left, support, axes * Vector3(0.18, -1, -0.55), shotgun)


func _solve(sk: Skeleton3D, chain: Array[int], target: Vector3, pole: Vector3, wrap := false) -> void:
	var arm := sk.get_bone_global_pose(chain[0])
	var fore := sk.get_bone_global_pose(chain[1])
	var hand := sk.get_bone_global_pose(chain[2])
	var upper := fore.origin - arm.origin
	var lower := hand.origin - fore.origin
	var l1 := upper.length()
	var l2 := lower.length()
	var delta := hand.origin.lerp(target, amount) - arm.origin
	var d := clampf(delta.length(), absf(l1 - l2) + 0.001, l1 + l2 - 0.001)
	var dir := delta.normalized()
	var along := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var off := sqrt(maxf(l1 * l1 - along * along, 0.0))
	var bend := upper.normalized().lerp(pole, amount).slide(dir).normalized()
	var elbow := arm.origin + dir * along + bend * off
	var shoulder_turn := Basis(Quaternion(upper.normalized(), (elbow - arm.origin).normalized()))
	var tip := arm.origin + dir * d
	var elbow_turn := Basis(Quaternion(shoulder_turn * lower.normalized(), (tip - elbow).normalized()))
	sk.set_bone_global_pose(chain[0], Transform3D(shoulder_turn * arm.basis, arm.origin))
	var fore_basis := elbow_turn * shoulder_turn * fore.basis
	if wrap:
		# The rifle clip leaves about 120 degrees of forearm twist. Bend
		# from the upper arm's bind frame so the sleeve keeps its volume.
		var rest := sk.get_bone_global_rest(chain[1])
		var bind_lower := sk.get_bone_global_rest(chain[2]).origin - rest.origin
		var carry := shoulder_turn * arm.basis * sk.get_bone_global_rest(chain[0]).basis.inverse()
		var bend_only := Basis(Quaternion((carry * bind_lower).normalized(), (tip - elbow).normalized()))
		# Keep some palm-up rotation in the forearm to spare the wrist.
		var roll := Basis((tip - elbow).normalized(), deg_to_rad(-36))
		fore_basis = fore_basis.slerp(roll * bend_only * carry * rest.basis, amount * pump_hold(at))
	sk.set_bone_global_pose(chain[1], Transform3D(fore_basis, elbow))
	# Keep the wrist rotation from GunGrip as the elbow changes direction.
	sk.set_bone_global_pose(chain[2], Transform3D(hand.basis, tip))
