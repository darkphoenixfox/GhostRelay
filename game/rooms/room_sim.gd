## The fixed-camera game's rules (D-021): pure logic, 60 ticks a second, one
## input bitmask per player, same inputs = same game (state_hash()).
##
## Movement is camera-relative (director's choice): the stick pushes toward
## where you want to go on screen. When the camera cuts, the old camera's
## directions hold until release or a turn over 45 degrees in under half a second.
## The body turns smoothly toward where it walks. It stays on the room's floor
## and out of its obstacles. At a door's zone the interact button takes her
## through (D-052): DOOR_TICKS of the door sequence (D-053), the room changing
## at DOOR_ENTER while the screen is black.
##
## Attacks (D-024): ATTACK (Square) punches, SPECIAL (Triangle) kicks. Pressing
## again during a move queues the next in that button's chain; it starts as
## soon as the current move's strike is over (CHAIN_DELAY ticks after its active
## ticks). LINKS joins punches into kicks. A landed opening kick can also
## lead into the hook (D-217). A move faces the stick. Moves that travel
## carry the body along their clip's own forward motion, a tick at a time
## (fighter_root.json, written by the bake), so feet never slide (D-027).
## SPECIAL after RUN_KICK_AFTER ticks of running is the running kick.
extends RefCounted

const Buttons = preload("res://game/sim/buttons.gd")
const RoomData = preload("res://game/rooms/room_data.gd")
const Geom = preload("res://game/rooms/geom.gd")
const Zombie = preload("res://game/rooms/zombie.gd")
const ItemKinds = preload("res://game/rooms/item_kinds.gd")
const Library = preload("res://game/rooms/library.gd")
const DynBody = preload("res://game/rooms/dyn_body.gd")
const PropRagdoll = preload("res://game/rooms/prop_ragdoll.gd")
const ModelShape = preload("res://game/rooms/model_shape.gd")

const DT := 1.0 / 60.0
## After a cut, the camera doesn't cut straight back for CUT_COOLDOWN ticks
## (1 s, director): stepping back and forth over a zone edge no longer flickers.
## If she is still in the old camera's zone when it ends, it cuts then.
const CUT_COOLDOWN := 60
## While she fights (D-224), a cut out of the current camera waits up to
## COMBAT_HOLD ticks, unless she goes COMBAT_MARGIN metres past its zone first.
## A camera's combat_hold / combat_margin in room.json override them; 0 turns
## the hold off. Fighting: a hunting enemy within COMBAT_NEAR metres.
const COMBAT_HOLD := 40
const COMBAT_MARGIN := 1.0
const COMBAT_NEAR := 3.3
## Enemy pressure (D-225): how many swipes may be wound up at once (each holds
## its turn until its blow), and whether one may start out of the picture.
const MAX_ATTACKERS := 1
const OFFSCREEN_ATTACKS := false
const WALK := 1.23           # m/s; the slow-walk clip's planted foot moves at this (D-022, D-023, +15% D-024)
const RUN := 3.55            # m/s, holding RUN (R1 / Shift); the run clip's stride
const WALK_BARE := 1.201     # m/s without her armor (D-121): that body's walk clip's stride
const RUN_BARE := 2.864      # m/s: its slow run's stride
const WALK_HURT := 1.015     # m/s when her status is DANGER: the injured walk's stride (D-112)
const RUN_HURT := 2.3        # m/s: the injured run's stride
const RADIUS := 0.28         # the body's footprint: a pill this wide (D-050)...
const PROP_RADIUS := 0.23    # feet against loose furniture, independent of facing
const PILL_FRONT := 0.25     # ...running from this far ahead of her centre
const PILL_BACK := 0.1       # to this far behind (her kicks and punches lean forward)
const TURN := 0.22           # how much of the way to its heading the body turns each tick
## Weight (D-238): she gets up to pace over ACCEL_WALK / ACCEL_RUN ticks; let go
## of the stick at a run and she skids to a stop over STOP_TICKS; turn sharply
## back (within PIVOT_COS) at a run and her pace drops to PIVOT_KEEP of it.
const ACCEL_WALK := 5
const ACCEL_RUN := 10
const STOP_TICKS := 8
const PIVOT_COS := -0.3
const PIVOT_KEEP := 0.35
## Footwork (D-247). Facing an opponent and walking within STRAFE_COS of
## straight sideways, she sidesteps: the sidestep clip loops and its own
## sideways travel moves her, played so she averages STRAFE_SPEED. Letting go
## at a run she plays the run stop at STOP_RATE times its pace, STOP_SCALE of
## its own travel carrying her; the stick, a strike, the block or a dodge take
## her out of it at once (D-361). (Armoured and not injured: the other bodies
## and the limp keep the skid, D-238.)
const STRAFE_SPEED := 0.75
const BACKSTEP_SPEED := 0.6   # m/s backing off from an opponent in the stance (D-255)
const STRAFE_COS := 0.6
const STOP_RATE := 1.8       # the clip's ticks a tick: its 54 ticks in 30
const STOP_SCALE := 0.6      # of its 0.76 m of travel
const DOOR_TICKS := 226       # the door sequence (game/view/door_scene.gd)
const DOOR_ENTER := 200       # ticks into it the room changes (black between door and room)
const WALK_BACK := 1.11       # m/s backing away: the backward walk clip's stride (D-159)
const WALK_BACK_HURT := 0.45  # m/s when injured: about that clip's stride (it drags a leg, so there is no clean figure)
## The dodge (D-159): CANCEL (circle / B) with a direction. She keeps facing
## the way she faces and springs back, left or right, whichever the direction
## is nearest to; there is no forward dodge. Its clip's own travel (the bake's
## fighter_root.json) moves her, DODGE_SCALE of it.
const DODGE := Buttons.EVADE   # R1 (D-351)
const DODGE_SCALE := 0.75     # of the clips' travel (1.7 m to a side, 2.0 m back at her size)
const DODGE_COOL := 12        # ticks after one before the next
## With the modern controls a direction turns her at once, so a CANCEL that
## comes a moment after the direction would find her already facing it (and
## there is no forward dodge). So for DODGE_WINDOW ticks after the held
## direction changes, the dodge is judged from the way she faced before it
## changed, and she is put back to face that way (D-161).
const DODGE_WINDOW := 14      # ticks (0.23 s)
const DODGE_AHEAD := 0.5      # cos: a direction this much ahead of her is the roll forward (D-363)
const ROLL_SCALE := 0.5       # of the roll clip's 5.4 m: 2.7 m in its 53 ticks, about her running pace
const DIRS := Buttons.UP | Buttons.DOWN | Buttons.LEFT | Buttons.RIGHT
const CHAIN_DELAY := 7       # follow-through after hit-stop, or after the last active tick on a miss
const DODGE_AFTER_HIT := 2   # defence remains available before the next attack
## The perfect dodge (D-233): a dodge begun in the last PERFECT_WINDOW ticks
## before an enemy's blow would land on her, with her in its reach and in front
## of it, slips the blow: nothing hits her for the rest of that dodge, and the
## view slows time for a moment. The first strike she begins within
## COUNTER_WINDOW ticks of it is a counter: its wind-up plays at double pace,
## and its blows take COUNTER_DAMAGE, stagger COUNTER_STUN times as long and
## hold COUNTER_STOP more ticks of hit-stop.
const PERFECT_WINDOW := 10
const COUNTER_WINDOW := 75
const COUNTER_DAMAGE := 2
const COUNTER_STUN := 1.5
const COUNTER_STOP := 4
## Focus (D-243): a perfect dodge slows the whole room for FOCUS_TICKS of her
## time; the view runs time at FOCUS_SCALE, and the enemies move at
## FOCUS_ENEMY of her pace on top of that. At 0.6 and 0.5 she is at 60 % and
## they are at 30 % of real time, for about 3.3 real seconds.
const FOCUS_TICKS := 120
const FOCUS_SCALE := 0.6
const FOCUS_ENEMY := 0.5
## Both perfect-evade follow-ups accept buffered input through landing
## and DROP_LATE ticks afterward. Keep drop_kick as the saved kick ID.
const DROP_LATE := 6
const DROP_STEP := 0.95
const ELBOW_STEP := 1.28
## start / active / rec in ticks, as the game plays them (D-127).
## `clip`: the same three as the clip was baked (make_anims.py), measured: the
## wind-up ends where the limb is all but out, the strike where it starts
## back. The game plays each part of the clip at the pace that fits its ticks
## (clip_pos), so wind-ups and recoveries are quick and the strike itself keeps
## the clip's pace.
## `free`: ticks into the recovery from which walking breaks it off.
## `hits`: the ticks at which each of a move's blows starts (default: `start`).
const ATTACKS := {
	"punch1": {"start": 5, "active": 4, "rec": 10, "free": 5, "clip": [6, 4, 10]},
	"punch2": {"start": 10, "active": 4, "rec": 13, "free": 6, "clip": [12, 4, 14]},   # wound up (D-026)
	"punch3": {"start": 14, "active": 4, "rec": 16, "free": 9, "clip": [17, 4, 16]},    # the right hook that ends the punches (D-139)
	"kick1": {"start": 13, "active": 5, "rec": 21, "free": 11, "clip": [17, 5, 27]},
	"kick2": {"start": 16, "active": 12, "rec": 23, "free": 14, "clip": [21, 12, 26], "hits": [16, 25]},   # a right kick, then a jumping left: two blows
	"kick3": {"start": 19, "active": 4, "rec": 25, "free": 16, "clip": [23, 4, 27]},    # a crouch, then a jumping left kick (D-028)
	"run_kick": {"start": 27, "active": 9, "rec": 34, "free": 22, "clip": [36, 9, 42], "rise": [9, 32]},  # right leg on the way up, then the heavy flip
	"hammer": {"start": 12, "active": 3, "rec": 28, "free": 24, "hold": 6, "clip": [20, 3, 22]},
	"sweep": {"start": 16, "active": 6, "rec": 22, "free": 15, "clip": [22, 6, 27]},   # a low spinning kick at an enemy on the floor (D-138)
	"drop_kick": {"start": 36, "active": 11, "rec": 31, "free": 18, "clip": [36, 11, 31], "hits": [36, 44]},
	"punch_elbow": {"start": 22, "active": 52, "hits": [22, 38, 42, 46, 49, 53, 59, 71], "rec": 5, "free": 4, "clip": [22, 52, 5]},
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
	"hammer": {"reach": 1.30, "width": 0.0, "push": 0.0, "stun": 0, "limb": 0.70, "heavy": true},
	"sweep": {"reach": 1.30, "width": 0.0, "push": 0.0, "stun": 0, "limb": 1.17, "heavy": false},   # reach: to the nearest part of the lying body
	"punch_elbow": {"reach": 0.74, "width": 0.45, "push": 0.12, "stun": 38, "limb": 0.45, "heavy": true},
	"drop_kick": {"reach": 1.08, "width": 0.6, "push": 1.6, "stun": 80, "limb": 0.78, "heavy": true, "damage": 2},   # (measured from where the leap has carried her)
}
## The step in (D-127): a strike aimed at an enemy its limb would fall short of
## carries her up to STEP_IN metres toward it during the wind-up, so the fist or
## foot meets the body (STEP_GAP from its centre) instead of the air before it.
const STEP_IN := 0.36
const STEP_GAP := 0.15
## The jumping kicks carry her forward while her feet are off the floor
## (D-052): [first tick, last tick, metres], eased in and out. The windows are
## measured from the clips (both feet above their standing height).
## (The windows are in the baked clip's ticks.)
const AIR_SLIDE := {"kick2": [19, 37, 0.35], "kick3": [15, 41, 0.5]}
## Hit-stop (D-056): ticks she and the zombie she hit both hold still when a
## strike lands, longer for heavier blows and longest for a knockdown (D-127).
const HIT_STOP := {"punch1": 8, "punch2": 9, "punch3": 11, "kick1": 10, "kick2": 8, "kick3": 12, "run_kick": 12, "sweep": 9, "hammer": 5, "drop_kick": 16, "punch_elbow": 9}
const HIT_STOP_KO := 14
# The first leg catches the torso without launching the victim out of the flip.
const RUN_RISE := {"reach": 1.0, "width": 0.48, "push": 0.06, "stun": 42, "heavy": false}
const RISE_STOP := 5
## A press that can't act yet is kept this many ticks (D-127): the same button
## at the end of its chain starts the chain again, and a press in the last
## ticks of a stagger strikes as soon as she can.
const BUFFER := 10
## Ground attacks: either button uses its low strike instead of its
## chain's first move when an enemy lies on the floor within SWEEP_RANGE of her
## (to the nearest part of its body, roughly ahead) and no standing enemy is
## where that first move would aim (its reach plus AIM_RANGE, within AIM_CONE).
const SWEEP_RANGE := float(STRIKE.sweep.reach)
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
const RUN_KICK_AFTER := 24    # ticks of running before SPECIAL is the running kick
const RUN_KICK_NEAR := 4.0    # m to a standing enemy at launch
const RUN_KICK_WALL := 2.5    # keep the shorter wall trigger (D-142)
const RUN_KICK_CONE := 0.7    # how squarely ahead that enemy must be (cos: about 45 degrees either side)
const MAX_HP := 100          # her life points (D-109)
const HURT_TICKS := 40       # ticks a blow staggers her: no moves, no steering
## No stun lock (D-348): at most HURT_CHAIN blows chain into one stagger, later
## ones land on nothing until she is free; and for HURT_GUARD ticks after a
## stagger or getting up no blow lands, her chance to dash away. Her own attack ends it.
const HURT_CHAIN := 3
const HURT_GUARD := 30
## Blocking (D-349): BLOCK held (L2), she stands her ground with her fists up;
## the stick turns her, a dodge breaks off. A blow from in front then takes
## BLOCK_CUT of its damage, never her last life point, and shoves her back
## BLOCK_PUSH. Each fills the block's bar: 1, more for a harder blow (2 for one
## that would floor her); full at BLOCK_BAR it breaks, and that blow staggers
## her. The bar drains BLOCK_REST ticks after the last blocked blow.
const BLOCK := Buttons.BLOCK
const BLOCK_CUT := 0.25
const BLOCK_PUSH := 0.18      # m
const BLOCK_STOP := 4         # hit-stop ticks of a blocked blow
const BLOCK_BAR := 4.0
const BLOCK_REST := 60
const BLOCK_DRAIN := 45       # ticks a point of the bar takes to drain
const BLOCK_ARC := 0.0        # cos: blows from up to 90 degrees either side of ahead are blocked
const BLOCK_TURN := 0.12      # rad a tick the stick turns her while she blocks
# A blow as hard as the running flip kick (share FLOOR_SHARE or more) floors her
# (D-331): her fall clip at FLOOR_FALL_SPEED, a beat lying, then the fall played
# back at FLOOR_RISE_SPEED to FLOOR_RISE_TO s into it. Nothing lands meanwhile.
const FLOOR_SHARE := 1.5
const FALL_CLIP := 2.217       # s: her fall clip
const FLOOR_FALL_SPEED := 1.3
const FLOOR_FALL := 102        # ticks: the clip at that pace
const FLOOR_LIE := 12
const FLOOR_RISE_SPEED := 2.0
const FLOOR_RISE_TO := 0.25
const FLOOR_RISE := 59         # ticks: (FALL_CLIP - FLOOR_RISE_TO) / FLOOR_RISE_SPEED s
const FLOOR_TICKS := FLOOR_FALL + FLOOR_LIE + FLOOR_RISE
## The kip up (D-362): a kick pressed while she falls or lies is kept, and from
## KIP_FROM ticks into the fall (her body on the floor) she springs up with the
## kip_up clip instead of lying and rising. At KIP_HIT her legs whip round: every
## enemy on its feet within KIP_RANGE, all round her, takes KIP_DAMAGE, staggers
## and is shoved back. From KIP_FREE a button or the stick ends it. Nothing
## lands on her meanwhile.
const KIP_FROM := 54
const KIP_TICKS := Zombie.KIP_TICKS         # the clip at make_anims.py's KIP_SPEED
const KIP_HIT := Zombie.KIP_HIT
const KIP_FREE := 54
const KIP_RANGE := Zombie.KIP_RANGE        # m
const KIP_DAMAGE := 1
const KIP_PUSH := 1.0         # m
const KIP_STUN := 50
const KIP_STOP := 6           # hit-stop ticks
var kip_t := 0                # ticks into it, 0 when not
var kip_n := 0                # kip ups so far (the view)
var kip_buf := false          # the kick was pressed in this fall
## Her stagger clip (react_high, 60 ticks) starts slowly; a blow should snap
## her back (D-127): its first HURT_CLIP[1] ticks play in HURT_CLIP[0] of hers,
## the rest to HURT_CLIP[2] in what is left.
const HURT_CLIP := [10, 22, 56]
const HURT_STOP := 8         # hit-stop ticks when a blow lands on her
const KNOCK := 0.3           # m a blow shoves her back at once, eased out, on top of the stagger's steps (D-127)
const SIGNAL_LOST_TICK := 210  # full blackout after the fall, before the relay
const DEAD_TICKS := 300      # default relay timing when Signal Lost has no music hold (D-288)
const ROOT_FILE := "res://assets/models/anims/fighter_root.json"
static var _root: Dictionary = {}
const CHAINS := {Buttons.ATTACK: ["punch1", "punch2", "punch3"], Buttons.SPECIAL: ["kick1", "kick2", "kick3"]}
## Punch to kick routes (D-036): the end of the punches into the kicks.
## Kick to punch (D-235): the second kick into the hook. A string switches
## between punches and kicks once at most, so routes never loop.
const LINKS := {"punch2": {Buttons.SPECIAL: "kick1"}, "punch3": {Buttons.SPECIAL: "kick1"},   # (after the second punch or the third, D-139)
	"kick2": {Buttons.ATTACK: "punch3"}}

var room: Dictionary
var room_id := ""
var killed := {}             # room id -> indices of its enemies killed for good: they don't come back (D-043)
var beaten: Array = []        # the training programs whose first wave she has cleared (D-347): some are offered only after another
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
var cut_wait := 0            # ticks a cut has been held back while fighting (D-224)
var combat_hold := COMBAT_HOLD      # defaults for cameras without their own (training can tune them)
var combat_margin := COMBAT_MARGIN
var max_attackers := MAX_ATTACKERS
var offscreen_attacks := OFFSCREEN_ATTACKS
var hold_mask := 0
var hold_angles: Array[float] = []   # last 30 samples, starting at the cut
var walk_x := 0.0            # the way she walked on tick walk_tick, a unit vector
var walk_z := 0.0
var walk_tick := -9
var move_speed := 0.0        # m/s she is moving at now (D-238)
var pace := 1.0              # that as a share of the pace she is heading for, for the view's clip speed
var strafe := 0              # sidestepping: -1 left, 1 right, 2 stepping back (D-255), 0 not (D-247)
var strafe_pos := 0.0        # where in the sidestep clip she is, in its ticks
var strafe_rate := 1.0       # its ticks a tick of hers
var stop_t := 0              # ticks into the run stop, 0 when not stopping (D-247)
var door_t := 0              # counts down through a door, from door_len
var door: Dictionary = {}
var door_len := DOOR_TICKS   # this door's sequence; a filmed one lasts as long as its video (D-300)
var events: Array = []
var action := ""             # the attack under way, or ""
var action_t := 0
var action_n := 0            # counts attacks begun, so the view restarts a repeated move
var queued := ""             # the next move, pressed during this one
const GUARD_FORWARD := 0.82  # diagonals count as sidesteps, straight ahead never does
const GUARD_ENTER := 2.5     # an opponent this near is the one she squares up to, in an exchange
const GUARD_SWITCH_RANGE := 3.3
const GUARD_LEAVE := 4.0     # a wider release radius prevents switching at the edge
const EVADE_RANGE := 4.0     # an evade is judged from an enemy on its feet this near, or one swinging at her from this near (D-366)
## Switching on purpose (D-236): the stick held within SWITCH_COS of another
## enemy in reach of the guard for SWITCH_TICKS makes it the one she faces.
const SWITCH_COS := 0.94     # about 20 degrees
const SWITCH_TICKS := 6
var switch_to := -1
var switch_t := 0
var guard_index := -1
## She squares up to an opponent only in an exchange (D-357): for ENGAGE_TICKS
## after she lands a blow, takes or blocks one, or dodges with one near. A run
## ends it. Outside it she moves freely, facing where she walks.
const ENGAGE_TICKS := 90
var engage_t := 0
var engage_ticks := ENGAGE_TICKS
## The enemy whose blow she last slipped or parried, and the tick (D-358): the
## counter goes for it, unless the stick was pushed anew since.
var slip_index := -1
var slip_tick := -1000
## The parry (D-360): BLOCK pressed no more than PARRY_WINDOW ticks before a
## blow lands. A new window opens PARRY_COOL ticks after the last at the soonest.
const PARRY_WINDOW := 10
const PARRY_COOL := 30
const PARRY_BUFFER := 6       # ticks a BLOCK press is kept until she is free to block
const PARRY_STUN := 70        # ticks the parried enemy staggers
const PARRY_PUSH := 0.5       # m it is shoved back
const PARRY_STOP := 8         # hit-stop ticks
var parry_window := PARRY_WINDOW
var parry_t := 0              # ticks of the window left
var parry_cool := 0
var parry_n := 0              # parries so far (the view)
var block_press := -1000      # the tick BLOCK was last pressed
var opening_kick := false
var melee_target := -1       # enemy spawn index, retained within a string
const EVADE_BUFFER := 7      # action ticks, paused during hit-stop
var evade_t := 0
var evade_dirs := 0
var evade_cam := 0
var prev_mask := 0
var dodge := ""               # the dodge under way: "dodge_back", "dodge_left", "dodge_right"
var dodge_t := 0              # ticks into it
var dodge_n := 0              # dodges begun, so the view restarts the clip
var dodge_cool := 0
var perfect := false          # the dodge under way slipped a blow (D-233)
var perfect_n := 0            # perfect dodges, for the view
var counter_t := 0            # ticks left in which a strike begun is a counter
var focus_t := 0              # ticks of focus left (D-243)
var drop_t := 0               # ticks left in which a kick is the drop kick (D-246)
var focus_acc := 0.0          # enemy ticks owed while in focus
var counter := false          # the move under way is a counter
var switched := false         # this string has gone from punches to kicks or back (D-235)
var dodge_buf_t := 0          # a dodge pressed while it could not start is kept this many ticks (D-235)
var dodge_buf_dirs := 0
var dir_tick := -1000         # the tick the held direction last changed
var dir_fx := 0.0             # the way she faced then
var dir_fz := 1.0
var dodge_x := 0.0            # the way it carries her
var dodge_z := 0.0
var back := false            # backing away from the opponent she faces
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
var think_n := 0              # X pressed with nothing to use, in a row (D-269)
var think_gap := 0            # ticks left for the next such press to count
var think_t := 0              # ticks into the thinking clip, 0 when not thinking
var relaxed := false          # standing long enough, with room, for the swaying idle
var freeze := 0               # hit-stop ticks left: her move holds (presses still queue)
var hp := MAX_HP              # life points (D-109)
var hurt := 0                 # ticks of stagger left after a blow
var clone_hit := 0            # current stagger from a clone basic: 1 opener, 2 finisher, otherwise 0
var hurt_chain := 0           # blows in a row that have staggered her, the stagger not yet over (D-348)
var guard_t := 0              # ticks left in which no blow lands on her (D-348)
var blocking := false         # BLOCK held, and she is free to (D-349)
var block_bar := 0.0          # how full the block is: it breaks at BLOCK_BAR
var block_rest := 0           # ticks before the bar drains
var block_n := 0              # blocked blows so far (the view's jolt)
var floored := 0              # ticks into being floored by a heavy blow (D-331), 0 when not
var hurt_n := 0               # blows taken, so the view restarts the reaction
var dead_t := 0               # ticks since her life ran out, 0 while she lives
var signal_lost_until := 0    # cue deadline on the clock that also advances through cinematics
var dead_said := false        # the events "she dies" have happened
var god := false              # dev (--gr-god, F4): blows take no life
var enemies_frozen := false  # debug F2, independent of combat hit-stop
var infinite_enemy_life := false:
	set(enabled):
		infinite_enemy_life = enabled
		_update_enemy_protection()
