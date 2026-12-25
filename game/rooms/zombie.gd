## A zombie in the room rules (D-037): stands until it can see the player,
## then shambles toward them at its walk clip's own stride, turning as it
## goes, and stops at arm's length. It sees along a straight line on the floor
## plan: the room's walls and anything taller than SIGHT_H block it, low props
## (crates, benches) don't.
##
## Pursuit (D-049): the first time it sees her it screams (roar_ticks, turning
## to her), then it is aggroed for good: when she slips out of sight it follows
## the trail of where she walked (a crumb every CRUMB metres), cutting to the
## newest crumb it can walk straight to. Rooms are joined by closed doors and
## each zombie belongs to its room, so it never follows her through one.
##
## Hits (D-038): each punch or kick that connects staggers it (it turns to face
## the attacker and is pushed back; how long and how far is the blow's, D-127);
## the HP-th hit drops it.
##
## Rise immediately after the fall. Contacts keep moving the body while the
## stand clip runs. Only the first hit deals full damage.
##
## The swipe (D-109): at arm's length and facing her it swipes (its attack
## clip): a slow wind-up, a quick swing (ATTACK_SWING), then on tick ATTACK_HIT
## the blow lands if she is still in front and in reach, and a short recovery
## (D-127). Hitting it first cancels the swipe.
##
## Hesitation (D-157): it is not a machine. Before it reacts to her, before it
## sets off walking and before each swipe it waits a random 0 to `delay` ticks
## (a second, unless its type says otherwise). Being hit is never delayed.
##
## The counter (D-157): a blow staggers it, and her string of blows keeps it
## staggered. The moment a stagger runs out with her still in reach (a gap in
## the string) it swipes at once: no hesitation and no rest since its last.
##
## Bodies (D-272): a type's base picks its body: "zombie" (the cyber zombie) or
## "ninja" (the termininja). The body sets its size, its walk, its fall and its
## moves: each move is a clip played at its own pace (`keys`: [tick, s into the
## clip]), blows that land on given ticks (`hits`: [tick, reach, cone, share of
## its damage]), the range it starts from (`near`..`far`, facing her by `face`)
## and, for a charge, the clip's travel on the floor (`travel`: [s, m]), which
## the sim carries it along. The zombie has one move, its swipe.
##
## Awareness (D-301): until it is aggroed it notices her only within `sight`
## metres and inside its field of view (`view`, degrees across, round the way
## it faces), or by ear: running within `hear` metres, walking within half
## that, whichever way it faces. Standing still she makes no sound. Each base
## has its own (AWARE), and a type can set its own. Once aggroed it hunts her
## as before, by line of sight alone.
extends RefCounted

const Geom = preload("res://game/rooms/geom.gd")
const Library = preload("res://game/rooms/library.gd")

const SCALE := 0.88         # the cyber zombie (D-046) at about the kunoichi's height: head 1.31 m standing
const WALK_PLAY := 2.9      # cyber zombie pursuit, scaled by the variant's speed in both sim and view
const WALK := 0.351 * SCALE * WALK_PLAY   # m/s: the clip's stride at that pace (build_enemy.py prints it), so feet don't slide
const ROAR_SPEED := 1.4
const CRUMB := 0.35         # m between the crumbs of her trail it follows out of sight
const CRUMBS := 64          # crumbs kept (the oldest drop off)
const RADIUS := 0.3         # its footprint: a pill this wide (D-050), PILL_FRONT ahead to PILL_BACK behind
const PILL_FRONT := 0.2
const PUSH_STEP := 0.085    # maximum knockback travel per tick
const CORRECTION := 0.025   # maximum extra separation or wall correction per tick
const APART := 0.6          # m: two enemies on their feet keep at least this far apart, centre to centre (D-163)
const PILL_BACK := 0.1
const RECOIL_BACK := 0.32   # the stagger twists the shoulders behind the standing footprint
const FALL_LEN := 1.45 * SCALE   # its fall carries the body this far back: kept clear of scenery
const FALL_R := 0.32
const SETTLE := 0.12             # share of its shift toward room for the fall made each tick
const REACH := 0.75         # stops this far from the player (centre to centre)
const TURN := 0.06          # slower to turn than the player
const SIGHT_H := 1.2        # props at least this tall block its sight
const HP := 7               # blows to drop it: her whole six-move string, whose second kick lands twice (director, D-140)
const ORGANIC := true       # bleeds when hit (D-039); machines would spark
const STUN := 36            # ticks staggered by a hit when the blow doesn't say (its hit clip at HIT_SPEED)
const HIT_SPEED := 1.9      # the hit clip plays this much faster than its own pace
const PUSH_TICKS := 8
# The swipe's clip (2.57 s; the hand is furthest out 1.05 s in) in three parts,
# each at its own pace (D-127): it raises its arm slowly, swings fast, then
# gathers itself. [ticks, seconds of clip] where each part ends.
const ATTACK_SWING := 22     # tick the wind-up ends and the hand starts forward (30 before D-210: a shorter build-up)
const ATTACK_HIT := 30       # the tick the hand is furthest out (40 before D-210)
const ATTACK_TICKS := 88     # the whole swipe: wind-up, blow and recovery
const ATTACK_CLIP := [0.72, 1.05, 2.3]   # s into the clip at ATTACK_SWING, ATTACK_HIT and ATTACK_TICKS
## Negative frames after her hook (D-332): GAP_CHANCE of the time the hook that
## ends her punches staggers it only GAP_STUN ticks, so it is free before she
## is, and its counter comes through her blows (they still hurt it).
const GAP_CHANCE := 0.5
const GAP_STUN := 16
const ATTACK_FROM := 1.05    # m: it starts a swipe with her this close (0.95 before D-210)...
const ATTACK_FACE := 0.7     # ...and this squarely ahead (cos: 45 degrees; 0.85 before D-210): it turns to her in the wind-up
const ATTACK_REACH := 1.15   # m: the blow lands on her within this (its hand gets 0.78 m out; 1.05 before D-210)...
const ATTACK_CONE := 0.5     # ...and no further round than this (cos: 60 degrees either side)
const ATTACK_COOL := 35      # ticks after a swipe before the next (50 before D-210)
const WAIT_GAP := 1.3        # m: waiting for its turn to swipe, it stands just beyond ATTACK_REACH (D-225)
## Surrounding her (D-240): a waiting enemy keeps at least FLANK_APART round
## from the others around her, and every FLANK_EVERY ticks (least, most) it
## shifts its place by up to FLANK_SHIFT, so a crowd closes in from all sides
## and keeps moving.
const FLANK_APART := deg_to_rad(80.0)
const FLANK_SHIFT := deg_to_rad(15.0)
const FLANK_EVERY := [120, 260]
const FLANK_NEAR := 0.2      # m from its place that counts as there
## Wising up to a beating (D-241): blows that come within BEAT_GAP ticks of
## each other are one beating. Past BEAT_FREE blows each one staggers it
## BEAT_DROP less, down to BEAT_LEAST of the stagger, so a string held on and
## on leaves gaps for its counter (D-157).
const BEAT_GAP := 60
const BEAT_FREE := 7
const BEAT_DROP := 0.15
const BEAT_LEAST := 0.4
const DAMAGE := 20           # life points a swipe takes (director: 100 in all)
const GETUPS := 1           # times it gets back up (director)
const FALL_TICKS := 100     # ticks from the blow that drops it until its body is on the floor (1.65 s into the death clip)
const GROUND_HP := 3
const GROUND_NUDGE := 0.30
const SWEEP_PUSH := 0.60
const BODY_HALF := 0.65 * SCALE   # half the lying body's length, along the way it fell
const STAND_FROM := 1.2     # s into the stand clip it starts (it lies still until about 1.5 s)
const STAND_SPEED := 1.44    # +20% (D-114)
const RISE := 221           # ticks to get up: it is on its feet 6.5 s into the clip: (6.5 - STAND_FROM) / STAND_SPEED
# Where the fallen body lies, in its own frame (x its left... as the model's x, z ahead),
# measured from the clips (D-046), scaled:
const RISE_BLEND := 30        # ticks matching the half-second fall-to-stand blend
const RISE_SHIFT := Vector2(-0.189, -0.192) * SCALE   # the stand clip's first hips sit here from the death clip's last
const BODY_AT := Vector2(-0.02, -1.275) * SCALE       # the middle of the lying body (for its blood pool)
## The kick fall (D-248): the drop kick throws it back off its feet whatever
## its life. Its own clip (from frame 18, where the blow lands) carries the
## body 0.63 m back where the death clip carries it 1.04 m, and it is down
## sooner; on top of that the blow sends it KICK_FLY metres back as it flies
## (less if a wall or a prop is in the way).
const KICK_FLY := 1.2
const BLAST_FLY := 3.4
const BLAST_LIFT := 0.72
const NOOR_SLIDE_TICKS := 22  # final part of the 70-tick shotgun knockback
const KICK_FALL_TICKS := 50                # its body on the floor (frame 45, from frame 20)
const KICK_BACK := 0.41 * SCALE            # how much less far back it lies than after the death clip
const KICK_BODY_AT := BODY_AT + Vector2(0.0, KICK_BACK)
const KICK_RISE_SHIFT := RISE_SHIFT + Vector2(0.0, KICK_BACK)

## The cyber zombie's one move: its swipe (D-109, D-127, D-210).
const SWIPE := {"name": "swipe", "clip": "attack", "keys": [[0, 0.0], [ATTACK_SWING, 0.72], [ATTACK_HIT, 1.05], [ATTACK_TICKS, 2.3]],
	"hits": [[ATTACK_HIT, ATTACK_REACH, ATTACK_CONE, 1.0]], "near": 0.0, "far": ATTACK_FROM, "face": ATTACK_FACE, "cool": ATTACK_COOL, "track": ATTACK_SWING}

## The termininja (D-272): its model, as tall as the zombie's (1.89 m), at
## NINJA_SCALE: a head taller than her. Its legs are NINJA_LEGS of the
## zombie's, so the zombie's clips it borrows (hit, stand, kick_fall) carry it
## that much less far: the zombie's numbers for them, times NINJA_GEO.
const NINJA_SCALE := 0.93
const NINJA_LEGS := 0.967 / 1.036
const NINJA_GEO := NINJA_SCALE * NINJA_LEGS / SCALE
const NINJA_WALK_PLAY := 0.8     # a deliberate stalk: its walk at 0.8 of the clip's pace
const NINJA_WALK := 1.286 * NINJA_SCALE * NINJA_WALK_PLAY
const NINJA_ROAR_SPEED := 1.6
# Its own death clip: the body is down 2.1 s in, lying back from where it stood,
# its middle 0.9 m back, head 1.8 m back (measured, D-272).
const NINJA_FALL_TICKS := 126
const NINJA_FALL_LEN := 1.23 * NINJA_SCALE
const NINJA_BODY_AT := Vector2(0.0, -0.9) * NINJA_SCALE
## Its moves (D-272), from the clips (s into each, measured):
## - slash (the swipe clip): it raises both blades, lunges half a step and
##   brings the left one down 1.33 s in. Its body stays where it stood.
## - charge (the sword attack clip): a dash of 2.86 m with a slash at 0.58 s
##   and another at 1.0 s. It crouches for a beat first (the tell).
## - leap (the jump attack clip): a leap of 1.7 m that lands both blades 1.67 s
##   in. In the air (0.55 to 1.6 s) nothing reaches it.
const NINJA_SLASH := {"name": "slash", "clip": "swipe", "keys": [[0, 0.0], [40, 1.17], [48, 1.33], [110, 2.45]],
	"hits": [[48, 1.55, 0.5, 1.25]], "near": 0.0, "far": 1.4, "face": 0.7, "cool": 40, "track": 40}
