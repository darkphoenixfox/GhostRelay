## GHOST RELAY's rules (D-005): pure logic, no nodes. step() advances one tick
## (60 a second) from one input bitmask per player and leaves what happened in
## `events` for the view. Same seed + same inputs = same game (state_hash()),
## which the online slice will build on. No trig or engine randomness in here:
## only `rng`, seeded.
extends RefCounted

const Buttons = preload("res://game/sim/buttons.gd")
const Fighter = preload("res://game/sim/fighter.gd")
const Stage = preload("res://game/sim/stage.gd")
const EnemyAi = preload("res://game/sim/enemy_ai.gd")

const DT := 1.0 / 60.0
const HALF_W := 3.6          # half the street's width the camera shows at the fighters (D-016: fighters ~42% of the screen)
const EDGE := 0.45           # players stay this far inside the screen's edges
const Z_MIN := 0.0
const Z_MAX := 3.0
const GRAVITY := 26.0
const WALK_X := 2.6
const WALK_Z := 1.6
const JUMP_V := 7.6
const DEPTH_BAND := 0.35     # a hit must be this close in depth
const MAX_ATTACKERS := 2     # enemies that may go for a player at once (D-010)
const CHAIN_WINDOW := 16     # ticks after a connected hit in which ATTACK carries the chain on
const CAM_LEAD := 0.5        # the camera keeps the lead player this far left of centre
const CAM_SPEED := 9.0
const DOWN_TICKS := 42
const GETUP_TICKS := 22
const GETUP_INVULN := 50     # from the start of the get-up
const KO_TICKS := 70
const OVER_TICKS := 100

## start / active / recovery in ticks; dmg; reach in front (m); back = reach
## behind; band = depth; stun = hurt ticks; push = hurt slide (m/s); knock =
## knocked down, with kvx / kvy launch speeds.
const ATTACKS := {
	"jab1": {"start": 3, "active": 3, "rec": 9, "dmg": 5, "reach": 1.0, "stun": 18, "push": 1.2},
	"jab2": {"start": 3, "active": 3, "rec": 10, "dmg": 6, "reach": 1.0, "stun": 18, "push": 1.2},
	"hook": {"start": 6, "active": 4, "rec": 20, "dmg": 12, "reach": 1.1, "knock": true, "kvx": 5.0, "kvy": 5.0},
	"jump_kick": {"start": 4, "active": 60, "rec": 0, "dmg": 10, "reach": 1.05, "knock": true, "kvx": 4.0, "kvy": 4.0, "air": true},
	"special": {"start": 4, "active": 12, "rec": 14, "dmg": 10, "reach": 1.4, "back": 1.4, "band": 0.6,
		"knock": true, "kvx": 5.5, "kvy": 5.5, "cost": 6},
	# The kunoichi's chain (D-017): motion-captured kicks, retimed so the foot's
	# furthest reach lands on the first active tick.
	# "move" carries the body forward that far (m), eased, from the first tick
	# to the end of the active ticks, so the combo travels (D-020).
	"kick1": {"start": 7, "active": 4, "rec": 12, "dmg": 5, "reach": 1.2, "stun": 18, "push": 1.2, "move": 0.35},
	"kick2": {"start": 6, "active": 6, "rec": 12, "dmg": 6, "reach": 1.2, "stun": 18, "push": 1.2, "move": 0.7},
	"kick3": {"start": 14, "active": 5, "rec": 24, "dmg": 12, "reach": 1.3, "knock": true, "kvx": 5.5, "kvy": 5.5, "move": 1.0},
	"punk_punch": {"start": 18, "active": 3, "rec": 24, "dmg": 8, "reach": 0.95, "stun": 20, "push": 1.0},
}
const KINDS := {
	"player": {"hp": 100},
	"punk": {"hp": 34, "walk_x": 1.7, "walk_z": 1.1, "score": 500},
}
const CHAIN := ["kick1", "kick2", "kick3"]   # was jab, jab, hook (D-017)
const STAGE_BONUS := 5000
const HP_BONUS := 50         # per hit point left at stage clear

var rng := RandomNumberGenerator.new()
var tick := 0
var phase := "play"          # play | clear | over
var phase_t := 0
var players: Array = []
var enemies: Array = []
var events: Array = []
var score := 0
var cam_x := 0.0
var locked := false
var lock_index := 0          # the next (or current) lock in Stage.LOCKS
var group_index := 0
var god := false             # dev and tests: players take no damage
var _next_id := 1
var _prev: Array = [0, 0]
var _group: Array = []       # the enemies of the group on now


func _init(seed_value: int = 1, player_count: int = 1) -> void:
	rng.seed = seed_value
	for i in player_count:
		var p := _make("player")
		p.player = i
		p.team = 0
		p.x = Stage.START_X - i * 0.9
		p.z = 1.2 + i * 0.9
		players.append(p)