var infinite_ammo := false    # dev (F6): the gun in hand stays full (D-302)
# Her armor (D-121): the game starts without it. Without it she can walk, run,
# read, type codes and use the terminal, but not strike, and not leave the room.
var costume := ""  # compatible part set, empty restores the default armor
var armored := true           # (RoomMain starts a new game with it off)
# Rooms as data (D-152). What happens in a room is a list of events, set in the
# editor: WHEN a trigger, IF conditions, DO actions. A room's own are in its
# room.json ("events"); those of the Library hold in every room. See _trigger,
# _ok and _do for every trigger, condition and action.
var vars := {}                # named variables set by events: name -> whole number (a flag is 1)
var fired := {}               # the once-only events that have happened: "<room>#<n>", "*#<n>" for the Library's
var door_locks := {}          # "<room>/<door>" -> locked, where an event locked or unlocked it
var mesh_states := {}         # "<room>/<mesh>" -> the state an event put it in
var enemy_on := {}            # "<room>/<n>" -> whether an event switched that enemy spawn on or off
var awakened := {}            # surviving ambushers that have already got up
var emitter_on := {}          # "<room>/<id>" -> whether an event switched that particle emitter on or off (D-202)
var dead_exits := {}          # "<room>/<n>" -> times she has left the room since that enemy died (respawn)
var areas_in: Array = []      # the ids of the areas she stands in
var queue: Array = []         # actions still to happen, in order: [action, what the event was about, its event's number]
var later: Array = []         # the rest of events that wait (the action "wait"): [ticks left, their queue entries]
var ev_n := 0                 # events set off so far: each one's actions carry its number
var _doing := 0               # the number of the event whose action is being done
var timers := {}              # timer id -> ticks left
var panel := ""               # the puzzle panel that is up (a keypad), "" for none
var third := ""
var suit_index := 0
var alternate := ""           # optional second body for an armor offer
var offer := ""               # the item kind an event offers her in the pickup window, "" for none
var loot_source: Zombie
var ask := ""                 # a YES / NO question an event asks her (D-201), "" for none
var ask_no := ""              # the variable a NO sets to 1 ("" for none)
## The neural training (D-257): the menu of the Library's combat programs, and
## the program running. A program moves her into its room with only what it
## gives; dying there brings the menu back, and quitting brings her back where
## she sat down, as she was.
var programs := false         # the programs menu is up
var prog_choices := {}
var prog_at := 0              # its cursor: the programs in order, then "Quit simulation"
var prog_t := 0               # ticks it has been up, up to PICK_WAIT
var program := ""             # the program running, "" for none
var prog_back := {}           # her real self while it runs: {room, at: [x, z, fx, fz], and PROG_KEPT}
var prog_left := ""           # a program's room she has just quit: its state is wiped as she leaves it
var wave_t := 0               # ticks left of the countdown to a program's next wave, 0 while it fights (D-260)
var wave_n := 1               # the wave under way
var wave_menu := false        # the programs window shows Reload / Exit simulation, between waves (D-261)
var wave_pause := 0           # ticks since the wave was beaten, before that window opens
var forced_cam := ""          # a camera an event holds the picture on, "" for none
var control := true           # false: an event has taken the pad away
var backdrops := {}           # room id -> the painting set an event switched it to
var music := ""               # a music track an event put on, "" for the usual
const FADE_OUT_TICKS := 24
var fade_out_t := 0
var warp_t := 0               # counts down through an event's move to another room
var warp: Array = []          # [room, spawn] it goes to
var hp_was := MAX_HP          # her life last tick, for the trigger "life falls below"
var danger_hits := 0          # blows taken while in DANGER (D-244): the second one can kill her
# The relay (D-288): dying doesn't end the game. Her old body stays where it
# fell, with what it carried that a new body doesn't bring (healing items and
# spare magazines, lying beside it). Death and Continue share the last
# synced destination. Only Continue restores the saved inventory.
var relay_room := ""          # last healing chair, initially the starting pod
var relay_spawn := ""         # ...and its spawn
var relays := 0               # bodies lost so far
var corpses := {}             # room id -> her old bodies there: [{x, z, fx, fz, armored, n}]
var _pumping := false
var _stopped := false
var _matched := 0             # how many events the last trigger set off
var meshes: Array = []        # this room's 3D meshes: room.json entries plus "index" and "kind" (their type)
var _watch_spawns := false
var _usable := {}             # "<what>/<id>" of the things an event answers to: X works on them
var _hittable := {}           # the same for blows and shots
var _base_obstacles: Array = []
# A cinematic (D-125, D-152), the action "cinematic": a picture or a video of the
# Library over the room, which waits behind it. A scrolling picture pans for its
# seconds and then waits for the interact button; pressed during the pan, the
# button jumps to the end. A still or a video closes by itself after its
# seconds unless it loops, and the button closes it if it may be skipped.
const WARP_TICKS := 40        # an event's move to another room: to black, the room changes at half, and back
const PROG_DEAD_TICKS := 120  # ticks from her fall in a program to the programs menu (D-257)
const WAVE_TICKS := 180       # Reload simulation chosen: the countdown to the next wave (D-260, D-261)
const WAVE_ASK_TICKS := 60    # a wave beaten: a beat before Reload / Exit simulation is asked (D-261)
const PROG_KEPT := ["belt", "gear", "quick", "equipped", "hp", "ammo", "mags", "tube", "slugs", "danger_hits"]   # what a program sets aside and gives back
var cinematic := ""           # the cinematic on show (a Library id), or ""
var cine_t := 0               # ticks it has been up
var cine_line := false        # its opening line is up over the dimmed room: X starts it (D-327)
var items: Array = []         # this room's items still lying about: room.json entries plus "index"
var taken := {}               # room id -> indices of its items picked up (they don't come back)
var mesh_at := {}             # "room/index" -> {p, q}: where a dynamic mesh was left and how it lies (D-268, D-341)
var shove := Vector2.ZERO     # m still to be shoved by a loose thing that met her (D-341)
var _fixed_solids: Array = [] # the props' and fixed meshes' outlines: what a loose thing can't enter
var _fixed_boxes: Array = []  # ...and the box round each
var _enemy_was := {}          # enemy index -> where it stood last tick: how fast it runs into loose things
var _enemy_lay := {}          # enemy index -> whether it lay last tick
# What she carries (D-086): the belt holds BELT_UNITS units of stacks
# {kind, count}, each stack 1 or 2 units by its kind; the gear slots hold one
# item kind each, "" when empty.
const GRID_COLS := 5
const BELT_UNITS := GRID_COLS * 2
## The handgun (D-141). Holding AIM (L1) with it equipped raises it: she turns
## to the nearest standing enemy she has a clear line to, ATTACK fires, SPECIAL
## reloads from her spare rounds. Shots are hitscan: the first standing enemy
## on the line is hit at once.
const AIM := Buttons.AIM   # L2 (D-351)
const AIM_READY := 10         # ticks the gun takes to come up before it can fire
const AIM_TURN := 0.3         # how much of the way to her target she turns each tick
const SHOT_TICKS := 16        # ticks from one shot to the next
const POINT_BLANK := 1.8     # metres between the shooter and the struck enemy
const SHOT_PUSH := 0.12       # m a shot shoves it back
const SHOT_STUN := 30         # ticks it staggers
const THINK_PRESSES := 3      # X this many times with nothing to use: she stops to think (D-269)
const THINK_GAP := 40         # ticks allowed between those presses
const THINK_TICKS := 254      # the thinking clip's length (make_anims.py "think", 128 frames at 30 fps)
# Dynamic meshes (D-268, D-341): flagged in the editor, with a weight in kg, a
# shape and a material. Each has a rigid body (dyn_body.gd): she pushes them by
# walking into them, and blows, bullets and bodies knock them about.
const MESH_WEIGHT := 20.0     # kg, when none is set
const MESH_FOOT := 0.4        # m square: the footprint of a dynamic mesh whose type blocks no floor
const PUSH_REF := 4.0         # kg at which walking push speed halves
const WALK_PUSH := 0.32       # fraction of inward motion transferred while walking
const RAM_REF := 14.0         # kg at which a running impact loses half its speed
const HIT_REF := 15.0         # kg: a blow sends this much off at half the speed it would something weightless
const MESH_HIT := {"light": 1.9, "kick": 3.9, "heavy": 5.3}   # m/s a blow gives something weightless
const BLOW_Y := {"light": 1.15, "kick": 0.7, "heavy": 1.0}    # m over the floor a blow lands, kept within the thing's height
const BLOW_LIFT := {"light": 0.05, "kick": 0.12, "heavy": 0.2}  # how much of a blow goes upward
const RISING_LIFT := 0.4      # ...and of a rising blow
const MESH_STOP := 3          # ticks of hit-stop when a blow lands on a mesh only
const RAM_PACE := 2.0         # m/s: into a thing faster than this (a run, a dodge) she rams it...
const RAM_TRANSFER := 0.85    # fraction of running speed transferred before mass resistance
const RAM_Y := 0.9            # m: where her body or an enemy's meets a thing
const BODY_KG := 70.0         # an enemy's weight against a loose thing
const PUSH_J := 1.5           # kg·m/s per tick from a walking enemy (90 N)
const FALL_SHOVE := 1.4       # m/s a body falling onto a thing knocks it away at
const SHOT_MAX_SPEED := 1.8   # m/s per bullet, even for very light clutter
const SHOT_KICK := 6.0        # kg·m/s a bullet gives a thing
const BUMP_P := 20.0          # kg·m/s: a thing that meets a standing body this hard staggers an enemy, shoves her
const BUMP_V := 0.8           # m/s: ...when it comes at least this fast
const BUMP_STUN := 24         # ticks an enemy reels from it
const BUMP_PUSH := 0.25       # m it is pushed back
const KNOCK_V := 1.2          # m/s: a thing that meets the floor, a wall or another this fast is heard
const KNOCK_GAP := 8          # ticks between one thing's knocks
const GUN_SIDE := 0.16        # m: the muzzle is this far to her side of her middle (measured from the aiming pose, D-265)...
const BULLET_IN := 0.18       # m: a bullet goes in this far from a standing body's middle (D-303)...
const BULLET_IN_LOW := 0.1    # ...and this far short of the middle of one on the floor
const BULLET_Y := 1.05        # m: chest high on the cyber zombie, in proportion on the others
const SHOT_SLACK := 0.12      # ...and a bullet's line takes a body this much wider than its footprint, so one that looks on it lands
const LYING_AIM_Y := 0.25     # m: the height of a body on the floor, where her aim goes when it is locked on one (D-265)
const RELOAD_SEAT := 49       # ticks into it her hand is back at the gun: the magazine goes in, with its sound (D-168)
const RELOAD_TICKS := 60      # ticks a reload takes: the director's reload sound is a second long (D-166)
const GUN_WALK := 1.25        # m/s walking forward while aiming: the gun walk clip's stride
const GUN_BACK := 0.96        # m/s backing away: its clip's stride
const GUN_STRAFE := STRAFE_SPEED   # m/s stepping sideways, locked on a target (D-364)
var aim_pos := 0.0            # where in the sidestep clip she is, stepping sideways with the gun up
var aim_rate := 1.0           # its ticks a tick of hers (for the view)
var belt: Array = []
var gear := {"handgun": "", "melee": "", "shotgun": ""}
## The terminal screen (D-089): START opens it on the inventory; LB / RB
## switch MAP, NOTES, INVENTORY, SETTINGS. The cursor runs over GEAR_SLOTS then the belt's
## cells (belt_cells()). The room waits while it is up.
# Keep saved gear keys stable. Grid cards and the equipped row use the same cursor IDs.
const GEAR_SLOTS := ["handgun", "shotgun", "melee"]
const TABS := ["map", "notes", "inventory", "settings"]
var menu := false
var menu_tab := 2
var menu_at := 0              # the inventory cursor: 0-2 the gear slots, 3+ the belt's cells
var note_at := 0              # the notes tab's cursor
var drop_confirm := false
var examine := false          # examining the item under the cursor
var equipped := ""            # the gear slot of the weapon in hand, "" for none
## The D-pad's shortcuts (D-346): an item kind on each of up, left and right,
## set in the inventory with the D-pad; down is kept for later. A shortcut stays
## set when the item runs out, and works again when she carries one.
const QUICK_AUTO := ["ranged", "melee", "single_use"]   # item types put on a free shortcut when found (D-353)
const QUICK_DIRS := {Buttons.QUICK_U: "up", Buttons.QUICK_L: "left", Buttons.QUICK_R: "right"}
const EMPTY_QUICK := {"up": "", "left": "", "right": ""}
var quick := EMPTY_QUICK.duplicate()
var notes: Array = []         # what she has read: {title (an item or mesh kind), room, text}, in reading order
var pickup := -1              # index into `items` while the pickup window is open, else -1
var pick_yes := true          # the window's choice: YES (true) or NO
var pick_t := 0               # ticks the window has been open, up to PICK_WAIT
const PICK_WAIT := 60         # ticks before it takes an answer (D-173): a button already going down does not settle it unread
static var pick_wait := PICK_WAIT   # (the tests set 0: they answer at once)
var visits := {}              # room id -> times entered
var wanderers := {}           # room id -> surviving visitor's kind and preferred post
const RETURN_CHANCE := 20     # one percentage roll per cleared-room visit
const RETURN_CLEARANCE := 3.0
var dev_open := {}            # dev (F5, D-309): rooms whose doors open whatever their locks and events say
# Locks, the keypad, reading and messages (D-085). Each window pauses the room.
var pin := ""                 # the digits typed so far on a keypad panel
var pad_at := 4               # the keypad's highlighted key (PAD_KEYS index)
var reading := false          # the reading view is up
const DIALOG_GUARD_TICKS := 6   # 0.1 s at 60 Hz
var dialog_ready_tick := 0
var message := ""             # translation key of the message shown, "" when none
var message_arg := ""         # its %s
var aiming := false           # the gun is up (D-141)
var aim_t := 0                # ticks it has been up
var aim_move := 0             # walking while aiming: 1 forward, -1 back, 2 to her right, -2 to her left (D-364), 0 standing
var aim_at := -1              # the index of the enemy her aim is locked on, -1 for none (D-172)
var shot_cool := 0            # ticks until the next shot may go
var shot_n := 0               # shots fired, so the view kicks the gun each time
var reload_t := 0             # ticks of a reload left
var slug_queue := 0           # further presses during the current insertion
const SLUG_TICKS := 48
const PUMP_TICK := 14   # the two clicks land at the back and front of the stroke
const LOAD_SLUG := 36
const SLUG_SEAT := 28
var tube := 0
var slugs := 0
var ammo := 0                 # rounds in the gun
## Her spare magazines (D-172): the rounds in each, none of them empty.
var mags: Array = []
## The spare rounds she carries, all magazines together. Set (dev flags, tests),
## it is split into full magazines and one part-full.
var spare: int:
	get:
		var n := 0
		for r in mags:
			n += int(r)
		return n
	set(v):
		var full := maxi(ItemKinds.rounds(ItemKinds.ammo_kind()), 1)
		mags.clear()
		while v > 0:
			mags.append(mini(v, full))
			v -= full
## Magazines she let fall with rounds still in them (D-172): room id -> the
## items they are now ([{kind, pos, yaw, rounds, index}]), lying there until
## she picks them up. `drop_n` numbers them.
var dropped := {}
var drop_n := 0
const DROP_INDEX := 100000    # a dropped item's index starts here, clear of the room's own
const DROP_AHEAD := 0.4       # m in front of her it lands: under the gun
var entry := {}               # how things stood when she last came into this room, for the dev reload (D-137)


# Training overrides belong to this simulation only. The view and root motion
# use the same timeline. No file reads or live changes during a tick.
var attacks: Dictionary = ATTACKS
var hit_stops: Dictionary = HIT_STOP
var walk_speed := WALK
var run_speed := RUN
var turn_rate := TURN
var kick_runup := RUN_KICK_AFTER
var kick_range := RUN_KICK_NEAR
var chain_delay := CHAIN_DELAY
var step_limit := STEP_IN
var dodge_scale := DODGE_SCALE
var dodge_cooldown := DODGE_COOL
var perfect_window := PERFECT_WINDOW
var focus_ticks := FOCUS_TICKS
var focus_scale := FOCUS_SCALE
var focus_enemy := FOCUS_ENEMY
var counter_window := COUNTER_WINDOW
var training_count := -1
var training_ninjas := false   # the Combat panel: the training room's enemies come as termininjas (D-274)


## How long going through door `d` takes (D-300): the usual sequence, or for a filmed
## door the fade out, its whole video (look.length, seconds) and the black tail.
static func door_ticks(d: Dictionary) -> int:
	var look: Dictionary = d.get("look", {})
	if str(look.get("type", "")) != "video" or float(look.get("length", 0.0)) <= 0.0:
		return DOOR_TICKS
	return VIDEO_IN + ceili(float(look.length) * 60.0) + (DOOR_TICKS - DOOR_ENTER)

const VIDEO_IN := 18   # a filmed door starts once the room has faded out

func _setting(data: Dictionary, key: String, fallback: float, lo: float, hi: float) -> float:
	var v = data.get(key)
	if typeof(v) in [TYPE_FLOAT, TYPE_INT] and is_finite(v) and v >= lo and v <= hi:
		return float(v)
	return fallback


func _configure_training(data: Dictionary) -> void:
	training_count = int(_setting(data, "enemies", 1, 0, 3))
	training_ninjas = _setting(data, "ninjas", 0, 0, 1) > 0.5
	walk_speed = _setting(data, "walk", WALK, 0.5, 3)
	run_speed = _setting(data, "run", RUN, 2, 7)
	turn_rate = _setting(data, "turn", TURN, 0.05, 0.49)
	kick_runup = int(_setting(data, "runup", RUN_KICK_AFTER, 1, 60))
	kick_range = _setting(data, "kick_range", RUN_KICK_NEAR, 2, 5)
	chain_delay = int(_setting(data, "follow", CHAIN_DELAY, 1, 15))
	step_limit = _setting(data, "step", STEP_IN, 0, 0.8)
	dodge_scale = _setting(data, "dodge", DODGE_SCALE, 0.25, 1.5)
	dodge_cooldown = int(_setting(data, "cooldown", DODGE_COOL, 0, 45))
	perfect_window = int(_setting(data, "perfect", PERFECT_WINDOW, 0, 30))
	focus_ticks = int(_setting(data, "focus", FOCUS_TICKS, 0, 600))
	focus_scale = _setting(data, "focus_scale", FOCUS_SCALE, 0.1, 1.0)
	focus_enemy = _setting(data, "focus_enemy", FOCUS_ENEMY, 0.1, 1.0)
	counter_window = int(_setting(data, "counter", COUNTER_WINDOW, 0, 180))
	engage_ticks = int(_setting(data, "engage", ENGAGE_TICKS, 0, 300))
	parry_window = int(_setting(data, "parry", PARRY_WINDOW, 0, 30))
	combat_hold = int(_setting(data, "cam_hold", COMBAT_HOLD, 0, 120))
	combat_margin = _setting(data, "cam_margin", COMBAT_MARGIN, 0, 3)
	max_attackers = int(_setting(data, "attackers", MAX_ATTACKERS, 1, 3))
	offscreen_attacks = _setting(data, "offscreen", 1 if OFFSCREEN_ATTACKS else 0, 0, 1) == 1
	attacks = ATTACKS.duplicate(true)
	hit_stops = HIT_STOP.duplicate()
	for move in attacks:
		var a: Dictionary = attacks[move]
		var prefix: String = move + "_"
		var old_rec: int = a.rec
		a.start = int(_setting(data, prefix + "start", a.start, 1, 40))
		var flurry: bool = move == "punch_elbow"
		a.active = int(_setting(data, prefix + "active", a.active, 32 if flurry else 2, 96 if flurry else 24))
		a.rec = int(_setting(data, prefix + "rec", a.rec, 2, 60))
		a.free = maxi(1, roundi(float(a.free) * a.rec / old_rec))
		if a.has("hits"):
			# Retiming in the editor preserves each contact's phase in the clip.
			var source: Dictionary = ATTACKS[move]
			for i in source.hits.size():
				var offset := roundi(float(a.active) * (source.hits[i] - source.start) / source.active)
				a.hits[i] = a.start + mini(offset, a.active - 1)
		hit_stops[move] = int(_setting(data, prefix + "stop", HIT_STOP[move], 0, 20))


func _init(start_room: String = "lz_hall", spawn: String = "start", training: Variant = null) -> void:
	if training is Dictionary:
		_configure_training(training)
	relay_room = start_room
	relay_spawn = spawn
	enter(start_room, spawn)


func _place_at_spawn(spawn: String) -> void:
	var s: Array = room.spawns[spawn]
	x = s[0]
	z = s[1]
	# Yaw (degrees, 0 = toward +z) as a vector, without trig: the four room axes and between.
	var yaw := int(s[2]) % 360
	var dirs := {0: [0.0, 1.0], 90: [1.0, 0.0], 180: [0.0, -1.0], 270: [-1.0, 0.0]}
	var f: Array = dirs.get((yaw + 360) % 360, [0.0, 1.0])
	fx = f[0]
	fz = f[1]


## Puts the player in `id` at spawn point `spawn`.
## `at` [x, z, fx, fz] puts her there instead (back from a program, D-257).
func enter(id: String, spawn: String, at: Array = []) -> void:
	_lower_gun()
	if room_id != "":
		_leave()
	if prog_left != "":   # the program's room is left as if she had never been there
		_wipe_room(prog_left)
		prog_left = ""
	room = RoomData.load_room(id).duplicate()
	var prog := Library.program(program) if program != "" else {}
	if not prog.is_empty() and str(prog.get("room", "")) == id:   # a program's own enemies and items, from scratch (D-257)
		_wipe_room(id)
		room.enemies = prog.get("enemies", []).duplicate(true)
		var opponent := program_enemy(program)
		if opponent != "" and opponent != room.enemies[0].kind:
			room.enemies[0].kind = opponent
			room.enemies[0].erase("body")
		room.items = prog.get("items", []).duplicate(true)
	elif training_count >= 0:
		room.enemies = room.get("enemies", []).slice(0, training_count)
		if training_ninjas:
			var ninjas := []
			for spec in room.enemies:
				var c: Dictionary = spec.duplicate()
				c.kind = "termininja"
				ninjas.append(c)
			room.enemies = ninjas
	room_id = id
	if at.size() == 4:
		x = at[0]
		z = at[1]
		fx = at[2]
		fz = at[3]
	else:
		_place_at_spawn(spawn)
	moving = false
	action = ""
	queued = ""
	evade_t = 0
	melee_target = -1
	guard_index = -1
	engage_t = 0
	slip_index = -1
	parry_t = 0
	opening_kick = false
	pickup = -1
	offer = ""
	loot_source = null
	alternate = ""
	third = ""
	suit_index = 0
	ask = ""
	ask_no = ""
	panel = ""
	pin = ""
	reading = false
	message = ""
	message_arg = ""
	forced_cam = ""
	areas_in = []
	items.clear()
	var its: Array = room.get("items", [])
	for i in its.size():
		if not taken.get(id, []).has(i):
			var it: Dictionary = its[i].duplicate()
			it["index"] = i
			items.append(it)
	for d in dropped.get(id, []):
		items.append(d.duplicate())
	meshes.clear()
	_enemy_was.clear()
	_enemy_lay.clear()
	shove = Vector2.ZERO
	var ms: Array = room.get("meshes", [])
	for i in ms.size():
		var m: Dictionary = ms[i].duplicate()
		m["index"] = i
		m["kind"] = str(m.get("type", ""))
		if m.get("dynamic", false):   # its body: as placed, or as it was left, pushed or kicked about earlier (D-268, D-341)
			m["body"] = _make_body(m, mesh_at.get("%s/%d" % [id, i], null))
		meshes.append(m)
	_base_obstacles = room.obstacles
	_refresh_blocks()
	_index_events()
	enemies.clear()
	var specs: Array = room.get("enemies", [])
	for i in specs.size():
		if _enemy_due(id, i, specs[i]):
			_add_enemy(i, specs[i])
	_restore_fallen()
	_return_encounter(specs)
	visits[id] = int(visits.get(id, 0)) + 1
	sight_walls = [room.floor]
	for pr in room.get("props", []):
		if float(pr.pos[1]) < 0.01 and float(pr.size[1]) >= Zombie.SIGHT_H:
			var hx: float = pr.size[0] / 2.0
			var hz: float = pr.size[2] / 2.0
			# Same Y rotation as build_room.py's floor footprints (D-453).
			var angle := deg_to_rad(float(pr.get("rot", 0)))
			var c := cos(angle)
			var sn := sin(angle)
			var wall := []
			for corner in [Vector2(-hx, -hz), Vector2(hx, -hz), Vector2(hx, hz), Vector2(-hx, hz)]:
				wall.append([pr.pos[0] + corner.x * c + corner.y * sn,
					pr.pos[2] - corner.x * sn + corner.y * c])
			sight_walls.append(wall)
	cam = _camera_at(-1)
	prev_cam = -1
	cut_cool = 0
	cut_wait = 0
	hold_cam = -1
	hold_mask = 0
	hold_angles.clear()
	walk_tick = -9
	events.append({"type": "room", "id": id})
	mark_entry(spawn)
	_trigger({"on": "enter_room", "room": id}, {})
	_reveal_spawns(-1)


## Bodies from earlier visits are scenery, never combatants. Newly killed
## enemies retain their existing view and event identity until room exit.
var fallen: Array = []
var fallen_rooms := {}
var _remains: Array = []
static var _fall_poses := {}


func _land_enemy(e, saved := {}) -> void:
	if not e.remains.is_empty() or e.look == "hologram":
		return
	if _fall_poses.is_empty():
		_fall_poses = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/anims/fallen.json"))
	var key: String = e.body if e.body in Zombie.STAFF_BODIES else e.base
	var rag := PropRagdoll.new()
	# Keep defeated enemies closer to the landing pose during an impact.
	rag.joint_range = 0.45
	rag.momentum = 0.78
	for xyz in _fall_poses[key + "/" + e.fell]:
		rag.rest.append(Vector3(xyz[0], xyz[1], xyz[2]))
	# Keep the predicted gameplay centre while preserving the clip's root.
	var local: Vector2 = e.kick_body if e.fell == "kick_fall" else e.death_body
	var offset := Vector3(local.x, 0.14, local.y)
	var centre: Vector3 = Vector3(e.x + e.settle.x, 0, e.z + e.settle.y) + Basis(Vector3.UP, atan2(e.fx,e.fz)) * offset
	centre.y = 0
	var metal: bool = e.base == "ninja"
	var b := DynBody.new("box", Vector3(0.48,0.28,1.42), 112.0 if metal else 76.0, "metal" if metal else "", centre, rad_to_deg(atan2(e.fx,e.fz)))
	b.bounce = 0.025
	b.origin = -offset
	b.rag = rag
	var m := {"body":b, "fallen":true, "kind":"", "id":e.id, "impact_sound":"" if metal else "flesh"}
	if saved.has("p"):
		b.put(saved.p, saved.q)
	rag.points = mesh_transform(m) * rag.rest
	if saved.get("joints", []).size() == rag.rest.size():
		for i in rag.rest.size():
			var xyz: Array = saved.joints[i]
			rag.points[i] = Vector3(xyz[0], xyz[1], xyz[2])
		rag.changed = true
	elif saved.is_empty():
		# Let the limbs settle against nearby scenery after the fall.
		rag.ticks = 60
	rag.previous = rag.points.duplicate()
	e.remains = m
	_remains.append(m)


func _fallen_snapshot() -> Array:
	var result := []
	for e in fallen + enemies:
		if not e.dead or e.look == "hologram":
			continue
		var data := {"kind":e.kind, "body":e.body, "id":e.id, "index":e.index, "fell":e.fell,
			"pos":[e.x + e.settle.x,e.z + e.settle.y], "face":[e.fx,e.fz]}
		if e.loot != "":
			data["loot"] = e.loot
		if not e.remains.is_empty():
			var b = e.remains.body
			data["p"] = [b.p.x,b.p.y,b.p.z]
			data["q"] = b.turn()
			data["joints"] = b.rag.save()
		result.append(data)
	return result


func _restore_fallen() -> void:
	fallen.clear()
	_remains.clear()
	for data in fallen_rooms.get(room_id, []):
		var e := Zombie.new(data)
		e.dead = true
		e.dead_said = true
		e.loot = data.get("loot", "")
		e.index = int(data.index)
		e.fx = data.face[0]
		e.fz = data.face[1]
		e.fell = data.fell
		_land_enemy(e, data)
		fallen.append(e)


func _remember_fallen() -> void:
	if program != "" or training_count >= 0:
		return
	var bodies := _fallen_snapshot()
	if not bodies.is_empty():
		fallen_rooms[room_id] = bodies


## Leaving a room: who is dead for good is remembered (D-043), each of its
## dead counts one more time she has left (for those that come back, D-152),
## and the room's "she leaves" events happen.
func _leave() -> void:
	_remember_fallen()
	for e in enemies:
		if wanderers.has(room_id) and e.index == room.get("enemies", []).size():
			if e.dead:
				wanderers.erase(room_id)
			continue   # never write a visitor into the authored kill list
		if e.index >= 0 and e.index < room.get("enemies", []).size() and room.enemies[e.index].get("down", false):
			var key := "%s/%d" % [room_id, e.index]
			if e.dead:
				awakened.erase(key)
			elif not e.asleep:
				awakened[key] = true
		if e.dead:
			if not killed.has(room_id):
				killed[room_id] = []
			if not killed[room_id].has(e.index):
				killed[room_id].append(e.index)
	for i in killed.get(room_id, []):
		var k := "%s/%d" % [room_id, i]
		dead_exits[k] = int(dead_exits.get(k, 0)) + 1
	_trigger({"on": "leave_room", "room": room_id}, {})


## One ordinary local enemy can wander into a cleared room. Keep its slot
## separate so original deaths, named triggers and scheduled returns survive.
func _return_encounter(specs: Array) -> void:
	if not enemies.is_empty() or specs.is_empty() or not visits.has(room_id):
		return
	if program != "" or training_count >= 0 or room.get("doors", []).is_empty() or room.spawns.has("relay"):
		return
	var dead: Array = killed.get(room_id, [])
	for i in specs.size():
		if not dead.has(i) or int(specs[i].get("respawn", 0)) > 0:
			return
	# A visit's roll is deterministic for the same playthrough and inputs.
	var roll := hash([room_id, visits[room_id], tick, "return"])
	var visitor: Dictionary = wanderers.get(room_id, {})
	if visitor.is_empty() and posmod(roll, 100) >= int(room.get("return_chance", RETURN_CHANCE)):
		return
	var posts: Array = []
	for spec in specs:
		var kind := str(spec.get("kind", "zombie"))
		if room.has("return_kind") and kind != room.return_kind:
			continue
		if spec.get("off", false) or Library.enemy(kind).get("base", "zombie") != "zombie":
			continue
		# A prone authored enemy can start closer to a bed than a standing
		# visitor. Allow a small correction on the same side of the obstacle.
		var clearance := Zombie.RADIUS + Zombie.PILL_FRONT
		var origin := Vector2(spec.pos[0], spec.pos[1])
		var safe := Geom.push_pill(room.floor, room.obstacles, origin.x, origin.y, 0, 0, 0, 0, clearance + .01)
		var p := Vector2(safe[0], safe[1])
		if p.distance_to(origin) > .3 or p.distance_to(Vector2(x, z)) < RETURN_CLEARANCE:
			continue
		if Geom.inside_by(room.floor, p.x, p.y) < clearance:
			continue
		if room.obstacles.any(func(o): return Geom.outside_by(o, p.x, p.y) < clearance):
			continue
		if room.doors.any(func(d): return Geom.outside_by(d.zone, p.x, p.y) < clearance):
			continue
		posts.append({"kind": kind, "pos": [p.x, p.y], "yaw": spec.get("yaw", 0), "body": spec.get("body", "")})
	if posts.is_empty():
		return
	var post: Dictionary = posts[posmod(hash([roll, "post"]), posts.size())].duplicate()
	if not visitor.is_empty():
		post.kind = visitor.kind
		for candidate in posts:
			if candidate.pos == visitor.pos:
				post = candidate.duplicate()
				post.kind = visitor.kind
				break
		post.body = visitor.get("body", post.body)
	wanderers[room_id] = post
	_add_enemy(specs.size(), post)


## Whether a room's enemy spawn has its enemy now. One killed for good stays
## away (D-043) unless its spawn says it comes back after she has left the room
## `respawn` times; a spawn that starts off waits for an event to switch it on.
func _enemy_due(id: String, i: int, spec: Dictionary) -> bool:
	var k := "%s/%d" % [id, i]
	if killed.get(id, []).has(i):
		var n := int(spec.get("respawn", 0))
		if n <= 0 or int(dead_exits.get(k, 0)) < n:
			return false
		killed[id].erase(i)
		dead_exits.erase(k)
	return bool(enemy_on.get(k, not bool(spec.get("off", false))))


## Whether a particle emitter of this room is going (D-202): as it starts
## (unless `off`), or as an event last switched it.
func emitter_lit(spec: Dictionary) -> bool:
	var id := str(spec.get("id", ""))
	if id != "" and emitter_on.has("%s/%s" % [room_id, id]):
		return bool(emitter_on["%s/%s" % [room_id, id]])
	return not bool(spec.get("off", false))


func _add_enemy(i: int, spec: Dictionary) -> void:
	var alert: bool = spec.get("down", false) and awakened.has("%s/%d" % [room_id, i])
	var e = Zombie.new(spec.merged({"down": false}, true) if alert else spec)
	if alert:
		e.aggro = true
	e.index = i
	if e.asleep:   # it starts lying down: its whole body inside the room and clear of props, not just its feet (D-264)
		var p: Array = Geom.push_pill(room.floor, room.get("obstacles", []), e.x, e.z,
			0.0, 0.0, -e.fx * e.fall_len, -e.fz * e.fall_len, Zombie.FALL_R)
		e.x = p[0]
		e.z = p[1]
	e.seed_patrol(hash([room_id, i, visits.get(room_id, 0)]))
	enemies.append(e)


## What stands in her way besides the room's props: the 3D meshes with a
## footprint (D-121), unless their state hides them.
func _refresh_blocks() -> void:
	var blocks: Array = []
	var loose: Array = []   # the dynamic ones' (D-268): in her way and the enemies', not in each other's (their bodies meet, D-341)
	for m in meshes:
		if not _mesh_there(m):
			continue
		var dyn: bool = m.get("dynamic", false)
		if not dyn and Library.state(m.kind, mesh_state(m)).get("passable", false):
			continue
		var half := _half_block(m)
		if dyn:
			loose.append(_body(m).footprint())
		elif half.x > 0.0:
			var p: Array = m.pos
			blocks.append([[p[0] - half.x, p[2] - half.y], [p[0] + half.x, p[2] - half.y], [p[0] + half.x, p[2] + half.y], [p[0] - half.x, p[2] + half.y]])
		# More floor the type it shows just now blocks (D-322): the open relay tank's door.
		var look := mesh_look(m)
		var shown: String = look if look not in ["same", "dark_glass", "hidden"] and not ItemKinds.blocks(look).is_empty() else str(m.kind)
		var more: Array = ItemKinds.blocks(shown)
		if not more.is_empty():
			var a := deg_to_rad(float(m.get("yaw", 0)))
			var c := cos(a)
			var s := sin(a)
			var sc: Array = m.get("scale", [1, 1, 1])
			for poly in more:
				var out: Array = []
				for q in poly:
					var lx: float = float(q[0]) * float(sc[0])
					var lz: float = float(q[1]) * float(sc[2])
					out.append([float(m.pos[0]) + lx * c + lz * s, float(m.pos[2]) - lx * s + lz * c])
				blocks.append(out)
	_fixed_solids = _base_obstacles + blocks
	_fixed_boxes = _fixed_solids.map(func(o):
		var box := Rect2(o[0][0], o[0][1], 0.0, 0.0)
		for q in o:
			box = box.expand(Vector2(q[0], q[1]))
		return box)
	room.obstacles = _fixed_solids + loose


## The state a mesh of this room is in: where an event put it, else the one it
## was placed in, else its type's first.
func mesh_state(m: Dictionary) -> String:
	return str(mesh_states.get("%s/%s" % [room_id, m.get("id", "")], m.get("state", Library.states(m.kind)[0].get("id", ""))))


