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
const WALK_BARE := 1.201     # m/s without her armor (D-121): that body's walk clip's stride
const RUN_BARE := 2.864      # m/s: its slow run's stride
const WALK_HURT := 1.015     # m/s when her status is DANGER: the injured walk's stride (D-112)
const RUN_HURT := 2.3        # m/s: the injured run's stride
const RADIUS := 0.28         # the body's footprint: a pill this wide (D-050)...
const PILL_FRONT := 0.25     # ...running from this far ahead of her centre
const PILL_BACK := 0.1       # to this far behind (her kicks and punches lean forward)
const TURN := 0.22           # how much of the way to its heading the body turns each tick
const DOOR_TICKS := 226       # the door sequence (game/view/door_scene.gd)
const DOOR_ENTER := 200       # ticks into it the room changes (black between door and room)
const DIRS := Buttons.UP | Buttons.DOWN | Buttons.LEFT | Buttons.RIGHT
const CANCEL := 2            # ticks after a missed strike before a queued move may start
const CANCEL_HIT := 2        # ticks after a strike lands (and its hit-stop) before a queued move may start (D-127)
## start / active / rec in ticks, as the game plays them (D-127).
## `clip`: the same three as the clip was baked (make_anims.py), measured: the
## wind-up ends where the limb is all but out, the strike where it starts
## back. The game plays each part of the clip at the pace that fits its ticks
## (clip_pos), so wind-ups and recoveries are quick and the strike itself keeps
## the clip's pace.
## `free`: ticks into the recovery from which walking breaks it off.
## `hits`: the ticks at which each of a move's blows starts (default: `start`).
const ATTACKS := {
	"punch1": {"start": 5, "active": 4, "rec": 8, "free": 4, "clip": [6, 4, 10]},
	"punch2": {"start": 8, "active": 4, "rec": 10, "free": 5, "clip": [12, 4, 14]},   # wound up (D-026)
	"punch3": {"start": 9, "active": 4, "rec": 14, "free": 8, "clip": [17, 4, 16]},    # the right hook that ends the punches (D-139)
	"kick1": {"start": 10, "active": 5, "rec": 18, "free": 10, "clip": [17, 5, 27]},
	"kick2": {"start": 12, "active": 12, "rec": 18, "free": 11, "clip": [21, 12, 26], "hits": [12, 21]},   # a right kick, then a jumping left: two blows
	"kick3": {"start": 14, "active": 4, "rec": 20, "free": 13, "clip": [23, 4, 27]},    # a crouch, then a jumping left kick (D-028)
	"run_kick": {"start": 22, "active": 9, "rec": 28, "free": 18, "clip": [36, 9, 42]},  # a leaping kick out of a run
	"sweep": {"start": 12, "active": 6, "rec": 18, "free": 12, "clip": [22, 6, 27]},   # a low spinning kick at an enemy on the floor (D-138)
}
## Hits (D-038): how far each strike reaches (centre to centre), how hard it
## pushes the enemy back, and whether it lands heavy (sound, sparks).
## Each strike hits a box in front of her (D-051): `reach` ahead of her centre,
## `width` to each side, both grown by the enemy's own radius, so a body that
## overlaps the box at all is hit. Combo hits only nudge, so the whole string
## stays in reach; finishers shove.
## `push` (m) and `stun` (ticks) are what the blow does to the enemy (D-127):
## each blow of the string shoves it a little further and the finishers send
## it reeling. `limb`: how far the fist or foot really gets from her centre
## (measured from the clips), for the step in.
const STRIKE := {
	"punch1": {"reach": 1.1, "width": 0.45, "push": 0.1, "stun": 28, "limb": 0.69, "heavy": false},
	"punch2": {"reach": 1.15, "width": 0.45, "push": 0.16, "stun": 32, "limb": 0.79, "heavy": false},
	"punch3": {"reach": 1.15, "width": 0.5, "push": 0.4, "stun": 44, "limb": 0.8, "heavy": false},
	"kick1": {"reach": 1.3, "width": 0.55, "push": 0.22, "stun": 36, "limb": 1.21, "heavy": false},
	"kick2": {"reach": 1.3, "width": 0.55, "push": 0.12, "stun": 36, "limb": 0.96, "heavy": false},
	"kick3": {"reach": 1.35, "width": 0.6, "push": 0.9, "stun": 56, "limb": 1.13, "heavy": true},
	"run_kick": {"reach": 1.35, "width": 0.6, "push": 1.1, "stun": 60, "limb": 0.99, "heavy": true},
	"sweep": {"reach": 1.25, "width": 0.0, "push": 0.0, "stun": 0, "limb": 1.17, "heavy": false},   # reach: to the nearest part of the lying body
}
## The step in (D-127): a strike aimed at an enemy its limb would fall short of
## carries her up to STEP_IN metres toward it during the wind-up, so the fist or
## foot meets the body (STEP_GAP from its centre) instead of the air before it.
const STEP_IN := 0.3
const STEP_GAP := 0.15
## The jumping kicks carry her forward while her feet are off the floor
## (D-052): [first tick, last tick, metres], eased in and out. The windows are
## measured from the clips (both feet above their standing height).
## (The windows are in the baked clip's ticks.)
const AIR_SLIDE := {"kick2": [19, 37, 0.35], "kick3": [15, 41, 0.5]}
## Hit-stop (D-056): ticks she and the zombie she hit both hold still when a
## strike lands, longer for heavier blows and longest for a knockdown (D-127).
const HIT_STOP := {"punch1": 5, "punch2": 6, "punch3": 8, "kick1": 7, "kick2": 6, "kick3": 10, "run_kick": 10, "sweep": 7}
const HIT_STOP_KO := 12
## A press that can't act yet is kept this many ticks (D-127): the same button
## at the end of its chain starts the chain again, and a press in the last
## ticks of a stagger strikes as soon as she can.
const BUFFER := 10
## The leg sweep (D-138): either strike button is the sweep instead of its
## chain's first move when an enemy lies on the floor within SWEEP_RANGE of her
## (to the nearest part of its body, roughly ahead) and no standing enemy is
## where that first move would aim (its reach plus AIM_RANGE, within AIM_CONE).
const SWEEP_RANGE := 1.3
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
const RUN_KICK_NEAR := 2.5    # ...and only with a standing enemy or a wall this close ahead (director, D-142)
const RUN_KICK_CONE := 0.7    # how squarely ahead that enemy must be (cos: about 45 degrees either side)
const MAX_HP := 100          # her life points (D-109)
const HURT_TICKS := 40       # ticks a blow staggers her: no moves, no steering
## Her stagger clip (react_high, 60 ticks) starts slowly; a blow should snap
## her back (D-127): its first HURT_CLIP[1] ticks play in HURT_CLIP[0] of hers,
## the rest to HURT_CLIP[2] in what is left.
const HURT_CLIP := [10, 22, 56]
const HURT_STOP := 8         # hit-stop ticks when a blow lands on her
const KNOCK := 0.3           # m a blow shoves her back at once, eased out, on top of the stagger's steps (D-127)
const DEAD_TICKS := 300      # ticks from her fall to the game starting over
const HEAL := {"blodex": 50} # life points an item gives back when used
const ROOT_FILE := "res://assets/models/anims/fighter_root.json"
static var _root: Dictionary = {}
const CHAINS := {Buttons.ATTACK: ["punch1", "punch2", "punch3"], Buttons.SPECIAL: ["kick1", "kick2", "kick3"]}
## The one way across chains (D-036): the end of the punches into the kicks.
const LINKS := {"punch2": {Buttons.SPECIAL: "kick1"}, "punch3": {Buttons.SPECIAL: "kick1"}}   # (after the second punch or the third, D-139)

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
var hit_win := -1            # the last of this move's blows that landed (index into its `hits`), so each lands once
var hit_t := 0               # action_t when it landed
var lunge := 0.0             # m of the step in still to go (D-127)
var lunge_step := 0.0        # m of it a tick
var buf := 0                 # a strike button pressed too early, kept for buf_t ticks (D-127)
var buf_t := 0
var knock := 0.0             # m still to be shoved back by a blow (D-127)
var enemies: Array = []      # this room's enemies (D-037), from room.json, back at their places each visit
var sight_walls: Array = []  # what blocks sight: the room's outline and every tall prop's footprint
var still_t := IDLE_RELAX    # ticks standing with nothing under way
var relaxed := false          # standing long enough, with room, for the swaying idle
var freeze := 0               # hit-stop ticks left: her move holds (presses still queue)
var hp := MAX_HP              # life points (D-109)
var hurt := 0                 # ticks of stagger left after a blow
var hurt_n := 0               # blows taken, so the view restarts the reaction
var dead_t := 0               # ticks since her life ran out, 0 while she lives
var god := false              # dev (--gr-god): blows take no life
# Her armor (D-121): the game starts without it. Without it she can walk, run,
# read, type codes and use the terminal, but not strike, and not leave the room.
var armored := true           # (RoomMain starts a new game with it off)
var opened := {}              # room id -> indices of its locked containers opened for good
var emptied := {}             # room id -> indices of its containers whose contents she took
var keypad_item := -1         # index into `items` while a container's keypad is up, else -1
# Room mechanics as data (D-124). A door or item can carry `needs`, conditions
# checked in order before anything else: {kind: "armor"} (she wears it),
# {kind: "flag", flag}, {kind: "item", item} (she carries it; it is kept), each
# with `say`, what she says when it is not met. An item can carry `effects`,
# which happen when she takes it, takes what it holds, or uses it:
# {kind: "armor", on}, {kind: "flag", flag}, {kind: "unlock", door[, room]},
# {kind: "say", text}, {kind: "picture", image} (D-125).
var flags: Array = []         # the named flags set so far, in the order they were set
# A picture scene (D-125), the effect {kind: "picture", image}: a tall picture
# fills the screen, pans from its foot to its top over PICTURE_TICKS, and waits
# there for the interact button. The room waits behind it. Pressed during the
# pan, the button jumps to the top.
const PICTURE_TICKS := 420
var picture := ""             # the picture on show (a file in assets/scenes, without .png), or ""
var picture_t := 0            # ticks it has been up, held at PICTURE_TICKS
var items: Array = []         # this room's items still lying about: room.json entries plus "index"
var taken := {}               # room id -> indices of its items picked up (they don't come back)
# What she carries (D-086): the belt holds BELT_UNITS units of stacks
# {kind, count}, each stack 1 or 2 units by its kind; the gear slots hold one
# item kind each, "" when empty.
const BELT_UNITS := 5
## The handgun (D-141). Holding AIM (L1) with it equipped raises it: she turns
## to the nearest standing enemy she has a clear line to, ATTACK fires, SPECIAL
## reloads from her spare rounds. Shots are hitscan: the first standing enemy
## on the line is hit at once.
const AIM := Buttons.TAB_L
const AIM_READY := 10         # ticks the gun takes to come up before it can fire
const AIM_TURN := 0.3         # how much of the way to her target she turns each tick
const SHOT_TICKS := 16        # ticks from one shot to the next
const SHOT_DAMAGE := 3        # life a shot takes off a zombie: three drop it (Zombie.HP 7), three more kill it (director)
const SHOT_PUSH := 0.12       # m a shot shoves it back
const SHOT_STUN := 30         # ticks it staggers
const RELOAD_TICKS := 70      # ticks a reload takes
const GUN_WALK := 1.25        # m/s walking forward while aiming: the gun walk clip's stride
const GUN_BACK := 0.96        # m/s backing away: its clip's stride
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
var aiming := false           # the gun is up (D-141)
var aim_t := 0                # ticks it has been up
var aim_move := 0             # walking while aiming: 1 forward, -1 back, 0 standing
var aim_at := -1              # the index of the enemy she aims at, -1 for none
var shot_cool := 0            # ticks until the next shot may go
var shot_n := 0               # shots fired, so the view kicks the gun each time
var reload_t := 0             # ticks of a reload left
var ammo := 0                 # rounds in the gun
var spare := 0                # spare rounds she carries
var entry := {}               # how things stood when she last came into this room, for the dev reload (D-137)
const AREA_TRIES := 40        # random spots tried for each zombie in an enemy area
const AREA_GAP := 0.9         # m kept between zombies placed in an area...
const AREA_CLEAR := 2.5       # ...and from where she comes in