const NINJA_CHARGE := {"name": "charge", "clip": "attack", "keys": [[0, 0.0], [14, 0.03], [46, 0.567], [71, 1.0], [90, 1.3]],
	"hits": [[46, 1.3, 0.5, 0.75], [71, 1.3, 0.5, 0.75]], "near": 1.8, "far": 2.9, "face": 0.9, "cool": 70, "track": 14,
	"travel": [[0.0, 0.0], [0.067, 0.123], [0.133, 0.283], [0.2, 0.541], [0.267, 0.791], [0.333, 1.014], [0.4, 1.225], [0.467, 1.413],
		[0.533, 1.598], [0.6, 1.879], [0.667, 2.155], [0.733, 2.351], [0.8, 2.516], [0.867, 2.676], [0.933, 2.773], [1.0, 2.815],
		[1.1, 2.853], [1.2, 2.862], [1.3, 2.862]]}
const NINJA_LEAP := {"name": "leap", "clip": "jump_attack", "keys": [[0, 0.0], [24, 0.5], [94, 1.67], [150, 3.08]],
	"hits": [[94, 1.45, 0.6, 1.5]], "near": 2.2, "far": 2.95, "face": 0.9, "cool": 90, "track": 24, "chance": 0.35, "air": [0.55, 1.6],
	"travel": [[0.0, 0.0], [0.3, 0.027], [0.5, 0.113], [0.6, 0.362], [0.7, 0.557], [0.8, 0.737], [0.9, 0.914], [1.0, 1.084],
		[1.1, 1.223], [1.2, 1.349], [1.3, 1.481], [1.4, 1.554], [1.5, 1.596], [1.6, 1.613], [1.7, 1.665], [1.8, 1.714],
		[1.9, 1.756], [2.0, 1.789], [2.2, 1.791], [2.4, 1.719], [2.6, 1.687], [2.8, 1.673], [3.08, 1.717]]}
## The Tenant (D-289): her own body, the armored kunoichi, as an enemy: a
## failed relay, a vessel Greywire got into. It plays her clips (the view maps
## the rules' clip names onto them): it limps on her injured walk, twitches
## (her hit reaction) when it first sees her, and fights with a slowed wind-up
## of her first punch and her first kick. Its numbers are her body's: her
## height, her injured walk (1.015 m/s at its clip's pace), her fall.
const TENANT_WALK := 1.015
const TENANT_FALL_TICKS := 70    # her fall clip: the body is down 1.15 s in
const TENANT_FALL_LEN := 1.4
const TENANT_BODY_AT := Vector2(0.0, -0.75)
const TENANT_STRIKE := {"name": "strike", "clip": "punch1", "keys": [[0, 0.0], [20, 0.06], [32, 0.1], [60, 0.333]],
	"hits": [[32, 1.15, 0.5, 1.0]], "near": 0.0, "far": 1.05, "face": 0.7, "cool": 45, "track": 20, "link_at": 38, "then": [["punch2", 1.0]]}
# At 0.25 s the boot reaches 1.10 m and is still moving out. Commit at
# the start of the extension so the dodge cue and the hit share one clock.
const TENANT_KICK := {"name": "kick", "clip": "kick1", "keys": [[0, 0.0], [18, 0.1], [28, 0.25], [38, 0.42], [70, 0.83]],
	"hits": [[28, 1.35, 0.5, 1.2]], "near": 0.6, "far": 1.3, "face": 0.8, "cool": 60, "track": 18, "chance": 0.45, "link_at": 36, "then": [["kick2", 1.0]]}
## Clone basics link once on contact. Start the second strike during
## recovery and advance only enough to cover the opening hit's recoil.
## Timings are her ATTACKS' (room_sim.gd): keys [tick, s into the clip].
const ALTER_WALK := 1.23         # her walk's stride (room_sim WALK)
const ALTER_DODGE_CHANCE := 0.3  # it dodges her first blow this often
const ALTER_DODGE_FROM := 1.6    # m: her blow must be this close to make it dodge
## Now and then its dodge is her shadow step instead (D-327): a long spring to a
## side with her side dodge, leaving red afterimages, as her focus leaves blue ones.
const ALTER_SHADOW_CHANCE := 0.2  # of its dodges
const ALTER_SHADOW_L := {"name": "dodge_left", "clip": "dodge_left", "keys": [[0, 0.0], [30, 0.367]], "hits": [], "near": 0.0, "far": 0.0, "face": 0.0, "cool": 30, "track": 0, "travel": [[0.0, 0.0], [0.033, 0.055], [0.067, 0.164], [0.1, 0.327], [0.133, 0.525], [0.167, 0.737], [0.2, 0.947], [0.233, 1.149], [0.267, 1.329], [0.3, 1.462], [0.333, 1.539], [0.367, 1.566]], "side": -1, "shadow": true}
const ALTER_SHADOW_R := {"name": "dodge_right", "clip": "dodge_right", "keys": [[0, 0.0], [30, 0.367]], "hits": [], "near": 0.0, "far": 0.0, "face": 0.0, "cool": 30, "track": 0, "travel": [[0.0, 0.0], [0.033, 0.055], [0.067, 0.164], [0.1, 0.327], [0.133, 0.525], [0.167, 0.737], [0.2, 0.947], [0.233, 1.149], [0.267, 1.329], [0.3, 1.462], [0.333, 1.539], [0.367, 1.566]], "side": 1, "shadow": true}
# Same 60 Hz clip and radial strike as Noor. Commit only from close range.
const KIP_TICKS := 68
const KIP_HIT := 32
const KIP_RANGE := 1.6
const KIP_TRIGGER := 1.2
const ALTER_KIP := {"name": "kip_up", "clip": "kip_up", "keys": [[0, 0.0], [KIP_TICKS, KIP_TICKS / 60.0]],
	"hits": [[KIP_HIT, KIP_RANGE, -1.0, 1.0]], "track": 0, "cool": 30, "air": [0.0, 0.45]}
const ALTER_RISE_FROM := 0.25    # s into her fall clip the rise ends (its first beat is the blow's stagger)
const ALTER_GROUNDED_TICKS := 30  # half a second to follow up after landing
const ALTER_RISE_TICKS := 74     # rewind from floor contact over the full recovery
const ALTER_JAB := {"name": "punch1", "clip": "punch1", "keys": [[0, 0.0], [14, 0.1], [18, 0.167], [28, 0.333]], "hits": [[14, 1.1, 0.5, 0.6]], "near": 0.0, "far": 1.1, "face": 0.7, "cool": 30, "track": 12, "link_at": 20, "then": [["punch2", 1.0]]}
const ALTER_KICK := {"name": "kick1", "clip": "kick1", "keys": [[0, 0.0], [26, 0.283], [30, 0.367], [49, 0.817]], "hits": [[21, 1.3, 0.5, 1.0]], "near": 0.75, "far": 1.3, "face": 0.8, "cool": 40, "track": 17, "chance": 0.45, "link_at": 29, "then": [["kick2", 1.0]]}
const ALTER_RUN_KICK := {"name": "run_kick", "clip": "run_kick", "keys": [[0, 0.083], [22, 0.6], [31, 0.75], [65, 1.45]], "hits": [[9, 1.0, 0.5, 0.4], [22, 1.35, 0.6, 1.5]], "near": 0.0, "far": 2.8, "face": 0.9, "cool": 90, "track": 9, "travel": [[0.0, 0.0], [0.067, 0.127], [0.133, 0.243], [0.2, 0.472], [0.267, 0.755], [0.333, 1.047], [0.4, 1.348], [0.467, 1.618], [0.533, 1.817], [0.6, 1.889], [0.667, 1.882], [0.733, 1.873], [0.8, 1.868], [0.867, 1.834], [0.933, 1.778], [1.0, 1.731], [1.067, 1.729], [1.133, 1.74], [1.2, 1.726], [1.267, 1.708], [1.333, 1.686], [1.4, 1.667], [1.45, 1.659]]}   # (D-336: from its crouch, 0.083 s into the clip, only after ALTER_CROUCH)
const ALTER_CROUCH_FIRST := 90   # ticks into a fight before its first crouch (D-335)
## The flip is something it does often, not every time it can (D-348): when it
## could crouch for it, it does so this often; otherwise it comes in close, and
## the flip waits ALTER_FLIP_PASS ticks (from, to) before it is thought of again.
const ALTER_FLIP_CHANCE := 0.4
const ALTER_FLIP_PASS := [45, 120]
## Its flip's startup (D-336): the flip clip into its crouch (0.083 s in), held
## 0.1, 0.2 or 0.3 s at random (the player's window), then the flip from there.
## Not again for `again` ticks; from 1.6 to 2.6 m.
const ALTER_CROUCH_1 := {"name": "crouch", "clip": "run_kick", "keys": [[0, 0.0], [5, 0.083], [11, 0.083]], "hits": [], "near": 1.6, "far": 2.6, "face": 0.9, "cool": 0, "track": 11, "then": [["run_kick", 1.0]], "again": 300}
const ALTER_CROUCH_2 := {"name": "crouch", "clip": "run_kick", "keys": [[0, 0.0], [5, 0.083], [17, 0.083]], "hits": [], "near": 1.6, "far": 2.6, "face": 0.9, "cool": 0, "track": 17, "then": [["run_kick", 1.0]], "again": 300}
const ALTER_CROUCH_3 := {"name": "crouch", "clip": "run_kick", "keys": [[0, 0.0], [5, 0.083], [23, 0.083]], "hits": [], "near": 1.6, "far": 2.6, "face": 0.9, "cool": 0, "track": 23, "then": [["run_kick", 1.0]], "again": 300}
const ALTER_CROUCHES := [ALTER_CROUCH_1, ALTER_CROUCH_2, ALTER_CROUCH_3]
const ALTER_CROSS := {"name": "punch2", "clip": "punch2", "keys": [[0, 0.0], [10, 0.2], [14, 0.267], [27, 0.5]], "hits": [[10, 1.15, 0.5, 0.7]], "near": 0.0, "far": 1.15, "face": 0.6, "cool": 30, "track": 8, "finisher": true}
const ALTER_KICK2 := {"name": "kick2", "clip": "kick2", "keys": [[0, 0.0], [16, 0.35], [28, 0.55], [51, 0.983]], "hits": [[16, 1.3, 0.5, 0.6]], "near": 0.0, "far": 1.3, "face": 0.6, "cool": 45, "track": 14, "finisher": true}
# Forward roll root samples (fighter_root.json), compressed to a 3.4 m shadow step.
const SLUG_STEP := {"name": "slug_step", "clip": "roll", "keys": [[0, 0.0], [30, 0.867]],
	"hits": [], "cool": 0, "track": 0, "shadow": true, "again": 150, "then": [["punch1", 1.0]],
	"travel": [[0.0, 0.0], [0.1, 0.416], [0.2, 0.902], [0.3, 1.409], [0.4, 1.997],
		[0.5, 2.431], [0.6, 2.645], [0.7, 2.921], [0.8, 3.201], [0.867, 3.4]]}
