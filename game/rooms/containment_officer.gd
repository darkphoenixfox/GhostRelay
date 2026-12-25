## Contact frames and planar travel for the supplied shield-pack clips.
extends RefCounted

const WALK := 1.534
const RUN := 4.234
const SHIELD_CONE := 0.342  # 70 degrees either side of forward
const BLOCK_TICKS := 54
const BLOCK_CLIP_TICKS := 34
const OPEN_TICKS := 84
const BREAK_STUN := 54
const RECOIL_CLIP_END := 16.0 / 30.0
const RECOIL_CLIP_SPEED := 1.7
const SHOTGUN_SHOVE := .48
const BLOCK_STOP := 5
const SHIELD_DEPTH := .11
const SHIELD_START := [Vector2(-.43, .55), Vector2(.01, .46)]
const SHIELD_PLANTED := [Vector2(-.64, .75), Vector2(-.25, .6)]
const SHIELD_BASH_EDGE := [Vector2(-.22, .88), Vector2(.17, .52)]
const BASH_BLOCKS := 3
const BASH_PRESSURE_TICKS := 100
const BASH_HIT := 12
const SHIELD_BASH := {
	"name": "shield_bash", "clip": "shield_bash",
	"keys": [[0, 0.0], [BASH_HIT, .167], [32, .333]],
	"hits": [[BASH_HIT, 1.38, .56, .7]],
	"far": 1.4, "face": .56, "cool": 44, "track": 5, "shove": .78,
	"travel": [[0.0, 0.0], [.06, .02], [.167, .21], [.333, .23]],
}
const BATON_STRIKE := {
	"name": "baton_strike", "clip": "baton_strike",
	"keys": [[0, 0.0], [22, 0.367], [37, 0.617], [80, 1.5]],
	"hits": [[37, 1.06, 0.55, 1.0]],
	"near": 0.0, "far": 1.48, "face": 0.72, "cool": 35, "track": 27,
	"travel": [[0.0, 0.0], [0.2, 0.045], [0.367, 0.189], [0.567, 0.411],
		[0.617, 0.447], [0.867, 0.518], [1.5, 0.518]],
}
const BATON_FIRST_TICK := 34
const BATON_LAST_TICK := 42
const BATON_RADIUS := .045
# Pommel and tip in officer-local metres, from the end of tick 33 through 42.
# Sampled from the equipped baton in the baked strike, with travel applied by the sim.
const BATON_SWEEP := [
	[Vector2(-.615, .489), Vector2(-.858, -.075)],
	[Vector2(-.546, .684), Vector2(-.967, .219)],
	[Vector2(-.315, .910), Vector2(-.924, .740)],
	[Vector2(-.019, .974), Vector2(-.627, 1.133)],
	[Vector2(.239, .890), Vector2(-.247, 1.262)],
	[Vector2(.465, .669), Vector2(.212, 1.170)],
	[Vector2(.553, .464), Vector2(.465, .977)],
	[Vector2(.540, .288), Vector2(.677, .777)],
	[Vector2(.452, .180), Vector2(.802, .547)],
	[Vector2(.386, .165), Vector2(.877, .405)],
]
const KICK := {
	"name": "shield_kick", "clip": "shield_kick",
	"keys": [[0, 0.0], [20, 0.333], [34, 0.567], [70, 1.2]],
	"hits": [[34, 1.04, 0.62, 1.15]],
	"near": 0.76, "far": 1.4, "face": 0.8, "cool": 44, "track": 24, "chance": 0.35,
	"travel": [[0.0, 0.0], [0.167, 0.070], [0.333, 0.244], [0.467, 0.430],
		[0.567, 0.568], [1.2, 0.568]],
}