func _init(start_room: String = "hall", spawn: String = "start") -> void:
	enter(start_room, spawn)


## Puts the player in `id` at spawn point `spawn`.
func enter(id: String, spawn: String) -> void:
	_lower_gun()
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
	keypad_item = -1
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
	# Items that stand in the way (D-121): their footprints join the room's obstacles.
	var blocks: Array = []
	for it in items:
		var half := _half_block(it)
		if half.x > 0.0:
			var p: Array = it.pos
			blocks.append([[p[0] - half.x, p[2] - half.y], [p[0] + half.x, p[2] - half.y], [p[0] + half.x, p[2] + half.y], [p[0] - half.x, p[2] + half.y]])
	if not blocks.is_empty():
		room = room.duplicate()
		room.obstacles = room.obstacles + blocks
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
	mark_entry(spawn)


## Notes how things stand as she comes into a room (D-137): where she came in,
## what she carries, her life, and what has been taken, opened and unlocked.
func mark_entry(spawn: String = "") -> void:
	entry = {"spawn": spawn if spawn != "" else entry.get("spawn", "start"),
		"taken": taken.duplicate(true), "opened": opened.duplicate(true), "emptied": emptied.duplicate(true),
		"unlocked": unlocked.duplicate(true), "flags": flags.duplicate(), "belt": belt.duplicate(true),
		"gear": gear.duplicate(), "equipped": equipped, "notes": notes.duplicate(true), "hp": hp, "armored": armored, "ammo": ammo, "spare": spare}