## How a mesh looks just now (its state's look): "same", "dark_glass", "hidden" or another mesh type.
func mesh_look(m: Dictionary) -> String:
	return str(Library.state(m.kind, mesh_state(m)).get("look", "same"))


## A dialogue shows the object as it now stands in the room.
func _dialog_state(about: Dictionary) -> Dictionary:
	if about.get("what", "") == "mesh":
		for m in meshes:
			if str(m.get("id", "")) == str(about.get("id", "")):
				return Library.state(m.kind, mesh_state(m))
	return {}


func _mesh_there(m: Dictionary) -> bool:
	return mesh_look(m) != "hidden"


## Every event that holds here: [[key, event], ...], the room's own first, then the Library's.
func _all_events() -> Array:
	var out: Array = []
	var own: Array = room.get("events", [])
	for i in own.size():
		out.append(["%s#%d" % [room_id, i], own[i]])
	var lib: Array = Library.events()
	for i in lib.size():
		out.append(["*#%d" % i, lib[i]])
	return out


## Which things an event answers to: the interact button only works on those
## (items aside, which she can always pick up), and blows only count on those.
func _index_events() -> void:
	_watch_spawns = false
	_usable = {}
	_hittable = {}
	for pair in _all_events():
		var w: Dictionary = pair[1].get("when", {})
		if w.get("on", "") == "spawn_in_view":
			_watch_spawns = true
		var ids = w.get("id", "")
		for id in (ids if ids is Array else [ids]):   # several things (D-203)
			if w.get("on", "") == "interact":
				_usable["%s/%s" % [w.get("what", ""), id]] = true
			elif w.get("on", "") == "hit":
				_hittable["%s/%s" % [w.get("what", ""), id]] = true


## What a new entry into a room is measured against (D-137).
const KEPT := ["taken", "vars", "fired", "door_locks", "mesh_states", "enemy_on", "awakened", "emitter_on", "dead_exits", "belt", "gear", "equipped",
	"quick", "notes", "hp", "armored", "costume", "ammo", "mags", "tube", "slugs", "dropped", "drop_n", "backdrops", "music", "timers", "control", "mesh_at"]


## Notes how things stand as she comes into a room (D-137): where she came in,
## what she carries, her life, and everything events have changed.
func mark_entry(spawn: String = "") -> void:
	var was: String = entry.get("spawn", "start")
	entry = {"spawn": spawn if spawn != "" else was}
	for k in KEPT:
		var v = get(k)
		entry[k] = v.duplicate(true) if typeof(v) in [TYPE_DICTIONARY, TYPE_ARRAY] else v


## The cinematic showing closes, and its end sets off its events (D-125).
## A dev test run calls this to skip the opening one (D-232).
func end_cinematic() -> void:
	if cinematic == "":
		return
	var id := cinematic
	cinematic = ""
	cine_t = 0
	if cine_line:
		cine_line = false
		message = ""
		events.append({"type": "message_close"})
	events.append({"type": "cinematic_close"})
	_trigger({"on": "cinematic_end", "cinematic": id}, {})

## Dev (F5, D-309): every door of this room opens, whatever its lock, key,
## code or the events before it ask for. Locks are taken off for good.
func open_doors() -> void:
	dev_open[room_id] = true
	for d in room.doors:
		door_locks["%s/%s" % [room_id, d.id]] = false


## Dev (F10, D-137): the room again as it was when she last came in. She is back
## at that spawn with what she carried and the life she had, the room's items,
## meshes and locks are as they were, and every enemy of the room is back
## at full life, those killed on earlier visits too.
func reload_room() -> void:
	enemies.clear()   # so that leaving records no deaths
	killed.erase(room_id)
	fallen_rooms.erase(room_id)
	wanderers.erase(room_id)
	for k in KEPT:
		var v = entry[k]
		set(k, v.duplicate(true) if typeof(v) in [TYPE_DICTIONARY, TYPE_ARRAY] else v)
	for k in dead_exits.keys():
		if str(k).begins_with(room_id + "/"):
			dead_exits.erase(k)
	_lower_gun()
	shot_cool = 0
	dead_t = 0
	signal_lost_until = 0
	dead_said = false
	hp_was = hp
	hurt = 0
	hurt_chain = 0
	guard_t = 0
	blocking = false
	block_bar = 0.0
	block_rest = 0
	floored = 0
	freeze = 0
	knock = 0.0
	lunge = 0.0
	buf = 0
	buf_t = 0
	run_t = 0
	door_t = 0
	door = {}
	fade_out_t = 0
	warp_t = 0
	later.clear()
	queue.clear()
	menu = false
	drop_confirm = false
	examine = false
	cinematic = ""
	cine_t = 0
	cine_line = false
	still_t = IDLE_RELAX
	var id := room_id
	visits[id] = int(visits.get(id, 1)) - 1   # the same visit again
	room_id = ""   # (she does not leave it: no "she leaves" events, no deaths counted)
	enter(id, entry.spawn)


## Her body is lost (D-288): it stays where it fell, and what a new body
## doesn't bring lies beside it (healing and other single-use items, spare
## magazines). Keys, weapons, armor and the rounds in the gun come with her
## mind. The synced pod wakes her at full life and the relay count goes up.
const CORPSE_RING := [[0.55, 0.0], [-0.55, 0.0], [0.0, 0.55], [0.0, -0.55], [0.4, 0.4], [-0.4, -0.4], [0.4, -0.4], [-0.4, 0.4]]
func _relay() -> void:
	relays += 1
	if not corpses.has(room_id):
		corpses[room_id] = []
	corpses[room_id].append({"x": snappedf(x, 0.001), "z": snappedf(z, 0.001), "fx": fx, "fz": fz, "armored": armored, "costume": costume, "n": relays})
	var left := []   # [kind, count, rounds]
	var kept := []
	for st in belt:
		if ItemKinds.type(st.kind) == "single_use":
			left.append([st.kind, int(st.count), -1])
		else:
			kept.append(st)
	for r in mags:
		left.append([ItemKinds.ammo_kind(), 1, int(r)])
	if slugs > 0:
		left.append([ItemKinds.ammo_kind(true), 1, slugs])
		slugs = 0
	belt = kept
	mags = []
	for i in left.size():
		var ring: Array = CORPSE_RING[i % CORPSE_RING.size()]
		var px: float = x + float(ring[0]) * (1.0 + float(i / CORPSE_RING.size()) * 0.5)
		var pz: float = z + float(ring[1]) * (1.0 + float(i / CORPSE_RING.size()) * 0.5)
		if not Geom.inside(room.floor, px, pz) or room.obstacles.any(func(o): return Geom.inside(o, px, pz)):
			px = x
			pz = z
		var it := {"kind": left[i][0], "id": "", "pos": [snappedf(px, 0.001), 0.0, snappedf(pz, 0.001)],
			"yaw": float((drop_n * 67) % 360), "index": DROP_INDEX + drop_n}
		if int(left[i][1]) > 1:
			it["count"] = int(left[i][1])
		if int(left[i][2]) >= 0:
			it["rounds"] = int(left[i][2])
		drop_n += 1
		if not dropped.has(room_id):
			dropped[room_id] = []
		dropped[room_id].append(it)
	hp = MAX_HP
	hp_was = hp
	danger_hits = 0
	_lower_gun()
	shot_cool = 0
	dead_t = 0
	signal_lost_until = 0
	dead_said = false
	hurt = 0
	hurt_chain = 0
	guard_t = 0
	blocking = false
	block_bar = 0.0
	block_rest = 0
	floored = 0
	freeze = 0
	knock = 0.0
	lunge = 0.0
	buf = 0
	buf_t = 0
	run_t = 0
	focus_t = 0
	door_t = 0
	door = {}
	fade_out_t = 0
	warp_t = 0
	later.clear()
	queue.clear()
	menu = false
	drop_confirm = false
	examine = false
	cinematic = ""
	cine_t = 0
	cine_line = false
	control = true
	still_t = IDLE_RELAX
	if training_count < 0 and program == "":
		_reset_encounters()
	enter(relay_room, relay_spawn)
	events.append({"type": "relay", "n": relays})
	_trigger({"on": "relay"}, {})


func _reset_encounters() -> void:
	# Don't let enter() record the defeated enemies again or fire door-exit events.
	# Clear the old room's track here since its leave_room cue won't run.
	music = ""
	room_id = ""
	enemies.clear()
	killed.clear()
	fallen_rooms.clear()
	dead_exits.clear()
	wanderers.clear()
	awakened.clear()
	# Keep scripted spawn switches and puzzle flags, including released enemies.
	for id in taken:
		var placed: Array = RoomData.load_room(id).get("items", [])
		for i in taken[id].duplicate():
			if i >= 0 and i < placed.size() and _supply(placed[i].kind):
				taken[id].erase(i)


static func _supply(kind: String) -> bool:
	return ItemKinds.type(kind) == "ammo" or ItemKinds.heal(kind) > 0


## What a save holds (D-288): everything that lasts, and where she wakes.
const SAVED := ["relay_room", "relay_spawn", "relays", "corpses", "fallen_rooms", "killed", "visits", "beaten", "wanderers"]


## The game as a relay node keeps it (D-288): she goes on from that node.
func save_state() -> Dictionary:
	var out := {"version": 2}
	for k in KEPT + SAVED:
		var v = get(k)
		out[k] = v.duplicate(true) if typeof(v) in [TYPE_DICTIONARY, TYPE_ARRAY] else v
	if program == "" and training_count < 0:
		var bodies := _fallen_snapshot()
		if not bodies.is_empty():
			out.fallen_rooms[room_id] = bodies
		for e in enemies:
			if not e.dead:
				continue
			if e.index >= room.get("enemies", []).size():
				out.wanderers.erase(room_id)
			else:
				if not out.killed.has(room_id):
					out.killed[room_id] = []
				if not out.killed[room_id].has(e.index):
					out.killed[room_id].append(e.index)
	return out


## Goes on from a save (D-288): what lasts as it was, and she wakes at the node.
## JSON keeps whole numbers as floats: the counts and the belt are made whole again.
func load_state(d: Dictionary) -> void:
	fallen_rooms = {}
	costume = ""
	for k in KEPT + SAVED:
		if d.has(k):
			var v = d[k]
			set(k, v.duplicate(true) if typeof(v) in [TYPE_DICTIONARY, TYPE_ARRAY] else v)
	hp = int(hp)
	relays = int(relays)
	gear.erase("utility")
	if not gear.has("shotgun"):
		gear.shotgun = ""
	tube = int(d.get("tube", 0))
	slugs = int(d.get("slugs", 0))
	ammo = int(ammo)
	drop_n = int(drop_n)
	mags = mags.map(func(r): return int(r))
	for st in belt:
		st.count = int(st.count)
	for k in visits:
		visits[k] = int(visits[k])
	for k in vars:
		vars[k] = int(vars[k])
	for k in timers:
		timers[k] = int(timers[k])
	for k in killed:
		killed[k] = killed[k].map(func(i): return int(i))
	for k in taken:
		taken[k] = taken[k].map(func(i): return int(i))
	if int(d.get("version", 1)) < 2:
		RoomData.migrate_pickups(taken)
	for k in dead_exits:
		dead_exits[k] = int(dead_exits[k])
	for k in dropped:
		for it in dropped[k]:
			it.index = int(it.index)
			if it.has("rounds"):
				it.rounds = int(it.rounds)
			if it.has("count"):
				it.count = int(it.count)
	hp_was = hp
	room_id = ""
	enemies.clear()
	enter(relay_room, relay_spawn)


## A new game begins (RoomMain calls it once everything is set): the events "when the game starts".
func start_game() -> void:
	_trigger({"on": "start"}, {})


func _update_enemy_protection() -> void:
	for e in enemies:
		e.dev_protected = infinite_enemy_life and not e.dead and in_view(e.x, e.size, e.z)


func step(inputs: Array) -> void:
	if infinite_enemy_life:
		_update_enemy_protection()
	events.clear()
	tick += 1
	var m: int = inputs[0] if inputs.size() > 0 else 0
	_track_hold(m)
	# The settings shortcut can interrupt a door or another modal. Route
	# terminal input first so nothing underneath advances or takes the press.
	if menu or m & Buttons.SETTINGS:
		var menu_input := m & ~prev_mask
		prev_mask = m
		if m & Buttons.SETTINGS and not examine and not drop_confirm:
			menu_tab = TABS.find("settings")
			if not menu:
				menu = true
				events.append({"type": "menu_open"})
		else:
			_menu_tick(menu_input)
		return
	if door_t > 0:
		door_t -= 1
		if door_t == DOOR_TICKS - DOOR_ENTER:   # the same black tail, however long the sequence
			enter(door.to, door.spawn)
		moving = false
		running = false
		prev_mask = m
		return
	var pressed := m & ~prev_mask
	prev_mask = m
	if fade_out_t > 0:
		fade_out_t -= 1
		if fade_out_t == 0:
			_pump()
		return
	if warp_t > 0:   # an event moves her to another room: the picture is black as the room changes
		warp_t -= 1
		if warp_t == WARP_TICKS / 2:
			enter(warp[0], warp[1], warp[2] if warp.size() > 2 else [])
		moving = false
		running = false
		return
	var menu_pressed := Buttons.menu_dirs(pressed)   # in the windows the D-pad moves the cursor (D-346)
	if cinematic != "":   # a cinematic (D-125): the room waits
		_cinematic_tick(menu_pressed)
		return
	if pickup >= 0 or offer != "" or ask != "":   # the pickup window: the room waits
		_pickup_tick(menu_pressed)
		return
	if programs:   # the neural training's programs (D-257)
		_programs_tick(menu_pressed)
		return
	if panel != "":   # a puzzle panel: the keypad (D-085)
		_keypad_tick(menu_pressed)
		return
	if reading or message != "":   # reading something, or a message: INTERACT (or a strike button) closes it
		if tick >= dialog_ready_tick and pressed & (INTERACT | Buttons.ATTACK | Buttons.SPECIAL):
			events.append({"type": "read_close" if reading else "message_close"})
			reading = false
			message = ""
			message_arg = ""
		return
	_pump()   # what events still have to do, now that nothing is in the way
	if _modal() or warp_t > 0:
		return
	var due: Array = []   # events whose wait is over go on, in the order they began to wait
	for w in later:
		w[0] = int(w[0]) - 1
		if int(w[0]) <= 0:
			due.append(w)
	for w in due:
		later.erase(w)
		queue.append_array(w[1])
	if not due.is_empty():
		_pump()
		if _modal() or warp_t > 0:
			return
	for id in timers.keys():
		timers[id] = int(timers[id]) - 1
		if int(timers[id]) <= 0:
			timers.erase(id)
			_trigger({"on": "timer", "timer": id}, {})
	if _modal() or warp_t > 0:
		return
	if not control:   # an event has taken the pad away
		m = 0
		pressed = 0
		evade_t = 0
	if pressed & BLOCK:
		block_press = tick
		# A fresh guard takes priority over an ordinary strike, even on contact
		# while the other enemies keep moving. Holding guard still allows counters.
		if armored and action in ["punch1", "punch2", "punch3", "kick1"]:
			action = ""
			queued = ""
			buf = 0
			buf_t = 0
			evade_t = 0
			dodge_buf_t = 0
			lunge = 0.0
			counter = false
			freeze = 0
			pressed = BLOCK
	if dodge_buf_t > 0:
		dodge_buf_t -= 1
	if guard_t > 0 and hurt == 0 and floored == 0:
		guard_t -= 1
	if action == "" and armored and pressed & DODGE and m & DIRS and (dodge_cool > 0 or hurt > 0 or dodge != ""):
		dodge_buf_t = maxi(BUFFER, hurt + 1)   # too soon: kept, and it goes when it can (D-235); pressed in a stagger, kept to its end (D-348)
		dodge_buf_dirs = m & DIRS
	if action != "" and armored and pressed & DODGE and m & DIRS:
		# Save the camera at the press, even if the stick is released across a cut.
		evade_t = EVADE_BUFFER
		evade_dirs = m & DIRS
		evade_cam = hold_cam if hold_cam >= 0 else cam
	if freeze > 0:   # hit-stop: she holds, the rest of the room goes on
		freeze -= 1
		if floored > 0 and pressed & Buttons.SPECIAL:
			kip_buf = true
		_queue(pressed)
		_buffer(pressed)
		_step_enemies()
		_after_tick()
		return
	if dead_t > 0:   # her life ran out (D-109): she falls, then her mind relays
		_reel("fall", dead_t - 1, dead_t)
		dead_t += 1
		focus_t = 0
		_step_enemies()
		_after_tick()
		if program != "" and dead_t == PROG_DEAD_TICKS:   # in a program: the menu again, not the end (D-257)
			_open_programs()
		elif program == "" and training_count < 0 and dead_t == SIGNAL_LOST_TICK:
			_trigger({"on": "signal_lost"}, {})
		elif signal_lost_until > 0:
			if tick >= signal_lost_until or pressed & INTERACT:
				_relay()
		elif dead_t >= DEAD_TICKS:
			_relay()
		return
	if buf_t > 0:
		buf_t -= 1
	if floored > 0:   # floored (D-331): she falls, lies, gets up; the buttons and the stick do nothing, but for the kip up
		if pressed & Buttons.SPECIAL and floored <= FLOOR_FALL + FLOOR_LIE:
			kip_buf = true
		if kip_buf and floored >= KIP_FROM and floored <= FLOOR_FALL + FLOOR_LIE:   # the kip up (D-362)
			floored = 0
			kip_buf = false
			kip_t = 1
			kip_n += 1
			events.append({"type": "kip_up"})
		else:
			var fall: Array = root_motion().get("fall", [])
			if not fall.is_empty():
				var d: float = _root_at(fall, floor_clip(floored) * 60.0) - _root_at(fall, floor_clip(floored - 1) * 60.0)   # (its root travel is by frame)
				_try_move(fx * d, fz * d)
			floored = 0 if floored >= FLOOR_TICKS else floored + 1
			if floored == 0:   # up again: a moment no blow lands (D-348)
				guard_t = HURT_GUARD
				hurt_chain = 0
		queued = ""
		m = 0
		pressed = 0
	elif kip_t > 0:   # springing up (D-362)
		if kip_t == KIP_HIT:
			_kip_strike()
		kip_t += 1
		if kip_t > KIP_TICKS or (kip_t > KIP_FREE and (pressed & (Buttons.ATTACK | Buttons.SPECIAL | DODGE | BLOCK) != 0 or m & DIRS != 0)):
			kip_t = 0   # on her feet: a moment no blow lands (D-348)
			guard_t = HURT_GUARD
			hurt_chain = 0
		else:
			queued = ""
			m = 0
			pressed = 0
	# A fresh evade after a clone's second strike can cancel the stagger after hit-stop.
	if hurt > 0 and clone_hit == 2 and dodge_buf_t > 0 and dodge_cool == 0 and armored:
		hurt = 0
		hurt_chain = 0
		knock = 0.0
	if hurt > 0:   # staggered by a blow: the buttons and the stick do nothing
		var ht := HURT_TICKS - hurt + 1
		_reel("react_high", hurt_pos(ht - 1), hurt_pos(ht), 0.15 if clone_hit == 1 else 1.0)
		if knock > 0.0:   # the blow's own shove, most of it at once
			var part := minf(0.055, minf(knock, maxf(knock / 3.0, 0.01)))
			_try_move(-fx * part, -fz * part)
			knock -= part
		hurt -= 1
		if hurt == 0:   # free: a moment no blow lands, to get away (D-348)
			guard_t = HURT_GUARD
			hurt_chain = 0
		queued = ""
		if hurt < BUFFER:   # a press as it ends is kept (D-127)
			_buffer(pressed)
		m = 0
		pressed = 0
	_block_tick(m, pressed)
	if blocking:   # her fists up (D-349): she stands her ground, and nothing else is pressed
		m = 0
		pressed = 0
	if action == "" and pressed & (Buttons.QUICK_U | Buttons.QUICK_L | Buttons.QUICK_R):   # a D-pad shortcut (D-346)
		for b in QUICK_DIRS:
			if pressed & b:
				_quick_use(QUICK_DIRS[b])
				break
	if action == "" and pressed & (Buttons.START | Buttons.MAP):
		menu = true
		menu_tab = 0 if pressed & Buttons.MAP else 2
		menu_at = gun_cursor() if gun_cursor() >= 0 else belt_cells()[0].cursor
		examine = false
		moving = false
		running = false
		events.append({"type": "menu_open"})
		return
	if action == "" and pressed & INTERACT:
		var t := _target_in_reach()
		if not t.is_empty():
			var to := Vector2(t.x - x, t.z - z)   # she turns to it
			if to.length() > 0.001:
				to = to.normalized()
				fx = to.x
				fz = to.y
			moving = false
			running = false
			_use(t)
			return
		if not aiming and dodge == "" and hurt == 0 and _door_in_reach().is_empty():
			think_n = think_n + 1 if think_gap > 0 else 1   # nothing here: the third press makes her think (D-269)
			think_gap = THINK_GAP
			if think_n >= THINK_PRESSES:
				think_n = 0
				think_t = 1
				moving = false
				running = false
				events.append({"type": "think"})
	if think_gap > 0:
		think_gap -= 1
	var guard := Vector2.ZERO
	var run_held := m & Buttons.RUN != 0 and m & DIRS != 0
	if run_held and action == "" and dodge == "":   # a run breaks off the exchange (D-357)
		engage_t = 0
	var threat = _threat()   # an enemy swinging at her is an exchange too (D-366): she squares up to it
	if threat != null and not run_held and armored and not aiming and control:
		if engage_t == 0 or guard_index < 0:
			guard_index = threat.index
		engage_t = engage_ticks
	if not armored or aiming or reload_t > 0 or not control:
		guard_index = -1
	elif action == "" and dodge == "" and hurt == 0:
		if engage_t > 0:
			engage_t -= 1
			if not blocking:   # _block_tick already turned her toward the stick
				guard = _guard_heading(m)
		else:
			guard_index = -1
	if dodge_cool > 0:
		dodge_cool -= 1
	if counter_t > 0 and dodge == "":   # the counter's chance counts down once her feet settle
		counter_t -= 1
	if drop_t > 0 and dodge == "":
		drop_t -= 1
	var dodge_dirs := m if pressed & DODGE else (dodge_buf_dirs if dodge_buf_t > 0 else -1)
	if dodge == "" and action == "" and hurt == 0 and armored and dodge_cool == 0 and reload_t == 0 and dodge_dirs >= 0:
		dodge_buf_t = 0
		var near := guard
		if near == Vector2.ZERO and threat != null:   # from the one swinging at her, also at a run (D-366)
			near = Vector2(threat.x - x, threat.z - z).normalized()
			guard_index = threat.index
			engage_t = engage_ticks
		if near == Vector2.ZERO and not run_held:   # one near enough to be dodging: it is judged from that one (D-220, D-357)
			near = _near_opponent()
		_begin_dodge(dodge_dirs, -1, near)
	if dodge != "":
		# Keep a counterattack tapped just before her feet settle.
		if dodge_ticks(dodge) - dodge_t <= EVADE_BUFFER:
			_buffer(pressed)
		var rolling := dodge == "roll"
		_dodge_tick()
		if dodge != "" or not rolling:   # (the roll's last tick: the stick takes her straight on)
			m &= ~DIRS
		pressed = 0
	aiming = dodge == "" and action == "" and hurt == 0 and armored and gun_kind() != "" and (m & AIM != 0 or reload_t > 0)   # (a reload is seen through, D-166)
	if not aiming:
		_lower_gun()
	if shot_cool > 0:
		shot_cool -= 1
		if shot_cool == SLUG_TICKS - PUMP_TICK and equipped == "shotgun":
			events.append({"type": "shotgun_pump"})
	if action != "":
		_attack_tick(m, pressed)
	elif aiming:   # the gun is up (D-141): no strikes, and she moves as _aim_tick says
		_aim_tick(m, pressed)
	elif armored and hurt == 0:   # without her armor she does not fight (D-121)
		var go := pressed | (buf if buf_t > 0 else 0)
		var launched := (go & Buttons.SPECIAL) != 0 and run_t >= kick_runup and _try_run_kick(m)
		if not launched:
			for b in CHAINS:
				if go & b:
					var first: String = CHAINS[b][0]
					_begin(_ground_move(first, m), m)
					break
	if action == "" and not aiming and dodge == "":
		_move(m, guard)
	elif dodge == "roll":
		pass   # (its pace is the run's, taken up as it ends)
	else:
		move_speed = 0.0
		pace = 1.0
		strafe = 0
		stop_t = 0
	still_t = still_t + 1 if action == "" and not moving and not aiming and dodge == "" else 0
	if think_t > 0:   # thinking until the clip ends, or she does anything (D-269)
		think_t = think_t + 1 if still_t > 0 and hurt == 0 and think_t < THINK_TICKS else 0
	_try_move(0.0, 0.0)   # turning on the spot swings her pill too: keep it clear
	relaxed = guard == Vector2.ZERO and still_t >= IDLE_RELAX and _room_all_round()
	_step_enemies()
	var old_cam := cam
	var c := _camera_at(cam)
	if cut_cool > 0:
		cut_cool -= 1
	var held := _camera_called(forced_cam)   # an event holds the picture on one camera
	if held >= 0:
		if held != cam:
			prev_cam = cam
			cam = held
			events.append({"type": "cut", "cam": held})
	elif c == cam:
		cut_wait = 0
	elif not (c == prev_cam and cut_cool > 0) and (_to_combat_cam(c) or not _hold_cut()):
		prev_cam = cam
		cut_cool = CUT_COOLDOWN
		cut_wait = 0
		cam = c
		events.append({"type": "cut", "cam": c})
	if cam != old_cam:
		_reveal_spawns(old_cam)
	_after_tick()
	if _modal() or warp_t > 0:
		return
	if pressed & INTERACT:
		var d := _door_in_reach()
		if d.is_empty():
			return
		moving = false
		running = false
		# The room's events for this door first; then a lock holds her; else she goes through.
		# Dev (F5, D-309): in a room opened up, every door just opens: no lock, no key, no code.
		var forced := dev_open.has(room_id)
		if not forced and _trigger({"on": "interact", "what": "door", "id": d.id}, {"what": "door", "id": d.id, "kind": ""}):
			return
		if not forced and _locked(d):
			_say("LOCK_SHUT")
			return
		door = d
		door_len = door_ticks(d)
		door_t = door_len
		events.append({"type": "door", "to": d.to, "index": room.doors.find(d) + 1})
		return


## Exact zones win. Otherwise reach into the facing doorway over a loose
## object, after ordinary item interactions have had their opportunity.
func _door_in_reach() -> Dictionary:
	for d in room.doors:
		if Geom.inside(d.zone, x, z):
			return d
	for distance in [0.15, 0.30, 0.45, 0.60]:
		var hand := Vector2(x, z) + Vector2(fx, fz) * float(distance)
		if not Geom.inside(room.floor, hand.x, hand.y) or not Geom.clear_line(_fixed_solids, x, z, hand.x, hand.y):
			break
		for d in room.doors:
			if Geom.inside(d.zone, hand.x, hand.y):
				return d
	return {}


## Events are local to this room and tick. A missed shot still makes noise.
func _combat_noise() -> void:
	for i in events.size():
		var ev: Dictionary = events[i]
		var reach := 0.0
		match ev.type:
			"shot": reach = 4.0 if ev.shotgun else 3.0
			"hit":
				if ev.get("shot", false):
					continue
				reach = 2.0
			"enemy_blow": reach = 2.0
			_: continue
		for e in enemies:
			if e.aggro or e.dead or e.asleep or e.hear <= 0.0:
				continue
			if Vector2(e.x, e.z).distance_to(Vector2(ev.x, ev.z)) <= e.hear * reach:
				e.hear_fight(self)


## A camera can reveal an authored position before the enemy is switched on.
## Compare both cameras so overlapping shots don't repeat the same reveal.
func _reveal_spawns(previous: int) -> void:
	if not _watch_spawns:
		return
	var specs: Array = room.get("enemies", [])
	for i in specs.size():
		var spec: Dictionary = specs[i]
		var id := str(spec.get("id", ""))
		if id == "" or killed.get(room_id, []).has(i):
			continue
		var point := Vector3(spec.pos[0], 1.0, spec.pos[1])
		if _camera_shows(cam, point) and (previous < 0 or not _camera_shows(previous, point)):
			_trigger({"on": "spawn_in_view", "enemy": id}, {})


## Area transitions, enemy sightings and deaths, and health changes.
func _after_tick() -> void:
	if not events.is_empty():
		_combat_noise()
	var here: Array = []
	for a in room.get("areas", []):
		if Geom.inside(a.poly, x, z):
			here.append(str(a.get("id", "")))
	var was := areas_in
	areas_in = here
	for id in was:
		if not here.has(id):
			_trigger({"on": "leave_area", "area": id}, {})
	for id in here:
		if not was.has(id):
			_trigger({"on": "enter_area", "area": id}, {})
	var any := false
	for e in enemies.duplicate():
		if e.aggro and not e.seen_said and Geom.clear_line(sight_walls, e.x, e.z, x, z):
			e.seen_said = true
			_trigger({"on": "enemy_sees", "enemy": e.id}, {})
		if e.dead and not e.dead_said:
			e.dead_said = true
			if program == "" and training_count < 0 and e.look != "hologram":
				e.loot = _body_loot(hash([room_id, visits.get(room_id, 0), relays, e.index, e.id, tick]) % 100)
			any = true
			_trigger({"on": "enemy_dead", "enemy": e.id}, {})
	if any and enemies.all(func(e): return e.dead):
		_trigger({"on": "room_clear"}, {})
	if hp < hp_was:
		_trigger({"on": "hp_below", "from": hp_was, "to": hp}, {})
	hp_was = hp
	if dead_t > 0 and not dead_said:
		dead_said = true
		_trigger({"on": "death"}, {})
	_wave_tick()


## A program's room with every enemy beaten (D-260): a countdown, then the
## program's enemies again, and the magazines and healing items she picked up
## lie where they were. The gun and anything else stay taken.
func _wave_tick() -> void:
	if program == "" or str(Library.program(program).get("room", "")) != room_id:
		return
	if wave_t > 0:
		wave_t -= 1
		if wave_t == 0:
			_next_wave()
		return
	if programs or dead_t > 0 or enemies.is_empty() or not enemies.all(func(e): return e.dead):
		return
	wave_pause += 1
	if wave_pause == 1:
		events.append({"type": "wave_clear", "n": wave_n})
		if not beaten.has(program):   # beaten: a program that waits for this one is offered now (D-347)
			beaten.append(program)
	elif wave_pause >= WAVE_ASK_TICKS:   # Reload simulation, or Exit simulation (D-261)
		_open_programs(true)


