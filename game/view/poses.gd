## Fighter poses as text (D-008): joint rotations in degrees, blended in code by
## game/view/rig.gd. The body faces +x. Rotations about z swing a limb forward
## (+) or back (-); a knee bends with -z, an elbow with +z. "waist" z leans the
## upper body back (+) or forward (-), its y twists it. "lift" moves the hips
## up or down (m); "tilt" turns the whole body about z (lying down = 90).
## Missing joints take the "idle" values.
extends RefCounted

const V := Vector3.ZERO

const POSES := {
	"idle": {"waist": Vector3(0, 8, -6), "neck": Vector3(0, -6, 4),
		"sh_l": Vector3(0, 0, 48), "el_l": Vector3(0, 0, 100), "sh_r": Vector3(0, 0, 22), "el_r": Vector3(0, 0, 118),
		"hip_l": Vector3(0, 0, 16), "kn_l": Vector3(0, 0, -22), "hip_r": Vector3(0, 0, -14), "kn_r": Vector3(0, 0, -14),
		"lift": -0.05, "tilt": 0.0},
	"idle_b": {"waist": Vector3(0, 8, -8), "neck": Vector3(0, -6, 6),
		"sh_l": Vector3(0, 0, 44), "el_l": Vector3(0, 0, 104), "sh_r": Vector3(0, 0, 18), "el_r": Vector3(0, 0, 122),
		"hip_l": Vector3(0, 0, 18), "kn_l": Vector3(0, 0, -28), "hip_r": Vector3(0, 0, -12), "kn_r": Vector3(0, 0, -20),
		"lift": -0.08},
	"walk_a": {"waist": Vector3(0, 4, -8), "sh_l": Vector3(0, 0, 28), "el_l": Vector3(0, 0, 96), "sh_r": Vector3(0, 0, 40),
		"el_r": Vector3(0, 0, 104), "hip_l": Vector3(0, 0, 30), "kn_l": Vector3(0, 0, -12), "hip_r": Vector3(0, 0, -24),
		"kn_r": Vector3(0, 0, -36), "lift": -0.02},
	"walk_b": {"waist": Vector3(0, 12, -8), "sh_l": Vector3(0, 0, 56), "el_l": Vector3(0, 0, 100), "sh_r": Vector3(0, 0, 10),
		"el_r": Vector3(0, 0, 116), "hip_l": Vector3(0, 0, -24), "kn_l": Vector3(0, 0, -36), "hip_r": Vector3(0, 0, 30),
		"kn_r": Vector3(0, 0, -12), "lift": -0.02},
	"walk_mid": {"waist": Vector3(0, 8, -8), "hip_l": Vector3(0, 0, 2), "kn_l": Vector3(0, 0, -40), "hip_r": Vector3(0, 0, 2),
		"kn_r": Vector3(0, 0, -6), "lift": -0.07},
	# The jab chain: lead (far) hand, rear (near) hand, then a big rear hook.
	"jab1_wind": {"waist": Vector3(0, 18, -6), "sh_l": Vector3(0, 0, 40), "el_l": Vector3(0, 0, 120)},
	"jab1_hit": {"waist": Vector3(0, -22, -12), "neck": Vector3(0, 10, 6), "sh_l": Vector3(0, 0, 90), "el_l": Vector3(0, 0, 4),
		"sh_r": Vector3(0, 0, 18), "el_r": Vector3(0, 0, 124), "hip_l": Vector3(0, 0, 24), "kn_l": Vector3(0, 0, -16)},
	"jab2_wind": {"waist": Vector3(0, -20, -6), "sh_r": Vector3(0, 0, 10), "el_r": Vector3(0, 0, 130)},
	"jab2_hit": {"waist": Vector3(0, 30, -14), "neck": Vector3(0, -16, 6), "sh_r": Vector3(0, 0, 92), "el_r": Vector3(0, 0, 4),
		"sh_l": Vector3(0, 0, 34), "el_l": Vector3(0, 0, 110), "hip_r": Vector3(0, 0, -24), "kn_r": Vector3(0, 0, -6)},
	"hook_wind": {"waist": Vector3(0, 42, 2), "neck": Vector3(0, -24, 0), "sh_r": Vector3(-30, 0, -24), "el_r": Vector3(0, 0, 110),
		"sh_l": Vector3(0, 0, 60), "el_l": Vector3(0, 0, 90), "lift": -0.12, "hip_l": Vector3(0, 0, 30), "kn_l": Vector3(0, 0, -40)},
	"hook_hit": {"waist": Vector3(0, -46, -22), "neck": Vector3(0, 26, 10), "sh_r": Vector3(-20, 0, 128), "el_r": Vector3(0, 0, 36),
		"sh_l": Vector3(0, 0, -10), "el_l": Vector3(0, 0, 90), "hip_r": Vector3(0, 0, -30), "kn_r": Vector3(0, 0, -4),
		"hip_l": Vector3(0, 0, 36), "kn_l": Vector3(0, 0, -30), "lift": 0.02},
	"jump": {"waist": Vector3(0, 6, -10), "sh_l": Vector3(0, 0, 70), "el_l": Vector3(0, 0, 90), "sh_r": Vector3(0, 0, 50),
		"el_r": Vector3(0, 0, 100), "hip_l": Vector3(0, 0, 60), "kn_l": Vector3(0, 0, -90), "hip_r": Vector3(0, 0, 20),
		"kn_r": Vector3(0, 0, -70), "lift": 0.0},
	"jump_kick": {"waist": Vector3(0, 10, 18), "neck": Vector3(0, 0, -14), "sh_l": Vector3(0, 0, -40), "el_l": Vector3(0, 0, 60),
		"sh_r": Vector3(0, 0, 60), "el_r": Vector3(0, 0, 90), "hip_r": Vector3(0, 0, 100), "kn_r": Vector3(0, 0, -2),
		"hip_l": Vector3(0, 0, -20), "kn_l": Vector3(0, 0, -100), "lift": 0.0},
	"special_wind": {"waist": Vector3(0, 0, -20), "sh_l": Vector3(70, 0, 30), "el_l": Vector3(0, 0, 80),
		"sh_r": Vector3(-70, 0, 30), "el_r": Vector3(0, 0, 80), "hip_l": Vector3(0, 0, 40), "kn_l": Vector3(0, 0, -70),
		"hip_r": Vector3(0, 0, 40), "kn_r": Vector3(0, 0, -70), "lift": -0.25},
	"special": {"waist": Vector3(0, 0, 4), "neck": Vector3(0, 0, -6), "sh_l": Vector3(92, 0, 0), "el_l": Vector3(0, 0, 4),
		"sh_r": Vector3(-92, 0, 0), "el_r": Vector3(0, 0, 4), "hip_l": Vector3(0, 0, 10), "kn_l": Vector3(0, 0, -10),
		"hip_r": Vector3(0, 0, -10), "kn_r": Vector3(0, 0, -10), "lift": 0.15},
	"hurt": {"waist": Vector3(0, -10, 24), "neck": Vector3(0, 10, 22), "sh_l": Vector3(0, 0, 30), "el_l": Vector3(0, 0, 50),
		"sh_r": Vector3(0, 0, -20), "el_r": Vector3(0, 0, 40), "hip_l": Vector3(0, 0, 10), "kn_l": Vector3(0, 0, -30),
		"hip_r": Vector3(0, 0, -20), "kn_r": Vector3(0, 0, -10), "lift": -0.08},
	"hurt_b": {"waist": Vector3(0, 14, 30), "neck": Vector3(0, -10, 26), "sh_l": Vector3(0, 0, -10), "el_l": Vector3(0, 0, 60),
		"sh_r": Vector3(0, 0, 30), "el_r": Vector3(0, 0, 30), "lift": -0.1},
	"knock": {"waist": Vector3(0, 0, 30), "neck": Vector3(0, 0, 30), "sh_l": Vector3(0, 0, 150), "el_l": Vector3(0, 0, 30),
		"sh_r": Vector3(0, 0, 120), "el_r": Vector3(0, 0, 50), "hip_l": Vector3(0, 0, 50), "kn_l": Vector3(0, 0, -60),
		"hip_r": Vector3(0, 0, 20), "kn_r": Vector3(0, 0, -20), "lift": 0.0, "tilt": 55.0},
	"down": {"waist": Vector3(0, 0, 4), "neck": Vector3(0, 20, 8), "sh_l": Vector3(0, 0, 160), "el_l": Vector3(0, 0, 20),
		"sh_r": Vector3(0, 0, 120), "el_r": Vector3(0, 0, 40), "hip_l": Vector3(0, 0, 14), "kn_l": Vector3(0, 0, -30),
		"hip_r": Vector3(0, 0, 4), "kn_r": Vector3(0, 0, -6), "lift": -0.82, "tilt": 90.0},
	"getup": {"waist": Vector3(0, 0, -30), "neck": Vector3(0, 0, -10), "sh_l": Vector3(0, 0, 10), "el_l": Vector3(0, 0, 40),
		"sh_r": Vector3(0, 0, -30), "el_r": Vector3(0, 0, 20), "hip_l": Vector3(0, 0, 100), "kn_l": Vector3(0, 0, -120),
		"hip_r": Vector3(0, 0, 40), "kn_r": Vector3(0, 0, -100), "lift": -0.5, "tilt": 20.0},
	# A punk's haymaker: a long, readable wind-up, then the swing.
	"punch_wind": {"waist": Vector3(0, 46, 10), "neck": Vector3(0, -30, 0), "sh_r": Vector3(0, 0, -50), "el_r": Vector3(0, 0, 120),
		"sh_l": Vector3(0, 0, 60), "el_l": Vector3(0, 0, 60), "hip_l": Vector3(0, 0, 26), "kn_l": Vector3(0, 0, -30), "lift": -0.06},
	"punch_hit": {"waist": Vector3(0, -36, -18), "neck": Vector3(0, 20, 8), "sh_r": Vector3(0, 0, 96), "el_r": Vector3(0, 0, 6),
		"sh_l": Vector3(0, 0, 0), "el_l": Vector3(0, 0, 80), "hip_r": Vector3(0, 0, -28), "kn_r": Vector3(0, 0, -6),
		"hip_l": Vector3(0, 0, 30), "kn_l": Vector3(0, 0, -20)},
}


## The pose `name` with every joint filled in from idle.
static func full(name: String) -> Dictionary:
	var out: Dictionary = POSES.idle.duplicate()
	for k in POSES.get(name, {}):
		out[k] = POSES[name][k]
	return out