const ALTER_DODGE := {"name": "dodge_back", "clip": "dodge_back", "keys": [[0, 0.0], [29, 0.483]], "hits": [], "near": 0.0, "far": 0.0, "face": 0.0, "cool": 24, "track": 0, "travel": [[0.0, 0.0], [0.05, -0.038], [0.1, -0.156], [0.15, -0.415], [0.2, -0.703], [0.25, -0.985], [0.3, -1.247], [0.35, -1.432], [0.4, -1.479], [0.45, -1.512], [0.483, -1.522]], "back": true}
const ALTER_MOVES := {"punch1": ALTER_JAB, "punch2": ALTER_CROSS, "kick1": ALTER_KICK,
	"kick2": ALTER_KICK2, "run_kick": ALTER_RUN_KICK, "crouch": ALTER_CROUCH_2, "dodge_back": ALTER_DODGE,
	"dodge_left": ALTER_SHADOW_L, "dodge_right": ALTER_SHADOW_R}
# A deflected flip keeps its clip and clock, with no more contact or forward travel.
const ALTER_FLIP_RECOVERY := {"name": "flip_recovery", "clip": ALTER_RUN_KICK.clip,
	"keys": ALTER_RUN_KICK.keys, "hits": [], "track": 0, "cool": ALTER_RUN_KICK.cool}
const WHOOSH_AHEAD := 8         # ticks before a blow its whoosh sounds (D-274)
# Awareness by base (D-301): [sight m, view degrees across, hear m (running; walking half)]
const Boxer = preload("res://game/rooms/boxer.gd")
const Capoeira = preload("res://game/rooms/capoeira.gd")
const Officer = preload("res://game/rooms/containment_officer.gd")
const AWARE := {"boxer": [10.0, 140.0, 5.0], "capoeira": [10.0, 140.0, 5.0], "containment_officer": [10.0, 140.0, 5.0], "zombie": [7.0, 110.0, 3.0], "ninja": [12.0, 150.0, 5.0], "tenant": [9.0, 130.0, 4.0], "alter_ego": [10.0, 140.0, 5.0]}
const CHARGE_STOP := 0.7         # m: a charge or a leap carries it no closer to her than this
# (Each long move starts only from where its blow can land: the charge's first
# slash comes 1.6 m into its travel with 1.3 m of reach, the leap lands 1.55 m
# on with 1.45 m: blades reach past the hands.)

var kind := "zombie"
var base := "zombie"         # its body (D-272): "zombie" or "ninja"
# Its body's numbers (D-272): the zombie's constants, or the ninja's.
var size := SCALE
var walk := WALK
var roar_ticks: int
var fall_len := FALL_LEN
var death_ticks := FALL_TICKS
var body_half := BODY_HALF
var death_body := BODY_AT
var rise_shift := RISE_SHIFT
var rise_t := RISE            # ticks getting up
var rise_blend := RISE_BLEND  # ticks of the fall-to-stand blend
var kick_fall_t := KICK_FALL_TICKS   # ticks from a drop kick until its body is down
var kick_body := KICK_BODY_AT
var kick_rise_shift := KICK_RISE_SHIFT
var moves: Array = [SWIPE]
var move: Dictionary = SWIPE   # the move under way, or the last
var id := ""                 # its spawn's id in the room, for events ("" if it has none)
var index := 0               # its place in the room's enemy list (the dead stay dead, D-043)
# Its type's numbers, from the Library (D-152); the constants above are what a type leaves unsaid.
var max_hp := HP
var damage := DAMAGE
var ground_max := GROUND_HP
var speed := 1.0             # times its walk's own pace
var voice := 1.0             # Zombie vocal pitch, or speed and pitch for Alter Ego (D-335).
var tempo := 1.0             # times her pace it lives at, everything (D-333): it steps that many times a tick, on average
var tempo_acc := 0.0         # steps owed
var evade := 0.3             # her body's: the chance it dodges her first blow (D-325, D-333)
const STAFF_BODIES := ["clinical_staff", "mortuary_staff", "decontamination_worker"]
var body := ""               # Optional appearance folder under models/characters.
var shadow := Color(0.05, 0.55, 1.0)   # the tint of its shadow step's afterimages (D-333)
var delay := 60              # ticks: the most it hesitates before an action (D-157)
var eager := 0.4             # the chance a swipe comes with no hesitation, the moment she is in reach (D-158; 0.2 before D-210)
var intent := ""             # the action it is hesitating before, or doing: "see", "walk", "attack"
var hold := 0                # ticks of that hesitation left
var counter := false         # its stagger just ran out: it swipes at once if she is in reach
var again := {}              # move name -> ticks before it may come again (D-334)
var landed_n := 0            # its move's blows that have landed so far (D-337)
var braced := false          # its stagger from her hook was short (D-332): its counter comes through her blows
var shield_t := 0            # planted in the direction in which it caught the blow
var shield_open_t := 0       # open after a perfect evade or a shield-breaking hit
var shield_recoil_t := 0
var shield_pressure := 0
var shield_pressure_t := 0
var sight := 7.0             # m it sees her from, before it is aggroed (D-301)
var view_cos := cos(deg_to_rad(55.0))   # cos of half its field of view
var hear := 3.0              # m it hears her running from (walking: half)
var seen_said := false       # the room's "it sees her" events have happened
var dead_said := false       # and its "it dies" events
var loot := ""
# Patrol (D-152): a spawn with an area walks it until it sees her: to a spot
# inside the area it can walk straight to, a pause there, then the next.
const PATROL_PAUSE := [60, 200]   # ticks standing at each spot, least and most
const PATROL_TRIES := 12
const PATROL_NEAR := 0.3
var patrol: Array = []       # the area's corners, [] for an enemy that waits where it is
var patrol_to := Vector2.ZERO
var patrol_wait := 0
var patrol_on := false       # walking to patrol_to
var rng := RandomNumberGenerator.new()
var x := 0.0
var z := 0.0
var fx := 0.0
var fz := 1.0
var gait := "walk"
var step_gap := 0.0
var moving := false
var sees := false
var dev_protected := false   # F3, visible enemies only
var hp := HP
var stun := 0                # ticks of stagger left
var hits := 0                # hits taken, so the view restarts the hit clip each time
var remains := {}
var down_age := 0
var dead := false
var floor_t := 0             # ticks left down and getting up (0 when standing)
# A spawn that starts lying down (D-197): it lies still, landed, until it is woken:
# by an event, by a blow or shot, or (wake_sees) when it sees her. Then it gets up.
var asleep := false
var wake_sees := false
var getups := GETUPS
var recovery_hits := 0
var ground_hp := GROUND_HP   # sweeps it can still take on the floor (D-138)
var push := 0.0              # metres still to be pushed back
var push_x := 0.0
var push_z := 0.0
var aggro := false           # has seen her (or been hit): hunts her from now on
var roar := 0                # ticks of its first scream left
var blast_left := 0          # remaining shotgun travel, including any floor slide
var settle := Vector2.ZERO   # still to slide (m) so the fall lands clear of scenery
var fell := "death"          # the clip it fell with: "death" or "kick_fall" (D-248)
var detour: Array[Vector2] = []
var repath := 0
var trail: Array = []        # Vector2: where she went since it last saw her (oldest first)
var freeze := 0              # hit-stop ticks left (D-056): it holds, then reels
var attack_t := 0            # ticks into a swipe, 0 when not swiping (D-109)
var attacks := 0             # swipes begun, so the view restarts the clip
var cool := 0                # ticks until it may swipe again
var flank := 0.0             # its own lean round her, radians (D-240)
var flank_t := 0             # ticks until it shifts it
var beat_n := 0              # blows in the beating it is taking (D-241)
var pace := 1.0              # its share of her pace, for the view: less in focus (D-243)
var beat_t := 0              # ticks since the last of them
var slug_step := false
var wake_kick := false
var step_pending := false
var her_blows := 0           # her attacks begun, as it last saw them (AlterEgo's dodge, D-325)
var _fresh_blow := false     # she began one this tick


var look := ""               # its type's look: "" as built, "hologram" for the neural training (D-257)
var organic := ORGANIC       # it bleeds when hit