func _next_wave() -> void:
	wave_n += 1
	wave_pause = 0
	killed.erase(room_id)
	enemies.clear()
	aim_at = -1
	melee_target = -1
	guard_index = -1
	var specs: Array = room.get("enemies", [])
	for i in specs.size():
		_add_enemy(i, specs[i])
		enemies[-1].seed_patrol(hash([room_id, i, wave_n]))
	var its: Array = room.get("items", [])
	for i in taken.get(room_id, []).duplicate():
		var kind := str(its[i].get("kind", "")) if i < its.size() else ""
		if _supply(kind):
			taken[room_id].erase(i)
			var it: Dictionary = its[i].duplicate()
			it["index"] = i
			items.append(it)
	events.append({"type": "enemies"})
	events.append({"type": "wave", "n": wave_n})


func _camera_called(id: String) -> int:
	if id == "":
		return -1
	for i in room.cameras.size():
		if str(room.cameras[i].id) == id:
			return i
	return -1



## Half the floor a thing blocks, along x and z (D-121), or zero. No trig:
## quarter turns swap its sides.
func _half_block(it: Dictionary) -> Vector2:
	var b: Array = ItemKinds.block(it.kind)
	if b.is_empty():
		return Vector2.ZERO
	var sc: Array = it.get("scale", [1, 1, 1])   # a placed mesh's size (D-195)
	var w: float = float(b[0]) * float(sc[0])
	var d: float = float(b[1]) * float(sc[2])
	var side: bool = absi(int(it.get("yaw", 0))) % 180 == 90
	return Vector2(d if side else w, w if side else d) / 2.0


## How far she is from a thing at (px, pz) that reaches `half` each way: to its
## faces, not its middle. INF when it is not in her front half.
func _reach_to(px: float, pz: float, half: Vector2) -> float:
	var dx: float = px - x
	var dz: float = pz - z
	var d := sqrt(dx * dx + dz * dz)
	if d > 0.001 and (fx * dx + fz * dz) / d < PICK_CONE:
		return INF
	var gx := dx - clampf(dx, -half.x, half.x)
	var gz := dz - clampf(dz, -half.y, half.y)
	return sqrt(gx * gx + gz * gz)


## How far in from the edge of the furniture it rests on a thing at `p` lies: a
## table, a counter, a shelf (D-292). Its reach counts from that edge, so
## whatever lies on a surface can be taken from beside it. 0 on the floor.
func _on_surface(p: Array) -> float:
	if float(p[1]) < 0.05:
		return 0.0
	var best := 0.0
	for o in _base_obstacles:
		best = maxf(best, Geom.inside_by(o, float(p[0]), float(p[2])))
	return best


## One percentile roll on defeat, independent of patrol and combat RNG.
static func _body_loot(roll: int) -> String:
	if roll < 7:
		return "magazine"
	if roll < 11:
		return "slugs"
	return "blodex" if roll < 15 else ""


## The nearest interaction within PICK_RANGE outside door zones (D-305).
## Bodies can be searched from either side. Meshes and props need events.
func _target_in_reach() -> Dictionary:
	if room.doors.any(func(d): return Geom.inside(d.zone, x, z)):   # in a door's zone the button is the door's (D-305)
		return {}
	var best := {}
	var bd := PICK_RANGE
	for i in items.size():
		var p: Array = items[i].pos
		var d := _reach_to(p[0], p[2], _half_block(items[i])) - _on_surface(p)
		if d < bd:
			bd = d
			best = {"what": "item", "id": str(items[i].get("id", "")), "kind": items[i].kind, "i": i, "x": p[0], "z": p[2]}
	for m in meshes:
		if not (_usable.has("mesh/" + str(m.get("id", ""))) or _usable.has("mesh/" + str(m.kind))) or not _mesh_there(m):   # by id, or by type (D-318)
			continue
		var p: Array = m.pos
		var d := _reach_to(p[0], p[2], _half_block(m)) - _on_surface(p)
		if d < bd:
			bd = d
			best = {"what": "mesh", "id": str(m.id), "kind": m.kind, "i": m.index, "x": p[0], "z": p[2]}
	for pr in room.get("props", []):
		if not _usable.has("prop/" + str(pr.get("name", ""))):
			continue
		var d := _reach_to(pr.pos[0], pr.pos[2], Vector2(pr.size[0], pr.size[2]) / 2.0)
		if d < bd:
			bd = d
			best = {"what": "prop", "id": str(pr.name), "kind": "", "i": -1, "x": pr.pos[0], "z": pr.pos[2]}
	# Inspect the actual fallen body from either side. An inactive or spent
	# event must never swallow the press meant for another object.
	for e in enemies + fallen:
		if not e.dead or e.blast_left > 0 or (e.id == "" and e.loot == ""):
			continue
		var point: Vector2 = e.body_near(x, z)
		var distance := point.distance_to(Vector2(x, z))
		if distance >= bd:
			continue
		if e.loot != "" and not e.remains.is_empty():
			bd = distance
			best = {"what": "loot", "kind": e.loot, "source": e, "x": point.x, "z": point.y}
		if e.id == "":
			continue
		var sig := {"on": "inspect_body", "enemy": e.id}
		for pair in _all_events():
			var ev: Dictionary = pair[1]
			if ev.get("once", false) and fired.has(pair[0]):
				continue
			if _when(ev.get("when", {}), sig) and _all_ok(ev.get("if", [])):
				bd = distance
				best = {"what": "body", "id": e.id, "kind": "", "i": e.index, "x": point.x, "z": point.y}
				break
	return best


## The interact button on a thing: its events first. If they show nothing and
## don't say stop, the usual happens: an item is offered in the pickup window
## (or she says she has no room for it, D-090).
func _use(t: Dictionary) -> void:
	if t.what == "loot":
		_do({"do": "offer", "item": t.kind}, {})
		if offer != "":
			loot_source = t.source
		return
	if t.what == "body":
		_trigger({"on": "inspect_body", "enemy": t.id}, t)
		return
	if _trigger({"on": "interact", "what": t.what, "id": t.id, "kind": t.kind}, t) or t.what != "item":
		return
	if not room_for(t.kind):
		_read(t.kind, "", "INV_NO_ROOM" if ItemKinds.slot(t.kind) == "belt" or not carries(t.kind) else "INV_SLOT_FULL")
	else:
		pickup = t.i
		pick_yes = true
		pick_t = 0
		events.append({"type": "pickup_open", "kind": t.kind})


static func _notice_fields(action: Dictionary) -> Dictionary:
	var fields := {}
	for k in ["sender", "subject", "summary"]:
		var value := str(action.get(k, "")).strip_edges()
		if value != "":
			fields[k] = value
	return fields


## Only show unconditional notices on the model before inspection.
func placed_notice(m: Dictionary) -> Dictionary:
	var sig := {"on": "interact", "what": "mesh", "id": m.id, "kind": m.kind}
	for pair in _all_events():
		var ev: Dictionary = pair[1]
		if ev.get("once", false) or not ev.get("if", []).is_empty() or not _when(ev.when, sig):
			continue
		for action in ev.get("do", []):
			if action.do == "read":
				return _notice_fields(action)
	return {}


## The reading view (D-085): the thing turns beside `text` (or the text of a
## translation `key`). `look` is how it looks just now.
func _read(kind: String, text: String, key := "", look := "same", anim := "", notice := {}) -> void:
	dialog_ready_tick = tick + DIALOG_GUARD_TICKS
	reading = true
	moving = false
	running = false
	var ev := {"type": "read_open", "kind": kind, "text": text, "look": look}
	if not notice.is_empty():
		ev["notice"] = notice
	if anim != "":
		ev["anim"] = anim
	if key != "":
		ev["key"] = key
	events.append(ev)


## Keeps something she has read for the NOTES tab (D-089), once.
func _note(title: String, text: String, subject := "") -> void:
	if text == "":
		return
	for n in notes:
		if n.title == title and n.text == text and n.get("subject", "") == subject and (subject == "" or n.room == room_id):
			return
	var note := {"title": title, "room": room_id, "text": text}
	if subject != "":
		note["subject"] = subject
	notes.append(note)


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
	for slot in ["handgun", "shotgun"]:
		if slot != equipped and gear[slot] != "":
			n += ItemKinds.size(gear[slot])
	return n


# Two five-wide rows can contain at most four double-width items.
func _grid_space(units: int, freeing := "") -> int:
	var free := BELT_UNITS - belt_used()
	if freeing != "":
		free += ItemKinds.size(gear[freeing])
	if units == 1:
		return maxi(0, free)
	var wide := 0
	for s in belt:
		if ItemKinds.size(s.kind) == 2:
			wide += 1
	for slot in ["handgun", "shotgun"]:
		if slot != equipped and slot != freeing and gear[slot] != "" and ItemKinds.size(gear[slot]) == 2:
			wide += 1
	return maxi(0, mini(4 - wide, floori(free / 2.0)))


func _toggle_gear(slot: String) -> bool:
	var next := "" if equipped == slot else slot
	if equipped in ["handgun", "shotgun"] and gear[equipped] != "":
		var freeing := next if next in ["handgun", "shotgun"] else ""
		if _grid_space(ItemKinds.size(gear[equipped]), freeing) == 0:
			return false
	_lower_gun()
	equipped = next
	return true


## Whether one more of a kind fits: in its gear slot, on a stack of its kind
## with room, or as a new stack in the belt's free units.
func room_for(kind: String) -> bool:
	var where := ItemKinds.slot(kind)
	if where == "":   # worn, spare rounds or a note: nothing to make room for
		return true
	if where != "belt":
		return gear.get(where, "x") == "" and (where == "melee" or _grid_space(ItemKinds.size(kind)) > 0)
	return _belt_space(kind) > 0


## A recovered stack may only partly fit after collecting other supplies.
func _belt_space(kind: String) -> int:
	var per_stack := ItemKinds.stack(kind)
	var space := _grid_space(ItemKinds.size(kind)) * per_stack
	for stack in belt:
		if stack.kind == kind:
			space += maxi(0, per_stack - int(stack.count))
	return space


func _store(kind: String) -> void:
	var where := ItemKinds.slot(kind)
	if where != "belt":
		gear[where] = kind
		if where == "shotgun":
			tube = ItemKinds.rounds(kind)
		elif ItemKinds.rounds(kind) > 0:   # a gun is found loaded (D-141)
			ammo = ItemKinds.rounds(kind)
		return
	for s in belt:
		if s.kind == kind and s.count < ItemKinds.stack(kind):
			s.count += 1
			return
	belt.append({"kind": kind, "count": 1})


func gun_cursor() -> int:
	return GEAR_SLOTS.find(equipped) if equipped in ["handgun", "shotgun"] else -1


# IDs 0..2 identify weapons even as they move between equipped and stored.
# Pack wide cards first so a shotgun never straddles the row break.
func belt_cells() -> Array:
	var cards := []
	for i in 2:
		var kind: String = gear[GEAR_SLOTS[i]]
		if kind != "" and i != gun_cursor():
			cards.append({"cursor": i, "stack": -1, "units": ItemKinds.size(kind), "kind": kind})
	for i in belt.size():
		var kind: String = belt[i].kind
		cards.append({"cursor": GEAR_SLOTS.size() + i, "stack": i, "units": ItemKinds.size(kind), "kind": kind})
	var filled := {}
	var out := []
	for units in [2, 1]:
		var pos := 0
		for c in cards:
			if c.units != units:
				continue
			while filled.has(pos) or pos % GRID_COLS + units > GRID_COLS:
				pos += 1
			c.pos = pos
			out.append(c)
			for j in units:
				filled[pos + j] = true
			pos += units
	var empty := GEAR_SLOTS.size() + belt.size()
	for pos in BELT_UNITS:
		if not filled.has(pos):
			out.append({"cursor": empty, "stack": -1, "units": 1, "kind": "", "pos": pos})
			empty += 1
	out.sort_custom(func(a, b): return a.pos < b.pos)
	return out


func _move_cursor(pressed: int) -> void:
	var cards := belt_cells()
	var gun := gun_cursor()
	var row := -1
	var col := 0 if menu_at == gun else 3
	var width := 1
	if menu_at != gun and menu_at != 2:
		var index := cards.find_custom(func(c): return c.cursor == menu_at)
		if index < 0:
			menu_at = gun
			return
		var cell: Dictionary = cards[index]
		row = floori(cell.pos / float(GRID_COLS))
		col = cell.pos % GRID_COLS
		width = cell.units
	if pressed & Buttons.UP:
		row = maxi(-1, row - 1)
	elif pressed & Buttons.DOWN:
		row += 1
	elif pressed & Buttons.LEFT:
		col = 0 if row < 0 else col - 1
	elif pressed & Buttons.RIGHT:
		col = 3 if row < 0 else col + width
	else:
		return
	if row < 0:
		menu_at = gun if col < 3 else 2
	elif col >= 0 and col < GRID_COLS:
		var pos := row * GRID_COLS + col
		for c in cards:
			if pos >= c.pos and pos < c.pos + c.units:
				menu_at = c.cursor
				return


## The item kind under the inventory cursor, "" for an empty cell.
func menu_kind() -> String:
	if menu_at < 0:
		return ""
	if menu_at < GEAR_SLOTS.size():
		return gear[GEAR_SLOTS[menu_at]]
	var i := menu_at - GEAR_SLOTS.size()
	return belt[i].kind if i < belt.size() else ""


## Drop the selected stack behind her so turning back to the original pickup
## still works. Save the actual load of a gun, including an empty chamber.
func _drop_selected() -> void:
	var kind := menu_kind()
	if kind == "" or kind == room.get("light_item", ""):
		return
	var pos := Vector2(x, z)
	for angle in [PI, PI / 2, -PI / 2, 0.0]:
		var p := pos + Vector2(fx, fz).rotated(angle) * 0.48
		if Geom.inside(room.floor, p.x, p.y) and Geom.clear_line(room.obstacles, x, z, p.x, p.y) and not room.doors.any(func(d): return Geom.inside(d.zone, p.x, p.y)):
			pos = p
			break
	var it := {"kind": kind, "id": "", "pos": [pos.x, 0.0, pos.y], "yaw": float((drop_n * 67) % 360), "index": DROP_INDEX + drop_n}
	if menu_at < GEAR_SLOTS.size():
		var slot: String = GEAR_SLOTS[menu_at]
		if slot == "handgun":
			it["rounds"] = ammo
			ammo = 0
		elif slot == "shotgun":
			it["rounds"] = tube
			tube = 0
		_take(kind, 1)
		menu_at = gun_cursor() if slot != "melee" else 2
	else:
		var stack := menu_at - GEAR_SLOTS.size()
		it["count"] = int(belt[stack].count)
		belt.remove_at(stack)
		menu_at = mini(menu_at, GEAR_SLOTS.size() + belt_cells().size() - 1)
	drop_n += 1
	if not dropped.has(room_id):
		dropped[room_id] = []
	dropped[room_id].append(it.duplicate())
	items.append(it)
	events.append({"type": "item_dropped", "item": it})


func _menu_tick(pressed: int) -> void:
	if drop_confirm:
		pressed = Buttons.menu_dirs(pressed)
		if pressed & (Buttons.LEFT | Buttons.RIGHT):
			pick_yes = bool(pressed & Buttons.LEFT)
		if pressed & (INTERACT | Buttons.CANCEL | Buttons.SPECIAL | Buttons.START | Buttons.MAP):
			drop_confirm = false
			events.append({"type": "ask_close"})
			if pressed & INTERACT and pick_yes and not (pressed & Buttons.CANCEL):
				_drop_selected()
			pick_yes = true
		return
	if examine:
		if pressed & (INTERACT | Buttons.CANCEL | Buttons.ATTACK | Buttons.SPECIAL):
			examine = false
			events.append({"type": "examine_close"})
		return
	if pressed & Buttons.MAP and menu_tab != 0:
		menu_tab = 0
		events.append({"type": "menu_tab"})
		return
	if pressed & (Buttons.CANCEL | Buttons.START | Buttons.MAP):
		menu = false
		events.append({"type": "menu_close"})
		return
	if pressed & Buttons.TAB_L:
		menu_tab = (menu_tab + TABS.size() - 1) % TABS.size()
		events.append({"type": "menu_tab"})
	if pressed & Buttons.TAB_R:
		menu_tab = (menu_tab + 1) % TABS.size()
		events.append({"type": "menu_tab"})
	var q := pressed & Buttons.QUICK
	if TABS[menu_tab] != "inventory":   # elsewhere the D-pad moves the cursor (D-346)
		pressed = Buttons.menu_dirs(pressed)
	if TABS[menu_tab] == "settings":
		return   # the terminal handles the local settings directly
	if TABS[menu_tab] == "map":
		var direction := int(bool(pressed & (Buttons.RIGHT | Buttons.DOWN))) - int(bool(pressed & (Buttons.LEFT | Buttons.UP)))
		if direction:
			events.append({"type": "map_floor", "direction": direction})
		return
	if TABS[menu_tab] == "notes":
		if pressed & Buttons.UP:
			note_at = maxi(note_at - 1, 0)
		if pressed & Buttons.DOWN:
			note_at = mini(note_at + 1, maxi(notes.size() - 1, 0))
		return
	if TABS[menu_tab] != "inventory":
		return
	var n_gear: int = GEAR_SLOTS.size()
	_move_cursor(pressed)
	var kind := menu_kind()
	for b in QUICK_DIRS:   # a D-pad direction: the item under the cursor goes on it, or off it again (D-346)
		if q & b and kind != "":
			_set_quick(QUICK_DIRS[b], kind)
			return
	if pressed & Buttons.SPECIAL and kind != "" and kind != room.get("light_item", ""):
		drop_confirm = true
		pick_yes = false
		pick_t = pick_wait
		var amount := 1
		if menu_at >= n_gear:
			amount = int(belt[menu_at - n_gear].count)
		events.append({"type": "drop_prompt", "kind": kind, "amount": amount})
	elif pressed & Buttons.ATTACK and kind != "":
		examine = true
		events.append({"type": "examine_open", "kind": kind})
	elif pressed & INTERACT and kind != "":
		var slot: String = GEAR_SLOTS[menu_at] if menu_at < n_gear else ""
		if slot in GEAR_SLOTS:
			if not _toggle_gear(slot):
				events.append({"type": "menu_say", "key": "INV_STORE_FULL", "arg": kind})
				return
			events.append({"type": "menu_say", "key": "INV_EQUIPPED" if equipped != "" else "INV_UNEQUIPPED", "arg": kind})
		elif ItemKinds.heal(kind) > 0:   # a healing item (D-109): used up, unless she is at full life
			if hp >= MAX_HP:
				events.append({"type": "menu_say", "key": "INV_NO_NEED", "arg": kind})
			else:
				hp = mini(hp + ItemKinds.heal(kind), MAX_HP)
				hp_was = hp
				var stack := menu_at - n_gear
				belt[stack].count -= 1
				if belt[stack].count <= 0:
					belt.remove_at(stack)
					menu_at = mini(menu_at, n_gear + belt_cells().size() - 1)
				events.append({"type": "menu_say", "key": "INV_USED", "arg": kind})
				events.append({"type": "heal_used", "kind": kind})
				_trigger({"on": "use", "item": kind}, {"what": "item", "id": "", "kind": kind})
		else:   # anything else: what the events "she uses the item" say, if any
			_trigger({"on": "use", "item": kind}, {"what": "item", "id": "", "kind": kind})
			if _matched == 0:
				events.append({"type": "menu_say", "key": "INV_CANT_USE", "arg": kind})
		if not queue.is_empty():   # the events have something to show: the terminal closes for it
			menu = false
			events.append({"type": "menu_close"})


## Puts an item kind on a D-pad shortcut (D-346), off any other it was on; on
## the one it is already on, takes it off.
func _set_quick(dir: String, kind: String) -> void:
	if quick[dir] == kind:
		quick[dir] = ""
		events.append({"type": "menu_say", "key": "INV_QUICK_OFF", "arg": kind})
		return
	for d in quick:
		if quick[d] == kind:
			quick[d] = ""
	quick[dir] = kind
	events.append({"type": "menu_say", "key": "INV_QUICK_" + dir.to_upper(), "arg": kind})


## A new item that does something from a shortcut (a weapon, a healing or
## other single-use item) goes on the first free one, left, up, right (D-353).
## One she already had, or a key, is left as it is: so is one already on a
## shortcut (used up and found again, it is still there).
func _quick_auto(kind: String) -> void:
	if not ItemKinds.type(kind) in QUICK_AUTO or quick.values().has(kind):
		return
	for d in ["left", "up", "right"]:
		if quick[d] == "":
			quick[d] = kind
			events.append({"type": "quick_say", "dir": d, "key": "INV_QUICK_" + d.to_upper(), "arg": kind, "quiet": true})
			return


## A D-pad shortcut pressed in the room (D-346); the room does not wait. A
## weapon in its slot goes in hand or away, a healing item is used, anything
## else does what the events "she uses the item" say.
func _quick_use(dir: String) -> void:
	var kind: String = quick[dir]
	var say := func(key: String): events.append({"type": "quick_say", "dir": dir, "key": key, "arg": kind})
	if kind == "":
		say.call("QUICK_NONE_SET")
		return
	if not carries(kind):
		say.call("QUICK_NONE_LEFT")
		return
	for slot in GEAR_SLOTS:
		if gear[slot] == kind:
			if not _toggle_gear(slot):
				say.call("INV_STORE_FULL")
				return
			say.call("INV_EQUIPPED" if equipped != "" else "INV_UNEQUIPPED")
			return
	if ItemKinds.heal(kind) > 0:   # as from the inventory (D-109): used up, unless she is at full life
		if hp >= MAX_HP:
			say.call("INV_NO_NEED")
			return
		hp = mini(hp + ItemKinds.heal(kind), MAX_HP)
		hp_was = hp
		_take(kind, 1)
		say.call("INV_USED")
		events.append({"type": "heal_used", "kind": kind})
		_trigger({"on": "use", "item": kind}, {"what": "item", "id": "", "kind": kind})
		return
	_trigger({"on": "use", "item": kind}, {"what": "item", "id": "", "kind": kind})
	if _matched == 0:
		say.call("INV_CANT_USE")


## Use the same heading and target for launch and travel. The old wall
## trigger remains short so running beside scenery does not steal a kick.
func _try_run_kick(m: int) -> bool:
	var w := _stick(m)
	var face := Vector2(fx, fz) if w.is_empty() else Vector2(w[0], w[1])
	var best := INF
	var target = null
	for e in enemies:
		if e.lying() or not e.open():
			continue
		var d := Vector2(e.x - x, e.z - z)
		var dist := d.length()
		if dist < 0.001 or dist > kick_range:
			continue
		var alignment := face.dot(d) / dist
		if alignment < RUN_KICK_CONE or not Geom.clear_line(sight_walls, x, z, e.x, e.z):
			continue
		var score := dist + (1.0 - alignment) * 2.0
		if score < best:
			best = score
			target = e
	if target == null and Geom.clear_line(sight_walls, x, z, x + face.x * RUN_KICK_WALL, z + face.y * RUN_KICK_WALL):
		return false
	_begin("run_kick", m, target)
	return true


func gun_kind() -> String:
	return gear[equipped] if equipped in ["handgun", "shotgun"] else ""


func loaded(slot: String) -> int:
	return tube if slot == "shotgun" else ammo


func reserve(slot: String) -> int:
	return slugs if slot == "shotgun" else spare


func _lower_gun() -> void:
	aiming = false
	aim_t = 0
	aim_move = 0
	aim_at = -1
	if reload_t > 0:   # a reload cut short (a blow): no rounds go in (D-166)
		events.append({"type": "reload_cancel"})
	reload_t = 0
	slug_queue = 0


## The nearest standing enemy she has a clear line to (walls and tall props
## block it), or null (D-141).
func _shot_target():
	var best = null
	var near := INF
	for e in enemies:
		if not e.open():
			continue
		var d := Vector2(e.x - x, e.z - z).length()
		if d < near and Geom.clear_line(sight_walls, x, z, e.x, e.z):
			near = d
			best = e
	if best != null:
		return best
	for e in enemies:   # none on its feet: one on the floor (D-265)
		if not e.grounded():
			continue
		var p: Vector2 = e.body_at()
		var d := Vector2(p.x - x, p.y - z).length()
		if d < near and Geom.clear_line(sight_walls, x, z, p.x, p.y):
			near = d
			best = e
	return best


## Track the fall and the grounded body (D-265). Once the stand clip starts,
## shots use the upright hit area (D-304), though lying() lasts through the rise.
static func _aim_at_floor(e) -> bool:
	return e.lying() and not e.rising()


static func aim_spot(e) -> Vector2:
	return e.body_at() if _aim_at_floor(e) else Vector2(e.x, e.z)


## Where her locked aim points, for the view (x, height, z), or null when it
## is not on a body on the floor: she bends her aim down to it (D-265).
func aim_low():
	if not aiming or aim_at < 0:
		return null
	for e in enemies:
		if e.index == aim_at and not e.dead and _aim_at_floor(e):
			var p: Vector2 = e.body_at()
			return Vector3(p.x, LYING_AIM_Y, p.y)
	return null


## The enemy her aim is locked on (D-172), or null. When it dies the lock
## moves to the nearest visible candidate ahead. When it is gone from the room the
## lock ends, and she goes on facing as she did.
func _locked_target():
	if aim_at < 0:
		return null
	for e in enemies:
		if e.index == aim_at:
			if not e.dead:
				return e
			var next = _target_after(e)
			aim_at = next.index if next != null else -1
			if next != null:
				events.append({"type": "aim_switch"})
			return next
	aim_at = -1
	return null


## After a kill, never turn her around automatically. Manual switches can.
func _ahead_in_sight(p: Vector2) -> bool:
	return fx * (p.x - x) + fz * (p.y - z) > 0.0 and Geom.clear_line(sight_walls, x, z, p.x, p.y)


## The enemy in her sight nearest to `gone`, one on its feet before one on the
## floor (D-359), or null.
func _target_after(gone):
	var from: Vector2 = aim_spot(gone)
	var best = null
	var near := INF
	for e in enemies:
		if e == gone or not e.open() or not _ahead_in_sight(Vector2(e.x, e.z)):
			continue
		var d := Vector2(e.x, e.z).distance_to(from)
		if d < near:
			near = d
			best = e
	if best != null:
		return best
	for e in enemies:
		if e == gone or not e.grounded():
			continue
		var p: Vector2 = e.body_at()
		var d := p.distance_to(from)
		if d < near and _ahead_in_sight(p):
			near = d
			best = e
	return best


## The right stick moves the lock (D-172): to the next enemy in sight on that
## side as the camera shows it (`side` -1 left, 1 right), round to the far end
## when there is none. Measured from her target, or from her when she has none.
func _switch_target(side: float) -> void:
	var from = _locked_target()
	var ox: float = from.x if from != null else x
	var oz: float = from.z if from != null else z
	var basis := camera_basis(cam)
	var next = null
	var next_s := INF
	var far = null
	var far_s := 0.0
	for e in enemies:
		if e == from or not (e.open() or e.grounded()) or not Geom.clear_line(sight_walls, x, z, e.x, e.z):   # (bodies on the floor too, D-265)
			continue
		var along: float = ((e.x - ox) * basis[0] + (e.z - oz) * basis[1]) * side
		if along > 0.0 and along < next_s:
			next_s = along
			next = e
		if along <= 0.0 and (far == null or along < far_s):
			far_s = along
			far = e
	if next == null:
		next = far
	if next != null:
		aim_at = next.index
		events.append({"type": "aim_switch"})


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


