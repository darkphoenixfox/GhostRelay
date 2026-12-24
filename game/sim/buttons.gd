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
## The D-pad's own buttons (D-346): shortcuts to items, not walking. The menus
## and windows read them as directions (menu_dirs).
const QUICK_U := 1 << 23
const QUICK_D := 1 << 24
const QUICK_L := 1 << 25
const QUICK_R := 1 << 26
const QUICK := QUICK_U | QUICK_D | QUICK_L | QUICK_R
## Held: she blocks (D-349). L2 on a pad, F on the keyboard.
const BLOCK := 1 << 27
## Pressed with a direction: she dodges (D-159). R1 on a pad (D-351); on the
## keyboard the cancel keys, as before.
const EVADE := 1 << 28
## Held: she aims the gun in her hand (D-166). L2 on a pad (D-351), Q on the keyboard.
const AIM := 1 << 29
const MAP := 1 << 30
const SETTINGS := 1 << 31   # direct terminal shortcut (Esc or click)


## The mask with the D-pad's buttons as directions too: for menus and windows.
static func menu_dirs(m: int) -> int:
	if m & QUICK_U:
		m |= UP
	if m & QUICK_D:
		m |= DOWN
	if m & QUICK_L:
		m |= LEFT
	if m & QUICK_R:
		m |= RIGHT
	return m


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
	"cancel": CANCEL, "tab_l": TAB_L, "tab_r": TAB_R, "aim_l": AIM_L, "aim_r": AIM_R,
	"quick_u": QUICK_U, "quick_d": QUICK_D, "quick_l": QUICK_L, "quick_r": QUICK_R, "block": BLOCK, "evade": EVADE, "aim": AIM, "map": MAP}