## Dev (F5, D-137): the room again as it was when she last came in. She is back
## at that spawn with what she carried and the life she had, the room's items,
## containers and locks are as they were, and every enemy of the room is back
## at full life, those killed on earlier visits too.
func reload_room() -> void:
	enemies.clear()   # so that leaving records no deaths
	killed.erase(room_id)
	taken = entry.taken.duplicate(true)
	opened = entry.opened.duplicate(true)
	emptied = entry.emptied.duplicate(true)
	unlocked = entry.unlocked.duplicate(true)
	flags = entry.flags.duplicate()
	belt = entry.belt.duplicate(true)
	gear = entry.gear.duplicate()
	equipped = entry.equipped
	notes = entry.notes.duplicate(true)
	hp = entry.hp
	armored = entry.armored
	ammo = entry.ammo
	spare = entry.spare
	_lower_gun()
	shot_cool = 0
	dead_t = 0
	hurt = 0
	freeze = 0
	knock = 0.0
	lunge = 0.0
	buf = 0
	buf_t = 0
	run_t = 0
	door_t = 0
	door = {}
	menu = false
	examine = false
	picture = ""
	picture_t = 0
	still_t = IDLE_RELAX
	visits[room_id] = int(visits.get(room_id, 1)) - 1   # the same visit again: enemy areas place the same
	enter(room_id, entry.spawn)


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
	if picture != "":   # a picture scene (D-125): the room waits
		if pressed & INTERACT:
			if picture_t < PICTURE_TICKS:
				picture_t = PICTURE_TICKS
			else:
				picture = ""
				events.append({"type": "picture_close"})
				return
		picture_t = mini(picture_t + 1, PICTURE_TICKS)
		return
	if pickup >= 0:   # the pickup window: the room waits
		_pickup_tick(pressed)
		return
	if menu:   # the terminal screen (D-089)
		_menu_tick(pressed)
		return
	if keypad >= 0 or keypad_item >= 0:   # the keypad (D-085), a door's or a container's (D-121)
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
		_buffer(pressed)
		for e in enemies:
			e.step(self, DT)
		return
	if dead_t > 0:   # her life ran out (D-109): she falls, then the game starts over
		_reel("fall", dead_t - 1, dead_t)
		dead_t += 1
		for e in enemies:
			e.step(self, DT)
		if dead_t == DEAD_TICKS:
			events.append({"type": "game_over"})
		return
	if buf_t > 0:
		buf_t -= 1
	if hurt > 0:   # staggered by a blow: the buttons and the stick do nothing
		var ht := HURT_TICKS - hurt + 1
		_reel("react_high", hurt_pos(ht - 1), hurt_pos(ht))
		if knock > 0.0:   # the blow's own shove, most of it at once
			var part := minf(knock, maxf(knock / 3.0, 0.01))
			_try_move(-fx * part, -fz * part)
			knock -= part
		hurt -= 1
		queued = ""
		if hurt < BUFFER:   # a press as it ends is kept (D-127)
			_buffer(pressed)
		m = 0
		pressed = 0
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
			var no := _unmet(items[near].get("needs", []))
			if no != "":
				_say(no)
				return
			if items[near].has("holds") or items[near].has("lock"):   # a container (D-121)
				_open_container(near)
				return
			if items[near].get("mode", "collect") == "interact":   # it stays where it is: she looks at it, reads what it shows (D-085, D-087)
				reading = near
				var note := {"room": room_id, "item": items[near].index}
				if items[near].get("read", "") != "" and not notes.has(note):
					notes.append(note)
				events.append({"type": "read_open", "kind": items[near].kind, "text": items[near].get("read", ""), "index": items[near].index})
				_fire(items[near])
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
	aiming = action == "" and hurt == 0 and armored and equipped == "handgun" and gear.handgun != "" and m & AIM != 0
	if not aiming:
		_lower_gun()
	if shot_cool > 0:
		shot_cool -= 1
	if action != "":
		_attack_tick(m, pressed)
	elif aiming:   # the gun is up (D-141): no strikes, and she moves as _aim_tick says
		_aim_tick(m, pressed)
	elif armored and hurt == 0:   # without her armor she does not fight (D-121)
		var go := pressed | (buf if buf_t > 0 else 0)
		if go & Buttons.SPECIAL and run_t >= RUN_KICK_AFTER and _run_kick_ok():
			_begin("run_kick", m)
		else:
			for b in CHAINS:
				if go & b:
					var first: String = CHAINS[b][0]
					_begin("sweep" if _sweep_ok(first, m) else first, m)
					break
	if action == "" and not aiming:
		_move(m)
	still_t = still_t + 1 if action == "" and not moving and not aiming else 0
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
			var refused := _unmet(d.get("needs", []))   # the door's conditions first (D-124)
			if refused != "":
				_say(refused)
				break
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
## Half the floor an item blocks, along x and z (D-121), or zero. No trig:
## quarter turns swap its sides.
func _half_block(it: Dictionary) -> Vector2:
	var b: Array = ItemKinds.block(it.kind)
	if b.is_empty():
		return Vector2.ZERO
	var side: bool = absi(int(it.get("yaw", 0))) % 180 == 90
	return Vector2(b[1] if side else b[0], b[0] if side else b[1]) / 2.0


