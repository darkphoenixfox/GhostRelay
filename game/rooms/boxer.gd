extends RefCounted

const LAND_TICK := 52  # kick_fall at 2x: back down at clip tick 104, then floor recoil

# Axel's 30 fps clips. Forward hip motion is removed at bake time.
# [contact frame, last frame used, wind-up ticks, recovery ticks, advance, damage scale, next clip, stop distance]
# Stop at peak fist or knee extension plus room for the front of Noor's torso.
const BLOWS := {
	"low_left": [11, 24, 25, 12, 0.24, 0.65, "low_right", 1.13],
	"low_right": [18, 30, 18, 12, 0.22, 0.65, "body_hook", 0.99],
	"body_hook": [19, 65, 20, 42, 0.42, 1.0, "", 0.79],
	"step_hook": [12, 26, 28, 12, 0.46, 0.75, "reverse_punch", 0.96],
	"reverse_punch": [18, 31, 19, 13, 0.22, 0.75, "step_uppercut", 1.10],
	"step_uppercut": [19, 66, 23, 45, 0.38, 1.0, "", 0.83],
	"step_knee": [31, 74, 46, 48, 0.58, 1.6, "", 0.74],
	"groin_uppercut": [19, 66, 36, 52, 0.48, 1.5, "", 0.85],
}
const OPENERS := ["low_left", "step_hook", "step_knee", "groin_uppercut"]


static func strike(clip: String) -> Dictionary:
	var b: Array = BLOWS[clip]
	var contact: float = b[0] / 30.0
	var reach: float = b[7] + 0.15
	var move := {"name": clip, "clip": clip, "stop": b[7], "near": 0.0, "far": 1.30, "face": 0.68,
		"keys": [[0, 0.0], [b[2], contact], [b[2] + b[3], b[1] / 30.0]],
		"hits": [[b[2], reach, 0.56, b[5]]], "cool": 26, "track": b[2] - 8,
		"travel": [[0.0, 0.0], [contact, b[4]]]}
	if b[6] != "":
		move["then"] = [[b[6], 1.0]]
	return move


static func dodge() -> Dictionary:
	return {"name": "dodge_back", "clip": "evade", "hits": [], "back": true,
		"keys": [[0, 0.0], [48, 67.0 / 30.0]], "cool": 14, "track": 0,
		"travel": [[0.0, 0.0], [0.8, -0.08], [1.73, -0.44], [2.23, -0.534]],
		"air": [0.12, 0.72]}