func _init(spec: Dictionary) -> void:
	kind = spec.get("kind", "zombie")
	id = str(spec.get("id", ""))
	var def: Dictionary = Library.enemy(kind)
	base = str(def.get("base", "zombie"))
	if base == "ninja":
		size = NINJA_SCALE
		walk = NINJA_WALK
		fall_len = NINJA_FALL_LEN
		death_ticks = NINJA_FALL_TICKS
		body_half = BODY_HALF * NINJA_SCALE / SCALE
		death_body = NINJA_BODY_AT
		rise_shift = RISE_SHIFT * NINJA_GEO
		kick_body = KICK_BODY_AT * NINJA_GEO
		kick_rise_shift = KICK_RISE_SHIFT * NINJA_GEO
		moves = [NINJA_SLASH, NINJA_LEAP, NINJA_CHARGE]
		move = NINJA_SLASH
	elif base in ["capoeira", "boxer", "containment_officer"]:
		size = 1.0
		walk = 1.095
		fall_len = 0.82
		death_ticks = 142
		body_half = 0.7
		death_body = Vector2(0, 0.7)
		kick_body = Vector2(0, -0.82)
		rise_shift = Vector2.ZERO
		kick_rise_shift = Vector2.ZERO
		kick_fall_t = 93
		rise_t = 115
		rise_blend = 12
		if base in ["boxer", "containment_officer"]:
			walk = Officer.WALK if base == "containment_officer" else 0.554
			death_body = kick_body
			death_ticks = 156
			kick_fall_t = 78
			if base == "containment_officer":
				moves = [Officer.KICK, Officer.BATON_STRIKE]
			else:
				moves = []
				for clip in Boxer.OPENERS:
					moves.append(Boxer.strike(clip))
		else:
			moves = Capoeira.strikes()
		move = Officer.BATON_STRIKE if base == "containment_officer" else moves[0]
	elif base == "tenant":
		size = 1.0
		walk = TENANT_WALK
		fall_len = TENANT_FALL_LEN
		death_ticks = TENANT_FALL_TICKS
		body_half = 0.7
		death_body = TENANT_BODY_AT
		rise_shift = Vector2.ZERO
		kick_body = TENANT_BODY_AT
		kick_rise_shift = Vector2.ZERO
		moves = [TENANT_KICK, TENANT_STRIKE]
		move = TENANT_STRIKE
	elif base == "alter_ego":   # her body, her moves (D-325)
		wake_kick = def.get("wake_kick", false)
		size = 1.0
		walk = ALTER_WALK
		fall_len = TENANT_FALL_LEN
		death_ticks = TENANT_FALL_TICKS
		body_half = 0.7
		death_body = TENANT_BODY_AT
		rise_shift = Vector2.ZERO
		kick_body = TENANT_BODY_AT
		kick_rise_shift = Vector2.ZERO
		moves = [ALTER_CROUCH_2, ALTER_KICK, ALTER_JAB]
		again = {"crouch": ALTER_CROUCH_FIRST}   # a fight never opens with its flip (D-335)
		move = ALTER_JAB
	if her_body():
		# Knocked down (D-330), it falls with her full fall, lies, and rises
		# along the same fall played back; no root shift, the clip carries it.
		kick_fall_t = TENANT_FALL_TICKS
		rise_t = ALTER_RISE_TICKS
		rise_blend = 1
	slug_step = base == "alter_ego" and spec.get("slug_step", false)
	var hp_scale := clampf(float(spec.get("hp_scale", 1.0)), 0.1, 10.0)
	max_hp = maxi(roundi(float(def.get("hp", HP)) * hp_scale), 1)
	hp = max_hp
	damage = int(def.get("damage", DAMAGE))
	getups = int(def.get("getups", GETUPS))
	ground_max = maxi(int(def.get("ground_hp", GROUND_HP)), 1)
	ground_hp = ground_max
	speed = clampf(float(def.get("speed", 1.0)), 0.1, 4.0)
	tempo = clampf(float(def.get("tempo", 1.0)), 0.25, 3.0)
	voice = clampf(float(def.get("voice", 1.0)), 0.5, 2.0)
	evade = clampf(float(def.get("evade", ALTER_DODGE_CHANCE)), 0.0, 1.0)
	body = str(def.get("body", ""))
	if base == "alter_ego" and spec.get("body", "") in ["kunoichi_blue", "kunoichi_white", "kunoichi_uber"]:
		body = spec.body
	elif base == "zombie" and spec.get("body", "") in STAFF_BODIES:
		body = spec.body
	if base == "zombie" and body in ["clinical_staff", "mortuary_staff"]:
		voice *= 1.26   # Four semitones higher, with the original grunt and scream timing.
	var sh: Array = def.get("shadow", [])
	shadow = Color(float(sh[0]), float(sh[1]), float(sh[2])) if sh.size() >= 3 else Color(0.05, 0.55, 1.0)
	look = str(def.get("look", ""))
	organic = ORGANIC and look != "hologram"   # a training hologram sparks (D-257)
	if her_body() and not def.has("getups"):   # her body has no clip to get up from her fall in (D-289)
		getups = 0
	# Authored pause on alert, shared by sight and combat noise.
	roar_ticks = clampi(roundi(float(def.get("alert_pause", 0.45)) * 60.0), 0, 180)
	delay = clampi(roundi(float(def.get("delay", 1.0)) * 60.0), 0, 600)
	eager = clampf(float(def.get("eager", 0.4)), 0.0, 1.0)
	var aware: Array = AWARE.get(base, AWARE.zombie)
	sight = clampf(float(def.get("sight", aware[0])), 0.0, 100.0)
	view_cos = cos(deg_to_rad(clampf(float(def.get("view", aware[1])), 0.0, 360.0) * 0.5))
	hear = clampf(float(def.get("hear", aware[2])), 0.0, 100.0)
	patrol = spec.get("patrol", [])
	x = spec.pos[0]
	z = spec.pos[1]
	var yaw := int(spec.get("yaw", 0)) % 360
	var dirs := {0: [0.0, 1.0], 90: [1.0, 0.0], 180: [0.0, -1.0], 270: [-1.0, 0.0]}
	var f: Array = dirs.get((yaw + 360) % 360, [0.0, 1.0])
	fx = f[0]
	fz = f[1]
	if spec.get("down", false):   # lying on the floor, landed, the moment before it would rise (D-197)
		asleep = true
		wake_sees = bool(spec.get("wake_sees", false))
		floor_t = rise_t + 1
		if base in ["ninja", "capoeira", "boxer", "containment_officer"]:   # use the fall that matches its rise clip
			fell = "kick_fall"


## In her shadow step (D-327): the view leaves red afterimages.
func shadowing() -> bool:
	return attack_t > 0 and move.get("shadow", false)


## Her own body (D-289, D-325): the Tenant and AlterEgo.
func her_body() -> bool:
	return base == "tenant" or base == "alter_ego"


## How far into its move's clip (s) it is on tick `t` of it (its `keys`).
func clip_pos(t: float) -> float:
	var k: Array = move.keys
	for i in range(1, k.size()):
		if t <= k[i][0] or i == k.size() - 1:
			var a: Array = k[i - 1]
			var b: Array = k[i]
			return lerpf(a[1], b[1], clampf((t - a[0]) / float(b[0] - a[0]), 0.0, 1.0))
	return 0.0


## The clip its move plays.
func move_clip() -> String:
	return move.clip


## Ticks its move lasts.
func move_ticks() -> int:
	return int(move.keys[-1][0])


## Its move's next blow still to land: [tick, reach, cone, share], or [] (the
## perfect dodge looks for it, D-233).
func next_blow() -> Array:
	if attack_t <= 0:
		return []
	for h in move.hits:
		if h[0] >= attack_t:
			return h
	return []


## Before the last blow of its move: it has the turn to attack (D-225).
func winding() -> bool:
	if attack_t > 0 and move.name == "baton_strike":
		return landed_n == 0 and attack_t <= Officer.BATON_LAST_TICK
	if attack_t > 0 and move.hits.is_empty() and move.has("then"):   # a lead-in (its crouch, D-335, D-336) holds the turn too
		return true
	return attack_t > 0 and not move.hits.is_empty() and attack_t <= int(move.hits[-1][0])


## In the air (a leap): no blow or shot reaches it.
func airborne() -> bool:
	if attack_t <= 0 or not move.has("air"):
		return false
	var s := clip_pos(attack_t)
	return s >= move.air[0] and s <= move.air[1]


## How far into the attack clip (s) the swipe is on tick `t` (ATTACK_CLIP).
static func attack_pos(t: float) -> float:
	if t <= ATTACK_SWING:
		return t * ATTACK_CLIP[0] / ATTACK_SWING
	if t <= ATTACK_HIT:
		return ATTACK_CLIP[0] + (t - ATTACK_SWING) * (ATTACK_CLIP[1] - ATTACK_CLIP[0]) / (ATTACK_HIT - ATTACK_SWING)
	return ATTACK_CLIP[1] + (t - ATTACK_HIT) * (ATTACK_CLIP[2] - ATTACK_CLIP[1]) / (ATTACK_TICKS - ATTACK_HIT)


func parried(from_x: float, from_z: float, push_m: float, stun_t: int) -> void:
	braced = false
	if base == "alter_ego" and attack_t > 0 and move.name == "run_kick":
		move = ALTER_FLIP_RECOVERY
		var away := Vector2(x - from_x, z - from_z).normalized()
		if away.is_zero_approx():
			away = -Vector2(fx, fz)
		push = push_m
		push_x = away.x
		push_z = away.y
		return
	take_hit(from_x, from_z, push_m, stun_t, 0)


func shield_faces(source: Vector2) -> bool:
	if base != "containment_officer" or lying() or stun > 0 or shield_open_t > 0:
		return false
	# He can put the shield back up until the strike commits its direction.
	if attack_t > 0 and attack_t >= int(move.track) and not shield_bash_windup():
		return false
	var to := source - Vector2(x, z)
	return not to.is_zero_approx() and Vector2(fx, fz).dot(to.normalized()) >= Officer.SHIELD_CONE


func shield_bash_windup() -> bool:
	return attack_t > 0 and attack_t < Officer.BASH_HIT and move.name == "shield_bash"


func shield_raised() -> bool:
	return shield_t > 0 or shield_bash_windup()


func shield_footprint() -> Array[Vector2]:
	var bashing := shield_bash_windup()
	if lying() or (shield_t == 0 and not bashing):
		return []
	var progress := float(attack_t) / Officer.BASH_HIT if bashing else float(Officer.BLOCK_TICKS - shield_t) / Officer.BLOCK_CLIP_TICKS
	var weight := smoothstep(0.0, 1.0, progress)
	var reach := Officer.SHIELD_BASH_EDGE if bashing else Officer.SHIELD_PLANTED
	return [
		local_to_world(Officer.SHIELD_START[0].lerp(reach[0], weight)),
		local_to_world(Officer.SHIELD_START[1].lerp(reach[1], weight)),
	]


func brace_shield(melee := false) -> void:
	if shield_bash_windup():
		return
	if melee:
		shield_pressure = mini(shield_pressure + 1, Officer.BASH_BLOCKS)
		shield_pressure_t = Officer.BASH_PRESSURE_TICKS
	if shield_t == 0:
		shield_t = Officer.BLOCK_TICKS
	aggro = true
	roar = 0
	attack_t = 0
	intent = ""
	hold = 0
	moving = false



## A punch or kick from (from_x, from_z) connects; `push` metres of knockback
## and `stun_t` ticks of stagger.
func take_hit(from_x: float, from_z: float, push_m: float, stun_t: int = STUN, damage: int = 1, ender := false) -> void:
	step_pending = false
	if asleep:   # a blow or shot at it as it lies wakes it (D-197)
		wake()
		return
	if not open():
		return
	if braced and attack_t > 0:   # its braced counter (D-332): the blow hurts, but the swing comes on
		if dev_protected:
			return
		if hp > damage:
			hp -= damage
			return
		braced = false   # (the blow that ends it drops it as any other)
	if rising():
		_hit_rising(damage)
		return
	aggro = true
	roar = 0
	shield_t = 0
	shield_pressure = 0
	shield_pressure_t = 0
	attack_t = 0   # a swipe under way is knocked off
	intent = ""
	hold = 0
	counter = false
	hits += 1
	if not dev_protected:
		hp -= damage
	var dx := from_x - x
	var dz := from_z - z
	var d := sqrt(dx * dx + dz * dz)
	if d > 0.001:   # face the attacker, so the reaction reads (and a death falls away from them)
		fx = dx / d
		fz = dz / d
	moving = false
	if hp <= 0:
		stun = 0
		push = 0.0
		fell = "kick_fall" if base in ["capoeira", "boxer", "containment_officer"] and getups > 0 else "death"
		if getups > 0:
			getups -= 1
			floor_t = down_ticks() + rise_t
		else:
			dead = true
		return
	beat_n = beat_n + 1 if beat_t <= BEAT_GAP else 1
	beat_t = 0
	stun = roundi(stun_t * beat_share())
	braced = false
	if ender and rng.randf() < GAP_CHANCE:   # her hook ends the punches with her still recovering (D-332)
		stun = mini(stun, GAP_STUN)
		braced = true
	push = push_m
	push_x = -fx
	push_z = -fz