## Dev and tests: start at lock `n`, the camera just short of it.
func start_at_lock(n: int) -> void:
	lock_index = clampi(n, 0, Stage.LOCKS.size())
	cam_x = Stage.LOCKS[lock_index].at - 0.01 if lock_index < Stage.LOCKS.size() else Stage.END_CAM
	for p in players:
		p.x = cam_x - 2.0


func _make(kind: String) -> Fighter:
	var f := Fighter.new()
	f.id = _next_id
	_next_id += 1
	f.kind = kind
	f.hp = KINDS[kind].hp
	f.hp_max = f.hp
	return f


func step(inputs: Array) -> void:
	events.clear()
	tick += 1
	phase_t += 1
	for i in players.size():
		var m: int = inputs[i] if i < inputs.size() else 0
		_player_input(players[i], m, _prev[i])
		_prev[i] = m
	EnemyAi.assign_slots(self)
	for e in enemies:
		EnemyAi.think(self, e)
	for f in players + enemies:
		_advance(f)
	_separate()
	_resolve_hits()
	_camera()
	_fights()
	_outcome()
	enemies = enemies.filter(func(e): return not e.gone)


# --- Players ---------------------------------------------------------------

func _player_input(p: Fighter, m: int, prev: int) -> void:
	if not p.alive() or phase != "play":
		if p.free_to_act():
			p.vx = 0.0
			p.vz = 0.0
		return
	var pressed := m & ~prev
	if p.hitstop > 0:
		if pressed & Buttons.ATTACK and p.state in CHAIN:
			p.buffered = true
		return
	var dx := (1 if m & Buttons.RIGHT else 0) - (1 if m & Buttons.LEFT else 0)
	var dz := (1 if m & Buttons.UP else 0) - (1 if m & Buttons.DOWN else 0)   # up = away from the camera
	if pressed & Buttons.SPECIAL and (p.free_to_act() or p.state in CHAIN or p.state == "hurt"):
		_begin(p, "special")
		return
	match p.state:
		"idle", "walk":
			if pressed & Buttons.JUMP:
				_begin(p, "jump")
				p.vy = JUMP_V
				p.vx = dx * WALK_X
				p.vz = dz * WALK_Z * 0.6
				p.air_attack_used = false
				events.append({"type": "jump", "id": p.id})
			elif pressed & Buttons.ATTACK:
				if dx != 0:
					p.facing = dx
				_begin(p, CHAIN[p.chain] if p.chain_t > 0 else CHAIN[0])
			else:
				p.vx = dx * WALK_X
				p.vz = dz * WALK_Z
				if dx != 0:
					p.facing = dx
				var moving := dx != 0 or dz != 0
				if moving and p.state == "idle":
					p.state = "walk"
				elif not moving and p.state == "walk":
					p.state = "idle"
		"jump":
			if pressed & Buttons.ATTACK and not p.air_attack_used:
				p.air_attack_used = true
				p.state = "jump_kick"
				p.t = 0
				p.hit_ids.clear()
				p.connected = false
				events.append({"type": "swing", "id": p.id, "heavy": true})
		"jab1", "jab2", "hook", "kick1", "kick2", "kick3":
			if pressed & Buttons.ATTACK:
				p.buffered = true


## An attack that travels: this tick's share of its "move", eased in and out
## (smoothstep), stopping short of an enemy in its way.
func _lunge(f: Fighter, a: Dictionary) -> void:
	if not a.has("move"):
		return
	var span: int = a.start + a.active
	if f.t > span:
		return
	var step: float = a.move * (_ease(float(f.t) / span) - _ease(float(f.t - 1) / span))
	for e in enemies + players:
		if e != f and e.team != f.team and e.active and e.alive() and absf(e.z - f.z) < DEPTH_BAND \
				and (e.x - f.x) * f.facing > 0.0 and absf(e.x - f.x) < 0.75:
			return
	f.x += step * f.facing


