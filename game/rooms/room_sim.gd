## The fixed-camera game's rules (D-021): pure logic, 60 ticks a second, one
## input bitmask per player, same inputs = same game (state_hash()).
##
## Movement is camera-relative (director's choice): the stick pushes toward
## where you want to go on screen. When the camera cuts, the old camera's
## directions hold until the stick is flicked or let go, and the new camera's
## then ease in, so a cut never turns you round (D-099).
## The body turns smoothly toward where it walks. It stays on the room's floor
## and out of its obstacles. At a door's zone the interact button takes her
## through (D-052): DOOR_TICKS of the door sequence (D-053), the room changing
## at DOOR_ENTER while the screen is black.
##
## Attacks (D-024): ATTACK (Square) punches, SPECIAL (Triangle) kicks. Pressing
## again during a move queues the next in that button's chain; it starts as
## soon as the current move's strike is over (CANCEL ticks after its active
## ticks). The other button does nothing until the move is over (D-035),
## except where LINKS joins chains: punch, punch, then kick, kick, kick (D-036). A move starts facing where the stick points. Moves that travel
## carry the body along their clip's own forward motion, a tick at a time
## (fighter_root.json, written by the bake), so feet never slide (D-027).
## SPECIAL after RUN_KICK_AFTER ticks of running is the running kick.
extends RefCounted

const Buttons = preload("res://game/sim/buttons.gd")
const RoomData = preload("res://game/rooms/room_data.gd")
const Geom = preload("res://game/rooms/geom.gd")
const Zombie = preload("res://game/rooms/zombie.gd")
const ItemKinds = preload("res://game/rooms/item_kinds.gd")

const DT := 1.0 / 60.0
## Holding a direction across a cut keeps the old camera's directions until the
## stick is flicked more than HOLD_DEG within HOLD_TICKS (0.2 s), or is let go
## (D-074). Anything less steers her path in the old camera's directions (D-099).
const HOLD_DEG := 60.0
const HOLD_TICKS := 12
## When a flick takes the new camera's directions, her walk turns to them at
## 12 degrees a tick instead of jumping: half a turn in 0.25 s (D-099). The
## cosine and sine of that step, as constants (no trig in the sim).
const EASE_COS := 0.9781476
const EASE_SIN := 0.2079117
## After a cut, the camera doesn't cut straight back for CUT_COOLDOWN ticks
## (1 s, director): stepping back and forth over a zone edge no longer flickers.
## If she is still in the old camera's zone when it ends, it cuts then.
const CUT_COOLDOWN := 60
const WALK := 1.23           # m/s; the slow-walk clip's planted foot moves at this (D-022, D-023, +15% D-024)
const RUN := 3.55            # m/s, holding RUN (R1 / Shift); the run clip's stride
const RADIUS := 0.28         # the body's footprint: a pill this wide (D-050)...
const PILL_FRONT := 0.25     # ...running from this far ahead of her centre
const PILL_BACK := 0.1       # to this far behind (her kicks and punches lean forward)
const TURN := 0.22           # how much of the way to its heading the body turns each tick
const DOOR_TICKS := 226       # the door sequence (game/view/door_scene.gd)
const DOOR_ENTER := 200       # ticks into it the room changes (black between door and room)
const DIRS := Buttons.UP | Buttons.DOWN | Buttons.LEFT | Buttons.RIGHT
const CANCEL := 4            # ticks after a strike before a queued move may start
## start / active / rec in ticks (the clips are timed to land on the first
## active tick, scripts/tools/make_anims.py: the kicks' timings follow their
## clips at KICK_SPEED, D-027).
const ATTACKS := {
	"punch1": {"start": 6, "active": 4, "rec": 10},
	"punch2": {"start": 12, "active": 4, "rec": 14},   # wound up (D-026)
	"kick1": {"start": 14, "active": 7, "rec": 28},
	"kick2": {"start": 17, "active": 16, "rec": 26},   # a right kick, then a jumping left
	"kick3": {"start": 21, "active": 5, "rec": 28},    # a crouch, then a jumping left kick (D-028)
	"run_kick": {"start": 36, "active": 9, "rec": 42},  # a leaping kick out of a run
}
## Hits (D-038): how far each strike reaches (centre to centre), how hard it
## pushes the enemy back, and whether it lands heavy (sound, sparks).
## Each strike hits a box in front of her (D-051): `reach` ahead of her centre,
## `width` to each side, both grown by the enemy's own radius, so a body that
## overlaps the box at all is hit. Combo hits only nudge, so the whole string
## stays in reach; finishers shove.
const STRIKE := {
	"punch1": {"reach": 1.1, "width": 0.45, "push": 0.05, "heavy": false},
	"punch2": {"reach": 1.15, "width": 0.45, "push": 0.05, "heavy": false},
	"kick1": {"reach": 1.3, "width": 0.55, "push": 0.08, "heavy": false},
	"kick2": {"reach": 1.3, "width": 0.55, "push": 0.1, "heavy": false},
	"kick3": {"reach": 1.35, "width": 0.6, "push": 0.45, "heavy": true},
	"run_kick": {"reach": 1.35, "width": 0.6, "push": 0.5, "heavy": true},
}
## The jumping kicks carry her forward while her feet are off the floor
## (D-052): [first tick, last tick, metres], eased in and out. The windows are
## measured from the clips (both feet above their standing height).
const AIR_SLIDE := {"kick2": [19, 37, 0.35], "kick3": [15, 41, 0.5]}
## Hit-stop (D-056): ticks she and the zombie she hit both hold still when a
## strike lands, longer for heavier blows and longest for a knockdown.
const HIT_STOP := {"punch1": 4, "punch2": 4, "kick1": 5, "kick2": 5, "kick3": 6, "run_kick": 6}
const HIT_STOP_KO := 9
## Items (D-057): pressing INTERACT this close to one, roughly facing it,
## opens the pickup window; the room waits while it is open.
const PICK_RANGE := 0.85      # m from her centre to the item's spot on the floor
const PICK_CONE := 0.0        # cos: anywhere in her front half (the cameras look on at angles)
## The keypad (D-085, laid out as the director's mockup, D-091), 3 wide:
## 1-9, * 0 #, then CANCEL, CLEAR, OK.
const PAD_KEYS := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "*", "0", "#", "cancel", "clear", "ok"]
const PAD_ROWS := 5
const PIN_MAX := 8
const INTERACT := Buttons.JUMP   # the bottom face button (X / A, keyboard X or K): rooms have no jump
const HIT_BACK := 0.2         # the box starts this far behind her centre (a body pressed against her)
const AIM_RANGE := 0.7        # a strike turns her to an enemy within its reach plus this...
const AIM_CONE := -0.2        # ...and no further round than this (cos: about 100 degrees either side)
const IDLE_ROOM := 0.65       # m clear all round she needs to relax into idle, which sways (D-051)
const IDLE_RELAX := 60        # ticks standing still before idle0 gives way to idle (D-029, 1 s D-030)
const RUN_KICK_AFTER := 60    # ticks of running before SPECIAL is the running kick
const ROOT_FILE := "res://assets/models/anims/fighter_root.json"
static var _root: Dictionary = {}
const CHAINS := {Buttons.ATTACK: ["punch1", "punch2"], Buttons.SPECIAL: ["kick1", "kick2", "kick3"]}
## The one way across chains (D-036): the end of the punches into the kicks.
const LINKS := {"punch2": {Buttons.SPECIAL: "kick1"}}

