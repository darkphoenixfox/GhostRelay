## How street enemies think (D-010). Each comes on from the side it was given,
## then waits a few metres off its target, drifting in depth. At most
## Sim.MAX_ATTACKERS of them engage at once: the one that has waited longest
## goes next. An engaged enemy walks to the target's flank, lines up in depth,
## winds up its punch (the telegraph the player reads) and swings; then it goes
## back to waiting and frees its slot.
extends RefCounted

const ENGAGE_TIMEOUT := 260
const MIN_WAIT := 40


## Fills the free attacker slots with the enemies that have waited longest.
static func assign_slots(sim) -> void:
	var free_slots: int = sim.MAX_ATTACKERS - sim.attackers()
	while free_slots > 0:
		var best = null
		for e in sim.enemies:
			if e.active and e.alive() and e.intent == "wait" and e.cooldown <= 0 and e.waited >= MIN_WAIT \
					and e.free_to_act() and (best == null or e.waited > best.waited):
				best = e
		if best == null:
			return
		best.intent = "engage"
		best.engaged_t = 0
		free_slots -= 1


static func think(sim, e) -> void:
	if not e.active:
		e.delay -= 1
		if e.delay <= 0:
			e.active = true
			e.x = sim.cam_x + e.side * (sim.HALF_W + 1.2)
		return
	if e.hitstop > 0 or not e.free_to_act():
		return
	var target = sim.nearest_player(e)
	var k: Dictionary = sim.KINDS[e.kind]
	if target == null:
		_walk_to(e, e.x, e.z, k)
		return
	match e.intent:
		"enter":
			var inside: float = sim.cam_x + e.side * (sim.HALF_W - 1.4)
			_walk_to(e, inside, e.z, k)
			_face(e, target)
			if absf(e.x - inside) < 0.3:
				_to_wait(sim, e)
		"wait":
			e.waited += 1
			e.restrafe -= 1
			if e.restrafe <= 0:
				e.wait_z = clampf(target.z + sim.rng.randf_range(-1.2, 1.2), sim.Z_MIN, sim.Z_MAX)
				e.restrafe = sim.rng.randi_range(80, 170)
			var s := _side(e, target)
			var wx: float = target.x + s * e.wait_gap
			# Stay on screen while waiting.
			wx = clampf(wx, sim.cam_x - sim.HALF_W + 0.8, sim.cam_x + sim.HALF_W - 0.8)
			_walk_to(e, wx, e.wait_z, k, 0.55)
			_face(e, target)
		"engage":
			e.engaged_t += 1
			if e.engaged_t > ENGAGE_TIMEOUT:
				_to_wait(sim, e)
				return
			var s := _side(e, target)
			var fx: float = target.x + s * 0.8
			_walk_to(e, fx, target.z, k)
			_face(e, target)
			if absf(e.x - fx) < 0.22 and absf(e.z - target.z) < 0.16 and e.cooldown <= 0 and target.state != "down":
				e.vx = 0.0
				e.vz = 0.0
				e.state = "punk_punch"
				e.t = 0
				e.hit_ids.clear()
				e.connected = false
				sim.events.append({"type": "windup", "id": e.id})


## A finished punch: back to waiting, with a breather before the next turn.
static func attack_done(sim, e) -> void:
	_to_wait(sim, e)
	e.cooldown = sim.rng.randi_range(40, 90)


## Hit while doing anything: it loses its turn.
static func interrupted(sim, e) -> void:
	if e.intent == "engage":
		_to_wait(sim, e)
		e.cooldown = sim.rng.randi_range(20, 50)


static func _to_wait(sim, e) -> void:
	e.intent = "wait"
	e.waited = 0
	e.restrafe = 0
	e.wait_gap = 1.9 + sim.rng.randf() * 1.0


## Which side of the target this enemy is on (1 = to its right).
static func _side(e, target) -> int:
	return 1 if e.x >= target.x else -1


static func _face(e, target) -> void:
	if absf(target.x - e.x) > 0.05:
		e.facing = 1 if target.x > e.x else -1


static func _walk_to(e, wx: float, wz: float, k: Dictionary, speed: float = 1.0) -> void:
	e.vx = clampf((wx - e.x) * 6.0, -k.walk_x * speed, k.walk_x * speed)
	e.vz = clampf((wz - e.z) * 6.0, -k.walk_z * speed, k.walk_z * speed)
	var moving := absf(e.vx) > 0.15 or absf(e.vz) > 0.15
	if not moving:
		e.vx = 0.0
		e.vz = 0.0
	e.state = "walk" if moving else "idle"
