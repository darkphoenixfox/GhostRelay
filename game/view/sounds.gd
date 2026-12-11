## Slice 1's sound effects, made in code by core/util/synth.gd (no files).
extends RefCounted

const ECHO := [0.09, 0.3, 0.25]

const SOUNDS := {
	"gr_swing": {"voices": [[{"f": [900.0, 300.0], "t": 0.09, "w": "noise", "v": 0.12, "lp": 0.55}]]},
	"gr_swing_heavy": {"voices": [[{"f": [600.0, 160.0], "t": 0.16, "w": "noise", "v": 0.16, "lp": 0.6}]]},
	"gr_hit": {"voices": [[{"f": [180.0, 70.0], "t": 0.09, "w": "square", "v": 0.3}],
		[{"f": [3000.0, 900.0], "t": 0.05, "w": "lfsr", "v": 0.18}]]},
	"gr_hit_heavy": {"voices": [[{"f": [140.0, 40.0], "t": 0.2, "w": "square", "v": 0.34, "lp": 0.3}],
		[{"f": [2200.0, 300.0], "t": 0.14, "w": "noise", "v": 0.26}]], "echo": ECHO},
	"gr_hurt_player": {"voices": [[{"f": [220.0, 90.0], "t": 0.14, "w": "saw", "v": 0.22, "lp": 0.4}],
		[{"f": [1800.0, 600.0], "t": 0.08, "w": "lfsr", "v": 0.16}]]},
	"gr_thud": {"voices": [[{"f": [90.0, 35.0], "t": 0.25, "w": "triangle", "v": 0.4}],
		[{"f": [400.0, 80.0], "t": 0.18, "w": "noise", "v": 0.16, "lp": 0.7}]]},
	"gr_ko": {"voices": [[{"f": [500.0, 40.0], "t": 0.6, "w": "noise", "v": 0.26, "lp": 0.4}],
		[{"f": [300.0, 60.0], "t": 0.5, "w": "saw", "v": 0.14, "lp": 0.5, "vib": [12.0, 1.0]}]], "echo": ECHO},
	"gr_jump": {"voices": [[{"f": [200.0, 420.0], "t": 0.08, "w": "pulse25", "v": 0.12}]]},
	"gr_land": {"voices": [[{"f": [120.0, 60.0], "t": 0.06, "w": "triangle", "v": 0.2}]]},
	"gr_special": {"voices": [[{"f": [150.0, 1200.0], "t": 0.3, "w": "saw", "v": 0.2, "lp": 0.3}],
		[{"f": [400.0, 3000.0], "t": 0.3, "w": "noise", "v": 0.12, "lp": 0.4}]], "echo": ECHO},
	"gr_windup": {"voices": [[{"f": [1400.0, 1400.0], "t": 0.05, "w": "pulse12", "v": 0.1, "env": "hold"}]]},
	"gr_go": {"voices": [[{"f": [660.0, 660.0], "t": 0.08, "w": "pulse25", "v": 0.2, "env": "hold", "gap": 0.04},
		{"f": [660.0, 660.0], "t": 0.08, "w": "pulse25", "v": 0.2, "env": "hold", "gap": 0.04},
		{"f": [990.0, 990.0], "t": 0.22, "w": "pulse25", "v": 0.22}]], "echo": ECHO},
	"gr_lock": {"voices": [[{"f": [220.0, 220.0], "t": 0.12, "w": "square", "v": 0.2, "env": "hold", "gap": 0.05},
		{"f": [196.0, 196.0], "t": 0.3, "w": "square", "v": 0.2}]], "echo": ECHO},
	"gr_clear": {"voices": [[{"f": [523.0, 523.0], "t": 0.1, "w": "pulse25", "v": 0.2, "env": "hold"},
		{"f": [659.0, 659.0], "t": 0.1, "w": "pulse25", "v": 0.2, "env": "hold"},
		{"f": [784.0, 784.0], "t": 0.1, "w": "pulse25", "v": 0.2, "env": "hold"},
		{"f": [1047.0, 1047.0], "t": 0.4, "w": "pulse25", "v": 0.22, "vib": [8.0, 0.3]}]], "echo": ECHO},
	"gr_over": {"voices": [[{"f": [392.0, 392.0], "t": 0.25, "w": "triangle", "v": 0.26, "env": "hold"},
		{"f": [330.0, 330.0], "t": 0.25, "w": "triangle", "v": 0.26, "env": "hold"},
		{"f": [262.0, 180.0], "t": 0.9, "w": "triangle", "v": 0.28, "vib": [5.0, 0.4]}]], "echo": ECHO},
	"gr_start": {"voices": [[{"f": [440.0, 1760.0], "t": 0.25, "w": "pulse25", "v": 0.18}],
		[{"f": [220.0, 880.0], "t": 0.25, "w": "saw", "v": 0.1, "lp": 0.4}]], "echo": ECHO},
}