func _item_in_reach() -> int:
	var best := -1
	var bd := PICK_RANGE
	for i in items.size():
		var p: Array = items[i].pos
		var dx: float = p[0] - x
		var dz: float = p[2] - z
		var half := _half_block(items[i])   # a thing that blocks is reached from its faces, not its middle
		var gx := dx - clampf(dx, -half.x, half.x)
		var gz := dz - clampf(dz, -half.y, half.y)
		var d := sqrt(gx * gx + gz * gz)
		if d >= bd or (sqrt(dx * dx + dz * dz) > 0.001 and (fx * dx + fz * dz) / sqrt(dx * dx + dz * dz) < PICK_CONE):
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
		if ItemKinds.rounds(kind) > 0:   # a gun is found loaded (D-141)
			ammo = ItemKinds.rounds(kind)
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
		elif HEAL.has(kind):   # a healing item (D-109): used up, unless she is at full life
			if hp >= MAX_HP:
				events.append({"type": "menu_say", "key": "INV_NO_NEED", "arg": kind})
			else:
				hp = mini(hp + int(HEAL[kind]), MAX_HP)
				var cell: Dictionary = belt_cells()[menu_at - n_gear]
				belt[cell.stack].count -= 1
				if belt[cell.stack].count <= 0:
					belt.remove_at(cell.stack)
				events.append({"type": "menu_say", "key": "INV_USED", "arg": kind})
		else:
			events.append({"type": "menu_say", "key": "INV_CANT_USE", "arg": kind})
	elif pressed & Buttons.ATTACK and kind != "":
		events.append({"type": "menu_say", "key": "INV_NO_COMBINE", "arg": kind})


## Whether there is something for the running kick to fly at (D-142): a
## standing enemy, or a wall or tall prop, within RUN_KICK_NEAR ahead of her.
func _run_kick_ok() -> bool:
	for e in enemies:
		if e.lying():
			continue
		var d := Vector2(e.x - x, e.z - z)
		var l := d.length()
		if l < RUN_KICK_NEAR and l > 0.001 and (fx * d.x + fz * d.y) / l >= RUN_KICK_CONE:
			return true
	return not Geom.clear_line(sight_walls, x, z, x + fx * RUN_KICK_NEAR, z + fz * RUN_KICK_NEAR)


func _lower_gun() -> void:
	aiming = false
	aim_t = 0
	aim_move = 0
	aim_at = -1
	reload_t = 0