## A tick with the gun up (D-141). She turns to her target, and the stick
## walks her any way round it, still facing it (D-364). With none, the stick
## turns her, and held the way she faces walks her forward. ATTACK fires,
## SPECIAL reloads.
func _aim_tick(m: int, pressed: int) -> void:
	moving = false
	running = false
	run_t = 0
	if aim_t == 0:   # the gun comes up: her aim locks on the nearest enemy in sight, and stays on it (D-172)
		var first = _shot_target()
		aim_at = first.index if first != null else -1
	aim_t += 1
	if reload_t > 0:   # reloading (D-166): she stands as she is, no turning, walking or firing
		aim_move = 0
		reload_t -= 1
		if equipped == "shotgun":
			# Each distinct press requests one insertion. Holding never repeats.
			if not m & AIM:
				slug_queue = 0
			elif pressed & Buttons.SPECIAL:
				var pending := 1 if reload_t >= LOAD_SLUG - SLUG_SEAT else 0
				var available := mini(slugs, ItemKinds.rounds(gun_kind()) - tube) - pending
				slug_queue = clampi(slug_queue + 1, 0, maxi(0, available))
			if pressed & Buttons.ATTACK and tube > 0:
				reload_t = 0
				slug_queue = 0
				events.append({"type": "reload_cancel"})
			elif reload_t == LOAD_SLUG - SLUG_SEAT:
				tube += 1
				slugs -= 1
				events.append({"type": "slug_loaded"})
			elif reload_t == 0:
				if slug_queue > 0 and slugs > 0 and tube < ItemKinds.rounds(gun_kind()):
					slug_queue -= 1
					reload_t = LOAD_SLUG
				else:
					slug_queue = 0
					events.append({"type": "reload_done"})
			return
		if reload_t == RELOAD_TICKS - RELOAD_SEAT:
			events.append({"type": "reload_seat"})
		if reload_t == 0:
			if not mags.is_empty():   # the fullest magazine she carries goes in (D-172)
				var most := 0
				for i in mags.size():
					if mags[i] > mags[most]:
						most = i
				ammo = mags[most]
				mags.remove_at(most)
			events.append({"type": "reload_done"})
		return
	if pressed & Buttons.AIM_L:
		_switch_target(-1.0)
	elif pressed & Buttons.AIM_R:
		_switch_target(1.0)
	var t = _locked_target()
	var w := _stick(m)
	if t != null:
		var spot := aim_spot(t)
		var to := Vector2(spot.x - x, spot.y - z)
		if to.length() > 0.001:
			to = to.normalized()
			_turn_toward(to.x, to.y, AIM_TURN)
	elif not w.is_empty():
		_turn_toward(w[0], w[1], turn_rate)
	aim_move = 0
	if not w.is_empty():
		var along: float = fx * w[0] + fz * w[1]
		if t != null:   # locked on: any way, facing it (D-364)
			var speed := GUN_WALK
			if along > 0.5:
				aim_move = 1
			elif along < -0.5:
				aim_move = -1
				speed = GUN_BACK
			else:
				aim_move = 2 if fx * w[1] - fz * w[0] > 0.0 else -2
				speed = GUN_STRAFE
			_try_move(w[0] * speed * DT, w[1] * speed * DT)
		elif along > 0.9:
			aim_move = 1
			_try_move(fx * GUN_WALK * DT, fz * GUN_WALK * DT)
	if absi(aim_move) == 2:   # her place in the sidestep clip, at the pace that matches its stride
		var tr: Array = root_motion().get("sidestep_right" if aim_move > 0 else "sidestep_left", [])
		var n := float(maxi(tr.size() - 1, 1))
		var stride: float = absf(tr[-1]) if not tr.is_empty() else 0.0
		aim_rate = GUN_STRAFE * n / (stride * 60.0) if stride > 0.001 else 1.0
		aim_pos = fmod(aim_pos + aim_rate, n)
	else:
		aim_pos = 0.0
	if equipped == "shotgun":
		var capacity := ItemKinds.rounds(gun_kind())
		if infinite_ammo:
			tube = capacity
		elif pressed & Buttons.SPECIAL and tube < capacity and slugs > 0 and shot_cool == 0:
			reload_t = LOAD_SLUG
			return
	elif infinite_ammo and gear.handgun != "":   # dev (D-302): never runs dry, so never needs a reload
		ammo = maxi(ammo, ItemKinds.rounds(gear.handgun))
	elif pressed & Buttons.SPECIAL and ammo < ItemKinds.rounds(gear.handgun) and not mags.is_empty():
		reload_t = RELOAD_TICKS
		var left := ammo   # the magazine in the gun falls with whatever is in it (D-172)
		ammo = 0
		var ev := {"type": "reload", "rounds": left}
		if left > 0:
			var it := _drop_magazine(left)
			ev["index"] = it.index
			ev["pos"] = it.pos
		events.append(ev)
		return
	if pressed & Buttons.ATTACK and aim_t >= AIM_READY and shot_cool == 0:
		if loaded(equipped) <= 0:
			shot_cool = SHOT_TICKS
			events.append({"type": "gun_empty"})
		else:
			_shoot(t)


## A magazine with `rounds` in it falls from the gun to the floor (D-172) and
## lies there as an item she can pick up again: under the gun, or at her feet
## when that is in a wall or a prop.
func _drop_magazine(rounds: int) -> Dictionary:
	var px := x + fx * DROP_AHEAD
	var pz := z + fz * DROP_AHEAD
	var ok := Geom.inside(room.floor, px, pz)
	for o in room.obstacles:
		if Geom.inside(o, px, pz):
			ok = false
	if not ok:
		px = x
		pz = z
	var it := {"kind": ItemKinds.ammo_kind(), "id": "", "pos": [px, 0.0, pz], "yaw": float((drop_n * 67) % 360),
		"rounds": rounds, "index": DROP_INDEX + drop_n}
	drop_n += 1
	if not dropped.has(room_id):
		dropped[room_id] = []
	dropped[room_id].append(it.duplicate())
	items.append(it)
	return it


## One shot (D-141), hitscan: straight at her target if she has one, else the
## way she faces. The first standing enemy on that line, with nothing in
## between, takes it.
func _shoot(t) -> void:
	if not infinite_ammo:
		if equipped == "shotgun":
			tube -= 1
		else:
			ammo -= 1
	shot_n += 1
	shot_cool = SLUG_TICKS if equipped == "shotgun" else SHOT_TICKS
	guard_t = 0   # a shot ends her guard, as an attack does (D-348)
	if t != null:
		var spot := aim_spot(t)
		var to := Vector2(spot.x - x, spot.y - z)
		if to.length() > 0.001:
			to = to.normalized()
			fx = to.x
			fz = to.y
	# The bullet's line runs from the gun, at her side, the way she faces (D-265).
	var gx := x - fz * GUN_SIDE
	var gz := z + fx * GUN_SIDE
	var struck = null
	var near := INF
	for e in enemies:
		if not e.open():
			continue
		var dx: float = e.x - gx
		var dz: float = e.z - gz
		var ahead: float = fx * dx + fz * dz
		if ahead <= 0.0 or ahead >= near or absf(fx * dz - fz * dx) > e.RADIUS + SHOT_SLACK:
			continue
		if Geom.clear_line(sight_walls, x, z, e.x, e.z):
			near = ahead
			struck = e
	# Locked on a body on the floor, her aim goes down to it (D-265): it takes
	# the shot unless one standing is in the way first.
	var low := false
	if t != null and t.grounded():
		var spot := aim_spot(t)
		var ahead := fx * (spot.x - x) + fz * (spot.y - z)
		if ahead > 0.0 and ahead < near and Geom.clear_line(sight_walls, x, z, spot.x, spot.y):
			near = ahead
			struck = t
			low = true
	# A protected body can catch a miss without shielding a valid target.
	var brush := Vector2.INF
	if struck == null:
		for e in enemies:
			var point := _contact_point(e, Vector2(gx, gz), near, SHOT_SLACK)
			if point == Vector2.INF:
				continue
			var distance := Vector2(fx, fz).dot(point - Vector2(gx, gz))
			if distance > 0.0 and distance < near:
				brush = point
				struck = e
				near = distance
	var thing := _thing_on_line(near)
	var blocked: bool = not thing.is_empty() and not thing.get("loose", false)
	if blocked:
		struck = null
	# Loose furniture reacts to the impact without shielding an enemy behind it.
	var loose := {} if blocked else _loose_on_line(gx, gz, near, struck == null)
	var travel := minf(40.0, near)
	if blocked:
		travel = Vector2(fx, fz).dot(Vector2(thing.x - x, thing.z - z))
	events.append({"type": "shot", "shotgun": equipped == "shotgun", "x": x, "z": z, "fx": fx, "fz": fz,
		"hit": struck != null, "travel": travel, "low": low and not blocked})
	if not thing.is_empty():
		_trigger({"on": "hit", "what": thing.what, "id": thing.id, "with": "shot"}, thing)
	if not loose.is_empty():
		_shoot_mesh(loose)
	if struck == null:
		return
	if brush != Vector2.INF:
		_body_contact(struck, brush, "shot")
		return
	var slug := equipped == "shotgun"
	var shield_contact: bool = not low and (not slug or struck.shield_raised()) and struck.shield_faces(Vector2(gx, gz))
	if shield_contact:
		if slug and Vector2(x, z).distance_squared_to(Vector2(struck.x, struck.z)) <= POINT_BLANK * POINT_BLANK:
			_break_officer_guard(struck, Zombie.Officer.SHOTGUN_SHOVE, true)
		else:
			_officer_block(struck, true)
		return
	if struck.rising():
		struck.nudge(self, Vector2(fx, fz))
	var hx: float = struck.x
	var hz: float = struck.z
	var blast: bool = slug and not low and Vector2(hx - x, hz - z).length() <= POINT_BLANK
	if low:   # a shot into a body on the floor counts as a blow there, as the leg sweep's does (D-138)
		var spot := aim_spot(struck)
		hx = spot.x
		hz = spot.y
		struck.take_ground_hit(self, Vector2(fx, fz))
	else:
		var damage := ItemKinds.damage(gun_kind())
		# Trained fighters take half slug damage, including point-blank launches.
		if slug and struck.base in ["alter_ego", "capoeira", "boxer"]:
			damage = ceili(damage * 0.5)
		if blast:
			struck.kick_down(x, z, damage)
		else:
			struck.take_hit(x, z, SHOT_PUSH * (2.0 if slug else 1.0), SHOT_STUN, damage)
			if slug:
				struck.react_to_slug()
		if struck.lying() and not struck.rising():
			struck.make_room(self, blast)
	# Where the bullet went in (D-303), for its spurt of blood: on the bullet's
	# line, at the body's near surface; chest high, or on the body on the floor.
	var impact: Array
	if low:
		impact = [hx - fx * BULLET_IN_LOW, LYING_AIM_Y, hz - fz * BULLET_IN_LOW]
	else:
		var off: float = fx * (struck.z - gz) - fz * (struck.x - gx)   # how far the line passes from its middle
		var along: float = fx * (struck.x - gx) + fz * (struck.z - gz) - sqrt(maxf(BULLET_IN * BULLET_IN - off * off, 0.0))
		impact = [gx + fx * along, BULLET_Y * struck.size / struck.SCALE, gz + fz * along]
	var body: Vector2 = struck.body_at()
	events.append({"type": "hit", "x": hx, "z": hz, "heavy": blast, "blast": blast, "ko": struck.lying() and not struck.rising() and not low, "dead": struck.dead, "shot": true, "low": low, "last": _last_down(struck), "impact": impact,
		"head_target": struck.index if struck == t else -1,
		"body_x": body.x, "body_z": body.y,
		"organic": struck.organic, "look": struck.look, "base": struck.base, "voice": struck.voice, "dx": fx, "dz": fz, "fx": struck.fx, "fz": struck.fz, "freeze": 0, "move": "shot"})


## Whether a door is locked: as placed in the editor, unless an event locked or unlocked it since.
func _locked(d: Dictionary, rid := "") -> bool:
	return bool(door_locks.get("%s/%s" % [room_id if rid == "" else rid, d.id], bool(d.get("locked", false))))


## How the map shows a door of room `rid` (D-308): "open", "locked" (locked for
## now: some event unlocks it) or "shut" (locked, and nothing ever unlocks it).
func door_state(rid: String, d: Dictionary) -> String:
	if dev_open.has(rid) or not _locked(d, rid):
		return "open"
	return "locked" if _unlockable(rid, str(d.id)) else "shut"


static var _unlocks := {}   # "room/door" -> true for every door some event unlocks (D-308)


## Whether any event, in any room or the Library, unlocks this door.
static func _unlockable(rid: String, door_id: String) -> bool:
	if _unlocks.is_empty():
		_unlocks["-"] = true   # (built once)
		var lists := [["", Library.events()]]
		for id in DirAccess.get_directories_at("res://assets/rooms/"):
			lists.append([id, RoomData.load_room(id).get("events", [])])
		for pair in lists:
			for ev in pair[1]:
				for a in (ev as Dictionary).get("do", []):
					if str(a.get("do", "")) == "unlock":
						var where := str(a.get("room", ""))
						_unlocks["%s/%s" % [where if where != "" else pair[0], a.get("door", "")]] = true
	return _unlocks.has("%s/%s" % [rid, door_id]) or _unlocks.has("/" + door_id)   # (a Library event names no room: any room's door of that id)


func _say(key: String, arg := "") -> void:
	dialog_ready_tick = tick + DIALOG_GUARD_TICKS
	message = key
	message_arg = arg
	moving = false
	running = false
	events.append({"type": "message", "key": key, "arg": arg})


## Whether something is up that the room waits behind.
func _modal() -> bool:
	return fade_out_t > 0 or cinematic != "" or pickup >= 0 or offer != "" or ask != "" or programs or menu or panel != "" or reading or message != ""


## --- Events (D-152) ---------------------------------------------------------
## An event: {when: {on, ...}, if: [condition, ...], do: [action, ...], once}.
##
## Something happened (`sig`: {on, ...}): every event whose trigger it is and
## whose conditions all hold puts its actions on the queue, in order. The action
## "stop" ends it there: no later event answers, and the usual thing (going
## through the door, picking the item up) does not happen.
## Returns true when the usual thing should not happen: an event said stop, or
## events are showing or still doing something.
##
## Triggers (`when.on`):
##   interact {what: door|mesh|prop|item, id}   the interact button on it (an item: its id or its kind)
##   hit {what: mesh|prop, id}                  a blow or a shot lands on it
##   pickup {item}                              she takes an item (its kind, a placed item's id, or "" for any)
##   use {item}                                 she uses an item from the terminal
##   enter_room / leave_room {room}             (room "" = this one, or any for a Library event)
##   enter_area / leave_area {area}
##   spawn_in_view {enemy}                  the opening camera or a cut reveals a named spawn
##   inspect_body {enemy}                      X near a defeated spawn
##   enemy_sees / enemy_dead {enemy}            (a spawn's id, "" for any)
##   room_clear                                 the last enemy here dies
##   panel_solved / panel_failed / panel_cancelled {panel}
##   cinematic_end {cinematic}
##   timer {timer}
##   var {var}                                  a variable changes
##   hp_below {hp}                              her life falls below it
##   death, start
func _trigger(sig: Dictionary, about: Dictionary) -> bool:
	var arrival: bool = sig.get("on", "") == "enter_room" and queue.is_empty()
	_stopped = false
	_matched = 0
	for pair in _all_events():
		var ev: Dictionary = pair[1]
		var once: bool = ev.get("once", false)
		if once and fired.has(pair[0]):
			continue
		if not _when(ev.get("when", {}), sig) or not _all_ok(ev.get("if", [])):
			continue
		_matched += 1
		ev_n += 1
		if once:
			fired[pair[0]] = true
		var keys := {}
		for a in ev.get("do", []):
			if a.get("do", "") == "stop":
				_stopped = true
				break
			for one in _each(a):
				queue.append([one, about, ev_n])
				if one.get("do") == "unlock" and one.get("room", "") in ["", room_id]:
					var conditions: Array = ev.get("if", [])
					if conditions.any(func(c): return _requires_lock(c, one.door)):
						for c in conditions:
							var kind := str(c.get("item", ""))
							if c.get("is") == "has" and not c.get("not", false) and ItemKinds.type(kind) == "key":
								keys[kind] = true
		# Separate event numbers let NO cancel just this take, even for multiple keys.
		for kind in keys:
			ev_n += 1
			queue.append([{"do": "ask", "text": "INV_DISCARD_KEY", "spent": true}, {"kind": kind}, ev_n])
			queue.append([{"do": "take", "item": kind, "count": count_of(kind)}, {}, ev_n])
		if _stopped:
			break
	var stopped := _stopped
	_pump(arrival)
	return stopped or _modal() or not queue.is_empty() or warp_t > 0


static func _requires_lock(c: Dictionary, id: String) -> bool:
	return c.get("is") == "state" and c.get("what") == "door" and c.get("id") == id and (c.get("state", "locked") == "locked") != bool(c.get("not", false))


## Recheck after the unlock and its message have run. Other requirements may
## become true later, so only retire a fired once-event or an opened lock.
func _key_needed(kind: String) -> bool:
	var sources := {"*": Library.events(), room_id: room.get("events", [])}
	for rid in DirAccess.get_directories_at("res://assets/rooms/"):
		if rid != room_id:
			sources[rid] = RoomData.load_room(rid).get("events", [])
	for rid in sources:
		var list: Array = sources[rid]
		for i in list.size():
			var ev: Dictionary = list[i]
			if ev.get("once", false) and fired.has("%s#%d" % [rid, i]):
				continue
			var conditions: Array = ev.get("if", [])
			var needed := _when(ev.get("when", {}), {"on": "use", "item": kind})
			var opened := false
			for c in conditions:
				if c.get("is") == "has" and c.get("item") == kind:
					needed = true
				var id := str(c.get("id", ""))
				if _requires_lock(c, id) and not door_locks.get("%s/%s" % [rid, id], true):
					opened = true
			if needed and not opened:
				return true
	return false


## An action naming several things (lists, D-203) as one action per thing, in order;
## queued one by one, so a cinematic or a panel for each comes after the last.
static func _each(a: Dictionary) -> Array:
	for k in a:
		if a[k] is Array:
			var out := []
			for v in a[k]:
				var one := a.duplicate()
				one[k] = v
				out.append_array(_each(one))
			return out
	return [a]


func _when(w: Dictionary, sig: Dictionary) -> bool:
	if w.get("on", "") != sig.on:
		return false
	for k in w:   # several things named (D-203): it answers to any of them
		if w[k] is Array:
			for v in w[k]:
				var one := w.duplicate()
				one[k] = v
				if _when(one, sig):
					return true
			return false
	match sig.on:
		"interact", "hit":
			if w.get("what", "") != sig.what:
				return false
			var id := str(w.get("id", ""))
			# An item or a mesh may be named by its type (D-318): one Library event for every relay chair.
			return id == sig.id or (sig.what in ["item", "mesh"] and id == str(sig.get("kind", "")))
		"pickup", "use":
			var it := str(w.get("item", ""))
			return it == "" or it == sig.item or (it == str(sig.get("id", "")))
		"enter_room", "leave_room":
			return str(w.get("room", "")) in ["", sig.room]
		"enter_area", "leave_area":
			return str(w.get("area", "")) == sig.area
		"spawn_in_view", "enemy_sees", "enemy_dead", "inspect_body":
			return str(w.get("enemy", "")) in ["", sig.enemy]
		"panel_solved", "panel_failed", "panel_cancelled":
			return str(w.get("panel", "")) == sig.panel
		"cinematic_end":
			return str(w.get("cinematic", "")) in ["", sig.cinematic]
		"timer":
			return str(w.get("timer", "")) == sig.timer
		"var":
			return str(w.get("var", "")) == sig["var"]
		"hp_below":
			return int(w.get("hp", 0)) > int(sig.to) and int(w.get("hp", 0)) <= int(sig.from)
	return true   # room_clear, death, start


func _all_ok(conds: Array) -> bool:
	for c in conds:
		if _ok(c) == bool(c.get("not", false)):
			return false
	return true


static func _cmp(a: int, op: String, b: int) -> bool:
	match op:
		"!=":
			return a != b
		"<":
			return a < b
		"<=":
			return a <= b
		">":
			return a > b
		">=":
			return a >= b
	return a == b


## Conditions (`is`), each turned round by `not`:
##   has {item, count}       she carries it (her armor: she wears it)
##   equipped {item}         it is the weapon in her hand
##   var {var, op, value}    a variable compared with a number (never set = 0)
##   state {what: door|mesh, id, state}   a door "locked" or "unlocked"; a mesh in that state
##   enemies {op, value}     enemies alive in the room
##   visits {op, value}      times she has come into the room (this visit counts)
##   hp {op, value}          her life
func _ok(c: Dictionary) -> bool:
	match c.get("is", ""):
		"has":
			var kind := str(c.get("item", ""))
			if ItemKinds.worn(kind):
				return armored
			return count_of(kind) >= maxi(int(c.get("count", 1)), 1)
		"equipped":
			return equipped != "" and gear.get(equipped, "") == str(c.get("item", ""))
		"var":
			return _cmp(int(vars.get(str(c.get("var", "")), 0)), str(c.get("op", "==")), int(c.get("value", 1)))
		"state":
			if c.get("what", "") == "door":
				for d in room.doors:
					if d.id == c.get("id", ""):
						return _locked(d) == (c.get("state", "locked") == "locked")
				return false
			for m in meshes:
				if str(m.get("id", "")) == str(c.get("id", "")):
					return mesh_state(m) == str(c.get("state", ""))
			return false
		"enemies":
			return _cmp(enemies.filter(func(e): return not e.dead).size(), str(c.get("op", "==")), int(c.get("value", 0)))
		"visits":
			return _cmp(int(visits.get(room_id, 0)), str(c.get("op", "==")), int(c.get("value", 1)))
		"hp":
			return _cmp(hp, str(c.get("op", "<")), int(c.get("value", 0)))
		"relays":   # bodies lost so far (D-288): corruption
			return _cmp(relays, str(c.get("op", ">=")), int(c.get("value", 1)))
	return true


## Does what is on the queue, in order, until something that takes time is up:
## a window the room waits behind, a wait, a door, a move to another room.
func _pump(arrival := false) -> void:
	if _pumping:
		return
	_pumping = true
	while not queue.is_empty() and not _modal():
		# Select the arrival painting under black. Never skip past other actions.
		if door_t > 0 or warp_t > 0:
			if not arrival or queue[0][0].get("do", "") != "backdrop":
				break
		var q: Array = queue.pop_front()
		_doing = int(q[2])
		_do(q[0], q[1])
	_pumping = false


## Takes what is left of the event being done off the queue, and returns it.
func _rest_of_event() -> Array:
	var rest: Array = queue.filter(func(q): return int(q[2]) == _doing)
	queue = queue.filter(func(q): return int(q[2]) != _doing)
	return rest


## Actions (`do`). `about` is what the event was about ({what, id, kind}).
## A field naming several things (a list, D-203) does the action to each.
##   message {text, arg}      a message box (text: a line, or a translation key; arg: an item kind named in it)
##   read {text, note, preview}   optional subject shown beside the text
##   offer {item}             the pickup window offers it: YES gives it, NO ends the event there
##   ask {text, no_var}       a YES / NO question: YES goes on, NO ends the event there (and sets no_var to 1)
##   give / take {item, count}
##   lock / unlock {door, room}
##   state {mesh, state, room}
##   spawn / remove {enemy}   switches an enemy spawn of this room on or off
##   emitter_on / emitter_off {emitter, room}   a particle emitter (D-202)
##   set / add {var, value}
##   cinematic {cinematic}    panel {panel}
##   sound {file}             music {track, cue?, relay_hold?}   ("" = the usual music)
##   camera {cam}             holds the picture on that camera ("" lets go)
##   backdrop {set}           this room's painting set ("" = the usual paintings)
##   heal / hurt {value}
##   turn_away                she turns her back to what the event is about (D-339)
##   move {room, spawn}       control {on}
##   programs                 the neural training's programs menu (D-257)
##   sync {spawn}             a relay node: a new body wakes at that spawn from now on; the game is saved (D-288)
##   timer {timer, seconds}   wait {seconds}
##   end                      the game ends
func _do(a: Dictionary, about: Dictionary) -> void:
	match a.get("do", ""):
		"message":
			if str(a.get("text", "")) != "":
				_say(str(a.text), str(a.get("arg", "")))
		"read":
			var kind := str(about.get("kind", ""))
			var display := _dialog_state(about)
			var preview := str(a.get("preview", ""))
			if preview != "":
				kind = preview
				display = {}
			elif kind == "" and bool(a.get("note", true)):
				kind = "paper"
			var notice := _notice_fields(a)
			if bool(a.get("note", true)):
				_note(kind, str(a.get("text", "")), str(notice.get("subject", "")))
			_read(kind, str(a.get("text", "")), "", display.get("look", "same"), display.get("anim", ""), notice)
		"offer":
			var kind := str(a.get("item", ""))
			if not room_for(kind):   # no room for it (D-090): she says so, and the event ends there
				_rest_of_event()
				_read(kind, "", "INV_NO_ROOM" if ItemKinds.slot(kind) == "belt" or not carries(kind) else "INV_SLOT_FULL")
			else:
				alternate = str(a.get("alternate", "")) if ItemKinds.type(kind) == "armor" else ""
				third = str(a.get("third", "")) if alternate != "" else ""
				suit_index = 0
				offer = kind
				pick_yes = true
				pick_t = 0
				moving = false
				running = false
				events.append({"type": "pickup_open", "kind": kind, "alternate": alternate, "third": third})
		"ask":   # a YES / NO question (D-201), beside the thing the event is about
			var kind := str(about.get("kind", ""))
			var spent := bool(a.get("spent", false))
			if spent and (count_of(kind) == 0 or _key_needed(kind)):
				_rest_of_event()
				return
			var display := _dialog_state(about)
			ask = str(a.get("text", "")) if str(a.get("text", "")) != "" else "?"
			ask_no = str(a.get("no_var", ""))
			pick_yes = not spent
			pick_t = 0
			moving = false
			running = false
			events.append({"type": "ask_open", "kind": kind, "text": ask, "look": display.get("look", "same"), "anim": display.get("anim", ""), "source": about.get("id", "")})
		"give":
			_give(str(a.get("item", "")), maxi(int(a.get("count", 1)), 1), {})
		"take":
			_take(str(a.get("item", "")), maxi(int(a.get("count", 1)), 1))
		"emitter_on", "emitter_off":   # a particle emitter (D-202), in this room or another
			var where := str(a.get("room", ""))
			emitter_on["%s/%s" % [where if where != "" else room_id, a.get("emitter", "")]] = a.do == "emitter_on"
		"lock", "unlock":
			var where := str(a.get("room", ""))
			door_locks["%s/%s" % [where if where != "" else room_id, a.get("door", "")]] = a.do == "lock"
		"state":
			var where := str(a.get("room", ""))
			mesh_states["%s/%s" % [where if where != "" else room_id, a.get("mesh", "")]] = str(a.get("state", ""))
			if where in ["", room_id]:
				_refresh_blocks()
		"spawn", "remove":
			_switch_enemy(str(a.get("enemy", "")), a.do == "spawn")
		"wake":   # an enemy lying in wait gets up (D-197)
			for e in enemies:
				if e.id == str(a.get("enemy", "")):
					var skip := clampi(int(a.get("rise_skip", 0)), 0, 99)
					if skip > 0 and e.asleep and e.base == "zombie":
						# A cinematic may skip the prone pose that pushed the spawn away from a wall.
						var origin: Array = room.enemies[e.index].pos
						var reach: float = e.fall_len * (1.0 - skip / 100.0)
						var safe := Geom.push_pill(room.floor, room.obstacles, origin[0], origin[1],
							0.0, 0.0, -e.fx * reach, -e.fz * reach, Zombie.FALL_R)
						e.x = safe[0]
						e.z = safe[1]
					e.wake(skip)
		"set", "add":
			var name := str(a.get("var", ""))
			var old := int(vars.get(name, 0))
			vars[name] = int(a.get("value", 1)) + (old if a.do == "add" else 0)
			if int(vars[name]) != old:
				_trigger({"on": "var", "var": name}, about)
		"fade_out":
			fade_out_t = FADE_OUT_TICKS
			moving = false
			running = false
		"cinematic":
			if a.get("default_only", false) and costume != "":
				return
			var id := str(a.get("cinematic", ""))
			if not Library.cinematic(id).is_empty():
				cinematic = id
				cine_t = 0
				moving = false
				running = false
				events.append({"type": "cinematic_open", "id": id})
				var line := str(Library.cinematic(id).get("line", ""))
				if line != "":   # its line first, over the dimmed room; X starts it (D-327)
					cine_line = true
					_say(line)
		"panel":
			var id := str(a.get("panel", ""))
			if panel_def(id).get("type", "keypad") == "keypad" and not panel_def(id).is_empty():
				panel = id
				pin = ""
				pad_at = 4
				moving = false
				running = false
				events.append({"type": "keypad_open", "length": str(panel_def(id).get("code", "")).length()})
		"sound":
			events.append({"type": "sound", "file": str(a.get("file", ""))})
		"music":
			var track := str(a.get("track", ""))
			if track != "" and bool(a.get("cue", false)):
				var hold := float(a.get("relay_hold", 0.0))
				if dead_t == SIGNAL_LOST_TICK and hold > 0.0:
					signal_lost_until = tick + ceili(hold / DT)
				events.append({"type": "music_cue", "track": track})
			else:
				music = track
		"camera":
			forced_cam = str(a.get("cam", ""))
		"backdrop":
			if str(a.get("set", "")) == "":
				backdrops.erase(room_id)
			else:
				backdrops[room_id] = str(a.set)
			events.append({"type": "backdrop"})
		"place_player":
			var sp := str(a.get("spawn", ""))
			if room.spawns.has(sp):
				_place_at_spawn(sp)
				moving = false
				move_speed = 0.0
				hold_cam = -1
				hold_mask = 0
				hold_angles.clear()
				prev_cam = -1
				cut_cool = 0
				cut_wait = 0
				cam = _camera_at(-1)
		"turn_away":   # she turns her back to what the event is about (D-339): up from the save chair
			if about.has("x") and about.has("z"):
				var away := Vector2(x - float(about.x), z - float(about.z))
				if away.length() > 0.001:
					away = away.normalized()
					fx = away.x
					fz = away.y
		"heal":
			hp = mini(hp + int(a.get("value", 0)), MAX_HP)
			hp_was = hp
		"hurt":
			if dead_t == 0 and not god:
				var was_injured := injured()
				hp = maxi(hp - int(a.get("value", 0)), 0)
				if hp <= 0 or (not was_injured and injured()):
					events.append({"type": "vitals", "dead": hp <= 0})
				if hp <= 0:
					action = ""
					dead_t = 1
		"move":
			var to := str(a.get("room", ""))
			var there: Dictionary = RoomData.load_room(to) if to != "" else {}
			if there.get("spawns", {}).has(a.get("spawn", "")):
				warp = [to, str(a.spawn)]
				warp_t = WARP_TICKS
		"costume":
			costume = str(a.get("body", ""))
		"control":
			control = bool(a.get("on", true))
		"programs":
			_open_programs()
		"sync":   # a relay node (D-288): a new body wakes here from now on, and the game is saved
			var sp := str(a.get("spawn", ""))
			if program == "" and room.spawns.has(sp):
				relay_room = room_id
				relay_spawn = sp
				events.append({"type": "save"})
		"timer":
			timers[str(a.get("timer", ""))] = maxi(int(float(a.get("seconds", 1.0)) * 60.0), 1)
		"wait":
			var rest := _rest_of_event()   # only this event waits: the room and the other events go on
			if not rest.is_empty():
				later.append([maxi(int(float(a.get("seconds", 1.0)) * 60.0), 1), rest])
		"end":
			events.append({"type": "game_end"})


## A puzzle panel by id: one of this room's ("panels" in its room.json), else the Library's.
func panel_def(id: String) -> Dictionary:
	var own = room.get("panels", {}).get(id)
	return own if typeof(own) == TYPE_DICTIONARY else Library.panel(id)


