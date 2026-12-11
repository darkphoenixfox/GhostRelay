## The sim's input: one bitmask per player per tick (D-005). Shared by the sim,
## the input autoload, the bot and the tests, so a tick's input is just an int
## (what an online slice will send over the wire).
extends RefCounted

const UP := 1
const DOWN := 2
const LEFT := 4
const RIGHT := 8
const ATTACK := 16
const JUMP := 32
const SPECIAL := 64
const START := 128
const RUN := 256             # held: run (D-022)

const NAMES := {"up": UP, "down": DOWN, "left": LEFT, "right": RIGHT,
	"attack": ATTACK, "jump": JUMP, "special": SPECIAL, "start": START, "run": RUN}
