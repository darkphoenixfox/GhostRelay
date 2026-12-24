extends RefCounted

const LAND_TICK := 42  # big_hit.fbx at 30 fps played at 2x. The rest is floor recoil.
const BODY_SCALE := 0.88  # Bake step paths and reach again when changing this.
const Steps = preload("res://game/rooms/capoeira_steps.gd")
const STANCES := ["idle", "ginga_variation_1", "ginga_variation_2", "ginga_variation_3"]
# Last frame and toe extension peaks on the 30 fps sources.
const STRIKES := {
	"capoeira_combo": [144, 63, 97, 105], "armada": [49, 37],
	"troca_1": [155, 78, 102], "rasteira_2": [74, 26, 57],
	"au_to_role": [120, 44], "chapa_2": [41, 20], "rasteira_1": [56, 16],
	"chapa_giratoria": [90, 70], "pontera": [41, 20], "martelo_2": [39, 14],
	"bencao": [41, 20], "meia_lua_de_frente": [74, 27], "armada_to_esquiva": [122, 40],
	"martelo_do_chau": [91, 34], "chapa_giratoria_2": [71, 54],
	"meia_lua_de_compasso": [52, 36], "martelo_do_chau_sem_mao": [92, 37],
	"martelo_3": [59, 27], "meia_lua_de_compasso_back": [66, 49],
	"queshada_2": [60, 45], "chapaeu_de_couro": [103, 46], "queshada_1": [78, 64]
}
# Source length and sidestep direction. Zero steps back.
const DEFENSE := {
	"esquiva_1": [138, 0], "esquiva_2": [67, 1], "esquiva_3": [65, 0],
	"esquiva_4": [84, 0], "esquiva_5": [65, -1], "ginga_sideways_to_au": [113, 1],
	"ginga_sideways_1": [50, 1], "ginga_sideways_2": [68, -1],
	"au": [87, -1], "ginga_backward": [34, 0], "macaco_side": [99, 1]
}


static func strikes() -> Array:
	var result := []
	for clip in STRIKES:
		var frames: Array = STRIKES[clip]
		var keys := [[0, 0.0]]
		var hits := []
		var tick := 0
		var prev := 0
		for i in range(1, frames.size()):
			var contact := int(frames[i]) - 2
			tick += clampi((contact - prev) * 2, 26 if i == 1 else 14, 58)
			keys.append([tick, contact / 30.0])
			hits.append([tick, Steps.REACH[clip][i - 1], 0.5, 0.75 if frames.size() > 2 else (1.5 if tick >= 54 else 1.0)])
			prev = contact
		keys.append([tick + clampi((frames[0] - prev) * 2, 20, 60), frames[0] / 30.0])
		result.append({"name": clip, "clip": clip, "near": 0.0, "far": 1.3, "face": 0.65,
			"keys": keys, "hits": hits, "cool": 24, "track": 0,
			"steps": Steps.PATHS[clip]})
	return result


static func dodge(rng: RandomNumberGenerator) -> Dictionary:
	return defense(DEFENSE.keys()[rng.randi() % DEFENSE.size()])


static func defense(clip: String) -> Dictionary:
	var length: float = DEFENSE[clip][0] / 30.0
	return {"name": "dodge_" + clip, "clip": clip, "hits": [], "cool": 12, "track": 0,
		"keys": [[0, 0.0], [clampi(roundi(length * 30), 38, 84), length]],
		"steps": Steps.PATHS[clip],
		"air": [length * 0.05, length * 0.38]}


static func displacement(move: Dictionary, seconds: float, start_gap: float) -> Vector2:
	var samples: Array = move.steps
	var frame := clampf(seconds * 30.0, 0.0, samples.size() * 0.5 - 1.0)
	var i := floori(frame) * 2
	var j := mini(i + 2, samples.size() - 2)
	var point := Vector2(samples[i], samples[i + 1]).lerp(Vector2(samples[j], samples[j + 1]), frame - floorf(frame)) * 0.001
	# The path is authored from 1.30 m. Make room during the wind-up if
	# she was closer, without homing in on her after she evades.
	if not move.hits.is_empty():
		point.y += (minf(start_gap, 1.30) - 1.30) * smoothstep(0.0, move.keys[1][1] * 0.85, seconds)
	return point