## She gets `n` of an item kind (an event's give, or what she picked up; `src`
## is the placed item). Her armor is put on, ammo joins her spare rounds, a
## document goes to her notes, anything else to its slot or the belt.
func _give(kind: String, n: int, src: Dictionary) -> void:
	match ItemKinds.type(kind):
		"armor":
			if not armored:
				armored = true
				events.append({"type": "armor_on"})
		"ammo":   # a magazine: as full as it was dropped, or full (D-172)
			for i in n:
				var r := int(src.get("rounds", ItemKinds.rounds(kind)))
				if ItemKinds.uses_slugs(kind):
					slugs += maxi(0, r)
				elif r > 0:
					mags.append(r)
		"document":
			_note(kind, ItemKinds.text(kind))
		_:
			var new := not carries(kind)
			for i in n:
				if room_for(kind):
					_store(kind)
			if src.has("rounds") and new and carries(kind):
				if ItemKinds.slot(kind) == "handgun":
					ammo = int(src.rounds)
				elif ItemKinds.slot(kind) == "shotgun":
					tube = int(src.rounds)
			if new and carries(kind):
				_quick_auto(kind)
	_trigger({"on": "pickup", "item": kind, "id": str(src.get("id", ""))}, {"what": "item", "id": str(src.get("id", "")), "kind": kind})


## She loses up to `n` of an item kind: off the belt, out of its slot, or her armor off.
func _take(kind: String, n: int) -> void:
	if ItemKinds.worn(kind):
		if armored:
			armored = false
			_lower_gun()
			events.append({"type": "armor_off"})
		return
	for i in range(belt.size() - 1, -1, -1):
		if n > 0 and belt[i].kind == kind:
			var part := mini(n, int(belt[i].count))
			belt[i].count -= part
			n -= part
			if belt[i].count <= 0:
				belt.remove_at(i)
	for k in gear:
		if n > 0 and gear[k] == kind:
			gear[k] = ""
			n -= 1
			if equipped == k:
				equipped = ""
				_lower_gun()


## An event switches one of this room's enemy spawns on or off, by its id.
func _switch_enemy(id: String, on: bool) -> void:
	var specs: Array = room.get("enemies", [])
	for i in specs.size():
		if str(specs[i].get("id", "")) != id:
			continue
		enemy_on["%s/%d" % [room_id, i]] = on
		var at := -1
		for j in enemies.size():
			if enemies[j].index == i:
				at = j
		if on and at < 0 and not killed.get(room_id, []).has(i):
			_add_enemy(i, specs[i])
			events.append({"type": "enemies"})
		elif not on and at >= 0:
			enemies.remove_at(at)
			aim_at = -1
			events.append({"type": "enemies"})


## How long a cinematic lasts, in ticks.
func cinematic_ticks() -> int:
	var p: Array = Library.cine_phases(Library.cinematic(cinematic))   # pan, then a blurred change of picture and a pan back (D-226)
	return p[0] + 2 * p[1] + p[2]


func _cinematic_tick(pressed: int) -> void:
	var c: Dictionary = Library.cinematic(cinematic)
	if cine_line:   # its opening line waits for X (or a strike button), then it plays (D-327)
		if tick >= dialog_ready_tick and pressed & (INTERACT | Buttons.ATTACK | Buttons.SPECIAL):
			cine_line = false
			message = ""
			message_arg = ""
			events.append({"type": "message_close"})
			events.append({"type": "cinematic_start"})
		return
	var total := cinematic_ticks()
	var done := false
	if c.get("kind", "scroll") == "scroll":   # it pans, then waits for the button (D-125)
		if pressed & INTERACT:
			if cine_t < total:
				cine_t = total
				return
			done = true
	elif pressed & INTERACT and (bool(c.get("skip", true)) or bool(c.get("loop", false))):
		done = true
	elif cine_t >= total and not bool(c.get("loop", false)):
		done = true
	if done:
		end_cinematic()
		return
	cine_t = mini(cine_t + 1, total) if c.get("kind", "scroll") == "scroll" else cine_t + 1


## The keypad (D-085, D-091), a puzzle panel (D-152): directions move between
## keys (wrapping), A presses one. The typed code is checked on OK: right
## closes it and its "solved" events happen; wrong flashes and clears (and its
## "failed" events happen once it is closed). X clears, B or CANCEL leaves.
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
				var id := panel
				if pin == str(panel_def(id).get("code", "")):
					panel = ""
					pin = ""
					events.append({"type": "keypad_ok"})
					_trigger({"on": "panel_solved", "panel": id}, {})
					return
				pin = ""
				events.append({"type": "keypad_wrong"})
				_trigger({"on": "panel_failed", "panel": id}, {})
				return
			_:
				if pin.length() < PIN_MAX:
					pin += k
				events.append({"type": "keypad_key"})
	if leave:
		var id := panel
		panel = ""
		pin = ""
		events.append({"type": "keypad_close"})
		_trigger({"on": "panel_cancelled", "panel": id}, {})


## A window is up that waits for the player (D-176): a cinematic, the pickup
## window, the terminal, a puzzle panel, something to read or a message. The
## room waits, and the view holds everything in it still.
func waiting() -> bool:
	return fade_out_t > 0 or cinematic != "" or pickup >= 0 or offer != "" or ask != "" or programs or menu or panel != "" or reading or message != ""


## --- The neural training (D-257) ---------------------------------------------

## The menu's lines: the Library's program ids in order, then "" for Quit simulation.
static func program_options() -> Array:
	return Library.ids("programs") + [""]


## The programs offered (D-347): one with `after` in the Library only once
## that program has been beaten; then "" for Quit simulation.
func offered_programs() -> Array:
	return program_options().filter(func(id: String) -> bool:
		var after := str(Library.program(id).get("after", "")) if id != "" else ""
		return after == "" or beaten.has(after))


## The window's lines as it stands: between waves "reload", "difficulty" (D-280) and "" (D-261).
func prog_options() -> Array:
	return ["reload", "difficulty", ""] if wave_menu else offered_programs()


func program_enemy(id: String) -> String:
	if id == "" or id in ["reload", "difficulty"]:
		return ""
	var def := Library.program(id)
	if not def.get("choose_enemy", false) or def.get("enemies", []).size() != 1:
		return ""
	var choice: String = prog_choices.get(id, "")
	return choice if choice != "" and not Library.enemy(choice).is_empty() else def.enemies[0].kind


func _open_programs(between_waves := false) -> void:
	programs = true
	wave_menu = between_waves
	prog_at = 0
	prog_t = 0
	moving = false
	running = false
	events.append({"type": "programs_open", "wave": between_waves})


## UP / DOWN choose a line, INTERACT takes it: a program starts (again), or
## Quit simulation brings her back (or just closes the menu outside one).
func _programs_tick(pressed: int) -> void:
	if prog_t < pick_wait:
		prog_t += 1
		return
	var n := prog_options().size()
	if pressed & Buttons.UP:
		prog_at = (prog_at + n - 1) % n
	elif pressed & Buttons.DOWN:
		prog_at = (prog_at + 1) % n
	elif pressed & (Buttons.LEFT | Buttons.RIGHT):
		var selected: String = prog_options()[prog_at]
		var current := program_enemy(selected)
		if current != "":
			var roster := Library.ids("enemies")
			var direction := 1 if pressed & Buttons.RIGHT else -1
			if not roster.is_empty():
				prog_choices[selected] = roster[posmod(roster.find(current) + direction, roster.size())]
	if not pressed & INTERACT:
		return
	programs = false
	events.append({"type": "programs_close"})
	var id: String = prog_options()[prog_at]
	wave_menu = false
	if id == "difficulty":   # the programs again, on the one under way (D-280)
		_open_programs()
		prog_at = maxi(offered_programs().find(program), 0)
		return
	if id == "reload":   # the next wave after the countdown (D-261)
		wave_t = WAVE_TICKS
	elif id != "":
		_start_program(id)
	elif program != "":
		_end_program()


func _start_program(id: String) -> void:
	var def := Library.program(id)
	if def.is_empty() or not RoomData.load_room(str(def.get("room", ""))).get("spawns", {}).has(def.get("spawn", "")):
		return
	if program == "":   # her real self waits outside
		prog_back = {"room": room_id, "at": [x, z, fx, fz]}
		for k in PROG_KEPT:
			var v = get(k)
			prog_back[k] = v.duplicate(true) if typeof(v) in [TYPE_DICTIONARY, TYPE_ARRAY] else v
	program = id
	wave_t = 0
	wave_n = 1
	wave_pause = 0
	belt = []
	gear = {"handgun": "", "melee": "", "shotgun": ""}
	quick = EMPTY_QUICK.duplicate()
	equipped = ""
	ammo = 0
	tube = 0
	slugs = 0
	mags = []
	hp = MAX_HP
	danger_hits = 0
	_revive()
	warp = [str(def.room), str(def.spawn)]
	warp_t = WARP_TICKS
	events.append({"type": "program_start", "id": id})


func _end_program() -> void:
	prog_left = str(Library.program(program).get("room", room_id))
	program = ""
	wave_t = 0
	wave_pause = 0
	for k in PROG_KEPT:
		if prog_back.has(k):
			var v = prog_back[k]
			set(k, v.duplicate(true) if typeof(v) in [TYPE_DICTIONARY, TYPE_ARRAY] else v)
	_revive()
	warp = [str(prog_back.get("room", room_id)), "", prog_back.get("at", [x, z, fx, fz])]
	warp_t = WARP_TICKS
	prog_back = {}
	events.append({"type": "program_end"})


## Back on her feet, nothing under way (a program starts or ends).
func _revive() -> void:
	dead_t = 0
	dead_said = false
	hurt = 0
	hurt_chain = 0
	guard_t = 0
	blocking = false
	block_bar = 0.0
	block_rest = 0
	floored = 0
	freeze = 0
	knock = 0.0
	action = ""
	queued = ""
	focus_t = 0
	hp_was = hp


## A room's own state as if she had never been in it: its dead, taken and
## dropped things, and the spawns events switched (a program's room, D-257).
func _wipe_room(id: String) -> void:
	fallen_rooms.erase(id)
	killed.erase(id)
	wanderers.erase(id)
	taken.erase(id)
	dropped.erase(id)
	for d in [dead_exits, enemy_on, awakened]:
		for k in d.keys():
			if str(k).begins_with(id + "/"):
				d.erase(k)


## The pickup window (D-057): LEFT / RIGHT choose YES or NO, INTERACT settles
## it. It offers an item lying in the room, or one an event offers.
func _pickup_tick(pressed: int) -> void:
	if pick_t < pick_wait:   # not yet (D-173): the view shows a bar filling where YES / NO will be
		pick_t += 1
		return
	if alternate != "":
		var direction := int(bool(pressed & Buttons.RIGHT)) - int(bool(pressed & Buttons.LEFT))
		suit_index = clampi(suit_index + direction, 0, 1 if third == "" else 2)
	elif pressed & Buttons.LEFT:
		pick_yes = true
	elif pressed & Buttons.RIGHT:
		pick_yes = false
	if alternate != "" and pressed & Buttons.CANCEL:
		events.append({"type": "pickup_leave", "kind": offer})
		offer = ""
		alternate = ""
		third = ""
		suit_index = 0
		_rest_of_event()
		return
	if not pressed & INTERACT:
		return
	if ask != "":   # an event's question (D-201): YES goes on with the event; NO ends it there, and can set a variable
		ask = ""
		events.append({"type": "ask_close", "yes": pick_yes})
		if not pick_yes:
			_rest_of_event()
			if ask_no != "":
				_do({"do": "set", "var": ask_no, "value": 1}, {})
		ask_no = ""
		return
	if offer != "":   # an event's offer: NO ends the event there
		var kind := offer
		offer = ""
		if loot_source != null:
			if pick_yes:
				loot_source.loot = ""
			loot_source = null
		if alternate != "":
			costume = ["", alternate, third][suit_index]
			third = ""
			suit_index = 0
			alternate = ""
			pick_yes = true
		if pick_yes:
			events.append({"type": "pickup_take", "kind": kind})
			_give(kind, 1, {})
		else:
			events.append({"type": "pickup_leave", "kind": kind})
			_rest_of_event()
		return
	var it: Dictionary = items[pickup]
	if pick_yes:
		var amount := maxi(int(it.get("count", 1)), 1)
		var remaining := 0
		if it.index >= DROP_INDEX:   # the live room holds copies of saved drops
			if amount > 1 and ItemKinds.slot(it.kind) == "belt":
				remaining = maxi(0, amount - _belt_space(it.kind))
			if remaining > 0:
				it.count = remaining
				for drop in dropped[room_id]:
					if drop.index == it.index:
						drop.count = remaining
						break
			else:
				dropped[room_id] = dropped.get(room_id, []).filter(func(d): return d.index != it.index)
		else:
			if not taken.has(room_id):
				taken[room_id] = []
			taken[room_id].append(it.index)
		if remaining == 0:
			items.remove_at(pickup)
		pickup = -1
		events.append({"type": "pickup_take", "kind": it.kind})
		_give(it.kind, amount - remaining, it)
	else:
		pickup = -1
		events.append({"type": "pickup_leave", "kind": it.kind})


## The things blows and shots count on: the 3D meshes and static meshes an
## event "it is hit" answers to. [{what, id, kind, x, z, hx, hz}]
func _hit_things() -> Array:
	var out: Array = []
	for m in meshes:
		if (_hittable.has("mesh/" + str(m.get("id", ""))) or _hittable.has("mesh/" + str(m.kind))) and _mesh_there(m):
			var half := _half_block(m)
			out.append({"what": "mesh", "id": str(m.id), "kind": m.kind, "loose": m.get("dynamic", false), "x": m.pos[0], "z": m.pos[2], "hx": maxf(half.x, 0.2), "hz": maxf(half.y, 0.2)})
	for pr in room.get("props", []):
		if _hittable.has("prop/" + str(pr.get("name", ""))):
			out.append({"what": "prop", "id": str(pr.name), "kind": "", "x": pr.pos[0], "z": pr.pos[2], "hx": pr.size[0] / 2.0, "hz": pr.size[2] / 2.0})
	return out


## The nearest such thing a bullet meets before `limit` metres along the way she faces, or {}.
func _thing_on_line(limit: float) -> Dictionary:
	var best := {}
	var far := minf(limit, 40.0)
	for t in _hit_things():
		var box := [[t.x - t.hx, t.z - t.hz], [t.x + t.hx, t.z - t.hz], [t.x + t.hx, t.z + t.hz], [t.x - t.hx, t.z + t.hz]]
		var ahead: float = fx * (t.x - x) + fz * (t.z - z)
		if ahead <= 0.0 or ahead >= far or Geom.clear_line([box], x, z, x + fx * 40.0, z + fz * 40.0):
			continue
		far = ahead
		best = t
	return best


## A strike that met no enemy lands on the first such thing inside its box.
func _strike_things(blow: int) -> void:
	var s: Dictionary = STRIKE[action]
	for t in _hit_things():
		var dx: float = t.x - x
		var dz: float = t.z - z
		var r: float = maxf(t.hx, t.hz)
		var ahead: float = fx * dx + fz * dz
		if ahead < -HIT_BACK or ahead > s.reach + r or absf(fx * dz - fz * dx) > s.width + r:
			continue
		hit_win = blow
		hit_t = action_t
		opening_kick = false
		_trigger({"on": "hit", "what": t.what, "id": t.id, "with": "strike"}, t)
		return


## The strike button whose chain `move` is in, or 0.
static func chain_of(move: String) -> int:
	for b in CHAINS:
		if move in CHAINS[b]:
			return b
	return 0


func _begin(name: String, m: int, kick_target = null) -> void:
	guard_t = 0   # her own attack ends the guard (D-348)
	var ending := dodge != "" and perfect and dodge_ticks(dodge) - dodge_t <= EVADE_BUFFER
	if action == "" and (drop_t > 0 or ending):
		if name == "kick1":
			name = "drop_kick"
		elif name == "punch1":
			name = "punch_elbow"
	drop_t = 0
	# A new string, or a follow-up that changes chain (D-235).
	switched = action != "" and chain_of(action) != 0 and chain_of(name) != 0 and chain_of(name) != chain_of(action) or (action != "" and switched)
	opening_kick = name == "kick1" and action == ""
	if action == "":
		melee_target = guard_index
	if m & DIRS:
		melee_target = -1
	# A counter goes for the enemy whose blow she slipped or parried (D-358),
	# unless the stick was pushed anew since: the direction held from the dodge
	# doesn't aim it.
	var slip = null
	if action == "" and (counter_t > 0 or name in ["drop_kick", "punch_elbow"]) and slip_index >= 0 and not (m & DIRS != 0 and dir_tick > slip_tick):
		for e in enemies:
			if e.index == slip_index and e.open():
				slip = e
	evade_t = 0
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
	var w := _stick(m)
	if slip != null:
		var to := Vector2(slip.x - x, slip.z - z)
		if to.length() > 0.001:
			to = to.normalized()
			fx = to.x
			fz = to.y
		melee_target = slip.index
		w = []
	elif w.size() > 0:   # strike where the stick points
		fx = w[0]
		fz = w[1]
	lunge = 0.0
	if name == "run_kick":
		if kick_target != null:
			var delta := Vector2(kick_target.x - x, kick_target.z - z)
			var face := delta.normalized()
			fx = face.x
			fz = face.y
			melee_target = kick_target.index
			# Add only the distance the baked leap and extended leg cannot cover.
			var travel := _root_at(root_motion().get(name, []), attacks[name].clip[0])
			lunge = maxf(0.0, delta.length() - travel - STRIKE[name].limb - STEP_GAP)
	elif name in ["drop_kick", "punch_elbow"]:
		var travel := _root_at(root_motion().get(name, []), attacks[name].clip[0])
		var approach := ELBOW_STEP if name == "punch_elbow" else DROP_STEP
		var gap := _aim(STRIKE[name].reach + travel + approach, not w.is_empty())
		if gap > 0.0:
			lunge = clampf(gap - travel - STRIKE[name].limb - STEP_GAP, 0.0, approach)
	elif name in ["sweep", "hammer"]:   # at the body on the floor (D-138): she turns to its nearest part and steps in if the foot would fall short
		var g := _ground_target(Vector2(fx, fz))
		if not g.is_empty():
			var to: Vector2 = g[2] - Vector2(x, z)
			if to.length() > 0.001:
				to = to.normalized()
				fx = to.x
				fz = to.y
			if name == "hammer":
				# Close the shorter reach of the fist during the crouch.
				lunge = clampf(g[1] - STRIKE.hammer.limb, 0.0, SWEEP_RANGE - STRIKE.hammer.limb)
			else:
				lunge = clampf(g[1] - STRIKE[name].limb + 0.1, 0.0, step_limit)
	else:
		var gap := _aim(STRIKE[name].reach + AIM_RANGE, not w.is_empty())
		# The step in (D-127): only at an enemy she aimed at, and only as far as
		# the limb would fall short. The running kick has its own travel.
		if gap > 0.0:
			lunge = clampf(gap - STRIKE[name].limb - STEP_GAP, 0.0, step_limit)
	lunge_step = lunge / float(attacks[name].start)
	counter = counter_t > 0   # the first strike after a perfect dodge (D-233)
	counter_t = 0
	events.append({"type": "swing", "move": name, "counter": counter})


## Turns her straight at the nearest standing enemy roughly ahead and within
## `r`, so strikes go where the player means them (D-051). Returns how far
## it is, or 0 when there is none.
func _aim(r: float, directed: bool) -> float:
	var t := _target(r, Vector2(fx, fz), melee_target, directed)
	melee_target = -1
	if t.is_empty():
		return 0.0
	melee_target = t[2]
	fx = t[1].x
	fz = t[1].y
	return t[0]


## The best standing enemy within `r` and no further round from `face` than
## AIM_CONE: [distance, direction, index]. On neutral follow-ups prefer
## the previous opponent while still eligible, regardless of spawn order.
func _target(r: float, face: Vector2, preferred := -1, directed := false, standing_only := false) -> Array:
	var index := -1
	var best := INF
	var distance := 0.0
	var to := Vector2.ZERO
	for e in enemies:
		if not e.open() or (standing_only and e.low_target()):
			continue
		var d := Vector2(e.x - x, e.z - z)
		var l := d.length()
		if l < 0.001 or l >= r or face.dot(d) / l < AIM_CONE:
			continue
		if e.index == preferred:
			return [l, d / l, e.index]
		# A stick pointing straight at one foe can beat a slightly closer flank.
		var score := l + (0.65 * (1.0 - face.dot(d) / l) if directed else 0.0)
		if score < best:
			index = e.index
			best = score
			distance = l
			to = d / l
	return [distance, to, index] if index >= 0 else []


## The nearest enemy lying on the floor (Zombie.grounded) within SWEEP_RANGE,
## measured to the nearest part of its body, and no further round from `face`
## than AIM_CONE (a body under her feet counts whichever way she faces):
## [the enemy, how far, that point], or [] when there is none (D-138).
func _ground_target(face: Vector2) -> Array:
	var best := SWEEP_RANGE
	var out := []
	for e in enemies:
		if not e.low_target():
			continue
		var p: Vector2 = e.body_near(x, z)
		var d := p - Vector2(x, z)
		var l := d.length()
		if l > best or (l > 0.3 and face.dot(d) / l < AIM_CONE):
			continue
		best = l
		out = [e, l, p]
	return out


## Resolve the button again at a chain link if the last blow floored its target.
func _ground_move(move: String, m: int) -> String:
	var w := _stick(m)
	var face := Vector2(w[0], w[1]) if w.size() > 0 else Vector2(fx, fz)
	if _ground_target(face).is_empty() or not _target(STRIKE.kick1.reach + AIM_RANGE, face, -1, false, true).is_empty():
		return move
	return "hammer" if chain_of(move) == Buttons.ATTACK else "sweep"


## How far into its baked clip a move is on tick `t`, in the clip's own ticks
## (D-127): each part (wind-up, strike, recovery) at its own even pace.
static func clip_pos(name: String, t: float, moves: Dictionary = ATTACKS) -> float:
	var a: Dictionary = moves[name]
	var c: Array = a.clip
	if t <= a.start:
		return t * c[0] / float(a.start)
	if t <= a.start + a.active:
		return c[0] + (t - a.start) * c[1] / float(a.active)
	var hold := mini(a.get("hold", 0), a.rec - 1)
	return c[0] + c[1] + maxf(0.0, t - a.start - a.active - hold) * c[2] / float(a.rec - hold)


## Where her fall clip is (s), tick `t` of being floored (D-331).
static func floor_clip(t: int) -> float:
	if t <= FLOOR_FALL:
		return minf(t / 60.0 * FLOOR_FALL_SPEED, FALL_CLIP)
	if t <= FLOOR_FALL + FLOOR_LIE:
		return FALL_CLIP
	return maxf(FALL_CLIP - (t - FLOOR_FALL - FLOOR_LIE) / 60.0 * FLOOR_RISE_SPEED, FLOOR_RISE_TO)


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
static func blow_at(name: String, t: int, moves: Dictionary = ATTACKS) -> int:
	var a: Dictionary = moves[name]
	# The early window is in baked clip frames, independent of editor speed.
	# Keep the original heavy window at exactly the same animation phase.
	if a.has("rise"):
		if t > a.start:
			return 1 if t <= a.start + a.active else -1
		var first := ceili(float(a.start) * a.rise[0] / a.clip[0])
		var last := maxi(first, floori(float(a.start) * a.rise[1] / a.clip[0]))
		return 0 if t >= first and t <= last else -1
	if t <= a.start or t > a.start + a.active:
		return -1
	var hits: Array = a.get("hits", [a.start])
	var w := 0
	for i in hits.size():
		if t > hits[i]:
			w = i
	if name in ["punch_elbow", "drop_kick"] and t > hits[w] + maxi(1, roundi(2.0 * a.active / a.clip[1])):
		return -1   # clear gap between limbs
	return w


## Ease the extra leap toward the takeoff point. If the opponent steps in,
## shorten travel to keep the extended leg between the two bodies.
func _guided_travel(travel: float, startup: int, adv: int) -> void:
	var u := float(action_t) / startup
	var prev := float(action_t - adv) / startup
	var extra := lunge_step * startup * (smoothstep(0.0, 1.0, u) - smoothstep(0.0, 1.0, prev))
	lunge = maxf(0.0, lunge - extra)
	var step := travel + extra
	for e in enemies:
		if e.index != melee_target or not e.open():
			continue
		var delta := Vector2(e.x - x, e.z - z)
		var face := Vector2(fx, fz)
		var strike: Dictionary = STRIKE[action]
		if absf(face.cross(delta)) < strike.width:
			var limb: float = strike.limb
			if action == "punch_elbow" and hit_win >= 0:
				limb += strike.push   # Keep the space opened by the elbow through the flurry.
			step = minf(step, maxf(0.0, face.dot(delta) - limb - STEP_GAP))
		break
	# Keep collision checks intact even with an extreme editor startup.
	while step > 0.12:
		_try_move(fx * 0.12, fz * 0.12)
		step -= 0.12
	_try_move(fx * step, fz * step)


func _attack_tick(m: int, pressed: int) -> void:
	var a: Dictionary = attacks[action]
	var quick_counter := counter and action not in ["punch_elbow", "drop_kick"]
	var adv := 2 if quick_counter and action_t + 2 <= a.start else 1
	action_t += adv
	var blow := blow_at(action, action_t, attacks)
	var rising := action == "run_kick" and blow == 0
	if not rising and blow >= 0 and blow > hit_win:
		if action in ["sweep", "hammer"]:
			_strike_ground(blow)
		else:
			_strike_enemies(blow)
			if blow > hit_win and (action != "drop_kick" or hit_win < 0):
				_strike_things(blow)
	_queue(pressed)   # include a button pressed on the contact tick
	_buffer(pressed)
	var guided: bool = melee_target >= 0 and (action in ["drop_kick", "punch_elbow"] or (action == "run_kick" and action_t <= a.start))
	if not guided and action_t <= a.start and lunge > 0.0:
		var st := minf(lunge, lunge_step * adv)
		_try_move(fx * st, fz * st)
		lunge -= st
	# Travel: the clip's own forward motion this tick.
	var span: int = a.start + a.active
	var c0 := clip_pos(action, action_t - adv, attacks)
	var c1 := clip_pos(action, action_t, attacks)
	var tr: Array = root_motion().get(action, [])
	if not tr.is_empty():
		var d: float = _root_at(tr, c1) - _root_at(tr, c0)
		if guided:
			_guided_travel(d, a.start, adv)
		else:
			_try_move(fx * d, fz * d)
	# Test the rising leg after the leap advances. Only the heavy contact
	# activates props, so a single kick cannot toggle a switch twice.
	if rising and hit_win < 0:
		_strike_enemies(blow)
	if AIR_SLIDE.has(action):
		var w: Array = AIR_SLIDE[action]
		if c1 > w[0] and c0 < w[1]:
			var n: float = w[1] - w[0]
			# The share of the slide this tick: a sine bump (slow at take-off and landing).
			var u0: float = clampf((c0 - w[0]) / n, 0.0, 1.0)
			var u1: float = clampf((c1 - w[0]) / n, 0.0, 1.0)
			var dd: float = w[2] * ((u1 - sin(TAU * u1) / TAU) - (u0 - sin(TAU * u0) / TAU))
			_try_move(fx * dd, fz * dd)
	# Follow-through runs on the action clock, which pauses during hit-stop.
	var last: int = 1 if a.has("rise") else a.get("hits", [a.start]).size() - 1
	# Defensive input takes priority over an attack queued earlier. A whiff
	# costs recovery. Travelling kicks must land before the exit opens.
	if evade_t > 0:
		evade_t -= 1
		var ready: bool = action_t >= span + mini(4, a.rec)
		if action in ["kick2", "kick3", "run_kick", "drop_kick"]:
			ready = action_t >= span + a.free
		elif hit_win == last:
			ready = action_t >= hit_t + DODGE_AFTER_HIT
		if ready and dodge_cool == 0 and armored:
			evade_t = 0
			_begin_dodge(evade_dirs, evade_cam)
			if dodge != "":
				action = ""
				queued = ""
				lunge = 0.0
				return
	var link_at := mini(span + int(a.rec), (hit_t if hit_win == last else span) + chain_delay)
	if queued != "" and action_t >= link_at:
		_begin(_ground_move(queued, m), m)
	elif action_t >= span + a.rec:
		action = ""
	elif queued == "" and action_t >= span + a.free and m & DIRS != 0:   # walking breaks off the end of the recovery
		action = ""


## Cross-chain routes are explicit. Only an opening kick can branch back
## into the hook, preventing an endless hook-kick loop.
func _queue(pressed: int) -> void:
	if action == "":
		return
	for b in CHAINS:
		if pressed & b:
			var chain: Array = CHAINS[b]
			var at := chain.find(action)
			if at >= 0 and at + 1 < chain.size():
				queued = chain[at + 1]
			elif switched:
				continue   # one change of chain a string (D-235)
			elif action == "kick1" and opening_kick and b == Buttons.ATTACK and hit_win >= 0:
				queued = "punch3"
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
		if action != "" and action not in ["sweep", "hammer"]:   # keep either button after a ground strike
			var chain: Array = CHAINS[b]
			if action != chain[-1]:
				continue
		buf = b
		buf_t = BUFFER


## Follow the exposed length of a body as it falls or stands. The blast
## destination can be several metres beyond the current animation root.
func _contact_point(e, origin: Vector2, reach: float, width: float) -> Vector2:
	if not e.lying() or not e.remains.is_empty() or e.shadowing() or (e.dead and e.look == "hologram"):
		return Vector2.INF
	var prone := 1.0
	if e.rising():
		prone = float(e.floor_t) / e.rise_t
	elif not e.grounded():
		var age: int = e.down_age if e.dead else e.down_ticks() + e.rise_t - e.floor_t
		prone = clampf(float(age) / e.fall_ticks(), 0.0, 1.0)
	var centre := Vector2(e.x, e.z).lerp(e.body_at() - e.settle, prone)
	var axis: Vector2 = Vector2(e.fx, e.fz) * e.body_half * prone
	var face := Vector2(fx, fz)
	var pair := Geom.segments_nearest(origin, origin + face * minf(reach, 40.0), centre - axis, centre + axis)
	var p: Vector2 = pair[1]
	var delta := p - origin
	if face.dot(delta) < -HIT_BACK or face.dot(delta) > reach + e.RADIUS or absf(face.cross(delta)) > width + e.RADIUS:
		return Vector2.INF
	return p if Geom.clear_line(sight_walls, x, z, p.x, p.y) else Vector2.INF