## The nearest standing enemy she has a clear line to (walls and tall props
## block it), or null (D-141).
func _shot_target():
	var best = null
	var near := INF
	for e in enemies:
		if e.lying():
			continue
		var d := Vector2(e.x - x, e.z - z).length()
		if d < near and Geom.clear_line(sight_walls, x, z, e.x, e.z):
			near = d
			best = e
	return best


func _turn_toward(wx: float, wz: float, rate: float) -> void:
	if fx * wx + fz * wz < -0.9:   # straight behind: round through the side
		var t := fx
		fx = -fz
		fz = t
	fx += (wx - fx) * rate
	fz += (wz - fz) * rate
	var l := sqrt(fx * fx + fz * fz)
	fx /= l
	fz /= l


## A tick with the gun up (D-141). She turns to her target; with none, the
## stick turns her. The stick toward where she faces walks her forward, away
## from it backs her off, gun still up. ATTACK fires, SPECIAL reloads.
func _aim_tick(m: int, pressed: int) -> void:
	moving = false
	running = false
	run_t = 0
	aim_t += 1
	var t = _shot_target()
	aim_at = t.index if t != null else -1
	var w := _stick(m)
	if t != null:
		var to := Vector2(t.x - x, t.z - z)
		if to.length() > 0.001:
			to = to.normalized()
			_turn_toward(to.x, to.y, AIM_TURN)
	elif not w.is_empty():
		_turn_toward(w[0], w[1], TURN)
	aim_move = 0
	if not w.is_empty():
		var along: float = fx * w[0] + fz * w[1]
		if along > (0.5 if t != null else 0.9):
			aim_move = 1
			_try_move(fx * GUN_WALK * DT, fz * GUN_WALK * DT)
		elif along < -0.5 and t != null:
			aim_move = -1
			_try_move(-fx * GUN_BACK * DT, -fz * GUN_BACK * DT)
	if reload_t > 0:
		reload_t -= 1
		if reload_t == 0:
			var n := mini(ItemKinds.rounds(gear.handgun) - ammo, spare)
			ammo += n
			spare -= n
			events.append({"type": "reload_done"})
		return
	if pressed & Buttons.SPECIAL and ammo < ItemKinds.rounds(gear.handgun) and spare > 0:
		reload_t = RELOAD_TICKS
		events.append({"type": "reload"})
		return
	if pressed & Buttons.ATTACK and aim_t >= AIM_READY and shot_cool == 0:
		if ammo <= 0:
			shot_cool = SHOT_TICKS
			events.append({"type": "gun_empty"})
		else:
			_shoot(t)


## One shot (D-141), hitscan: straight at her target if she has one, else the
## way she faces. The first standing enemy on that line, with nothing in
## between, takes it.
func _shoot(t) -> void:
	ammo -= 1
	shot_n += 1
	shot_cool = SHOT_TICKS
	if t != null:
		var to := Vector2(t.x - x, t.z - z)
		if to.length() > 0.001:
			to = to.normalized()
			fx = to.x
			fz = to.y
	var struck = null
	var near := INF
	for e in enemies:
		if e.lying():
			continue
		var dx: float = e.x - x
		var dz: float = e.z - z
		var ahead: float = fx * dx + fz * dz
		if ahead <= 0.0 or ahead >= near or absf(fx * dz - fz * dx) > e.RADIUS:
			continue
		if Geom.clear_line(sight_walls, x, z, e.x, e.z):
			near = ahead
			struck = e
	events.append({"type": "shot", "x": x, "z": z, "fx": fx, "fz": fz, "hit": struck != null})
	if struck == null:
		return
	var hx: float = struck.x
	var hz: float = struck.z
	struck.take_hit(x, z, SHOT_PUSH, SHOT_STUN, SHOT_DAMAGE)
	if struck.lying():
		struck.make_room(self)
	var body: Vector2 = struck.body_at()
	events.append({"type": "hit", "x": hx, "z": hz, "heavy": false, "ko": struck.lying(), "dead": struck.dead, "shot": true,
		"body_x": body.x, "body_z": body.y,
		"organic": struck.ORGANIC, "dx": fx, "dz": fz, "fx": struck.fx, "fz": struck.fz, "freeze": 0, "move": "shot"})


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


## Interact at a container (D-121): an item that `holds` another, perhaps
## behind a PIN `lock`. Locked, its keypad comes up; open, the pickup window
## offers what it holds; emptied, she says so. The container itself stays.
func _open_container(i: int) -> void:
	var it: Dictionary = items[i]
	if it.has("lock") and not opened.get(room_id, []).has(it.index):
		if it.lock.get("kind", "pin") == "item":   # a key she carries opens it (D-124)
			moving = false
			if carries(it.lock.get("item", "")):
				_mark(opened, it.index)
				_say("LOCK_USED_BOX", it.lock.item)
			else:
				_say("LOCK_NEEDS_BOX", it.lock.get("item", ""))
			return
		keypad_item = i
		pin = ""
		pad_at = 4
		events.append({"type": "keypad_open", "length": str(it.lock.code).length()})
	elif it.has("holds") and not emptied.get(room_id, []).has(it.index):
		pickup = i
		pick_yes = true
		events.append({"type": "pickup_open", "kind": it.holds})
	elif it.has("holds"):
		reading = i
		events.append({"type": "read_open", "kind": it.kind, "text": "", "index": it.index, "key": "CONTAINER_EMPTY"})
	else:   # nothing inside: a thing she uses (a switch, a panel). It shows its text and its effects happen.
		reading = i
		events.append({"type": "read_open", "kind": it.kind, "text": it.get("read", ""), "index": it.index})
		_fire(it)