var room: Dictionary
var room_id := ""
var killed := {}             # room id -> indices of its enemies killed for good: they don't come back (D-043)
var tick := 0
var x := 0.0
var z := 0.0
var fx := 0.0                # facing, a unit vector on the floor
var fz := 1.0
var moving := false
var running := false
var cam := 0                 # the camera in use (its index in room.cameras)
var hold_cam := -1           # the camera whose directions the held stick follows
var prev_cam := -1           # the camera the last cut left (D-084)
var cut_cool := 0            # ticks until a cut back to prev_cam may happen (D-084)
var hold_angles: Array = []  # the held stick's angle over the last HOLD_TICKS ticks (D-074)
var hold_mask := 0
var ease := false            # her walk is turning to a new camera's directions (D-099)
var walk_x := 0.0            # the way she walked on tick walk_tick, a unit vector
var walk_z := 0.0
var walk_tick := -9
var door_t := 0              # counts down through a door
var door: Dictionary = {}
var events: Array = []
var action := ""             # the attack under way, or ""
var action_t := 0
var action_n := 0            # counts attacks begun, so the view restarts a repeated move
var queued := ""             # the next move, pressed during this one
var prev_mask := 0
var run_t := 0               # ticks running without a break
var landed := 0              # action_n of the last attack that hit, so each strike hits once
var enemies: Array = []      # this room's enemies (D-037), from room.json, back at their places each visit
var sight_walls: Array = []  # what blocks sight: the room's outline and every tall prop's footprint
var still_t := IDLE_RELAX    # ticks standing with nothing under way
var relaxed := false          # standing long enough, with room, for the swaying idle
var freeze := 0               # hit-stop ticks left: her move holds (presses still queue)
var items: Array = []         # this room's items still lying about: room.json entries plus "index"
var taken := {}               # room id -> indices of its items picked up (they don't come back)
# What she carries (D-086): the belt holds BELT_UNITS units of stacks
# {kind, count}, each stack 1 or 2 units by its kind; the gear slots hold one
# item kind each, "" when empty.
const BELT_UNITS := 5
var belt: Array = []
var gear := {"handgun": "", "melee": "", "utility": ""}
## The terminal screen (D-089): START opens it on the inventory; LB / RB
## switch MAP, NOTES, INVENTORY. The cursor runs over GEAR_SLOTS then the belt's
## cells (belt_cells()). The room waits while it is up.
const GEAR_SLOTS := ["handgun", "melee", "utility"]
const TABS := ["map", "notes", "inventory"]
var menu := false
var menu_tab := 2
var menu_at := 0              # the inventory cursor: 0-2 the gear slots, 3+ the belt's cells
var note_at := 0              # the notes tab's cursor
var examine := false          # examining the item under the cursor
var equipped := ""            # the gear slot of the weapon in hand, "" for none
var notes: Array = []         # what she has read: {room, item}, in reading order
var pickup := -1              # index into `items` while the pickup window is open, else -1
var pick_yes := true          # the window's choice: YES (true) or NO
var visits := {}              # room id -> times entered: seeds its enemy areas (D-058)
# Locks, the keypad, reading and messages (D-085). Each window pauses the room.
var unlocked := {}            # room id -> ids of its locked doors opened for good
var keypad := -1              # index into room.doors while its keypad is up, else -1
var pin := ""                 # the digits typed so far
var pad_at := 4               # the keypad's highlighted key (PAD_KEYS index)
var reading := -1             # index into `items` while one is being read, else -1
var message := ""             # translation key of the message shown, "" when none
var message_arg := ""         # its %s
const AREA_TRIES := 40        # random spots tried for each zombie in an enemy area
const AREA_GAP := 0.9         # m kept between zombies placed in an area...
const AREA_CLEAR := 2.5       # ...and from where she comes in