func _body_contact(e, point: Vector2, move: String) -> void:
	e.nudge(self, Vector2(fx, fz), Zombie.SWEEP_PUSH if move == "sweep" else Zombie.GROUND_NUDGE)
	var metal: bool = e.base == "ninja"
	events.append({"type":"mesh_hit", "id":e.id, "x":point.x, "z":point.y, "move":move,
		"heavy":false, "weight":BODY_KG, "material":"metal" if metal else "",
		"impact_sound":"" if metal else "flesh", "mesh_kind":""})


## Use the aimed opponent when hit boxes overlap. A missed target never
## suppresses contact with another body inside the strike.
func _strike_enemies(blow: int) -> void:
	var rising := action == "run_kick" and blow == 0
	var s: Dictionary = RUN_RISE if rising else STRIKE[action]
	var victim = null
	var best := INF
	var struck: Array = []   # every enemy inside the blow's reach and width takes it (D-262)
	for candidate in enemies:
		if not candidate.open():
			continue
		var delta := Vector2(candidate.x - x, candidate.z - z)
		var ahead := Vector2(fx, fz).dot(delta)
		var side := absf(Vector2(fx, fz).cross(delta))
		if delta.length_squared() < 0.000001 or ahead < -HIT_BACK or ahead > s.reach + candidate.RADIUS or side > s.width + candidate.RADIUS:
			continue
		if action in ["run_kick", "drop_kick", "punch_elbow"] and not Geom.clear_line(sight_walls, x, z, candidate.x, candidate.z):
			continue
		struck.append(candidate)
		if victim != null and victim.index == melee_target:
			continue
		if candidate.index == melee_target or delta.length_squared() < best:
			best = delta.length_squared()
			victim = candidate
	var knocked := _strike_meshes(s, rising)   # dynamic meshes in the blow's reach fly off (D-268)
	for e in enemies:
		if e in struck:
			continue
		var point := _contact_point(e, Vector2(x, z), s.reach, s.width)
		if point != Vector2.INF:
			_body_contact(e, point, action)
			knocked = true
	if victim == null:
		if knocked:
			hit_win = blow
			hit_t = action_t
			freeze = MESH_STOP
		return
	melee_target = victim.index   # the string stays on the one targeted, or the nearest
	guard_index = victim.index
	engage_t = engage_ticks   # a blow landed: an exchange (D-357)
	hit_win = blow
	hit_t = action_t
	var stop := 0

	for e in struck:
		stop = maxi(stop, _strike_one(e, s, rising))
	freeze = stop
	for e in struck:
		if not e.shield_bash_windup():
			e.freeze = freeze + 1   # blocked jabs cannot keep a pending bash in hit-stop


func _officer_block(e, shot: bool) -> void:
	e.brace_shield(not shot)
	_officer_shield_impact(e, shot, false)


func _officer_shield_impact(e, shot: bool, broken: bool) -> void:
	var point: Vector2 = e.local_to_world(Vector2(0.12, 0.38))
	events.append({"type": "officer_block", "enemy": e.index, "x": point.x, "z": point.y, "fx": e.fx, "fz": e.fz, "shot": shot, "broken": broken})


func _break_officer_guard(e, push: float, shot: bool) -> void:
	_officer_shield_impact(e, shot, true)
	e.stagger_shield(x, z, push, 0)


## One enemy takes the blow: returns the hit-stop it calls for.
func _strike_one(e, s: Dictionary, rising: bool) -> int:
	if e.shield_faces(Vector2(x, z)):
		if action == "run_kick" and not rising:
			_break_officer_guard(e, s.push, false)
			return hit_stops[action]
		_officer_block(e, false)
		return Zombie.Officer.BLOCK_STOP
	if e.rising():
		e.nudge(self, Vector2(fx, fz))
	var dx: float = e.x - x
	var dz: float = e.z - z
	var d := maxf(sqrt(dx * dx + dz * dz), 0.001)
	var dmg: int = s.get("damage", 1)
	var combo := action == "punch_elbow"
	var uppercut: bool = combo and hit_win == attacks[action].hits.size() - 1
	var first_leg := action == "drop_kick" and hit_win == 0
	var setup_hit: bool = first_leg or (combo and not uppercut)
	if first_leg:
		# Keep the target upright and in reach for the trailing leg.
		e.take_hit(x, z, 0.0, s.stun, 1)
	elif uppercut or action == "drop_kick" or (action == "run_kick" and not rising):
		e.kick_down(x, z, maxi(dmg, COUNTER_DAMAGE) if counter else dmg)
	elif setup_hit:
		e.take_hit(x, z, s.push if hit_win == 0 else 0.0, s.stun, dmg)
	elif counter:
		e.take_hit(x, z, s.push, roundi(s.stun * COUNTER_STUN), maxi(dmg, COUNTER_DAMAGE))
	else:
		e.take_hit(x, z, s.push, s.stun, dmg, action == "punch3")   # (her hook ends the punches: it may leave her short, D-332)
	if (e.lying() and not e.rising()):
		e.make_room(self)   # room behind for the fall (D-050)
	var pause: int = mini(RISE_STOP, hit_stops[action]) if rising else hit_stops[action]
	if setup_hit:
		pause = mini(pause, 4 if hit_win == 0 else 1)
	elif counter:
		pause += COUNTER_STOP
	var stop: int = HIT_STOP_KO if (e.lying() and not e.rising()) else pause
	var body: Vector2 = e.body_at()
	events.append({"type": "hit", "x": e.x, "z": e.z, "height": 1.5 if uppercut or action == "drop_kick" else (0.8 if rising else 1.15), "heavy": not setup_hit and (s.heavy or counter), "ko": (e.lying() and not e.rising()), "fell": e.fell, "dead": e.dead, "counter": counter, "last": _last_down(e),
		"body_x": body.x, "body_z": body.y,
		"organic": e.organic, "look": e.look, "base": e.base, "voice": e.voice, "dx": dx / d, "dz": dz / d, "fx": e.fx, "fz": e.fz, "freeze": stop, "move": action})
	return stop


## A committed sweep can catch the first part of a rise. Keep testing the
## actual body position as the enemy gets up.
func _strike_ground(blow: int) -> void:
	var s: Dictionary = STRIKE[action]
	for e in enemies:
		# Allow the wind-up of a committed sweep to cross the low boundary.
		var crossing: bool = e.rising() and (e.floor_t + action_t) * 2 >= e.rise_t
		if not e.low_target() and not crossing:
			var point := _contact_point(e, Vector2(x, z), s.reach, s.width)
			if point != Vector2.INF:
				_body_contact(e, point, action)
				hit_win = blow
				hit_t = action_t
			continue
		var p: Vector2 = e.body_near(x, z)
		var d := p - Vector2(x, z)
		var l := d.length()
		if l > s.reach or (l > 0.3 and fx * d.x + fz * d.y < 0.0):
			continue
		hit_win = blow
		hit_t = action_t
		var dir := d / l if l > 0.001 else Vector2(fx, fz)
		e.take_ground_hit(self, dir, Zombie.SWEEP_PUSH if action == "sweep" else Zombie.GROUND_NUDGE)
		freeze = maxi(freeze, HIT_STOP_KO if e.dead and action != "hammer" else hit_stops[action])
		e.freeze = freeze + 1
		var body: Vector2 = e.body_at()
		events.append({"type": "hit", "x": p.x, "z": p.y, "heavy": s.heavy, "ko": false, "dead": e.dead, "low": true, "last": _last_down(e),
			"body_x": body.x, "body_z": body.y,
			"organic": e.organic, "look": e.look, "base": e.base, "voice": e.voice, "dx": dir.x, "dz": dir.y, "fx": e.fx, "fz": e.fz, "freeze": freeze, "move": action})
		# (no return: every body within reach takes the sweep, D-262)


## Each travelling move's forward metres from its start, one value a tick.
static func root_motion() -> Dictionary:
	if _root.is_empty():
		_root = JSON.parse_string(FileAccess.get_file_as_string(ROOT_FILE))
		var followups: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/anims/evade_root.json"))
		for move in ["drop_kick", "punch_elbow"]:
			_root[move] = followups[move]
	return _root


## Compare raw angles before movement snaps to eight directions. Include the
## input on the cut tick so a turn on the very next tick counts too.
func _track_hold(m: int) -> void:
	var dirs := m & DIRS
	if dirs != hold_mask:   # (for the dodge's window)
		dir_tick = tick
		dir_fx = fx
		dir_fz = fz
	hold_mask = dirs
	var angle := Buttons.stick_deg(m)
	if dirs == 0 or is_nan(angle):
		hold_cam = -1
		hold_angles.clear()
		return
	if hold_cam < 0:
		hold_cam = cam
	if hold_angles.size() >= 30:
		hold_angles.pop_front()
	if hold_cam != cam:
		for previous in hold_angles:
			if absf(wrapf(angle - previous, -180.0, 180.0)) > 45.0:
				hold_cam = cam
				break
	if hold_cam == cam:
		hold_angles.clear()
	hold_angles.append(angle)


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


## The nearest enemy in the wind-up of a blow, turned her way, in sight and
## within EVADE_RANGE (D-366), or null.
func _threat():
	var best := EVADE_RANGE
	var found = null
	for e in enemies:
		if e.dead or not e.winding():
			continue
		var delta := Vector2(x - e.x, z - e.z)
		var distance := delta.length()
		if distance < 0.001 or distance > best or (e.move.name != "kip_up" and e.fx * delta.x + e.fz * delta.y < 0.0) or not Geom.clear_line(sight_walls, x, z, e.x, e.z):
			continue
		best = distance
		found = e
	return found


## The way to the nearest enemy on its feet, in sight and within EVADE_RANGE
## (D-366; hunting or not), and it becomes the one she is squared up to: a
## dodge with it near is an exchange (D-357). Zero when there is none.
func _near_opponent() -> Vector2:
	var best := EVADE_RANGE
	var heading := Vector2.ZERO
	for e in enemies:
		if e.lying() or not e.open():
			continue
		var delta := Vector2(e.x - x, e.z - z)
		var distance := delta.length()
		if distance < 0.001 or distance > best or not Geom.clear_line(sight_walls, x, z, e.x, e.z):
			continue
		best = distance
		heading = delta / distance
		guard_index = e.index
	if heading != Vector2.ZERO:
		engage_t = engage_ticks
	return heading


## Keep the last opponent in a crowd until it falls, breaks line of sight
## or moves out of range. Movement still follows the camera, including cuts.
func _guard_heading(m := 0) -> Vector2:
	_steer_guard(m)
	var chosen := -1
	var best := GUARD_ENTER
	var heading := Vector2.ZERO
	for e in enemies:
		if not e.aggro or e.lying() or not e.open():
			continue
		var delta := Vector2(e.x - x, e.z - z)
		var distance := delta.length()
		var keep: bool = e.index == guard_index
		if distance < 0.001 or distance > (GUARD_LEAVE if keep else best):
			continue
		if not Geom.clear_line(sight_walls, x, z, e.x, e.z):
			continue
		chosen = e.index
		heading = delta / distance
		best = distance
		if keep:
			break
	guard_index = chosen
	return heading


func _move(m: int, guard := Vector2.ZERO) -> void:
	running = false
	back = false
	var w := _stick(m)
	if stop_t > 0:
		if w.is_empty():
			_stop_tick()
			return
		stop_t = 0   # (the stick takes her out of it, at once: D-361)
	var tracking := guard != Vector2.ZERO and (w.is_empty() or not (m & Buttons.RUN))
	if tracking:
		# Approach a rear target through the side instead of flipping in a tick.
		var face := Vector2(fx, fz)
		if face.dot(guard) < -0.5:
			var side := Vector2(-fz, fx)
			guard = side if side.dot(guard) >= 0.0 else -side
		_turn_toward(guard.x, guard.y, turn_rate)
	if w.is_empty():
		strafe = 0
		if move_speed > walk_speed * 1.3 and walk_tick == tick - 1 and armored and not injured() and not root_motion().get("run_stop", []).is_empty():   # stopping from a run (D-247)
			move_speed = 0.0
			pace = 1.0
			stop_t = 1
			_stop_tick()
			return
		if move_speed > walk_speed * 1.3 and walk_tick == tick - 1 and armored:   # stopping from a run: a short skid (D-238)
			move_speed = maxf(move_speed - run_speed / float(STOP_TICKS), 0.0)
			pace = move_speed / run_speed
			moving = true
			running = true
			walk_tick = tick
			_try_move(walk_x * move_speed * DT, walk_z * move_speed * DT)
			return
		move_speed = 0.0
		pace = 1.0
		moving = false
		run_t = 0
		return
	var wx: float = w[0]
	var wz: float = w[1]
	var was := Vector2(walk_x, walk_z) if walk_tick == tick - 1 else Vector2.ZERO
	walk_x = wx
	walk_z = wz
	walk_tick = tick
	moving = true
	running = (m & Buttons.RUN) != 0
	run_t = run_t + 1 if running else 0
	if tracking:
		back = fx * wx + fz * wz < -0.5
	else:
		_turn_toward(wx, wz, turn_rate)
	if tracking and not back and not running and not injured() and absf(fx * wx + fz * wz) < STRAFE_COS:
		_strafe_tick(1 if fx * wz - fz * wx > 0.0 else -1)
		return
	if tracking and back and not running and not injured() and guard_index >= 0:   # backing off in the stance (D-255)
		_strafe_tick(2)
		return
	strafe = 0
	var speed := run_speed if running else walk_speed
	if not armored:
		speed = RUN_BARE if running else WALK_BARE
	elif injured():   # she limps (D-112)
		speed = RUN_HURT if running else WALK_HURT
	if back:
		speed = WALK_BACK_HURT if injured() else WALK_BACK
	# Up to pace, and a sharp turn back at a run costs it (D-238).
	if was != Vector2.ZERO and was.dot(Vector2(wx, wz)) < PIVOT_COS and move_speed > walk_speed * 1.3:
		move_speed *= PIVOT_KEEP
	if move_speed < speed:
		move_speed = minf(move_speed + speed / float(ACCEL_RUN if running else ACCEL_WALK), speed)
	else:
		move_speed = maxf(move_speed - run_speed / float(STOP_TICKS), speed)
	pace = move_speed / speed if speed > 0.0 else 1.0
	_try_move(wx * move_speed * DT, wz * move_speed * DT)


## A tick of the sidestep (D-247): side 1 to her right, -1 to her left, 2 a step back (D-255).
func _strafe_tick(side: int) -> void:
	var clip: String = ["sidestep_left", "", "sidestep_right", "step_back"][side + 1]
	var speed := BACKSTEP_SPEED if side == 2 else STRAFE_SPEED
	var tr: Array = root_motion().get(clip, [])
	if tr.size() < 2:
		strafe = 0
		return
	var n := float(tr.size() - 1)
	var stride: float = absf(tr[-1])
	if strafe != side:
		strafe_pos = 0.0
	strafe = side
	strafe_rate = speed * n / (stride * 60.0) if stride > 0.001 else 1.0
	var p0 := strafe_pos
	var p1 := p0 + strafe_rate
	var d: float
	if p1 >= n:
		p1 -= n
		d = stride - absf(_root_at(tr, p0)) + absf(_root_at(tr, p1))
	else:
		d = absf(_root_at(tr, p1)) - absf(_root_at(tr, p0))
	strafe_pos = p1
	move_speed = speed
	pace = 1.0
	if side == 2:
		_try_move(-fx * d, -fz * d)
		return
	var right := Vector2(-fz, fx)
	_try_move(right.x * d * side, right.y * d * side)


## A tick of the run stop (D-247): its clip's forward travel along the way she was running.
func _stop_tick() -> void:
	var tr: Array = root_motion().get("run_stop", [])
	moving = false
	running = false
	var p0 := float(stop_t - 1) * STOP_RATE
	var p1 := float(stop_t) * STOP_RATE
	if p1 >= float(tr.size() - 1):
		stop_t = 0
		return
	var d: float = (_root_at(tr, p1) - _root_at(tr, p0)) * STOP_SCALE
	_try_move(walk_x * d, walk_z * d)
	stop_t += 1


## Moves the body by (dx, dz), kept on the floor and out of obstacles.
func _try_move(dx: float, dz: float) -> void:
	if dx != 0.0 or dz != 0.0:   # walking into a dynamic mesh pushes it (D-268)
		var mv := _push_meshes(Vector2(dx, dz))
		dx = mv.x
		dz = mv.y
	# Limit only the correction from rotating the collision pill. Authored
	# movement (including the leap and dodge) keeps its full travel.
	var origin := Vector2(x, z)
	var desired := _slide_past_shields(origin, origin + Vector2(dx, dz))
	var p: Array = _clear_of_scenery(desired.x, desired.y)
	var corrected := desired + (Vector2(p[0], p[1]) - desired).limit_length(0.035)
	var nx := corrected.x
	var nz := corrected.y
	var blocked := not Geom.inside(room.floor, nx, nz)
	if _slide_past_shields(origin, corrected).distance_squared_to(corrected) > 0.0000001:
		blocked = true   # a scenery correction cannot move her through the shield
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


## Keep Noor's full pill outside a raised shield, including during a roll.
## Project a blocked move along the shield so she can circle the planted guard.
func _slide_past_shields(origin: Vector2, dest: Vector2) -> Vector2:
	if origin.is_equal_approx(dest):
		return dest
	for e in enemies:
		if not e.shield_raised():
			continue
		var span: Array[Vector2] = e.shield_footprint()
		if span.is_empty() or not _crosses_shield(origin, dest, span[0], span[1]):
			continue
		dest = origin + (dest - origin).project(span[1] - span[0])
		if _crosses_shield(origin, dest, span[0], span[1]):
			return origin
	return dest


func _crosses_shield(origin: Vector2, dest: Vector2, a: Vector2, b: Vector2) -> bool:
	var face := Vector2(fx, fz)
	var back := -face * PILL_BACK
	var front := face * PILL_FRONT
	var radius := RADIUS + Zombie.Officer.SHIELD_DEPTH
	var margin := radius * radius - 0.000001
	var current := Geom.segments_nearest(origin + back, origin + front, a, b)
	var next := Geom.segments_nearest(dest + back, dest + front, a, b)
	var gap: Vector2 = current[0] - current[1]
	var next_dist: float = next[0].distance_squared_to(next[1])
	if gap.length_squared() < margin:
		# If the shield rose inside her pill, allow her to slide out on her side.
		var away := gap if not gap.is_zero_approx() else origin - (a + b) * 0.5
		return (dest - origin).dot(away) < -0.000001 or next_dist + 0.000001 < gap.length_squared()
	if next_dist < margin:
		return true
	for offset in [back, Vector2.ZERO, front]:
		var swept := Geom.segments_nearest(origin + offset, dest + offset, a, b)
		if swept[0].distance_squared_to(swept[1]) < margin:
			return true
	return false


## Nothing within IDLE_ROOM of her: room for the relaxed idle's sway.
func _room_all_round() -> bool:
	var p: Array = Geom.push_pill(room.floor, room.obstacles, x, z, 0.0, 0.0, 0.0, 0.0, IDLE_ROOM)
	return absf(p[0] - x) < 0.0001 and absf(p[1] - z) < 0.0001


## (nx, nz) moved so her pill, along her facing, is clear of walls and props.
func _clear_of_scenery(nx: float, nz: float) -> Array:
	return Geom.push_pill(room.floor, _fixed_solids, nx, nz,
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


## While she fights, the current camera keeps the picture for a while after
## she leaves its zone, so an exchange near the edge doesn't cut (D-224).
## Counts the wait; true while the cut should still wait.
func _hold_cut() -> bool:
	var c: Dictionary = room.cameras[cam]
	var hold := int(c.get("combat_hold", combat_hold))
	if hold <= 0 or not _fighting():
		return false
	cut_wait += 1
	return cut_wait <= hold and Geom.outside_by(c.zone, x, z) < float(c.get("combat_margin", combat_margin))


## Whether the camera in use shows the point (px, py, pz) (D-225): in front of
## it and inside its picture, a little in from the edges.
func in_view(px: float, py: float, pz: float) -> bool:
	return _camera_shows(cam, Vector3(px, py, pz))


func _camera_shows(index: int, point: Vector3) -> bool:
	var c: Dictionary = room.cameras[index]
	var f := Vector3(c.look[0] - c.pos[0], c.look[1] - c.pos[1], c.look[2] - c.pos[2]).normalized()
	var r := Vector3(-f.z, 0.0, f.x).normalized()
	var u := r.cross(f)
	var p := point - Vector3(c.pos[0], c.pos[1], c.pos[2])
	var depth := p.dot(f)
	if depth <= 0.05:
		return false
	var half := tan(deg_to_rad(float(c.get("fov", 50.0))) / 2.0) * 0.95
	var size: Array = room.get("size", [16, 9])
	return absf(p.dot(u)) <= half * depth and absf(p.dot(r)) <= half * depth * float(size[0]) / float(size[1])


## A hunting enemy is near enough to be fighting her (D-224).
func _fighting() -> bool:
	for e in enemies:
		if e.aggro and not e.dead and Vector2(e.x - x, e.z - z).length() <= COMBAT_NEAR:
			return true
	return false


## A cut to a camera with combat priority as a fight starts goes at once (D-239).
func _to_combat_cam(c: int) -> bool:
	return room.cameras[c].get("combat", false) and Geom.inside(room.cameras[c].zone, x, z) and _fighting()


## The camera for where the player stands: the current one while its zone
## still holds the player, else the first whose zone does.
func _camera_at(current: int) -> int:
	if _fighting():   # a fight prefers a combat camera whose zone holds her (D-239)
		if current >= 0 and room.cameras[current].get("combat", false) and Geom.inside(room.cameras[current].zone, x, z):
			return current
		for i in room.cameras.size():
			if room.cameras[i].get("combat", false) and Geom.inside(room.cameras[i].zone, x, z):
				return i
	if current >= 0 and Geom.inside(room.cameras[current].zone, x, z):
		return current
	for i in room.cameras.size():
		if Geom.inside(room.cameras[i].zone, x, z):
			return i
	return maxi(current, 0)


## A blow from enemy `e` lands on her (D-109): it takes `damage` life points,
## turns her to face it, breaks off her move and staggers her; at no life she
## falls. The enemy holds for the hit-stop too.
func take_hit(e, damage: int, share := 1.0, combo_hit := 0, shove_m := 0.0) -> void:
	if dead_t > 0 or door_t > 0 or floored > 0 or kip_t > 0:   # (floored or kipping up, nothing lands: D-331, D-362)
		return
	if dodge != "" and perfect:   # she slipped this blow (D-233)
		return
	if focus_t > 0:   # nothing touches her in focus, while she leaves afterimages (D-245)
		return
	if guarded():   # no stun lock (D-348)
		return
	var from := Vector2(e.x - x, e.z - z)
	var blocked := blocking and (from.length() < 0.001 or (fx * from.x + fz * from.y) / from.length() >= BLOCK_ARC)
	var broke := false
	if blocked and parry_t > 0:   # parried (D-360): nothing taken, the attacker reels, and her next strike is a counter
		parry_t = 0
		parry_n += 1
		counter_t = counter_window
		slip_index = e.index
		slip_tick = tick
		guard_index = e.index
		engage_t = engage_ticks
		stop_t = 0
		freeze = PARRY_STOP
		e.parried(x, z, PARRY_PUSH, PARRY_STUN)
		e.freeze = PARRY_STOP
		events.append({"type": "parry", "x": x, "z": z, "dx": from.x, "dz": from.y, "ex": e.x, "ez": e.z, "by": e.base})
		return
	if blocked:   # (D-349) a quarter of the blow; the bar fills, more for a harder one
		block_bar += maxf(1.0, 1.0 + (share - 1.0) * 2.0)
		block_rest = BLOCK_REST
		broke = block_bar >= BLOCK_BAR - 0.001
		damage = roundi(damage * BLOCK_CUT)
	guard_index = e.index
	engage_t = engage_ticks   # a blow taken or blocked: an exchange (D-357)
	stop_t = 0
	strafe = 0
	var was_injured := injured()
	if blocked and not broke:   # held: a shove, a beat of hit-stop, and the blow never takes her last point
		if not god:
			hp = maxi(hp - damage, mini(hp, 1))
		knock = maxf(BLOCK_PUSH, shove_m * 0.5)
		freeze = BLOCK_STOP
		e.freeze = BLOCK_STOP
		block_n += 1
		events.append({"type": "block", "entered_danger": not was_injured and injured(), "x": x, "z": z, "dx": -fx, "dz": -fz, "bar": block_bar / BLOCK_BAR, "by": e.base if e != null else ""})
		return
	if broke:   # the block breaks: this blow staggers her, whatever it is
		blocking = false
		block_bar = 0.0
		block_rest = 0
		events.append({"type": "block_break", "x": x, "z": z})
	hurt_chain = hurt_chain + 1 if hurt > 0 else 1
	if not god:
		# Two blows from DANGER to death (D-244): a blow while she is not yet in
		# DANGER, or the first one in it, leaves her at least 1 life point.
		if injured():
			danger_hits += 1
		else:   # (healed out of DANGER: its blows count from none again)
			danger_hits = 0
		var spared := danger_hits < 2
		hp = maxi(hp - damage, 1 if spared else 0)
	var to := Vector2(e.x - x, e.z - z)
	if to.length() > 0.001:
		to = to.normalized()
		fx = to.x
		fz = to.y
	action = ""
	dodge = ""
	evade_t = 0
	queued = ""
	buf = 0
	buf_t = 0
	lunge = 0.0
	clone_hit = combo_hit
	knock = maxf(0.06 if clone_hit == 1 else KNOCK, shove_m)
	if clone_hit == 2:
		guard_t = HURT_GUARD
		dodge_buf_t = 0
	moving = false
	running = false
	run_t = 0
	hurt_n += 1
	freeze = HURT_STOP
	e.freeze = HURT_STOP
	if hp <= 0:
		hurt = 0
		dead_t = 1
	elif share >= FLOOR_SHARE and not broke:   # a blow like the flip kick floors her (D-331); breaking a block, it staggers (D-349)
		hurt = 0
		floored = 1
		kip_buf = false
		knock = 0.0
	else:
		hurt = HURT_TICKS
	events.append({"type": "hurt", "entered_danger": not was_injured and injured() and hp > 0, "floored": floored > 0, "x": x, "z": z, "dx": -fx, "dz": -fz, "dead": hp <= 0, "by": e.base if e != null else ""})


## BLOCK held (D-349): she blocks when she is free to, armoured, standing, not
## aiming or reloading; a dodge pressed with a direction breaks off. The stick
## turns her on the spot; a blocked blow's shove plays out; the bar drains.
func _block_tick(m: int, pressed: int) -> void:
	if block_rest > 0:
		block_rest -= 1
	elif block_bar > 0.0:
		block_bar = maxf(0.0, block_bar - 1.0 / BLOCK_DRAIN)
	if parry_t > 0:
		parry_t -= 1
	if parry_cool > 0:
		parry_cool -= 1
	var was := blocking
	# (a strike pressed with the fists up lowers them and goes: the counter after a parry, D-360)
	blocking = armored and m & BLOCK != 0 and action == "" and dodge == "" and hurt == 0 and floored == 0 \
		and dead_t == 0 and not aiming and reload_t == 0 and not (pressed & DODGE and m & DIRS) \
		and not (pressed & (Buttons.ATTACK | Buttons.SPECIAL))
	if not blocking:
		return
	if not was and tick - block_press <= PARRY_BUFFER and parry_cool == 0 and parry_window > 0:   # the fists come up on a press: the parry's window
		parry_t = parry_window
		parry_cool = PARRY_COOL
	stop_t = 0
	moving = false
	running = false
	run_t = 0
	relaxed = false
	still_t = 0
	if knock > 0.0:   # a blocked blow's shove, most of it at once
		var part := minf(0.05, minf(knock, maxf(knock / 3.0, 0.01)))
		_try_move(-fx * part, -fz * part)
		knock -= part
	var w := _stick(m)
	if not w.is_empty():
		var now := atan2(fx, fz)
		var a := now + clampf(angle_difference(now, atan2(w[0], w[1])), -BLOCK_TURN, BLOCK_TURN)
		fx = sin(a)
		fz = cos(a)


## The kip up's kick (D-362): every enemy on its feet within KIP_RANGE, all
## round her, takes it.
func _kip_strike() -> void:
	for e in enemies:
		if not e.open():
			continue
		var dx: float = e.x - x
		var dz: float = e.z - z
		var d := sqrt(dx * dx + dz * dz)
		if d > KIP_RANGE or not Geom.clear_line(sight_walls, x, z, e.x, e.z):
			continue
		d = maxf(d, 0.001)
		e.braced = false
		if e.rising():
			e.nudge(self, Vector2(dx, dz) / d if d > 0.001 else Vector2(fx, fz))
		e.take_hit(x, z, KIP_PUSH, KIP_STUN, KIP_DAMAGE)
		if (e.lying() and not e.rising()):
			e.make_room(self)
		freeze = KIP_STOP
		engage_t = engage_ticks
		var body: Vector2 = e.body_at()
		events.append({"type": "hit", "x": e.x, "z": e.z, "height": 0.8, "heavy": true, "ko": (e.lying() and not e.rising()), "fell": e.fell, "dead": e.dead, "counter": false, "last": _last_down(e),
			"body_x": body.x, "body_z": body.y,
			"organic": e.organic, "look": e.look, "base": e.base, "voice": e.voice, "dx": dx / d, "dz": dz / d, "fx": e.fx, "fz": e.fz, "freeze": KIP_STOP, "move": "kip_up"})


## No blow lands on her now (D-348): just free from a stagger or up from the
## floor, or her stagger has already taken HURT_CHAIN blows in a row.
func guarded() -> bool:
	return guard_t > 0 or (hurt > 0 and hurt_chain >= HURT_CHAIN)


## CANCEL with a direction: which dodge, if any. The direction is the stick's
## on the floor.
func _begin_dodge(m: int, attack_cam := -1, guard := Vector2.ZERO) -> void:
	var along := 0.0   # how much of the direction is ahead of her, and to her left
	var left := 0.0
	var was_fx := fx
	var was_fz := fz
	if guard != Vector2.ZERO:
		fx = guard.x
		fz = guard.y
	elif attack_cam < 0 and tick - dir_tick <= DODGE_WINDOW:   # the direction is new: judged from how she faced before it
		fx = dir_fx
		fz = dir_fz
	var basis := camera_basis(attack_cam if attack_cam >= 0 else (hold_cam if hold_cam >= 0 else cam))
	var sx := (1.0 if m & Buttons.RIGHT else 0.0) - (1.0 if m & Buttons.LEFT else 0.0)
	var sy := (1.0 if m & Buttons.UP else 0.0) - (1.0 if m & Buttons.DOWN else 0.0)
	var wx: float = basis[0] * sx + basis[2] * sy
	var wz: float = basis[1] * sx + basis[3] * sy
	along = fx * wx + fz * wz
	left = fz * wx - fx * wz
	var ln := sqrt(along * along + left * left)
	# In combat accept diagonal sidesteps, but never invent a forward dodge.
	var locked := guard != Vector2.ZERO or (attack_cam >= 0 and melee_target >= 0)
	var ahead := GUARD_FORWARD if locked else DODGE_AHEAD
	if ln < 0.001:
		fx = was_fx
		fz = was_fz
		return
	if along / ln > ahead:   # ahead: the roll, where the stick points (D-363)
		dodge = "roll"
		dodge_x = wx / ln
		dodge_z = wz / ln
		fx = dodge_x
		fz = dodge_z
	elif -along >= absf(left):
		dodge = "dodge_back"
		dodge_x = -fx
		dodge_z = -fz
	elif left > 0.0:
		dodge = "dodge_left"
		dodge_x = fz
		dodge_z = -fx
	else:
		dodge = "dodge_right"
		dodge_x = -fz
		dodge_z = fx
	dodge_t = 0
	dodge_n += 1
	perfect = _slips_blow()
	if perfect:
		perfect_n += 1
		counter_t = counter_window
		focus_t = focus_ticks
		focus_acc = 0.0
		events.append({"type": "perfect_dodge", "clip": dodge})
	moving = false
	running = false
	if dodge != "roll":   # (a roll out of a run is still the run, for the running kick)
		run_t = 0
	buf = 0
	buf_t = 0
	events.append({"type": "dodge", "clip": dodge})


## A tick of the dodge: its clip's travel carries her, kept out of walls and props.
func _dodge_tick() -> void:
	var tr: Array = root_motion().get(dodge, [])
	dodge_t += 1
	if dodge_t >= tr.size():
		if dodge == "roll":   # up into a run (D-363): she goes on at that pace if the stick is held
			move_speed = run_speed
			walk_x = dodge_x
			walk_z = dodge_z
			walk_tick = tick - 1
		dodge = ""
		if perfect:   # her feet settle: either perfect-evade follow-up is ready (D-246)
			drop_t = DROP_LATE + 1
		perfect = false
		dodge_cool = dodge_cooldown
		return
	var d: float = (absf(tr[dodge_t]) - absf(tr[dodge_t - 1])) * (ROLL_SCALE if dodge == "roll" else dodge_scale)
	_try_move(dodge_x * d, dodge_z * d)


## Whether this blow ended the fight (D-234): `e` is dead for good and no
## other enemy that has seen her is left alive. The view slows time for it.
func _last_down(e) -> bool:
	if not e.dead:
		return false
	for o in enemies:
		if o != e and not o.dead and o.aggro:
			return false
	return true


## The stick held at another enemy than the one she faces turns her to it
## (D-236): it must stay on that one for SWITCH_TICKS.
func _steer_guard(m: int) -> void:
	var w := _stick(m)
	var pick := -1
	if guard_index >= 0 and not w.is_empty() and not (m & Buttons.RUN):
		var dir := Vector2(w[0], w[1])
		var best := SWITCH_COS
		for e in enemies:
			if e.index == guard_index or not e.aggro or e.lying() or not e.open():
				continue
			var d := Vector2(e.x - x, e.z - z)
			var l := d.length()
			if l < 0.001 or l > GUARD_SWITCH_RANGE or not Geom.clear_line(sight_walls, x, z, e.x, e.z):
				continue
			if dir.dot(d / l) > best:
				best = dir.dot(d / l)
				pick = e.index
	if pick < 0 or pick != switch_to:
		switch_to = pick
		switch_t = 0
		return
	switch_t += 1
	if switch_t >= SWITCH_TICKS:
		guard_index = pick
		melee_target = pick
		switch_to = -1
		switch_t = 0


## One tick of the enemies (D-243): in focus they get FOCUS_ENEMY of a tick
## each of hers, owed up until a whole one is due. Focus ends with the fight.
func _step_enemies() -> void:
	_step_meshes()
	var n := 1
	if focus_t > 0:
		focus_t -= 1
		focus_acc += focus_enemy
		n = int(focus_acc)
		focus_acc -= n
		var fighting := false
		for e in enemies:
			if e.aggro and not e.dead:
				fighting = true
		if not fighting:
			focus_t = 0
	var rate := focus_enemy if focus_t > 0 else 1.0
	if enemies_frozen:
		for e in enemies:
			e.pace = 0.0
		return
	for e in enemies:
		e.pace = rate * e.tempo
		if n == 0 and e.freeze > 0 and e.tempo == 1.0:   # its hit-stop runs on her clock, so a blow reads at once (D-250)
			e.freeze -= 1
	for k in n:
		for e in enemies:
			if e.tempo == 1.0:
				e.step(self, DT)
	for e in enemies:   # one at its own tempo (D-333): its steps owed, as focus owes them
		if e.tempo != 1.0:
			e.tempo_acc += rate * e.tempo
			var k := int(e.tempo_acc)
			e.tempo_acc -= k
			if k == 0 and e.freeze > 0:
				e.freeze -= 1
			for i in k:
				e.step(self, DT)


## Whether a dodge begun now slips a blow (D-233): an enemy's swipe lands
## within perfect_window ticks, and she stands in its reach, in front of it.
func _slips_blow() -> bool:
	if enemies_frozen:
		return false
	for e in enemies:
		if e.move.name == "baton_strike":
			if not e.baton_threatens(self, perfect_window):
				continue
		else:
			var h: Array = e.next_blow()
			if h.is_empty() or e.attack_t >= h[0] or h[0] - e.attack_t > perfect_window:
				continue
			var to := Vector2(x - e.x, z - e.z)
			var d := to.length()
			if d > h[1] + 0.2 or (d >= 0.001 and (e.fx * to.x + e.fz * to.y) / d < h[2]):
				continue
		slip_index = e.index
		slip_tick = tick
		if e.base == "containment_officer":
			e.shield_open_t = Zombie.Officer.OPEN_TICKS
		return true
	return false


## How long a dodge's clip is, in ticks (for the view).
static func dodge_ticks(clip: String) -> int:
	return (root_motion().get(clip, []) as Array).size()


## Her reaction clip's own steps (it staggers her back), from `from` to `to`
## ticks into `clip`.
func _reel(clip: String, from: float, to: float, scale := 1.0) -> void:
	var tr: Array = root_motion().get(clip, [])
	if not tr.is_empty() and to > from:
		var d: float = (_root_at(tr, to) - _root_at(tr, from)) * scale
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
		snappedf(fz, 0.0001), cam, prev_cam, cut_cool, cut_wait, hold_cam, hold_angles, snappedf(walk_x, 0.0001), snappedf(walk_z, 0.0001), walk_tick, snappedf(move_speed, 0.0001), door_t, door_len, running, back, dir_tick, snappedf(dir_fx, 0.0001), snappedf(dir_fz, 0.0001), dodge, dodge_t, dodge_n, dodge_cool, perfect, perfect_n, counter_t, counter, danger_hits, drop_t, strafe, snappedf(strafe_pos, 0.0001), stop_t, focus_t, snappedf(focus_acc, 0.0001), switched, dodge_buf_t, dodge_buf_dirs, switch_to, switch_t, snappedf(dodge_x, 0.0001), snappedf(dodge_z, 0.0001), action, action_t, action_n, queued, opening_kick, snappedf(aim_pos, 0.0001), melee_target, guard_index, engage_t, slip_index, slip_tick, parry_t, parry_cool, parry_n, block_press, evade_t, evade_dirs, evade_cam, run_t, still_t, relaxed, hit_win, hit_t, snappedf(lunge, 0.0001), buf, buf_t, snappedf(knock, 0.0001), freeze, hp, hurt, kip_t, kip_n, kip_buf, hurt_chain, clone_hit if hurt > 0 else 0, guard_t, blocking, snappedf(block_bar, 0.0001), block_rest, block_n, floored, hurt_n, dead_t, armored, costume, aiming, aim_t, aim_move, aim_at, shot_cool, shot_n, reload_t, ammo, mags, tube, slugs, dropped, drop_n, pick_t,
		vars, fired, door_locks, mesh_states, enemy_on, awakened, slug_queue, emitter_on, dead_exits, areas_in, queue, later, ev_n, _doing, timers, panel, offer, alternate, third, suit_index, ask, ask_no, programs, prog_at, prog_t, prog_choices, program, prog_back, prog_left, wave_t, wave_n, wave_menu, wave_pause, forced_cam, control, backdrops, music, fade_out_t, warp_t, warp, cinematic, cine_t, cine_line, signal_lost_until,
		think_n, think_gap, think_t, mesh_at, meshes.map(func(m): return m.body.state() if m.has("body") else null), shove.snappedf(0.0001), pickup, pick_yes, belt, gear, quick, menu, menu_tab, menu_at, note_at, examine, drop_confirm, equipped, notes, taken, visits, wanderers, pin, pad_at, reading, message, message_arg, maxi(0, dialog_ready_tick - tick), items.map(func(it): return it.index),
		enemies.map(func(e): return e.state()), killed, beaten, relay_room, relay_spawn, relays, corpses, fallen_rooms, _remains.map(func(m): return m.body.state())])