## The first of `needs` that is not met: what she says about it, or "" if all are.
func _unmet(needs: Array) -> String:
	for n in needs:
		var ok := true
		match n.get("kind", ""):
			"armor":
				ok = armored
			"flag":
				ok = flags.has(n.get("flag", ""))
			"item":
				ok = carries(n.get("item", ""))
		if not ok:
			return str(n.get("say", "")) if str(n.get("say", "")) != "" else "NEEDS_DEFAULT"
	return ""


## An item's effects happen (D-124).
func _fire(it: Dictionary) -> void:
	for e in it.get("effects", []):
		match e.get("kind", ""):
			"armor":
				var on: bool = e.get("on", true)
				if armored != on:
					armored = on
					events.append({"type": "armor_on" if on else "armor_off"})
			"flag":
				if not flags.has(e.get("flag", "")):
					flags.append(e.get("flag", ""))
			"unlock":
				var where: String = e.get("room", room_id)
				if not unlocked.has(where):
					unlocked[where] = []
				if not unlocked[where].has(e.get("door", "")):
					unlocked[where].append(e.get("door", ""))
			"picture":
				if picture == "" and str(e.get("image", "")) != "":
					picture = str(e.image)
					picture_t = 0
					moving = false
					running = false
					events.append({"type": "picture_open", "image": picture})
			"say":
				if message == "" and str(e.get("text", "")) != "":
					reading = -1
					_say(str(e.text))


func _mark(book: Dictionary, index: int) -> void:
	if not book.has(room_id):
		book[room_id] = []
	if not book[room_id].has(index):
		book[room_id].append(index)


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
				if keypad_item >= 0:   # a container's code (D-121): right, it opens and shows what it holds
					var box: Dictionary = items[keypad_item]
					if pin == str(box.lock.code):
						_mark(opened, box.index)
						var at := keypad_item
						keypad_item = -1
						pin = ""
						events.append({"type": "keypad_ok"})
						_open_container(at)
						return
					pin = ""
					events.append({"type": "keypad_wrong"})
					return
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
		keypad_item = -1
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
	if it.has("holds"):   # out of a container (D-121): it stays, its contents go
		if pick_yes:
			if ItemKinds.worn(it.holds):   # her armor: put on, not carried
				if not armored:
					armored = true
					events.append({"type": "armor_on"})
			else:
				_store(it.holds)
			_mark(emptied, it.index)
			events.append({"type": "pickup_take", "kind": it.holds})
			_fire(it)
		else:
			events.append({"type": "pickup_leave", "kind": it.holds})
		pickup = -1
		return
	if pick_yes:
		_store(it.kind)
		if not taken.has(room_id):
			taken[room_id] = []
		taken[room_id].append(it.index)
		items.remove_at(pickup)
		events.append({"type": "pickup_take", "kind": it.kind})
		_fire(it)
	else:
		events.append({"type": "pickup_leave", "kind": it.kind})
	pickup = -1


func _begin(name: String, m: int) -> void:
	action = name
	action_t = 0
	action_n += 1
	hit_win = -1
	hit_t = 0
	buf = 0
	buf_t = 0
	queued = ""
	run_t = 0
	moving = false
	running = false
	ease = false
	var w := _stick(m)
	if w.size() > 0:   # strike where the stick points
		fx = w[0]
		fz = w[1]
	lunge = 0.0
	if name == "sweep":   # at the body on the floor (D-138): she turns to its nearest part and steps in if the foot would fall short
		var g := _ground_target(Vector2(fx, fz))
		if not g.is_empty():
			var to: Vector2 = g[2] - Vector2(x, z)
			if to.length() > 0.001:
				to = to.normalized()
				fx = to.x
				fz = to.y
			lunge = clampf(g[1] - STRIKE[name].limb + 0.1, 0.0, STEP_IN)
	else:
		var gap := _aim(STRIKE[name].reach + AIM_RANGE)
		# The step in (D-127): only at an enemy she aimed at, and only as far as
		# the limb would fall short. The running kick has its own travel.
		if gap > 0.0 and name != "run_kick":
			lunge = clampf(gap - STRIKE[name].limb - STEP_GAP, 0.0, STEP_IN)
	lunge_step = lunge / float(ATTACKS[name].start)
	events.append({"type": "swing", "move": name})


## Turns her straight at the nearest standing enemy roughly ahead and within
## `r`, so strikes go where the player means them (D-051). Returns how far
## it is, or 0 when there is none.
func _aim(r: float) -> float:
	var t := _target(r, Vector2(fx, fz))
	if t.is_empty():
		return 0.0
	fx = t[1].x
	fz = t[1].y
	return t[0]


## The nearest standing enemy within `r` and no further round from `face` than
## AIM_CONE: [how far, the way to it], or [] when there is none.
func _target(r: float, face: Vector2) -> Array:
	var best := r
	var to := Vector2.ZERO
	for e in enemies:
		if e.lying():
			continue
		var d := Vector2(e.x - x, e.z - z)
		var l := d.length()
		if l < 0.001 or l >= best or face.dot(d) / l < AIM_CONE:
			continue
		best = l
		to = d / l
	return [best, to] if to != Vector2.ZERO else []