func _init(start_room: String = "hall", spawn: String = "start") -> void:
	enter(start_room, spawn)


## Puts the player in `id` at spawn point `spawn`.
func enter(id: String, spawn: String) -> void:
	for e in enemies:   # leaving: remember who is dead for good
		if e.dead:
			if not killed.has(room_id):
				killed[room_id] = []
			if not killed[room_id].has(e.index):
				killed[room_id].append(e.index)
	room = RoomData.load_room(id)
	room_id = id
	var s: Array = room.spawns[spawn]
	x = s[0]
	z = s[1]
	# Yaw (degrees, 0 = toward +z) as a vector, without trig: the four room axes and between.
	var yaw := int(s[2]) % 360
	var dirs := {0: [0.0, 1.0], 90: [1.0, 0.0], 180: [0.0, -1.0], 270: [-1.0, 0.0]}
	var f: Array = dirs.get((yaw + 360) % 360, [0.0, 1.0])
	fx = f[0]
	fz = f[1]
	moving = false
	action = ""
	queued = ""
	pickup = -1
	keypad = -1
	pin = ""
	reading = -1
	message = ""
	message_arg = ""
	items.clear()
	var its: Array = room.get("items", [])
	for i in its.size():
		if not taken.get(id, []).has(i):
			var it: Dictionary = its[i].duplicate()
			it["index"] = i
			items.append(it)
	enemies.clear()
	var specs: Array = room.get("enemies", [])
	for i in specs.size():
		if not killed.get(id, []).has(i):
			var z = Zombie.new(specs[i])
			z.index = i
			enemies.append(z)
	visits[id] = int(visits.get(id, 0)) + 1
	_spawn_areas(id, specs.size(), s)
	sight_walls = [room.floor]
	for pr in room.get("props", []):
		if float(pr.pos[1]) < 0.01 and float(pr.size[1]) >= Zombie.SIGHT_H:
			var hx: float = pr.size[0] / 2.0
			var hz: float = pr.size[2] / 2.0
			sight_walls.append([[pr.pos[0] - hx, pr.pos[2] - hz], [pr.pos[0] + hx, pr.pos[2] - hz],
				[pr.pos[0] + hx, pr.pos[2] + hz], [pr.pos[0] - hx, pr.pos[2] + hz]])
	cam = _camera_at(-1)
	prev_cam = -1
	cut_cool = 0
	hold_cam = -1
	hold_mask = 0
	hold_angles = []
	ease = false
	walk_tick = -9
	events.append({"type": "room", "id": id})


