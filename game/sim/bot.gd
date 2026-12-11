## A simple autopilot for a player (D-005): the title screen's demo, the tests
## and `--gr-bot`. It reads only the sim's state and the tick (no randomness),
## so a bot-driven game is as repeatable as a recorded one.
extends RefCounted

const Buttons = preload("res://game/sim/buttons.gd")


static func input(sim, p) -> int:
	if p == null or not p.alive() or sim.phase != "play":
		return 0
	var target = null
	var best := INF
	for e in sim.enemies:
		if not e.active or not e.alive() or e.state in ["down", "dead", "getup"]:
			continue
		if absf(e.x - sim.cam_x) > sim.HALF_W:
			continue
		var d: float = absf(e.x - p.x) + absf(e.z - p.z) * 2.0
		if d < best:
			best = d
			target = e
	if target == null:
		return Buttons.RIGHT
	var m := 0
	var close := 0
	for e in sim.enemies:
		if e.active and e.alive() and absf(e.x - p.x) < 1.3 and absf(e.z - p.z) < 0.6:
			close += 1
	if close >= 2 and p.hp > 30 and sim.tick % 90 == 0:
		return Buttons.SPECIAL
	var side := 1 if p.x <= target.x else -1
	var want_x: float = target.x - side * 0.8
	var dz: float = target.z - p.z
	if dz > 0.12:
		m |= Buttons.UP
	elif dz < -0.12:
		m |= Buttons.DOWN
	if p.x < want_x - 0.25:
		m |= Buttons.RIGHT
	elif p.x > want_x + 0.25:
		m |= Buttons.LEFT
	elif p.facing != side:
		m |= Buttons.RIGHT if side > 0 else Buttons.LEFT
	if absf(dz) < 0.25 and absf(p.x - want_x) < 0.35 and p.facing == side and sim.tick % 8 < 4:
		m |= Buttons.ATTACK
	return m