## The nearest enemy lying on the floor (Zombie.grounded) within SWEEP_RANGE,
## measured to the nearest part of its body, and no further round from `face`
## than AIM_CONE (a body under her feet counts whichever way she faces):
## [the enemy, how far, that point], or [] when there is none (D-138).
func _ground_target(face: Vector2) -> Array:
	var best := SWEEP_RANGE
	var out := []
	for e in enemies:
		if not e.grounded():
			continue
		var p: Vector2 = e.body_near(x, z)
		var d := p - Vector2(x, z)
		var l := d.length()
		if l > best or (l > 0.3 and face.dot(d) / l < AIM_CONE):
			continue
		best = l
		out = [e, l, p]
	return out


## Whether a strike press is the leg sweep (D-138): an enemy on the floor in
## range, and no standing one where `first` (the chain's first move) would aim.
func _sweep_ok(first: String, m: int) -> bool:
	var w := _stick(m)
	var face := Vector2(w[0], w[1]) if w.size() > 0 else Vector2(fx, fz)
	return not _ground_target(face).is_empty() and _target(STRIKE[first].reach + AIM_RANGE, face).is_empty()


## How far into its baked clip a move is on tick `t`, in the clip's own ticks
## (D-127): each part (wind-up, strike, recovery) at its own even pace.
static func clip_pos(name: String, t: float) -> float:
	var a: Dictionary = ATTACKS[name]
	var c: Array = a.clip
	if t <= a.start:
		return t * c[0] / float(a.start)
	if t <= a.start + a.active:
		return c[0] + (t - a.start) * c[1] / float(a.active)
	return c[0] + c[1] + (t - a.start - a.active) * c[2] / float(a.rec)


## The same for her stagger, tick `t` of HURT_TICKS (HURT_CLIP).
static func hurt_pos(t: float) -> float:
	if t <= HURT_CLIP[0]:
		return t * HURT_CLIP[1] / float(HURT_CLIP[0])
	return HURT_CLIP[1] + (t - HURT_CLIP[0]) * (HURT_CLIP[2] - HURT_CLIP[1]) / float(HURT_TICKS - HURT_CLIP[0])


## A travelling clip's forward metres `at` ticks into it (between its ticks too).
static func _root_at(tr: Array, at: float) -> float:
	if tr.is_empty():
		return 0.0
	var i := clampi(int(at), 0, tr.size() - 1)
	var j := mini(i + 1, tr.size() - 1)
	return lerpf(tr[i], tr[j], clampf(at - i, 0.0, 1.0))


## Which of a move's blows tick `t` is in (index into its `hits`), or -1.
static func blow_at(name: String, t: int) -> int:
	var a: Dictionary = ATTACKS[name]
	if t <= a.start or t > a.start + a.active:
		return -1
	var hits: Array = a.get("hits", [a.start])
	var w := 0
	for i in hits.size():
		if t > hits[i]:
			w = i
	return w


func _attack_tick(m: int, pressed: int) -> void:
	var a: Dictionary = ATTACKS[action]
	action_t += 1
	_queue(pressed)
	_buffer(pressed)
	var blow := blow_at(action, action_t)
	if blow >= 0 and blow > hit_win:
		if action == "sweep":
			_strike_ground(blow)
		else:
			_strike_enemies(blow)
	if action_t <= a.start and lunge > 0.0:   # the step in (D-127)
		var st := minf(lunge, lunge_step)
		_try_move(fx * st, fz * st)
		lunge -= st
	# Travel: the clip's own forward motion this tick.
	var span: int = a.start + a.active
	var c0 := clip_pos(action, action_t - 1)
	var c1 := clip_pos(action, action_t)
	var tr: Array = root_motion().get(action, [])
	if not tr.is_empty():
		var d: float = _root_at(tr, c1) - _root_at(tr, c0)
		_try_move(fx * d, fz * d)
	if AIR_SLIDE.has(action):
		var w: Array = AIR_SLIDE[action]
		if c1 > w[0] and c0 < w[1]:
			var n: float = w[1] - w[0]
			# The share of the slide this tick: a sine bump (slow at take-off and landing).
			var u0: float = clampf((c0 - w[0]) / n, 0.0, 1.0)
			var u1: float = clampf((c1 - w[0]) / n, 0.0, 1.0)
			var dd: float = w[2] * ((u1 - sin(TAU * u1) / TAU) - (u0 - sin(TAU * u0) / TAU))
			_try_move(fx * dd, fz * dd)
	# A queued move starts once the strike is over, or sooner when it landed:
	# CANCEL_HIT ticks after the hit-stop of its last blow (D-127).
	var last: int = a.get("hits", [a.start]).size() - 1
	if queued != "" and (action_t >= span + CANCEL or (hit_win == last and action_t >= hit_t + CANCEL_HIT)):
		_begin(queued, m)
	elif action_t >= span + a.rec:
		action = ""
	elif action_t >= span + a.free and m & DIRS != 0:   # walking breaks off the end of the recovery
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


## Keeps a strike press that can't act yet (D-127): in a stagger either button,
## in a move only its own button when the chain has nothing more to queue (the
## other button stays ignored, D-035). It starts that button's chain when she
## is free, if that is within BUFFER ticks.
func _buffer(pressed: int) -> void:
	for b in CHAINS:
		if not pressed & b:
			continue
		if action != "" and action != "sweep":   # (after a sweep either button is kept)
			var chain: Array = CHAINS[b]
			if action != chain[-1]:
				continue
		buf = b
		buf_t = BUFFER