# --- Dynamic meshes (D-268, D-341) --------------------------------------------

## The dynamic meshes here that are there to touch (not hidden by their state).
func _dynamic() -> Array:
	return meshes.filter(func(m): return m.get("dynamic", false) and _mesh_there(m))


func _mesh_weight(m: Dictionary) -> float:
	return maxf(float(m.get("weight", MESH_WEIGHT)), 0.1)


## Its footprint in its own frame (x across, z along), at its size (D-270):
## the model's own, as the editor measured it (`foot`), else its type's block,
## else MESH_FOOT square.
func _dyn_foot(m: Dictionary) -> Vector2:
	var sc: Array = m.get("scale", [1, 1, 1])
	var f: Array = m.get("foot", [])
	if f.size() != 2:
		f = ItemKinds.block(m.kind)
	if f.size() != 2:
		return Vector2.ONE * MESH_FOOT
	return Vector2(float(f[0]) * float(sc[0]), float(f[1]) * float(sc[2]))


## Its model's bottom and top over its origin, at its size (`rise`, measured by
## the editor, D-271); not measured, it is as tall as its footprint is wide.
func _dyn_rise(m: Dictionary) -> Array:
	var r: Array = m.get("rise", [])
	if r.size() != 2:
		var f := _dyn_foot(m)
		return [0.0, maxf(f.x, f.y)]
	var sy := float(m.get("scale", [1, 1, 1])[1])
	return [float(r[0]) * sy, float(r[1]) * sy]


## Its body (D-341): a box, a cylinder or a ball of its model's size, with its
## weight and material, standing where it was placed or lying as it was left.
func _body(m: Dictionary):
	if not m.has("body"):
		m["body"] = _make_body(m, mesh_at.get("%s/%d" % [room_id, int(m.get("index", -1))], null))
	return m.body


func _make_body(m: Dictionary, left):
	var f := _dyn_foot(m)
	var rise := _dyn_rise(m)
	var shape := str(m.get("shape", "cylinder" if m.get("round", false) else "box"))   # (`round` is how D-271 marked a cylinder)
	var size := Vector3(f.x, float(rise[1]) - float(rise[0]), f.y)
	var mid := Vector3(0.0, (float(rise[0]) + float(rise[1])) / 2.0, 0.0)   # its middle over its model's origin
	# A box has its model's own outline (D-343): fallen over, it lies on what it is made of.
	var outline: Array = []
	var drop := -1.0   # how far its middle is over its base
	if shape == "box":
		var sc: Array = m.get("scale", [1, 1, 1])
		var lo := Vector3.ONE * INF
		var hi := Vector3.ONE * -INF
		for pt in ModelShape.points(ItemKinds.model(m.kind)):
			var at: Vector3 = (pt as Vector3) * Vector3(sc[0], sc[1], sc[2])
			outline.append(at)
			lo = lo.min(at)
			hi = hi.max(at)
		if not outline.is_empty():
			# Its middle is where its weight is (D-345), and its size what reaches furthest from there.
			mid = ((ModelShape.middle(ItemKinds.model(m.kind)) as Vector3) * Vector3(sc[0], sc[1], sc[2])).clamp(lo, hi)
			size = (hi - mid).max(mid - lo) * 2.0
			drop = mid.y - lo.y
	var yaw := float(m.get("yaw", 0))
	if drop < 0.0:
		drop = size.y / 2.0
	var base := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(mid.x, mid.y - drop, mid.z)
	var b = DynBody.new(shape, size, _mesh_weight(m), str(m.get("material", "")),
		Vector3(m.pos[0], m.pos[1], m.pos[2]) + base, yaw)
	b.drop = drop
	b.p.y = float(m.pos[1]) + base.y + drop
	b.origin = -mid
	for at in outline:
		b.pts.append((at as Vector3) - mid)
	if Library.mesh(m.kind).get("ragdoll", false):
		b.fitted_core = shape == "box" and not outline.is_empty()
		b.bounce = 0.025
		if m.kind == "staff_slumped" and shape == "box":
			# Select the original support even when reloading a displaced body.
			var facing := Basis(Vector3.UP, deg_to_rad(yaw))
			var chest := Vector3(m.pos[0], m.pos[1], m.pos[2]) + facing.z * 0.48 * float(m.get("scale", [1,1,1])[2])
			for prop in room.get("props", []):
				var top := float(prop.pos[1]) + float(prop.size[1])
				if top < 0.5 or top > 1.1 or prop.get("shape", "box") != "box":
					continue
				for o in room.obstacles:
					if Geom.inside(o, prop.pos[0], prop.pos[2]) and Geom.inside(o, chest.x, chest.z):
						b.support = o
						b.support_y = top
						break
				if not b.support.is_empty():
					break
	if left is Dictionary:
		if left.has("q"):
			b.put(left.p, left.q)
		elif (left.p as Array).size() == 2:   # kept before D-341: where it was and how it was turned, standing
			b.p.x = left.p[0]
			b.p.z = left.p[1]
			b.q = Basis(Vector3.UP, deg_to_rad(float(left.get("yaw", 0))))
	if Library.mesh(m.kind).get("ragdoll", false):
		var rag := PropRagdoll.new()
		if rag.bind(ItemKinds.model(m.kind), _body_transform(m, b), left.get("joints", []) if left is Dictionary else []):
			b.rag = rag
		else:
			push_warning("Incompatible fallen staff rig: " + m.kind)
	m.pos = [b.p.x, m.pos[1], b.p.z]
	return b


## Where a dynamic mesh's model is and how it is turned, for the view (D-341):
## its body's middle is the middle of the model as the editor measured it.
func mesh_transform(m: Dictionary) -> Transform3D:
	return _body_transform(m, _body(m))


func _body_transform(m: Dictionary, b) -> Transform3D:
	var sc: Array = m.get("scale", [1, 1, 1])
	return Transform3D(b.q * Basis.from_scale(Vector3(sc[0], sc[1], sc[2])), b.p + b.q * b.origin)


## True while a dynamic mesh stands as it was modelled (the view gives it its soft floor patch).
func mesh_upright(m: Dictionary) -> bool:
	return _body(m).upright()


## Half the box on the floor that holds all of it as it lies, x and z.
func _dyn_half(m: Dictionary) -> Vector2:
	return _body(m).half()


## Where a dynamic mesh is left, for when she comes back (D-268, D-341).
func _keep_mesh(m: Dictionary) -> void:
	if m.has("fallen"):
		return
	var b = _body(m)
	m.pos = [b.p.x, m.pos[1], b.p.z]
	var key := "%s/%d" % [room_id, m.index]
	mesh_at[key] = {"p": [b.p.x, b.p.y, b.p.z], "q": b.turn()}
	if b.rag != null and b.rag.changed:
		mesh_at[key]["joints"] = b.rag.save()


## The fixed outlines near a body: what it can't enter besides the room's walls.
func _solids_near(b) -> Array:
	var h: Vector2 = b.half() + Vector2.ONE * 0.3
	var out: Array = []
	for i in _fixed_solids.size():
		var box: Rect2 = _fixed_boxes[i]
		if box.position.x <= b.p.x + h.x and box.end.x >= b.p.x - h.x and box.position.y <= b.p.z + h.y and box.end.y >= b.p.z - h.y:
			out.append(_fixed_solids[i])
	return out


## The height a standing body (hers, an enemy's) meets a thing at: RAM_Y, kept
## within the middle of the thing as it stands or lies.
func _meet_y(b) -> float:
	var r: float = b.reach_y()
	return clampf(b.ground + RAM_Y, b.p.y - r * 0.4, b.p.y + r * 0.4)


## Walking drags a prop against floor resistance. Running hits higher and can
## tip it. Only resist the part of the step pressing into the prop (D-448).
func _walk_push(kg: float) -> float:
	var load_ratio := kg / PUSH_REF
	return WALK_PUSH / (1.0 + load_ratio * load_ratio)


func _push_meshes(mv: Vector2) -> Vector2:
	var moved := false
	for m in _remains:
		var b = m.body
		var contact: Vector2 = b.penetration(Vector2(x,z) + mv, PROP_RADIUS)
		if contact.dot(mv) > 0.0:
			var at := Vector3(x,0.13,z)
			b.knocked(at, Vector3(mv.x,0,mv.y).normalized(), mv.length() / DT * 0.12, 0.0, 3.5)
	for m in _dynamic():
		var b = _body(m)
		var half: Vector2 = b.half()
		var c := Vector2(b.p.x, b.p.z)
		var pen: Vector2 = b.penetration(Vector2(x, z) + mv, PROP_RADIUS)
		if pen == Vector2.ZERO or pen.dot(mv) <= 0.0:   # not touching it, or moving off it
			continue
		var n := pen.normalized()
		var inward := mv.dot(n)
		var ram := inward / DT > RAM_PACE
		var share: float = RAM_TRANSFER / (1.0 + b.mass / RAM_REF) if ram else _walk_push(b.mass)
		var contact := minf(pen.length(), inward)
		var push := n * contact * share
		mv -= n * contact
		if not _mesh_fits(c + push, half):
			continue
		var travel: Vector2 = b.nudge(push, room.floor, _solids_near(b))
		mv += n * clampf(travel.dot(n), 0.0, contact)
		var at := Vector2(x, z) + mv + n * PROP_RADIUS
		b.knocked(Vector3(at.x, _meet_y(b) if ram else b.p.y, at.y), Vector3(n.x, 0.0, n.y), inward * share / DT * (1.0 if ram else 0.2))
		_keep_mesh(m)
		moved = true
	if moved:
		_refresh_blocks()
	return mv


## Whether a mesh pushed to `c` keeps clear of standing enemies.
func _mesh_fits(c: Vector2, half: Vector2) -> bool:
	for e in enemies:
		if not e.lying() and absf(e.x - c.x) < half.x + e.RADIUS and absf(e.z - c.y) < half.y + e.RADIUS:
			return false
	return true


## Her blow on dynamic meshes in its reach (D-268, D-341). True when one was hit.
func _strike_meshes(s: Dictionary, rising: bool) -> bool:
	var heavy: bool = s.get("heavy", false) or counter
	var kind := "heavy" if heavy else ("kick" if action.contains("kick") else "light")
	return _blow_meshes(Vector2(x, z), Vector2(fx, fz), s.reach, s.width, MESH_HIT[kind], BLOW_Y[kind],
		RISING_LIFT if rising else BLOW_LIFT[kind], {"heavy": heavy, "move": action})


## An enemy's blow `h` (a hit of its move: [tick, reach, cone, share]) knocks loose things too.
func enemy_blow(e, h: Array) -> void:
	_blow_meshes(Vector2(e.x, e.z), Vector2(e.fx, e.fz), float(h[1]), 0.45, MESH_HIT.kick * clampf(float(h[3]), 0.6, 1.4),
		BLOW_Y.heavy, BLOW_LIFT.light, {"heavy": false, "move": "enemy"})


## A blow from `from` the way `face`, `reach` long and `width` to each side: every
## dynamic mesh in it is knocked off that way, slower the heavier it is
## (`power` is the speed it gives something weightless). It lands where the
## blow's line meets the thing, `height` over the floor: off its middle it
## turns it, above its middle it tips it, and `lift` of it goes upward.
func _blow_meshes(from: Vector2, face: Vector2, reach: float, width: float, power: float, height: float, lift: float, ev: Dictionary) -> bool:
	var hit := false
	var side := Vector2(-face.y, face.x)
	for m in _dynamic() + _remains:
		var b = _body(m)
		var half: Vector2 = b.half()
		var delta := Vector2(b.p.x, b.p.z) - from
		var ahead := face.dot(delta)
		var off := side.dot(delta)
		var r := maxf(half.x, half.y)
		if ahead < -HIT_BACK or ahead > reach + r or absf(off) > width + r:
			continue
		var across: float = absf(side.x) * half.x + absf(side.y) * half.y   # half of it across the blow, and along it
		var along: float = absf(face.x) * half.x + absf(face.y) * half.y
		var at2: Vector2 = Vector2(b.p.x, b.p.z) - side * clampf(off, -across * 0.9, across * 0.9) - face * along * 0.9
		var ry: float = b.reach_y()
		var at := Vector3(at2.x, clampf(b.ground + height, b.p.y - ry * 0.35, b.p.y + ry * 0.35), at2.y)
		b.blow(at, Vector3(face.x, lift, face.y), power / (1.0 + b.mass / HIT_REF))
		hit = true
		var e := {"type": "mesh_hit", "id": str(m.get("id", "")), "x": b.p.x, "z": b.p.z, "weight": b.mass, "material": b.material, "mesh_kind": m.get("kind", ""), "impact_sound": m.get("impact_sound", "")}
		e.merge(ev)
		events.append(e)
	return hit


## Her bullet along (dx, dz) from (gx, gz) meets a loose thing before `near` m:
## the thing, where and how far, or {}. One lower than the bullet flies is hit
## only when nothing else is (`free`): she is shooting at it.
func _loose_on_line(gx: float, gz: float, near: float, free: bool) -> Dictionary:
	var best := {}
	for m in _dynamic() + _remains:
		var b = _body(m)
		var half: Vector2 = b.half()
		if b.p.y + b.reach_y() - b.ground < BULLET_Y * 0.8 and not free:
			continue
		# The line through its box on the floor: where it goes in.
		var t0 := 0.0
		var t1: float = near
		for k in 2:
			var o: float = (gx if k == 0 else gz) - (b.p.x if k == 0 else b.p.z)
			var d: float = fx if k == 0 else fz
			var hk: float = half.x if k == 0 else half.y
			if absf(d) < 0.000001:
				if absf(o) > hk:
					t1 = -1.0
				continue
			var ta := (-hk - o) / d
			var tb := (hk - o) / d
			t0 = maxf(t0, minf(ta, tb))
			t1 = minf(t1, maxf(ta, tb))
		if t1 < t0 or not Geom.clear_line(sight_walls, x, z, gx + fx * t0, gz + fz * t0):
			continue
		near = t0
		best = {"m": m, "at": Vector3(gx + fx * t0, clampf(b.ground + BULLET_Y, b.p.y - b.reach_y() + 0.03, b.p.y + b.reach_y() - 0.03), gz + fz * t0)}
	return best


## Her bullet lands on a loose thing: it is knocked the way the bullet went.
func _shoot_mesh(got: Dictionary) -> void:
	var m: Dictionary = got.m
	var b = _body(m)
	b.punch(Vector3(fx, 0.0, fz) * minf(SHOT_KICK, b.mass * SHOT_MAX_SPEED), got.at - b.p)
	events.append({"type": "mesh_hit", "id": str(m.get("id", "")), "x": got.at.x, "y": got.at.y, "z": got.at.z, "weight": b.mass, "material": b.material, "mesh_kind": m.get("kind", ""), "impact_sound": m.get("impact_sound", ""), "heavy": false, "move": "shot"})


## Enemies knock loose things as they move (D-341): one walking into a thing
## pushes it with what a body can (PUSH_J), one thrown back or charging hits it
## with its weight, and one that falls knocks away what it falls on.
func _enemies_shove(dyn: Array) -> void:
	for e in enemies:
		var now := Vector2(e.x, e.z)
		var was: Vector2 = _enemy_was.get(e.index, now)
		_enemy_was[e.index] = now
		var lay: bool = _enemy_lay.get(e.index, e.lying())
		_enemy_lay[e.index] = e.lying()
		if e.lying():
			if not lay:   # it falls: along where its body comes to lie
				var to: Vector2 = e.body_at()
				var way := (to - now).normalized() if to.distance_to(now) > 0.01 else Vector2(-e.fx, -e.fz)
				for m in dyn:
					var b = _body(m)
					var c := Vector2(b.p.x, b.p.z)
					var near: Array = Geom.segments_nearest(now, to, c, c)
					var half: Vector2 = b.half()
					if (near[0] as Vector2).distance_to(c) < 0.35 + maxf(half.x, half.y):
						var away := (c - now).normalized() if c.distance_to(now) > 0.01 else way
						away = (away + way).normalized() if (away + way).length() > 0.01 else way
						b.knocked(Vector3(c.x, minf(b.ground + 0.5, b.p.y + b.reach_y() * 0.5), c.y) - Vector3(away.x, 0.0, away.y) * minf(half.x, half.y),
							Vector3(away.x, 0.0, away.y), FALL_SHOVE * BODY_KG / (BODY_KG + b.mass), 0.0, BODY_KG * FALL_SHOVE)
			continue
		var u := (now - was) / DT
		if u.length() < 0.3 or u.length() > 15.0 or e.shadowing():   # still, or gone somewhere at once
			continue
		for m in dyn:
			var b = _body(m)
			var half: Vector2 = b.half()
			var c := Vector2(b.p.x, b.p.z)
			var at := Vector2(clampf(now.x, c.x - half.x, c.x + half.x), clampf(now.y, c.y - half.y, c.y + half.y))
			var gap := at - now
			var d := gap.length()
			if d > e.RADIUS + 0.08:
				continue
			var n := gap / d if d > 0.001 else (c - now).normalized()
			var un := u.dot(n)
			if un <= 0.2:
				continue
			var thrown: bool = e.push > 0.0 or e.attack_t > 0
			b.knocked(Vector3(at.x, _meet_y(b), at.y), Vector3(n.x, 0.0, n.y), un * BODY_KG / (BODY_KG + b.mass) if thrown else un * _walk_push(b.mass), 0.0, BODY_KG * un if thrown else PUSH_J)


## Each tick: loose things that are moving go on, meet the floor, walls, props,
## each other, her and the enemies, and come to rest (D-341).
func _step_meshes() -> void:
	if shove.length() > 0.0005:   # a thing that met her shoves her a little
		var part := shove / 3.0 if shove.length() > 0.02 else shove
		shove -= part
		if dead_t == 0 and door_t == 0:
			_try_move(part.x, part.y)
	var dyn := _dynamic() + _remains
	if dyn.is_empty():
		return
	_enemies_shove(dyn)
	var bodies: Array = dyn.map(func(m): return _body(m))
	if bodies.all(func(b): return b.asleep and (b.rag == null or b.rag.ticks == 0)):
		return
	var awake: Array = bodies.map(func(b): return not b.asleep)
	for b in bodies:
		if not b.asleep:
			b.step(room.floor, _solids_near(b))
	for i in bodies.size():
		for j in range(i + 1, bodies.size()):
			var a = bodies[i]
			var b = bodies[j]
			if a.asleep and b.asleep:
				continue
			var ha: Vector2 = a.half()
			var hb: Vector2 = b.half()
			if absf(a.p.x - b.p.x) < ha.x + hb.x and absf(a.p.z - b.p.z) < ha.y + hb.y:
				DynBody.collide(a, b)
	var her := Vector2(x, z)
	for i in bodies.size():
		var b = bodies[i]
		var m: Dictionary = dyn[i]
		m["rang"] = maxi(int(m.get("rang", 0)) - 1, 0)
		if not awake[i] and b.asleep:
			if b.rag != null and b.rag.ticks > 0:
				b.rag.step(mesh_transform(m), b, room.floor, _solids_near(b))
				_keep_mesh(m)
			continue
		# Prone enemies stay passable, even across a narrow doorway.
		if m.has("fallen"):
			b.rag.step(mesh_transform(m), b, room.floor, _solids_near(b))
			continue
		# Her body: it bounces off, and a heavy fast one shoves her.
		var contact_speed: float = b.meet_round(her.x, her.y, PROP_RADIUS)
		if contact_speed >= BUMP_V and contact_speed * b.mass >= BUMP_P:
			var away := (her - Vector2(b.p.x, b.p.z)).normalized()
			shove = away * clampf(contact_speed * b.mass / 300.0, 0.04, 0.2)
			events.append({"type": "mesh_bump", "x": x, "z": z, "weight": b.mass, "material": b.material, "mesh_kind": m.get("kind", ""), "impact_sound": m.get("impact_sound", ""), "her": true})
		for e in enemies:
			if e.lying() or e.shadowing() or e.airborne():
				continue
			var met: float = b.meet_round(e.x, e.z, e.RADIUS)
			if met >= BUMP_V and met * b.mass >= BUMP_P and e.floor_t == 0:
				e.take_hit(b.p.x, b.p.z, BUMP_PUSH, BUMP_STUN, 0)
				events.append({"type": "mesh_bump", "x": e.x, "z": e.z, "weight": b.mass, "material": b.material, "mesh_kind": m.get("kind", ""), "impact_sound": m.get("impact_sound", ""), "her": false})
		if b.knock >= KNOCK_V and int(m.rang) == 0:   # heard: on the floor, a wall, a prop, another thing
			m.rang = KNOCK_GAP
			events.append({"type": "mesh_knock", "id": str(m.get("id", "")), "x": b.p.x, "z": b.p.z, "speed": b.knock, "weight": b.mass, "material": b.material, "mesh_kind": m.get("kind", ""), "impact_sound": m.get("impact_sound", "")})
		if b.rag != null:
			b.rag.step(mesh_transform(m), b, room.floor, _solids_near(b))
		_keep_mesh(m)
	_refresh_blocks()