func react_to_slug() -> void:
	if slug_step and stun > 0 and not again.has("slug_step"):
		step_pending = true
		stun = mini(stun, 12)


func stagger_shield(from_x: float, from_z: float, push_m: float, damage: int) -> void:
	braced = false
	take_hit(from_x, from_z, push_m, Officer.BREAK_STUN, damage)
	if not lying():
		shield_open_t = Officer.OPEN_TICKS
		shield_recoil_t = Officer.BREAK_STUN


## The share of a blow's stagger it takes, this far into a beating (D-241).
func beat_share() -> float:
	return maxf(1.0 - BEAT_DROP * maxi(beat_n - BEAT_FREE, 0), BEAT_LEAST)


## The drop kick lands (D-248): `damage` life, and it is thrown back off its
## feet, to get up again unless that was the last of its life and its getups.
func kick_down(from_x: float, from_z: float, damage: int) -> void:
	step_pending = false
	if asleep:
		wake()
		return
	if not open():
		return
	if rising():
		_hit_rising(damage)
		return
	aggro = true
	roar = 0
	shield_t = 0
	shield_pressure = 0
	shield_pressure_t = 0
	attack_t = 0
	intent = ""
	hold = 0
	counter = false
	hits += 1
	if not dev_protected:
		hp -= damage
	var d := Vector2(from_x - x, from_z - z)
	if d.length() > 0.001:
		fx = d.x / d.length()
		fz = d.y / d.length()
	moving = false
	stun = 0
	push = 0.0
	fell = "kick_fall"
	if hp <= 0 and getups <= 0:
		dead = true
		return
	if hp <= 0:
		getups -= 1
	floor_t = down_ticks() + rise_t


## Preserve the complete fall, including the longer airborne clips.
func down_ticks() -> int:
	var fall := kick_fall_t if fell == "kick_fall" else death_ticks
	return fall + (ceili(ALTER_GROUNDED_TICKS * tempo) if her_body() else 1)


## Ticks from the blow that drops it until its body is on the floor.
func fall_ticks() -> int:
	if base == "capoeira" and fell == "kick_fall":
		return Capoeira.LAND_TICK
	if base in ["boxer", "containment_officer"] and fell == "kick_fall":
		return Boxer.LAND_TICK
	return kick_fall_t if fell == "kick_fall" else death_ticks


## Down, getting up or dead. These bodies do not block movement.
func lying() -> bool:
	return dead or floor_t > 0


## Whether a blow or a shot can land on it: on its feet, or getting up, from
## the first tick of it (D-304; halfway up before, D-165).
func open() -> bool:
	return not dead and floor_t <= rise_t and not airborne() and not shadowing()   # (nothing reaches it in its shadow step either, D-327)


## An upright attack during the stand clip damages the new life, without
## restarting the fall, stun or root motion. A lethal hit can still finish it.
func _hit_rising(damage: int) -> void:
	if damage <= 0:
		return
	recovery_hits += 1
	# Integer HP: after the first hit, ten more contacts cost one HP.
	if recovery_hits > 1:
		if (recovery_hits - 1) % 10 != 0:
			return
		damage = 1
	hits += 1
	if hp <= 0:
		hp = max_hp
	if dev_protected:
		return
	hp -= damage
	if hp <= 0:
		dead = true
		floor_t = 0


func rising() -> bool:
	return floor_t > 0 and floor_t <= rise_t


## Lying on the floor, landed and not yet getting up: her leg sweep can hit it (D-138).
func grounded() -> bool:
	return not dead and floor_t > rise_t and floor_t <= rise_t + down_ticks() - fall_ticks()


## Keep aiming low through the first half of the stand animation.
func low_target() -> bool:
	return grounded() or (rising() and floor_t * 2 >= rise_t)


## The point of its lying body nearest to (px, pz): the body lies BODY_HALF
## each way from its middle, along the way it fell.
func body_near(px: float, pz: float) -> Vector2:
	if not remains.is_empty():
		var b = remains.body
		var dir := Vector2(b.q.z.x, b.q.z.z).normalized()
		var mid := Vector2(b.p.x, b.p.z)
		return mid + dir * clampf((Vector2(px,pz) - mid).dot(dir), -body_half, body_half)
	var c := body_at()
	var along := clampf((px - c.x) * -fx + (pz - c.y) * -fz, -body_half, body_half)
	return c + Vector2(-fx, -fz) * along


## Contact is independent of damage and never resets an animation timer.
func nudge(sim, direction: Vector2, travel := GROUND_NUDGE) -> void:
	# Check the prone body rather than the animation root. Never turn a
	# pre-existing overlap into a large correction or a shove toward Noor.
	var centre := body_at()
	var axis := Vector2(fx, fz) * body_half
	var dest := centre + direction * travel
	var clear := Geom.push_pill(sim.room.floor, sim.room.obstacles, dest.x, dest.y,
		-axis.x, -axis.y, axis.x, axis.y, FALL_R)
	var impulse := (Vector2(clear[0], clear[1]) - centre).limit_length(travel)
	if impulse.dot(direction) <= 0.0:
		impulse = Vector2.ZERO
	# Show contact even during hit-stop, then ease the rest out with the fall.
	x += impulse.x * 0.5
	z += impulse.y * 0.5
	settle += impulse * 0.5


## A sweep or low shot consumes the first follow-up and starts the rise.
func take_ground_hit(sim, direction: Vector2, travel := GROUND_NUDGE) -> void:
	if rising() and not dead:
		nudge(sim, direction, travel)
		if recovery_hits > 0:
			_hit_rising(1)
			return
	elif grounded():
		nudge(sim, direction, travel)
	else:
		return
	# First low hit still uses the Library ground health.
	if asleep:   # a sweep counts, and wakes it (D-197)
		asleep = false
		aggro = true
	recovery_hits += 1
	if not dev_protected:
		ground_hp -= 1
	if ground_hp <= 0:
		dead = true
		floor_t = 0
	elif not rising():
		floor_t = rise_t
		_start_rise(sim)


func _start_rise(sim) -> void:
	# Keep the fall's facing. The kick sweeps all round, even behind her.
	if wake_kick and fell == "kick_fall" and hp > 0 and sim.hp > 0 \
			and Vector2(sim.x - x, sim.z - z).length() <= KIP_TRIGGER \
			and Geom.clear_line(sim.sight_walls, x, z, sim.x, sim.z) and _has_turn(sim):
		floor_t = 0
		ground_hp = ground_max
		recovery_hits = 0
		_begin(sim, ALTER_KIP)
	else:
		_blend_rise()


func _blend_rise() -> void:
	if floor_t <= rise_t and floor_t > rise_t - rise_blend:
		var p := local_to_world((kick_rise_shift if fell == "kick_fall" else rise_shift) / rise_blend)
		x = p.x
		z = p.y


## Gets up (D-197), if it lies asleep: from the next tick it rises, then hunts her.
func wake(rise_skip := 0) -> void:
	if not asleep:
		return
	asleep = false
	aggro = true
	# Cinematic cuts can cover the first part of the standard stand clip.
	var skip := clampi(rise_skip, 0, 99) if base == "zombie" else 0
	floor_t = rise_t + 1 if skip == 0 else maxi(1, roundi(rise_t * (100 - skip) / 100.0))


## A point given in its own frame (model x, z ahead) on the floor.
func local_to_world(p: Vector2) -> Vector2:
	return Vector2(x + p.x * fz + p.y * fx, z - p.x * fx + p.y * fz)