## This tick of a strike's active window: the first enemy in reach and in
## front takes the hit (one per blow; `blow` is which of the move's blows).
func _strike_enemies(blow: int) -> void:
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
		hit_win = blow
		hit_t = action_t
		e.take_hit(x, z, s.push, s.stun)
		if e.lying():
			e.make_room(self)   # room behind for the fall (D-050)
		freeze = HIT_STOP_KO if e.lying() else HIT_STOP[action]
		e.freeze = freeze + 1   # it steps later this tick, so it holds as many ticks as she does
		var body: Vector2 = e.body_at()
		events.append({"type": "hit", "x": e.x, "z": e.z, "heavy": s.heavy, "ko": e.lying(), "dead": e.dead,
			"body_x": body.x, "body_z": body.y,
			"organic": e.ORGANIC, "dx": dx / d, "dz": dz / d, "fx": e.fx, "fz": e.fz, "freeze": freeze, "move": action})
		return


## The leg sweep's active ticks (D-138): the first enemy lying on the floor
## whose body is within the sweep's reach, and not behind her, takes it.
func _strike_ground(blow: int) -> void:
	var s: Dictionary = STRIKE[action]
	for e in enemies:
		if not e.grounded():
			continue
		var p: Vector2 = e.body_near(x, z)
		var d := p - Vector2(x, z)
		var l := d.length()
		if l > s.reach or (l > 0.3 and fx * d.x + fz * d.y < 0.0):
			continue
		hit_win = blow
		hit_t = action_t
		e.take_ground_hit()
		freeze = HIT_STOP_KO if e.dead else HIT_STOP[action]
		e.freeze = freeze + 1
		var dir := d / l if l > 0.001 else Vector2(fx, fz)
		var body: Vector2 = e.body_at()
		events.append({"type": "hit", "x": p.x, "z": p.y, "heavy": false, "ko": false, "dead": e.dead, "low": true,
			"body_x": body.x, "body_z": body.y,
			"organic": e.ORGANIC, "dx": dir.x, "dz": dir.y, "fx": e.fx, "fz": e.fz, "freeze": freeze, "move": action})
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
	if not armored:
		speed = RUN_BARE if running else WALK_BARE
	elif injured():   # she limps (D-112)
		speed = RUN_HURT if running else WALK_HURT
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


## A blow from enemy `e` lands on her (D-109): it takes `damage` life points,
## turns her to face it, breaks off her move and staggers her; at no life she
## falls. The enemy holds for the hit-stop too.
func take_hit(e, damage: int) -> void:
	if dead_t > 0 or door_t > 0:
		return
	if not god:
		hp = maxi(hp - damage, 0)
	var to := Vector2(e.x - x, e.z - z)
	if to.length() > 0.001:
		to = to.normalized()
		fx = to.x
		fz = to.y
	action = ""
	queued = ""
	buf = 0
	buf_t = 0
	lunge = 0.0
	knock = KNOCK
	moving = false
	running = false
	run_t = 0
	ease = false
	hurt_n += 1
	freeze = HURT_STOP
	e.freeze = HURT_STOP
	if hp <= 0:
		hurt = 0
		dead_t = 1
	else:
		hurt = HURT_TICKS
	events.append({"type": "hurt", "x": x, "z": z, "dx": -fx, "dz": -fz, "dead": hp <= 0})


## Her reaction clip's own steps (it staggers her back), from `from` to `to`
## ticks into `clip`.
func _reel(clip: String, from: float, to: float) -> void:
	var tr: Array = root_motion().get(clip, [])
	if not tr.is_empty() and to > from:
		var d: float = _root_at(tr, to) - _root_at(tr, from)
		_try_move(fx * d, fz * d)


## How she is, for the terminal: "FINE", "CAUTION" or "DANGER".
func status() -> String:
	return "FINE" if hp * 2 > MAX_HP else ("CAUTION" if hp * 4 > MAX_HP else "DANGER")


## Badly hurt (D-112): her status is DANGER, so she limps and stands hurt.
func injured() -> bool:
	return status() == "DANGER"


## Her pulse for the terminal: 72 at full life, rising as it drains.
func pulse() -> int:
	return 72 + (MAX_HP - hp) * 60 / MAX_HP


## A living enemy here is hunting her (D-107): the view fades the music out.
func in_combat() -> bool:
	for e in enemies:
		if e.aggro and not e.dead:
			return true
	return false


func state_hash() -> int:
	return hash([room_id, tick, snappedf(x, 0.0001), snappedf(z, 0.0001), snappedf(fx, 0.0001),
		snappedf(fz, 0.0001), cam, prev_cam, cut_cool, hold_cam, hold_angles, ease, snappedf(walk_x, 0.0001), snappedf(walk_z, 0.0001), walk_tick, door_t, running, action, action_t, action_n, queued, run_t, still_t, relaxed, hit_win, hit_t, snappedf(lunge, 0.0001), buf, buf_t, snappedf(knock, 0.0001), freeze, hp, hurt, hurt_n, dead_t, armored, aiming, aim_t, aim_move, aim_at, shot_cool, shot_n, reload_t, ammo, spare, flags, picture, picture_t, opened, emptied, keypad_item, pickup, pick_yes, belt, gear, menu, menu_tab, menu_at, note_at, examine, equipped, notes, taken, visits, unlocked, keypad, pin, pad_at, reading, message, message_arg, items.map(func(it): return it.index),
		enemies.map(func(e): return e.state()), killed])
