## Stage 1, the Neon Gutter: one street with two fights where the camera
## locks (D-010). Each lock is a list of groups; a group comes on when the one
## before it is all down. Enemies: kind, side (1 right, -1 left), depth z,
## delay in ticks after the group starts.
extends RefCounted

const START_X := -3.5       # the player's start (the camera starts at 0)
const END_CAM := 46.0       # the camera stops here
const EXIT_X := 48.6        # walking this far right clears the stage (just inside the last screen's edge)

const LOCKS := [
	{"at": 9.0, "groups": [
		[{"kind": "punk", "side": 1, "z": 0.7, "delay": 0}, {"kind": "punk", "side": 1, "z": 2.3, "delay": 50},
			{"kind": "punk", "side": -1, "z": 1.5, "delay": 120}],
		[{"kind": "punk", "side": 1, "z": 1.2, "delay": 0}, {"kind": "punk", "side": -1, "z": 2.0, "delay": 30}],
	]},
	{"at": 31.0, "groups": [
		[{"kind": "punk", "side": 1, "z": 0.5, "delay": 0}, {"kind": "punk", "side": 1, "z": 1.6, "delay": 25},
			{"kind": "punk", "side": -1, "z": 2.6, "delay": 60}, {"kind": "punk", "side": 1, "z": 2.4, "delay": 140}],
		[{"kind": "punk", "side": -1, "z": 0.8, "delay": 0}, {"kind": "punk", "side": 1, "z": 1.8, "delay": 20},
			{"kind": "punk", "side": -1, "z": 2.2, "delay": 70}],
	]},
]