func step(sim, dt: float) -> void:
	moving = false
	_fresh_blow = sim.action_n != her_blows and sim.action != ""   # (seen every tick, so a blow begun while it reeled is old news)
	her_blows = sim.action_n
	for k in again.keys():   # its moves' rests run out (D-334)
		again[k] = int(again[k]) - 1
		if int(again[k]) <= 0:
			again.erase(k)
	if beat_n > 0:
		beat_t += 1
		if beat_t > BEAT_GAP:
			beat_n = 0
	if freeze > 0:   # hit-stop: the blow's push, stagger and fall all wait
		freeze -= 1
		return
	shield_open_t = maxi(0, shield_open_t - 1)
	shield_recoil_t = maxi(0, shield_recoil_t - 1)
	if shield_pressure_t > 0:
		shield_pressure_t -= 1
		if shield_pressure_t == 0:
			shield_pressure = 0
	if dead and remains.is_empty():
		down_age += 1
	if blast_left > 0:
		# Spend the remaining travel with a strong initial impulse and a short skid.
		var part := settle * (1.0 - pow(float(blast_left - 1) / blast_left, 1.6))
		x += part.x
		z += part.y
		settle -= part
		blast_left -= 1
		if blast_left == blast_slide_ticks():
			sim.events.append({"type": "blast_land"})
	elif settle.length() > 0.0005:   # eases out of the way before it lands
		var part := (settle * SETTLE).limit_length(PUSH_STEP) if settle.length() > 0.01 else settle
		x += part.x
		z += part.y
		settle -= part
	if dead:
		# Axel and Luzia touch down before her floor recoil finishes.
		var clip_ticks := kick_fall_t if fell == "kick_fall" else death_ticks
		if down_age >= clip_ticks and blast_left == 0 and remains.is_empty() and look != "hologram":
			sim._land_enemy(self)
		return
	if asleep:   # lying still until woken (D-197)
		if wake_sees and Vector2(sim.x - x, sim.z - z).length() <= sight and Geom.clear_line(sim.sight_walls, x, z, sim.x, sim.z):   # lying, it has no facing: range alone (D-301)
			wake()
		return
	if floor_t > 0:
		floor_t -= 1
		if floor_t == rise_t:
			_start_rise(sim)
			return
		_blend_rise()
		if floor_t == 0:
			if hp <= 0:
				hp = max_hp
			counter = hits > 0 or recovery_hits > 0
			recovery_hits = 0
			ground_hp = ground_max
		if floor_t > 0 or not counter:
			return
		# Use the first upright tick, without waiting out a pre-fall cooldown.
		cool = 0
		roar = 0
		hold = 0
		intent = "walk"
	if push > 0.0:
		var part := minf(PUSH_STEP, minf(push, maxf(push / 3.0, 0.01)))   # eased out over a few ticks
		_slide(sim, push_x * part, push_z * part)
		push -= part
	if stun > 0:
		stun -= 1
		counter = stun == 0   # a gap in her blows: its chance to hit back
		return
	if shield_t > 0:
		if not _try_shield_bash(sim):
			shield_t -= 1
		return  # keep the shield pointed at the original threat while braced
	var hit_back := counter
	counter = false
	if braced and not hit_back and attack_t == 0:   # (its braced counter is over, or never came)
		braced = false
	sees = Geom.clear_line(sim.sight_walls, x, z, sim.x, sim.z) if aggro else notices(sim)
	var her := Vector2(sim.x, sim.z)
	if sees:
		if not aggro and _ready_for("see"):
			aggro = true
			roar = roar_ticks
			intent = ""
			sim.events.append({"type": "enemy_roar", "base": base, "voice": voice})
		trail = [her]   # where it last saw her
	elif aggro and (trail.is_empty() or (trail[-1] as Vector2).distance_to(her) > CRUMB):
		trail.append(her)
		if trail.size() > CRUMBS:
			trail.pop_front()
	if not aggro:
		if not sees and intent == "see":   # she was gone before it took her in
			intent = ""
		_patrol(sim, dt)
		return
	if roar > 0:   # screams, turning to her, before the chase
		roar -= 1
		_turn_to(sim.x, sim.z)
		return
	if cool > 0:
		cool -= 1
	if attack_t > 0:   # a move: it follows it through (a swipe stands, a charge carries it)
		attack_t += 1
		var before := Vector2(x, z)
		if move.has("steps"):
			if attack_t == 2:
				step_gap = her.distance_to(Vector2(x, z))
			var prev := 0.0 if attack_t == 2 else clip_pos(attack_t - 1)
			var delta := Capoeira.displacement(move, clip_pos(attack_t), step_gap) - Capoeira.displacement(move, prev, step_gap)
			var dest := local_to_world(delta)
			var gap := her.distance_to(Vector2(x, z))
			if dest.distance_to(her) < minf(gap, 0.74):
				dest = her + (dest - her).normalized() * minf(gap, 0.74)
			_slide(sim, dest.x - x, dest.y - z)
		elif move.has("travel"):   # its clip's travel on the floor, up to her (D-272)
			var d: float = (_travel(clip_pos(attack_t)) - _travel(clip_pos(attack_t - 1))) * size
			if move.has("side"):   # a shadow step springs to a side (D-327): +1 its right
				var sd := float(move.side)
				_slide(sim, -fz * d * sd, fx * d * sd)
			elif move.get("back", false):   # a dodge springs back from her (D-325)
				if d < 0.0:
					_slide(sim, fx * d, fz * d)
			elif move.has("stop") and attack_t <= move.hits[0][0]:
				# A longer follow-up can start inside its own reach. Give ground
				# through the wind-up without moving the player or snapping back.
				var away := Vector2(x, z) - her
				var gap := away.length()
				if gap > 0.001:
					var clearance := gap - float(move.stop)
					if clearance < 0.0:
						var retreat := away / gap * minf(-clearance, 0.035)
						_slide(sim, retreat.x, retreat.y)
					elif d > 0.0:
						d = minf(d, clearance)
						_slide(sim, fx * d, fz * d)
			else:
				d = minf(d, maxf(her.distance_to(Vector2(x, z)) - CHARGE_STOP, 0.0))
				if d > 0.0:
					_slide(sim, fx * d, fz * d)
		if move.get("finisher", false) and attack_t <= move.track:
			var advance := clampf(her.distance_to(Vector2(x, z)) - float(move.far) + 0.2, 0.0, 0.055)
			_slide(sim, fx * advance, fz * advance)
		if move.name == "baton_strike":
			_baton_tick(sim, before)
		else:
			_attack_contacts(sim, her)
		if attack_t < int(move.track):
			_turn_to(sim.x, sim.z)   # it tracks her through the wind-up only
		if attack_t == move.get("link_at", -1) and landed_n > 0 and sim.hp > 0:
			_go_on(sim, her)
		elif attack_t >= move_ticks():
			attack_t = 0
			cool = int(move.cool)
			intent = ""
			if not move.has("link_at"):
				_go_on(sim, her)
		return
	if sim.hp <= 0:   # she is down: nothing left to chase
		return
	if step_pending:
		step_pending = false
		var here := Vector2(x, z)
		if hit_back and sees and _has_turn(sim) and here.distance_to(her) > 1.8 and _walkable(sim, here, her):
			_turn_to(sim.x, sim.z)
			_begin(sim, SLUG_STEP)
			return
	if not hit_back and _dodges(sim, her):
		return
	if sees:
		var here := Vector2(x, z)
		# A desk can be low enough to see across but still block a body.
		# Keep sight for awareness. Follow a cached route until the lane opens.
		if not _walkable(sim, here, her) or (not detour.is_empty() and not _lane_clear(sim, here, her)):
			if repath <= 0 or (not detour.is_empty() and not _walkable(sim, here, detour[0])):
				detour = _route(sim, here, her)
				repath = 30
			repath -= 1
			while not detour.is_empty() and here.distance_to(detour[0]) < 0.18:
				detour.pop_front()
			if not detour.is_empty():
				_walk(sim, detour[0].x, detour[0].y, 0.0, dt)
			else:
				_turn_to(sim.x, sim.z)
			return
		detour.clear()
		repath = 0
		var gap := her.distance_to(here)
		var turn := _has_turn(sim)
		if not turn:   # another enemy's swipe has the turn, or she can't see this one: it waits out of reach, round her (D-240)
			var spot := _flank_spot(sim)
			if spot.distance_to(here) > FLANK_NEAR:
				_walk(sim, spot.x, spot.y, 0.0, dt)
			else:
				_turn_to(sim.x, sim.z)
			return
		var m := _move_for(gap)
		if not m.is_empty() and (cool == 0 or hit_back) and gap > 0.001 and (fx * (sim.x - x) + fz * (sim.z - z)) / gap >= float(m.face):
			if hit_back or _ready_for("attack"):
				if m.name == "crouch" and not hit_back and rng.randf() >= ALTER_FLIP_CHANCE:   # not this time: in close instead (D-348)
					again["crouch"] = rng.randi_range(ALTER_FLIP_PASS[0], ALTER_FLIP_PASS[1])
					intent = ""
					_walk(sim, sim.x, sim.z, REACH, dt)
					return
				braced = braced and hit_back
				move = _pick(m, gap)
				if move.has("steps"):
					fx = (her.x - x) / gap
					fz = (her.y - z) / gap
				if move.name == "crouch":   # held 0.1 to 0.3 s, at random (D-336)
					move = ALTER_CROUCHES[rng.randi() % ALTER_CROUCHES.size()]
				if move.has("again"):
					again[move.name] = int(move.again)
				landed_n = 0
				attack_t = 1
				attacks += 1
				sim.events.append({"type": "enemy_swing", "move": move.name, "base": base, "voice": voice})
			else:
				_turn_to(sim.x, sim.z)
			return
		_walk(sim, sim.x, sim.z, REACH, dt)
		return
	detour.clear()
	repath = 0
	# Out of sight: cut to the newest crumb it can walk straight to.
	var me := Vector2(x, z)
	for i in range(trail.size() - 1, 0, -1):
		if _walkable(sim, me, trail[i]):
			trail = trail.slice(i)
			break
	if trail.size() > 1 and me.distance_to(trail[0]) < 0.25:
		trail.pop_front()
	var t: Vector2 = trail[0]
	_walk(sim, t.x, t.y, REACH if trail.size() == 1 else 0.0, dt)


func _attack_contacts(sim, her: Vector2) -> void:
	for hi in move.hits.size():
		var h: Array = move.hits[hi]
		if attack_t == int(h[0]) - WHOOSH_AHEAD:
			sim.events.append({"type": "enemy_whoosh", "base": base, "x": x, "z": z})
		if attack_t != h[0]:
			continue
		var to := her - Vector2(x, z)
		var d := to.length()
		var landed: bool = sees and d <= h[1] and (d < 0.001 or (fx * to.x + fz * to.y) / d >= h[2]) and not sim.guarded()
		if landed:
			# A heavy blow floors her only if the earlier blows landed too (D-337).
			sim.take_hit(self, maxi(roundi(damage * float(h[3])), 1), float(h[3]) if landed_n == hi else minf(float(h[3]), 1.0), 1 if move.has("link_at") else (2 if move.get("finisher", false) else 0), float(move.get("shove", 0.0)))
			landed_n += 1
		sim.events.append({"type": "enemy_blow", "base": base, "landed": landed, "x": x, "z": z})
		sim.enemy_blow(self, h)
		if move.hits.is_empty():   # A perfect block changed the flip to its recovery.
			break


func _baton_tick(sim, before: Vector2) -> void:
	var hit: Array = move.hits[0]
	if attack_t == Officer.BATON_FIRST_TICK - WHOOSH_AHEAD:
		sim.events.append({"type": "enemy_whoosh", "base": base, "x": x, "z": z})
	if attack_t == hit[0]:
		sim.enemy_blow(self, hit)
	if landed_n > 0 or attack_t < Officer.BATON_FIRST_TICK or attack_t > Officer.BATON_LAST_TICK:
		return
	var landed: bool = sees and not sim.guarded() and _baton_sweep(sim, attack_t, before, Vector2(x, z))
	if landed:
		landed_n = 1
		sim.take_hit(self, damage)
	if landed or attack_t == Officer.BATON_LAST_TICK:
		sim.events.append({"type": "enemy_blow", "base": base, "landed": landed, "x": x, "z": z})


## Test the whole baton swept between one pair of authored poses against Noor's pill.
func _baton_sweep(sim, at: int, from: Vector2, to: Vector2) -> bool:
	var index := at - Officer.BATON_FIRST_TICK
	var last: Array = Officer.BATON_SWEEP[index]
	var next: Array = Officer.BATON_SWEEP[index + 1]
	var origin := Vector2(x, z)
	var sweep := [
		local_to_world(last[0]) + from - origin,
		local_to_world(last[1]) + from - origin,
		local_to_world(next[1]) + to - origin,
		local_to_world(next[0]) + to - origin,
	]
	var player := Vector2(sim.x, sim.z)
	var face := Vector2(sim.fx, sim.fz)
	var front := player + face * float(sim.PILL_FRONT)
	var back := player - face * float(sim.PILL_BACK)
	if Geom.inside(sweep, player.x, player.y):
		return true
	var radius := float(sim.RADIUS) + Officer.BATON_RADIUS
	for i in sweep.size():
		var closest := Geom.segments_nearest(back, front, sweep[i], sweep[(i + 1) % sweep.size()])
		if closest[0].distance_squared_to(closest[1]) <= radius * radius:
			return true
	return false


func baton_threatens(sim, window: int) -> bool:
	if attack_t <= 0 or landed_n > 0:
		return false
	if not Geom.clear_line(sim.sight_walls, x, z, sim.x, sim.z):
		return false
	var first := maxi(attack_t + 1, Officer.BATON_FIRST_TICK)
	var last := mini(attack_t + window, Officer.BATON_LAST_TICK)
	var origin := Vector2(x, z)
	var forward := Vector2(fx, fz)
	var clearance := maxf(origin.distance_to(Vector2(sim.x, sim.z)) - CHARGE_STOP, 0.0)
	var travel := _travel(clip_pos(attack_t))
	for at in range(first, last + 1):
		var before := minf(_travel(clip_pos(at - 1)) - travel, clearance)
		var after := minf(_travel(clip_pos(at)) - travel, clearance)
		if _baton_sweep(sim, at, origin + forward * before, origin + forward * after):
			return true
	return false


