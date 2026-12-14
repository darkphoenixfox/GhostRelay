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
## An analog stick's angle (D-074): ANALOG set, the angle in the 8 bits from
## ANGLE_SHIFT, in 256ths of a turn, clockwise from up (0 = up, 64 = right).
## The direction bits above are still set as usual, so all else is unchanged.
const ANALOG := 512
const ANGLE_SHIFT := 10
const ANGLE_STEPS := 256
## Menu buttons (D-089), above the analog bits: B leaves, LB / RB switch tabs.
const CANCEL := 1 << 18
const TAB_L := 1 << 19
const TAB_R := 1 << 20
## The right stick pushed left / right (D-172): aiming, it moves her lock to the next enemy.
const AIM_L := 1 << 21
const AIM_R := 1 << 22


## The mask's stick angle in degrees (0 = up, 90 = right), from the analog
## bits or else from the direction bits; NAN when no direction is held.
static func stick_deg(m: int) -> float:
	if m & ANALOG:
		return float((m >> ANGLE_SHIFT) & (ANGLE_STEPS - 1)) * 360.0 / ANGLE_STEPS
	var x := (1.0 if m & RIGHT else 0.0) - (1.0 if m & LEFT else 0.0)
	var y := (1.0 if m & UP else 0.0) - (1.0 if m & DOWN else 0.0)
	if x == 0.0 and y == 0.0:
		return NAN
	return fposmod(rad_to_deg(atan2(x, y)), 360.0)

const NAMES := {"up": UP, "down": DOWN, "left": LEFT, "right": RIGHT,
	"attack": ATTACK, "jump": JUMP, "special": SPECIAL, "start": START, "run": RUN,
	"cancel": CANCEL, "tab_l": TAB_L, "tab_r": TAB_R, "aim_l": AIM_L, "aim_r": AIM_R}