static func _ease(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


## Starts an attack or move: the state, its clock and a clean hit list.
func _begin(f: Fighter, state: String) -> void:
	f.state = state
	f.t = 0
	f.hit_ids.clear()
	f.connected = false
	f.buffered = false
	if state != "jump":
		f.vx = 0.0
		f.vz = 0.0
	if ATTACKS.has(state):
		events.append({"type": "swing", "id": f.id, "heavy": ATTACKS[state].get("knock", false)})
	if state == "special":
		f.invuln = maxi(f.invuln, ATTACKS.special.start + ATTACKS.special.active + 4)


# --- Movement and states ---------------------------------------------------

func _advance(f: Fighter) -> void:
	if not f.active:
		return
	if f.hitstop > 0:
		f.hitstop -= 1
		return
	f.t += 1
	if f.invuln > 0:
		f.invuln -= 1
	if f.chain_t > 0:
		f.chain_t -= 1
		if f.chain_t == 0:
			f.chain = 0
	if f.cooldown > 0:
		f.cooldown -= 1
	match f.state:
		"idle", "walk":
			f.x += f.vx * DT
			f.z += f.vz * DT
		"jump", "jump_kick", "knock":
			f.x += f.vx * DT
			f.z += f.vz * DT
			f.vy -= GRAVITY * DT
			f.y += f.vy * DT
			if f.y <= 0.0 and f.vy < 0.0:
				_land(f)
		"hurt":
			f.x += f.vx * DT
			f.vx *= 0.86
			if f.t >= f.stun:
				f.state = "idle"
				f.t = 0
		"down":
			if f.t >= DOWN_TICKS:
				if f.dead:
					f.state = "dead"
				else:
					f.state = "getup"
					f.invuln = GETUP_INVULN
				f.t = 0
		"getup":
			if f.t >= GETUP_TICKS:
				f.state = "idle"
				f.t = 0
		"dead":
			if f.t >= KO_TICKS and f.team == 1:
				f.gone = true
		_:
			if ATTACKS.has(f.state):
				_lunge(f, ATTACKS[f.state])
				_attack_tick(f)
	f.z = clampf(f.z, Z_MIN, Z_MAX)
	if f.team == 0:
		f.x = clampf(f.x, cam_x - HALF_W + EDGE, cam_x + HALF_W - EDGE)


func _land(f: Fighter) -> void:
	f.y = 0.0
	f.vy = 0.0
	f.vz = 0.0
	if f.state == "knock":
		f.state = "down"
		f.vx = 0.0
		f.juggles = 0
		events.append({"type": "thud", "id": f.id, "x": f.x, "z": f.z})
	else:
		f.state = "idle"
		f.vx = 0.0
		events.append({"type": "land", "id": f.id})
	f.t = 0


func _attack_tick(f: Fighter) -> void:
	var a: Dictionary = ATTACKS[f.state]
	if f.t < a.start + a.active + a.rec:
		return
	var was: String = f.state
	f.state = "idle"
	f.t = 0
	if f.team == 1:
		EnemyAi.attack_done(self, f)
		return
	var at := CHAIN.find(was)
	if at < 0:
		return
	if f.connected and at < CHAIN.size() - 1:
		f.chain = at + 1
		f.chain_t = CHAIN_WINDOW
		if f.buffered:
			_begin(f, CHAIN[f.chain])
			f.chain_t = 0
	else:
		f.chain = 0
		f.chain_t = 0


## Enemies don't stand inside each other: the later one steps aside in depth.
func _separate() -> void:
	for i in enemies.size():
		var a: Fighter = enemies[i]
		if not a.active or not a.free_to_act():
			continue
		for j in i:
			var b: Fighter = enemies[j]
			if not b.active or not b.alive():
				continue
			if absf(a.x - b.x) < 0.55 and absf(a.z - b.z) < 0.3:
				var push := 0.9 * DT
				a.z = clampf(a.z + (push if a.z >= b.z else -push), Z_MIN, Z_MAX)
				a.x += (push if a.x >= b.x else -push)


# --- Hits ------------------------------------------------------------------

func _resolve_hits() -> void:
	for f in players + enemies:
		if not f.active or f.hitstop > 0 or not ATTACKS.has(f.state):
			continue
		var a: Dictionary = ATTACKS[f.state]
		if f.t < a.start or f.t >= a.start + a.active:
			continue
		var targets: Array = enemies if f.team == 0 else players
		for target in targets:
			if target.id in f.hit_ids or not _can_hit(target) or not _in_reach(f, target, a):
				continue
			_hit(f, target, a)


func _can_hit(t: Fighter) -> bool:
	if not t.active or t.dead or t.gone or t.invuln > 0:
		return false
	if t.state in ["down", "getup", "dead"]:
		return false
	return t.state != "knock" or t.juggles < 2


func _in_reach(f: Fighter, t: Fighter, a: Dictionary) -> bool:
	var dx := (t.x - f.x) * f.facing
	if dx > a.reach or dx < -a.get("back", 0.3):
		return false
	if absf(t.z - f.z) > a.get("band", DEPTH_BAND):
		return false
	return absf(t.y - f.y) < (1.8 if a.get("air", false) else 1.0)


func _hit(f: Fighter, t: Fighter, a: Dictionary) -> void:
	var first := f.hit_ids.is_empty()
	f.hit_ids.append(t.id)
	f.connected = true
	var heavy: bool = a.get("knock", false)
	var dmg: int = a.dmg
	if not (god and t.team == 0):
		t.hp = maxi(0, t.hp - dmg)
	if a.has("cost") and first and not (god and f.team == 0):
		f.hp = maxi(1, f.hp - int(a.cost))
	var stop := 8 if heavy else 5
	f.hitstop = stop
	t.hitstop = stop
	var dir := 1 if t.x > f.x else (-1 if t.x < f.x else f.facing)
	t.facing = -dir
	t.last_hurt = tick
	t.buffered = false
	t.chain = 0
	t.chain_t = 0
	if t.team == 1:
		EnemyAi.interrupted(self, t)
	var was_air := t.state == "knock"
	if heavy or t.hp <= 0 or was_air:
		t.state = "knock"
		t.t = 0
		t.vx = dir * float(a.get("kvx", 4.0))
		t.vy = float(a.get("kvy", 4.0))
		t.vz = 0.0
		t.y = maxf(t.y, 0.01)
		if was_air:
			t.juggles += 1
	else:
		t.state = "hurt"
		t.t = 0
		t.stun = int(a.get("stun", 16))
		t.vx = dir * float(a.get("push", 1.0))
	if f.team == 0:
		score += dmg * 10
	events.append({"type": "hit", "by": f.id, "to": t.id, "x": t.x, "y": t.y + 1.15, "z": t.z, "heavy": heavy, "dmg": dmg})
	if t.hp <= 0 and not t.dead:
		t.dead = true
		events.append({"type": "ko", "id": t.id, "team": t.team, "x": t.x, "z": t.z})
		if t.team == 1:
			score += int(KINDS[t.kind].get("score", 0))


# --- Camera, fights and the end ----------------------------------------------

func lead_x() -> float:
	var best := -INF
	for p in players:
		if p.alive():
			best = maxf(best, p.x)
	return best if best > -INF else cam_x


func _camera() -> void:
	if locked or phase != "play":
		return
	var want := minf(lead_x() + CAM_LEAD, Stage.END_CAM)
	if want > cam_x:
		cam_x = minf(want, cam_x + CAM_SPEED * DT)
	if lock_index < Stage.LOCKS.size() and cam_x >= Stage.LOCKS[lock_index].at:
		cam_x = Stage.LOCKS[lock_index].at
		locked = true
		group_index = 0
		_spawn_group()
		events.append({"type": "lock", "lock": lock_index})


func _spawn_group() -> void:
	_group.clear()
	var spec: Array = Stage.LOCKS[lock_index].groups[group_index]
	for s in spec:
		var e := _make(s.kind)
		e.team = 1
		e.active = false
		e.side = int(s.side)
		e.delay = int(s.delay)
		e.z = float(s.z)
		e.x = cam_x + e.side * (HALF_W + 1.2)
		e.facing = -e.side
		e.wait_gap = 2.0 + rng.randf() * 0.9
		e.wait_z = e.z
		enemies.append(e)
		_group.append(e)


func _fights() -> void:
	if not locked:
		return
	for e in _group:
		if not e.dead and not e.gone:
			return
	group_index += 1
	if group_index < Stage.LOCKS[lock_index].groups.size():
		_spawn_group()
		return
	locked = false
	lock_index += 1
	_group.clear()
	events.append({"type": "go"})


func _outcome() -> void:
	if phase != "play":
		return
	var anyone := false
	for p in players:
		if p.alive() and p.state != "dead":
			anyone = true
	if not anyone:
		var all_down := true
		for p in players:
			if p.state != "dead":
				all_down = false
		if all_down and players[0].t >= 30:
			phase = "over"
			phase_t = 0
			events.append({"type": "over"})
		return
	if lock_index >= Stage.LOCKS.size() and not locked and lead_x() >= Stage.EXIT_X:
		phase = "clear"
		phase_t = 0
		var bonus := STAGE_BONUS
		for p in players:
			bonus += p.hp * HP_BONUS
		score += bonus
		events.append({"type": "clear", "bonus": bonus})


## The players, by index, who are on the street.
func player(i: int) -> Fighter:
	return players[i] if i < players.size() else null


func nearest_player(e: Fighter) -> Fighter:
	var best: Fighter = null
	var best_d := INF
	for p in players:
		if not p.alive():
			continue
		var d := absf(p.x - e.x) + absf(p.z - e.z) * 2.0
		if d < best_d:
			best_d = d
			best = p
	return best


## Enemies going for a player now (the attacker-slot rule).
func attackers() -> int:
	var n := 0
	for e in enemies:
		if e.active and e.alive() and (e.intent == "engage" or e.state == "punk_punch"):
			n += 1
	return n


## A fingerprint of the whole state: two runs that agree here are the same game.
func state_hash() -> int:
	var parts: Array = [tick, rng.state, phase, score, "%.4f" % cam_x, locked, lock_index, group_index]
	for f in players + enemies:
		parts.append_array([f.id, f.state, f.t, f.hp, f.intent, f.active, "%.4f" % f.x, "%.4f" % f.z, "%.4f" % f.y])
	return var_to_str(parts).hash()