func step(inputs: Array) -> void:
	events.clear()
	tick += 1
	var m: int = inputs[0] if inputs.size() > 0 else 0
	_track_hold(m)
	if door_t > 0:
		door_t -= 1
		if door_t == DOOR_TICKS - DOOR_ENTER:
			enter(door.to, door.spawn)
		moving = false
		running = false
		prev_mask = m
		return
	var pressed := m & ~prev_mask
	prev_mask = m
	if pickup >= 0:   # the pickup window: the room waits
		_pickup_tick(pressed)
		return
	if menu:   # the terminal screen (D-089)
		_menu_tick(pressed)
		return
	if keypad >= 0:   # the keypad (D-085)
		_keypad_tick(pressed)
		return
	if reading >= 0 or message != "":   # reading something, or a message: INTERACT (or a strike button) closes it
		if pressed & (INTERACT | Buttons.ATTACK | Buttons.SPECIAL):
			events.append({"type": "read_close" if reading >= 0 else "message_close"})
			reading = -1
			message = ""
			message_arg = ""
		return
	if freeze > 0:   # hit-stop: she holds, the rest of the room goes on
		freeze -= 1
		_queue(pressed)
		for e in enemies:
			e.step(self, DT)
		return
	if action == "" and pressed & Buttons.START:
		menu = true
		menu_tab = 2
		examine = false
		moving = false
		running = false
		events.append({"type": "menu_open"})
		return
	if action == "" and pressed & INTERACT:
		var near := _item_in_reach()
		if near >= 0:
			var p: Array = items[near].pos   # she turns to it
			var to := Vector2(p[0] - x, p[2] - z)
			if to.length() > 0.001:
				to = to.normalized()
				fx = to.x
				fz = to.y
			moving = false
			running = false
			if items[near].get("mode", "collect") == "interact":   # it stays where it is: she looks at it, reads what it shows (D-085, D-087)
				reading = near
				var note := {"room": room_id, "item": items[near].index}
				if items[near].get("read", "") != "" and not notes.has(note):
					notes.append(note)
				events.append({"type": "read_open", "kind": items[near].kind, "text": items[near].get("read", ""), "index": items[near].index})
			elif not room_for(items[near].kind):   # no room for it (D-086): she looks at it, says so, and leaves it (D-090)
				reading = near
				events.append({"type": "read_open", "kind": items[near].kind, "text": "", "index": items[near].index,
					"key": "INV_NO_ROOM" if ItemKinds.slot(items[near].kind) == "belt" else "INV_SLOT_FULL"})
			else:
				pickup = near
				pick_yes = true
				events.append({"type": "pickup_open", "kind": items[near].kind})
			return
		var what := _interactable_in_reach()
		if what != "":
			events.append({"type": "interact", "id": what})
	if action != "":
		_attack_tick(m, pressed)
	else:
		if pressed & Buttons.SPECIAL and run_t >= RUN_KICK_AFTER:
			_begin("run_kick", m)
		else:
			for b in CHAINS:
				if pressed & b:
					_begin(CHAINS[b][0], m)
					break
	if action == "":
		_move(m)
	still_t = still_t + 1 if action == "" and not moving else 0
	_try_move(0.0, 0.0)   # turning on the spot swings her pill too: keep it clear
	relaxed = still_t >= IDLE_RELAX and _room_all_round()
	for e in enemies:
		e.step(self, DT)
	var c := _camera_at(cam)
	if cut_cool > 0:
		cut_cool -= 1
	if c != cam and not (c == prev_cam and cut_cool > 0):
		prev_cam = cam
		cut_cool = CUT_COOLDOWN
		cam = c
		events.append({"type": "cut", "cam": c})
	for d in room.doors:   # a door takes her through only when she presses the interact button (D-052)
		if pressed & INTERACT and Geom.inside(d.zone, x, z):
			if _locked(d):   # the lock first (D-085)
				_try_lock(room.doors.find(d))
				break
			door = d
			door_t = DOOR_TICKS
			events.append({"type": "door", "to": d.to, "index": room.doors.find(d) + 1})
			break