## Down her string (D-325): at the end of a move, the first of its `then` that
## comes up (its chance) and whose reach holds her follows at once.
func _go_on(sim, her: Vector2) -> void:
	if not sees or not _has_turn(sim):
		return
	var gap := her.distance_to(Vector2(x, z))
	for t in move.get("then", []):
		var nxt: Dictionary = Boxer.strike(t[0]) if base == "boxer" else ALTER_MOVES.get(t[0], {})
		if nxt.is_empty() or rng.randf() >= float(t[1]):
			continue
		var step := 0.35 if nxt.get("finisher", false) else 0.0
		if gap > float(nxt.far) + step or gap < 0.001 or (fx * (her.x - x) + fz * (her.y - z)) / gap < float(nxt.face):
			return
		_begin(sim, nxt)
		return


func _try_shield_bash(sim) -> bool:
	if shield_pressure < Officer.BASH_BLOCKS or sim.hp <= 0 or not _has_turn(sim):
		return false
	var target := Vector2(sim.x, sim.z)
	if target.distance_to(Vector2(x, z)) > Officer.SHIELD_BASH.far or not shield_faces(target):
		return false
	if not Geom.clear_line(sim.sight_walls, x, z, target.x, target.y):
		return false
	shield_t = 0
	shield_pressure = 0
	shield_pressure_t = 0
	_begin(sim, Officer.SHIELD_BASH)
	return true


func _begin(sim, m: Dictionary) -> void:
	move = m
	landed_n = 0
	if m.has("again"):
		again[m.name] = int(m.again)
	attack_t = 1
	attacks += 1
	cool = 0
	intent = ""
	sim.events.append({"type": "enemy_swing", "move": move.name, "base": base, "voice": voice})


## AlterEgo springs back from her first blow, now and then, with her dodge (D-325):
## only between its own moves, and only from a blow begun close and facing it.
func _dodges(sim, her: Vector2) -> bool:
	if base not in ["alter_ego", "capoeira", "boxer"]:
		return false
	if not _fresh_blow or cool > 0:
		return false
	var to := Vector2(x, z) - her
	var gap := to.length()
	if gap > ALTER_DODGE_FROM or gap < 0.001 or (sim.fx * to.x + sim.fz * to.y) / gap < 0.5:
		return false
	if rng.randf() >= evade:
		return false
	_turn_to(sim.x, sim.z)
	if base == "boxer":
		_begin(sim, Boxer.dodge())
	elif base == "capoeira":
		_begin(sim, Capoeira.dodge(rng))
	elif rng.randf() < ALTER_SHADOW_CHANCE:
		_begin(sim, ALTER_SHADOW_L if rng.randf() < 0.5 else ALTER_SHADOW_R)
	else:
		_begin(sim, ALTER_DODGE)
	return true


## The first of its moves whose range holds `gap`, or {}.
func _move_for(gap: float) -> Dictionary:
	for m in moves:
		if int(again.get(m.name, 0)) > 0:   # (resting from it, D-334)
			continue
		if gap >= float(m.near) and gap <= float(m.far):
			return m
	return {}


## The move it makes from `m`'s range: a move with a `chance` is made that
## often; otherwise the next move whose range holds `gap` too (D-272).
func _pick(m: Dictionary, gap: float) -> Dictionary:
	if base in ["capoeira", "boxer"]:
		var index := rng.randi_range(0, moves.size() - 1)
		return moves[(index + 1) % moves.size()] if moves[index] == move else moves[index]
	if not m.has("chance") or rng.randf() < float(m.chance):
		return m
	var i := moves.find(m)
	for k in range(i + 1, moves.size()):
		var o: Dictionary = moves[k]
		if gap >= float(o.near) and gap <= float(o.far):
			return o
	return m


## Its move's travel on the floor (m, the clip's own size) `s` into its clip.
func _travel(s: float) -> float:
	var tr: Array = move.travel
	for i in range(1, tr.size()):
		if s <= tr[i][0]:
			var a: Array = tr[i - 1]
			var b: Array = tr[i]
			return lerpf(a[1], b[1], (s - a[0]) / maxf(b[0] - a[0], 0.0001))
	return tr[-1][1]


## Where it waits for its turn (D-240): WAIT_GAP from her, on its own side of
## her, turned away from any other enemy closer round her than FLANK_APART,
## plus its own lean, which it shifts now and then.
func _flank_spot(sim) -> Vector2:
	flank_t -= 1
	if flank_t <= 0:
		flank_t = rng.randi_range(FLANK_EVERY[0], FLANK_EVERY[1])
		flank = rng.randf_range(-FLANK_SHIFT, FLANK_SHIFT)
	var her := Vector2(sim.x, sim.z)
	var mine := Vector2(x, z) - her
	if mine.length() < 0.001:
		mine = Vector2(fx, fz)
	var a := mine.angle() + flank
	for o in sim.enemies:
		if o == self or o.lying() or not o.aggro or not o.sees:
			continue
		var theirs := Vector2(o.x, o.z) - her
		if theirs.length() < 0.001 or theirs.length() > WAIT_GAP + APART * 2.0:
			continue
		var diff := angle_difference(theirs.angle(), a)
		if absf(diff) < FLANK_APART:
			var away := 1.0 if diff >= 0.0 else -1.0
			if absf(diff) < 0.001:
				away = 1.0 if index > o.index else -1.0
			a += away * (FLANK_APART - absf(diff))
	# A wall or a prop where it would stand: the nearest place further round that it can reach.
	var me := Vector2(x, z)
	for k in [0, 1, -1, 2, -2, 3, -3]:
		var p := her + Vector2.from_angle(a + k * deg_to_rad(20.0)) * WAIT_GAP
		if Geom.inside_by(sim.room.floor, p.x, p.y) < RADIUS or not _walkable(sim, me, p):
			continue
		if sim.room.obstacles.any(func(poly): return Geom.outside_by(poly, p.x, p.y) < RADIUS):
			continue
		if not sim.enemies.any(func(other): return other != self and not other.lying() and p.distance_squared_to(Vector2(other.x, other.z)) < APART * APART):
			return p
	return me


## Whether it may start a swipe (D-225): fewer than sim.max_attackers other
## swipes are before their blow, and the camera in use shows it (unless the
## sim allows swipes from out of the picture).
func _has_turn(sim) -> bool:
	var busy := 0
	for e in sim.enemies:
		if e != self and e.winding():
			busy += 1
	if busy >= sim.max_attackers:
		return false
	return sim.offscreen_attacks or sim.in_view(x, 1.0 * size, z)


## A listener has no last visible position. Seed the usual pursuit trail with
## a short detour around cover once, without granting sight through the wall.
func hear_fight(sim) -> void:
	aggro = true
	roar = roar_ticks
	intent = ""
	sim.events.append({"type": "enemy_roar", "base": base, "voice": voice})
	var me := Vector2(x, z)
	var target := Vector2(sim.x, sim.z)
	trail = _route(sim, me, target)
	trail.append(target)


## Intermediate waypoints only. Leave enough clearance to turn at a corner.
func _route(sim, me: Vector2, target: Vector2) -> Array[Vector2]:
	var route: Array[Vector2] = []
	if _walkable(sim, me, target) and _lane_clear(sim, me, target):
		return route
	var pending: Array[Vector2i] = [Vector2i.ZERO]
	var parent := {Vector2i.ZERO: Vector2i.ZERO}
	var cursor := 0
	while cursor < mini(160, pending.size()):
		var cell := pending[cursor]
		cursor += 1
		var p := me + Vector2(cell) * 0.5
		if _walkable(sim, p, target) and _lane_clear(sim, p, target):
			while cell != Vector2i.ZERO:
				route.push_front(me + Vector2(cell) * 0.5)
				cell = parent[cell]
			return route
		for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + offset
			if parent.has(next):
				continue
			var q := me + Vector2(next) * 0.5
			if Geom.inside_by(sim.room.floor, q.x, q.y) < RADIUS or not _walkable(sim, p, q):
				continue
			if sim.room.obstacles.any(func(poly): return Geom.outside_by(poly, q.x, q.y) < RADIUS):
				continue
			parent[next] = cell
			pending.append(next)
	return route


func _lane_clear(sim, a: Vector2, b: Vector2) -> bool:
	var side := (b - a).normalized().orthogonal() * RADIUS
	return _walkable(sim, a + side, b + side) and _walkable(sim, a - side, b - side)


## Not yet aggroed, whether it takes her in this tick (D-301): heard close by,
## or seen within its sight and field of view, with nothing tall between.
func notices(sim) -> bool:
	var to := Vector2(sim.x - x, sim.z - z)
	var d := to.length()
	var heard: bool = sim.moving and d <= (hear if sim.running else hear * 0.5)
	if not heard:
		if d > sight:
			return false
		if d > 0.001 and (to.x * fx + to.y * fz) / d < view_cos:
			return false
	return Geom.clear_line(sim.sight_walls, x, z, sim.x, sim.z)


## Pick a hesitation only when changing intent.
func _ready_for(what: String) -> bool:
	if intent != what:
		intent = what
		# Before a swipe it hesitates half as long as before anything else (D-210).
		var most := delay / 2 if what == "attack" else delay
		hold = rng.randi_range(0, most) if most > 0 else 0
		if what == "attack" and rng.randf() < eager:   # skip only the hesitation before the attack
			hold = 0
	if hold > 0:
		hold -= 1
		return false
	return true


## Hunting: heads for (tx, tz) as _head does, but hesitates before it sets off
## from a standstill; while it does, it only turns that way.
func _walk(sim, tx: float, tz: float, stop: float, dt: float) -> void:
	if Vector2(tx - x, tz - z).length() <= stop:   # there: the next setting off hesitates again
		if intent == "walk":
			intent = ""
		_turn_to(tx, tz)
		return
	if _ready_for("walk"):
		_head(sim, tx, tz, stop, dt)
	else:
		_turn_to(tx, tz)


## A straight walk from a to b: no wall and no prop (low ones too) in the way.
func _walkable(sim, a: Vector2, b: Vector2) -> bool:
	return Geom.clear_line(sim.sight_walls, a.x, a.y, b.x, b.y) and Geom.clear_line(sim.room.obstacles, a.x, a.y, b.x, b.y)


## Turns a little toward (tx, tz); returns how well it now faces that way
## (1 = straight at it), or -2 if it is on the spot.
func _turn_to(tx: float, tz: float) -> float:
	var dx: float = tx - x
	var dz: float = tz - z
	var d := sqrt(dx * dx + dz * dz)
	if d < 0.001:
		return -2.0
	var wx := dx / d
	var wz := dz / d
	# Approach a rear heading through the side without a one-frame quarter turn.
	var goal := Vector2(wx, wz)
	if fx * wx + fz * wz < -0.5:
		var side := Vector2(-fz, fx)
		goal = side if side.dot(goal) >= 0.0 else -side
	fx += (goal.x - fx) * TURN
	fz += (goal.y - fz) * TURN
	var fl := sqrt(fx * fx + fz * fz)
	fx /= fl
	fz /= fl
	return fx * wx + fz * wz


## Turns toward (tx, tz) and walks there, stopping `stop` metres short.
func _head(sim, tx: float, tz: float, stop: float, dt: float) -> void:
	var facing := _turn_to(tx, tz)
	var d := Vector2(tx - x, tz - z).length()
	if d <= stop or facing < 0.5:   # turns on the spot until it roughly faces it
		return
	# It walks the way it faces, so it curves round as it turns.
	var gait_speed := walk
	if base == "boxer":
		gait = "run" if aggro and d > 2.45 else "walk"
		gait_speed = 4.545 if gait == "run" else walk  # planted toe speed in Wave’s in-place run
	elif base == "containment_officer":
		gait = "run" if aggro and d > 3.2 else "walk"
		gait_speed = Officer.RUN if gait == "run" else walk
	elif base == "capoeira":
		gait = "walk"
		if aggro and d > 3.2:
			gait = "run"
			gait_speed = 4.259
		elif aggro and d <= 2.45:
			gait = "ginga_forward"
			gait_speed = 1.632  # 2.013 m diagonal ginga stride over 37 frames
		gait_speed *= Capoeira.BODY_SCALE
	var step_len: float = minf(gait_speed * speed * dt, d - stop)
	moving = _slide(sim, fx * step_len, fz * step_len)


## Its patrol's own random numbers: the same visit walks the same way.
func seed_patrol(n: int) -> void:
	rng.seed = n
	patrol_wait = rng.randi_range(PATROL_PAUSE[0], PATROL_PAUSE[1]) / 2


## A tick of patrol (D-152), while it has not seen her.
func _patrol(sim, dt: float) -> void:
	if patrol.size() < 3:
		return
	if patrol_on:
		var before := Vector2(x, z)
		_head(sim, patrol_to.x, patrol_to.y, 0.0, dt)
		var left := Vector2(x, z).distance_to(patrol_to)
		# There, or walking and getting nowhere (something is in the way): it pauses and picks again.
		if left < PATROL_NEAR or (_turned_to(patrol_to) and Vector2(x, z).distance_to(before) < 0.0001):
			patrol_on = false
			patrol_wait = rng.randi_range(PATROL_PAUSE[0], PATROL_PAUSE[1])
		return
	if patrol_wait > 0:
		patrol_wait -= 1
		return
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in patrol:
		lo = Vector2(minf(lo.x, p[0]), minf(lo.y, p[1]))
		hi = Vector2(maxf(hi.x, p[0]), maxf(hi.y, p[1]))
	for t in PATROL_TRIES:
		var q := Vector2(rng.randf_range(lo.x, hi.x), rng.randf_range(lo.y, hi.y))
		if not Geom.inside(patrol, q.x, q.y) or q.distance_to(Vector2(x, z)) < 0.8 or not _walkable(sim, Vector2(x, z), q):
			continue
		var r: Array = Geom.push_pill(sim.room.floor, sim.room.obstacles, q.x, q.y, 0.0, 0.0, 0.0, 0.0, RADIUS + 0.1)
		if absf(r[0] - q.x) > 0.0001 or absf(r[1] - q.y) > 0.0001:
			continue   # too close to a wall or a prop to stand there
		patrol_to = q
		patrol_on = true
		return
	patrol_wait = PATROL_PAUSE[0]   # nowhere to go just now


## Whether it faces `p` well enough to be walking there (see _head).
func _turned_to(p: Vector2) -> bool:
	var d := p - Vector2(x, z)
	return d.length() > 0.001 and (fx * d.x + fz * d.y) / d.length() >= 0.5


## Knocked down: where must it be so its whole fall (the body carried back
## FALL_LEN) clears walls and props? It slides there as it falls.
func make_room(sim, blast := false) -> void:
	if fell == "kick_fall":   # the kick's flight first: as far back as the room allows (D-248)
		var kick_len := fall_len - KICK_BACK * size / SCALE
		var fly := KICK_FLY
		if blast:
			blast_left = fall_ticks()
			if her_body():
				kick_len = fall_len
			fly = _blast_clearance(sim, kick_len)
		else:
			while fly > 0.0:
				var len := fly + kick_len
				var q: Array = Geom.push_pill(sim.room.floor, sim.room.obstacles, x, z, 0.0, 0.0, -fx * len, -fz * len, FALL_R)
				if Vector2(q[0] - x, q[1] - z).length() < 0.01:
					break
				fly -= 0.1
			fly = maxf(fly, 0.0)
		var p: Array = Geom.push_pill(sim.room.floor, sim.room.obstacles, x - fx * fly, z - fz * fly,
			0.0, 0.0, -fx * kick_len, -fz * kick_len, FALL_R)
		settle = Vector2(p[0] - x, p[1] - z)
		return
	var p: Array = Geom.push_pill(sim.room.floor, sim.room.obstacles, x, z,
		0.0, 0.0, -fx * fall_len, -fz * fall_len, FALL_R)
	settle = Vector2(p[0] - x, p[1] - z)


## Sweep the entire path, including the space the fall clip occupies. Testing
## only the landing pose lets a long flight skip a narrow wall or pillar.
func _blast_clearance(sim, reach: float) -> float:
	var start := Vector2(x, z)
	var end := start - Vector2(fx, fz) * (BLAST_FLY + reach)
	var limit := BLAST_FLY + reach
	for poly in [sim.room.floor] + sim.room.obstacles:
		var a := Vector2(poly[-1][0], poly[-1][1])
		for pt in poly:
			var b := Vector2(pt[0], pt[1])
			var pair := Geom.segments_nearest(start, end, a, b)
			if pair[0].distance_squared_to(pair[1]) < FALL_R * FALL_R:
				# Bisect up to the nearest point to find first contact, also
				# for a grazing hit along a wall or the corner of a prop.
				var lo := 0.0
				var hi := start.distance_to(pair[0])
				for i in 10:
					var mid := (lo + hi) * 0.5
					var p := start - Vector2(fx, fz) * mid
					if p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) < FALL_R:
						hi = mid
					else:
						lo = mid
				limit = minf(limit, lo)
			a = b
	# If pinned, offset the clip toward the shooter so its far end stays
	# on this side of the obstruction, even for a paper-thin divider.
	return limit - reach


func blast_slide_ticks() -> int:
	return NOOR_SLIDE_TICKS if her_body() else 0


func blast_height() -> float:
	var slide := blast_slide_ticks()
	if blast_left <= slide:
		return 0.0
	var t := float(blast_left - slide) / (fall_ticks() - slide)
	return BLAST_LIFT * 4.0 * t * (1.0 - t)


## Where the middle of its lying body ends up (for the blood pool).
func body_at() -> Vector2:
	if not remains.is_empty():
		return Vector2(remains.body.p.x, remains.body.p.z)
	return local_to_world(kick_body if fell == "kick_fall" else death_body) + settle


## Moves by (dx, dz), kept on the floor and out of obstacles; false if it can't.
func _slide(sim, dx: float, dz: float) -> bool:
	# Slide tangentially by one stride, never rotate the entire separation
	# radius in one tick. Resolve pre-existing overlaps over several ticks.
	var origin := Vector2(x, z)
	var stride := Vector2(dx, dz)
	var dest := origin + stride
	for o in sim.enemies:
		if o == self or o.lying():
			continue
		var centre := Vector2(o.x, o.z)
		if dest.distance_squared_to(centre) >= APART * APART:
			continue
		var away := origin - centre
		var dist := away.length()
		var normal := away / dist if dist > 0.001 else (Vector2.RIGHT if index < o.index else Vector2.LEFT)
		var tangent := Vector2(-normal.y, normal.x)
		var side := 1.0 if index % 2 == 0 else -1.0
		var lateral := stride.dot(tangent)
		if absf(lateral) > 0.25 * stride.length():
			side = signf(lateral)
		var offset := normal * minf(APART, dist + CORRECTION) + tangent * side * stride.length()
		dest = centre + offset.limit_length(APART)
	var back := RECOIL_BACK if stun > 0 else PILL_BACK
	var p: Array = Geom.push_pill(sim.room.floor, sim.room.obstacles, dest.x, dest.y,
		-fx * back, -fz * back, fx * PILL_FRONT, fz * PILL_FRONT, RADIUS)
	if stun > 0 and sim.room.obstacles.size() > sim._fixed_solids.size():
		# A loose prop against a counter can undo the final wall correction.
		p = Geom.push_pill(sim.room.floor, sim._fixed_solids, p[0], p[1],
			-fx * back, -fz * back, fx * PILL_FRONT, fz * PILL_FRONT, RADIUS)
	var bounded := origin + (Vector2(p[0], p[1]) - origin).limit_length(stride.length() + CORRECTION)
	if base == "containment_officer":
		var target := Vector2(sim.x, sim.z)
		var space := RADIUS + float(sim.RADIUS)
		if bounded.distance_squared_to(target) < minf(space * space, origin.distance_squared_to(target)):
			return false
	var nx := bounded.x
	var nz := bounded.y
	for obstacle in sim.room.obstacles:
		if Geom.inside(obstacle, nx, nz):
			return false
	for o in sim.enemies:   # (a wall may have pushed it back into one: then it stays where it is)
		if o != self and not o.lying() and Vector2(nx - o.x, nz - o.z).length() < APART - 0.02 \
				and Vector2(nx - o.x, nz - o.z).length() < Vector2(x - o.x, z - o.z).length():
			return false
	if Geom.inside(sim.room.floor, nx, nz):
		x = nx
		z = nz
		return true
	return false


func state() -> Array:
	return [kind, snappedf(x, 0.0001), snappedf(z, 0.0001), snappedf(fx, 0.0001), snappedf(fz, 0.0001), moving, sees,
		hp, stun, hits, dead, down_age, snappedf(push, 0.0001), floor_t, getups, aggro, roar, trail.size(), detour.duplicate(), repath, blast_left, settle.snappedf(0.0001),
		(trail[-1] as Vector2).snappedf(0.0001) if not trail.is_empty() else Vector2.ZERO, freeze, attack_t, attacks, cool, ground_hp, recovery_hits, base, move.name, her_blows,
		id, seen_said, dead_said, intent, hold, counter, braced, step_pending, again, landed_n, snappedf(tempo_acc, 0.0001), patrol_on, patrol_wait, patrol_to.snappedf(0.0001), rng.state, asleep, wake_sees, snappedf(flank, 0.0001), flank_t, beat_n, beat_t, fell, loot, shield_t, shield_open_t, shield_pressure, shield_pressure_t, shield_recoil_t]