## Enemy areas (D-058): each puts `count` zombies of its kinds at random
## spots inside its polygon, clear of scenery, of each other and of where she
## comes in. Seeded by the room and how many times she has entered it, so the
## same play gives the same spots. They number on from the fixed enemies, so
## the dead stay dead (D-043).
func _spawn_areas(id: String, first_index: int, spawn: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([id, visits.get(id, 1)])
	var index := first_index
	var placed: Array = []
	for e in enemies:
		placed.append(Vector2(e.x, e.z))
	for area in room.get("enemy_areas", []):
		var poly: Array = area.poly
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for p in poly:
			lo = Vector2(minf(lo.x, p[0]), minf(lo.y, p[1]))
			hi = Vector2(maxf(hi.x, p[0]), maxf(hi.y, p[1]))
		for n in int(area.count):
			var at = null
			for t in AREA_TRIES:
				var q := Vector2(rng.randf_range(lo.x, hi.x), rng.randf_range(lo.y, hi.y))
				if _area_spot_ok(poly, q, placed, spawn):
					at = q
					break
			var kinds: Array = area.kinds
			var kind: String = kinds[rng.randi() % kinds.size()]
			var yaw := rng.randi_range(0, 3) * 90
			if at != null and not killed.get(id, []).has(index):
				var z = Zombie.new({"kind": kind, "pos": [at.x, at.y], "yaw": yaw})
				z.index = index
				enemies.append(z)
				placed.append(at)
			index += 1


func _area_spot_ok(poly: Array, q: Vector2, placed: Array, spawn: Array) -> bool:
	if not Geom.inside(poly, q.x, q.y) or q.distance_to(Vector2(spawn[0], spawn[1])) < AREA_CLEAR:
		return false
	for p in placed:
		if q.distance_to(p) < AREA_GAP:
			return false
	var r: Array = Geom.push_pill(room.floor, room.obstacles, q.x, q.y, 0.0, 0.0, 0.0, 0.0, Zombie.RADIUS + 0.05)
	return absf(r[0] - q.x) < 0.0001 and absf(r[1] - q.y) < 0.0001 and Geom.inside(room.floor, q.x, q.y)


## A model prop with an "interact" id (D-058) within reach, in her front half:
## its id, or "".
func _interactable_in_reach() -> String:
	for pr in room.get("props", []):
		if not pr.has("interact"):
			continue
		var dx: float = pr.pos[0] - x
		var dz: float = pr.pos[2] - z
		var d := sqrt(dx * dx + dz * dz)
		var reach: float = maxf(pr.size[0], pr.size[2]) / 2.0 + PICK_RANGE
		if d < reach and (d < 0.001 or (fx * dx + fz * dz) / d >= PICK_CONE):
			return pr.interact
	return ""


## The nearest item within PICK_RANGE that she roughly faces, or -1.
func _item_in_reach() -> int:
	var best := -1
	var bd := PICK_RANGE
	for i in items.size():
		var p: Array = items[i].pos
		var dx: float = p[0] - x
		var dz: float = p[2] - z
		var d := sqrt(dx * dx + dz * dz)
		if d >= bd or (d > 0.001 and (fx * dx + fz * dz) / d < PICK_CONE):
			continue
		best = i
		bd = d
	return best


## The inventory (D-086).
func carries(kind: String) -> bool:
	if kind == "":
		return false
	if gear.values().has(kind):
		return true
	return belt.any(func(s): return s.kind == kind)


func count_of(kind: String) -> int:
	var n := 0
	for s in belt:
		if s.kind == kind:
			n += s.count
	for k in gear:
		if gear[k] == kind:
			n += 1
	return n


func belt_used() -> int:
	var n := 0
	for s in belt:
		n += ItemKinds.size(s.kind)
	return n


## Whether one more of a kind fits: in its gear slot, on a stack of its kind
## with room, or as a new stack in the belt's free units.
func room_for(kind: String) -> bool:
	var where := ItemKinds.slot(kind)
	if where != "belt":
		return gear.get(where, "x") == ""
	for s in belt:
		if s.kind == kind and s.count < ItemKinds.stack(kind):
			return true
	return belt_used() + ItemKinds.size(kind) <= BELT_UNITS


func _store(kind: String) -> void:
	var where := ItemKinds.slot(kind)
	if where != "belt":
		gear[where] = kind
		return
	for s in belt:
		if s.kind == kind and s.count < ItemKinds.stack(kind):
			s.count += 1
			return
	belt.append({"kind": kind, "count": 1})


## The belt as the screen shows it (D-089): its stacks, then its free units,
## each a cell {stack (index into belt, -1 free), units}.
func belt_cells() -> Array:
	var out := []
	for i in belt.size():
		out.append({"stack": i, "units": ItemKinds.size(belt[i].kind)})
	for i in BELT_UNITS - belt_used():
		out.append({"stack": -1, "units": 1})
	return out


## The item kind under the inventory cursor, "" for an empty cell.
func menu_kind() -> String:
	if menu_at < GEAR_SLOTS.size():
		return gear[GEAR_SLOTS[menu_at]]
	var cells := belt_cells()
	var c: Dictionary = cells[mini(menu_at - GEAR_SLOTS.size(), cells.size() - 1)]
	return belt[c.stack].kind if c.stack >= 0 else ""


func _menu_tick(pressed: int) -> void:
	if examine:   # examining: any of A, B, Y puts it back
		if pressed & (INTERACT | Buttons.CANCEL | Buttons.SPECIAL):
			examine = false
			events.append({"type": "examine_close"})
		return
	if pressed & (Buttons.CANCEL | Buttons.START):
		menu = false
		events.append({"type": "menu_close"})
		return
	if pressed & Buttons.TAB_L:
		menu_tab = (menu_tab + TABS.size() - 1) % TABS.size()
		events.append({"type": "menu_tab"})
	if pressed & Buttons.TAB_R:
		menu_tab = (menu_tab + 1) % TABS.size()
		events.append({"type": "menu_tab"})
	if TABS[menu_tab] == "notes":
		if pressed & Buttons.UP:
			note_at = maxi(note_at - 1, 0)
		if pressed & Buttons.DOWN:
			note_at = mini(note_at + 1, maxi(notes.size() - 1, 0))
		return
	if TABS[menu_tab] != "inventory":
		return
	var n_gear: int = GEAR_SLOTS.size()
	var n_belt := belt_cells().size()
	var on_belt := menu_at >= n_gear
	var col := menu_at - n_gear if on_belt else menu_at
	if pressed & Buttons.LEFT:
		col = maxi(col - 1, 0)
	if pressed & Buttons.RIGHT:
		col = mini(col + 1, (n_belt if on_belt else n_gear) - 1)
	if pressed & (Buttons.UP | Buttons.DOWN):
		on_belt = (pressed & Buttons.DOWN) != 0
		col = mini(col, (n_belt if on_belt else n_gear) - 1)
	menu_at = n_gear + col if on_belt else col
	var kind := menu_kind()
	if pressed & Buttons.SPECIAL and kind != "":
		examine = true
		events.append({"type": "examine_open", "kind": kind})
	elif pressed & INTERACT and kind != "":
		var slot: String = GEAR_SLOTS[menu_at] if menu_at < n_gear else ""
		if slot == "handgun" or slot == "melee":
			equipped = "" if equipped == slot else slot
			events.append({"type": "menu_say", "key": "INV_EQUIPPED" if equipped != "" else "INV_UNEQUIPPED", "arg": kind})
		else:
			events.append({"type": "menu_say", "key": "INV_CANT_USE", "arg": kind})
	elif pressed & Buttons.ATTACK and kind != "":
		events.append({"type": "menu_say", "key": "INV_NO_COMBINE", "arg": kind})


## Whether a door's lock still holds (D-085).
func _locked(d: Dictionary) -> bool:
	return d.has("lock") and not unlocked.get(room_id, []).has(d.id)


func _unlock(d: Dictionary) -> void:
	if not unlocked.has(room_id):
		unlocked[room_id] = []
	unlocked[room_id].append(d.id)


func _say(key: String, arg := "") -> void:
	message = key
	message_arg = arg
	moving = false
	running = false
	events.append({"type": "message", "key": key, "arg": arg})


## Interact at a locked door: a keycard lock opens if she carries the item
## (and says so), else says what it needs; a PIN lock brings up the keypad.
func _try_lock(i: int) -> void:
	var d: Dictionary = room.doors[i]
	var lock: Dictionary = d.lock
	moving = false
	running = false
	if lock.get("kind", "") == "pin":
		keypad = i
		pin = ""
		pad_at = 4
		events.append({"type": "keypad_open", "length": str(lock.code).length()})
	elif carries(lock.get("item", "")):
		_unlock(d)
		_say("LOCK_USED", lock.item)
	else:
		_say("LOCK_NEEDS", lock.get("item", ""))


## The keypad (D-085, D-091): directions move between keys (wrapping), A
## presses one. The typed code is checked on OK: right unlocks, wrong flashes
## and clears. X clears, B or CANCEL leaves.
func _keypad_tick(pressed: int) -> void:
	var col := pad_at % 3
	var row := pad_at / 3
	if pressed & Buttons.LEFT:
		col = (col + 2) % 3
	if pressed & Buttons.RIGHT:
		col = (col + 1) % 3
	if pressed & Buttons.UP:
		row = (row + PAD_ROWS - 1) % PAD_ROWS
	if pressed & Buttons.DOWN:
		row = (row + 1) % PAD_ROWS
	pad_at = row * 3 + col
	var leave := (pressed & Buttons.CANCEL) != 0
	if pressed & Buttons.ATTACK:
		pin = ""
		events.append({"type": "keypad_key"})
	if pressed & INTERACT:
		var k: String = PAD_KEYS[pad_at]
		match k:
			"cancel":
				leave = true
			"clear":
				pin = ""
				events.append({"type": "keypad_key"})
			"ok":
				var d: Dictionary = room.doors[keypad]
				if pin == str(d.lock.code):
					_unlock(d)
					keypad = -1
					pin = ""
					events.append({"type": "keypad_ok"})
					_say("LOCK_OPEN")
					return
				pin = ""
				events.append({"type": "keypad_wrong"})
			_:
				if pin.length() < PIN_MAX:
					pin += k
				events.append({"type": "keypad_key"})
	if leave:
		keypad = -1
		pin = ""
		events.append({"type": "keypad_close"})


## The pickup window (D-057): LEFT / RIGHT choose YES or NO, INTERACT settles it.
func _pickup_tick(pressed: int) -> void:
	if pressed & Buttons.LEFT:
		pick_yes = true
	elif pressed & Buttons.RIGHT:
		pick_yes = false
	if not pressed & INTERACT:
		return
	var it: Dictionary = items[pickup]
	if pick_yes:
		_store(it.kind)
		if not taken.has(room_id):
			taken[room_id] = []
		taken[room_id].append(it.index)
		items.remove_at(pickup)
		events.append({"type": "pickup_take", "kind": it.kind})
	else:
		events.append({"type": "pickup_leave", "kind": it.kind})
	pickup = -1


func _begin(name: String, m: int) -> void:
	action = name
	action_t = 0
	action_n += 1
	queued = ""
	run_t = 0
	moving = false
	running = false
	ease = false
	var w := _stick(m)
	if w.size() > 0:   # strike where the stick points
		fx = w[0]
		fz = w[1]
	_aim(STRIKE[name].reach + AIM_RANGE)
	events.append({"type": "swing", "move": name})


## Turns her straight at the nearest standing enemy roughly ahead and within
## `r`, so strikes go where the player means them (D-051).
func _aim(r: float) -> void:
	var best := r
	var to := Vector2.ZERO
	for e in enemies:
		if e.lying():
			continue
		var d := Vector2(e.x - x, e.z - z)
		var l := d.length()
		if l < 0.001 or l >= best or (fx * d.x + fz * d.y) / l < AIM_CONE:
			continue
		best = l
		to = d / l
	if to != Vector2.ZERO:
		fx = to.x
		fz = to.y


func _attack_tick(m: int, pressed: int) -> void:
	var a: Dictionary = ATTACKS[action]
	action_t += 1
	_queue(pressed)
	if action_t > a.start and action_t <= a.start + a.active and landed != action_n:
		_strike_enemies()
	# Travel: the clip's own forward motion this tick.
	var span: int = a.start + a.active
	var tr: Array = root_motion().get(action, [])
	if action_t < tr.size():
		var d: float = tr[action_t] - tr[action_t - 1]
		_try_move(fx * d, fz * d)
	if AIR_SLIDE.has(action):
		var w: Array = AIR_SLIDE[action]
		if action_t > w[0] and action_t <= w[1]:
			var n: float = w[1] - w[0]
			# The share of the slide this tick: a sine bump (slow at take-off and landing).
			var u0: float = (action_t - 1 - w[0]) / n
			var u1: float = (action_t - w[0]) / n
			var dd: float = w[2] * ((u1 - sin(TAU * u1) / TAU) - (u0 - sin(TAU * u0) / TAU))
			_try_move(fx * dd, fz * dd)
	if queued != "" and action_t >= span + CANCEL:
		_begin(queued, m)
	elif action_t >= span + a.rec:
		action = ""


## A press during a move queues the next one. Only the same button carries a
## chain on: a punch can't cut into a kick or a kick into a punch, and the last
## move of a chain (or the running kick) takes no follow-up (D-035).
func _queue(pressed: int) -> void:
	if action == "":
		return
	for b in CHAINS:
		if pressed & b:
			var chain: Array = CHAINS[b]
			var at := chain.find(action)
			if at >= 0 and at + 1 < chain.size():
				queued = chain[at + 1]
			elif LINKS.get(action, {}).has(b):
				queued = LINKS[action][b]


## This tick of a strike's active window: the first enemy in reach and in
## front takes the hit (one per strike).
func _strike_enemies() -> void:
	var s: Dictionary = STRIKE[action]
	for e in enemies:
		if e.lying():
			continue
		var dx: float = e.x - x
		var dz: float = e.z - z
		var d := sqrt(dx * dx + dz * dz)
		var ahead: float = fx * dx + fz * dz
		var side: float = absf(fx * dz - fz * dx)
		if d < 0.001 or ahead < -HIT_BACK or ahead > s.reach + e.RADIUS or side > s.width + e.RADIUS:
			continue
		landed = action_n
		e.take_hit(x, z, s.push)
		if e.lying():
			e.make_room(self)   # room behind for the fall (D-050)
		freeze = HIT_STOP_KO if e.lying() else HIT_STOP[action]
		e.freeze = freeze + 1   # it steps later this tick, so it holds as many ticks as she does
		var body: Vector2 = e.body_at()
		events.append({"type": "hit", "x": e.x, "z": e.z, "heavy": s.heavy, "ko": e.lying(), "dead": e.dead,
			"body_x": body.x, "body_z": body.y,
			"organic": e.ORGANIC, "dx": dx / d, "dz": dz / d, "fx": e.fx, "fz": e.fz, "freeze": freeze})
		return


## Each travelling move's forward metres from its start, one value a tick.
static func root_motion() -> Dictionary:
	if _root.is_empty():
		_root = JSON.parse_string(FileAccess.get_file_as_string(ROOT_FILE))
	return _root


## Follows the held stick, every tick whatever she is doing (D-099): which
## camera's directions it means. A new push takes the camera in use. Across a
## cut the old camera's directions hold until the stick is let go or flicked
## (over HOLD_DEG within HOLD_TICKS); a smaller or slower turn steers in them.
func _track_hold(m: int) -> void:
	var dirs := m & DIRS
	if dirs == 0:
		hold_mask = 0
		hold_cam = -1
		hold_angles = []
		ease = false
		return
	var deg := Buttons.stick_deg(m)
	var turned := hold_cam < 0
	for a in hold_angles:
		if absf(angle_difference(deg_to_rad(a), deg_to_rad(deg))) > deg_to_rad(HOLD_DEG):
			turned = true
	hold_angles.append(deg)
	if hold_angles.size() > HOLD_TICKS:
		hold_angles.pop_front()
	hold_mask = dirs
	if turned:
		if hold_cam >= 0 and hold_cam != cam:
			ease = true   # the new camera's directions come in as a turn, not a jump
		hold_cam = cam
		hold_angles = [deg]


## The held stick as a unit direction on the floor, in the directions of the
## camera it follows (_track_hold), or [] when no direction is held.
func _stick(m: int) -> Array:
	if m & DIRS == 0 or hold_cam < 0:
		return []
	var sx := (1.0 if m & Buttons.RIGHT else 0.0) - (1.0 if m & Buttons.LEFT else 0.0)
	var sy := (1.0 if m & Buttons.UP else 0.0) - (1.0 if m & Buttons.DOWN else 0.0)
	var basis := camera_basis(hold_cam)
	var wx: float = basis[0] * sx + basis[2] * sy
	var wz: float = basis[1] * sx + basis[3] * sy
	var ln := sqrt(wx * wx + wz * wz)
	if ln < 0.001:
		return []
	return [wx / ln, wz / ln]


func _move(m: int) -> void:
	running = false
	var w := _stick(m)
	if w.is_empty():
		moving = false
		run_t = 0
		ease = false
		return
	var wx: float = w[0]
	var wz: float = w[1]
	# Taking a new camera's directions (D-099): her walk turns from the way she
	# was going to the way the stick now points, EASE_COS / EASE_SIN a tick.
	if ease and walk_tick != tick - 1:
		ease = false   # she wasn't walking: nothing to turn from
	if ease:
		if walk_x * wx + walk_z * wz >= EASE_COS:
			ease = false
		else:
			var sn := EASE_SIN if walk_x * wz - walk_z * wx >= 0.0 else -EASE_SIN
			wx = walk_x * EASE_COS - walk_z * sn
			wz = walk_x * sn + walk_z * EASE_COS
			var wl := sqrt(wx * wx + wz * wz)
			wx /= wl
			wz /= wl
	walk_x = wx
	walk_z = wz
	walk_tick = tick
	moving = true
	running = (m & Buttons.RUN) != 0
	run_t = run_t + 1 if running else 0
	# Turn toward the heading; straight behind turns through the side first.
	if fx * wx + fz * wz < -0.9:
		var t := fx
		fx = -fz
		fz = t
	fx += (wx - fx) * TURN
	fz += (wz - fz) * TURN
	var fl := sqrt(fx * fx + fz * fz)
	fx /= fl
	fz /= fl
	var speed := RUN if running else WALK
	_try_move(wx * speed * DT, wz * speed * DT)


## Moves the body by (dx, dz), kept on the floor and out of obstacles.
func _try_move(dx: float, dz: float) -> void:
	var p: Array = _clear_of_scenery(x + dx, z + dz)
	var nx: float = p[0]
	var nz: float = p[1]
	var blocked := not Geom.inside(room.floor, nx, nz)
	for o in room.obstacles:
		if Geom.inside(o, nx, nz):
			blocked = true
	for e in enemies:   # the player can't walk through an enemy (a fallen one she steps over)
		if e.lying():
			continue
		var ex: float = nx - e.x
		var ez: float = nz - e.z
		var d2 := ex * ex + ez * ez
		# (if it got up under her she can still step away)
		if d2 < pow(RADIUS + e.RADIUS, 2) and d2 < pow(x - e.x, 2) + pow(z - e.z, 2):
			blocked = true
	if not blocked:
		x = nx
		z = nz


## Nothing within IDLE_ROOM of her: room for the relaxed idle's sway.
func _room_all_round() -> bool:
	var p: Array = Geom.push_pill(room.floor, room.obstacles, x, z, 0.0, 0.0, 0.0, 0.0, IDLE_ROOM)
	return absf(p[0] - x) < 0.0001 and absf(p[1] - z) < 0.0001


## (nx, nz) moved so her pill, along her facing, is clear of walls and props.
func _clear_of_scenery(nx: float, nz: float) -> Array:
	return Geom.push_pill(room.floor, room.obstacles, nx, nz,
		-fx * PILL_BACK, -fz * PILL_BACK, fx * PILL_FRONT, fz * PILL_FRONT, RADIUS)


## A camera's screen right and screen up as directions on the floor: [rx, rz, ux, uz].
func camera_basis(i: int) -> Array:
	var c: Dictionary = room.cameras[i]
	var ux: float = c.look[0] - c.pos[0]
	var uz: float = c.look[2] - c.pos[2]
	var ln := sqrt(ux * ux + uz * uz)
	if ln < 0.001:
		return [1.0, 0.0, 0.0, -1.0]
	ux /= ln
	uz /= ln
	return [-uz, ux, ux, uz]


## The camera for where the player stands: the current one while its zone
## still holds the player, else the first whose zone does.
func _camera_at(current: int) -> int:
	if current >= 0 and Geom.inside(room.cameras[current].zone, x, z):
		return current
	for i in room.cameras.size():
		if Geom.inside(room.cameras[i].zone, x, z):
			return i
	return maxi(current, 0)


func state_hash() -> int:
	return hash([room_id, tick, snappedf(x, 0.0001), snappedf(z, 0.0001), snappedf(fx, 0.0001),
		snappedf(fz, 0.0001), cam, prev_cam, cut_cool, hold_cam, hold_angles, ease, snappedf(walk_x, 0.0001), snappedf(walk_z, 0.0001), walk_tick, door_t, running, action, action_t, action_n, queued, run_t, still_t, relaxed, landed, freeze, pickup, pick_yes, belt, gear, menu, menu_tab, menu_at, note_at, examine, equipped, notes, taken, visits, unlocked, keypad, pin, pad_at, reading, message, message_arg, items.map(func(it): return it.index),
		enemies.map(func(e): return e.state()), killed])
