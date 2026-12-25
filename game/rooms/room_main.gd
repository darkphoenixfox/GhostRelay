## GHOST RELAY as a fixed-camera game (D-021): rooms seen from pre-rendered
## camera angles, the kunoichi walking through them in 3D. Steps the room rules
## at a fixed 60 a second and draws them: the 3D scene renders into a 16:9
## SubViewport at the selected resolution, shown letterboxed in the window.
## Each camera's background is a full-screen quad that writes the room's depth
## (backdrop.gdshader), so she goes behind the furniture in the picture.
extends Node

const DoorScene = preload("res://game/view/door_scene.gd")
const ButtonHints = preload("res://game/view/button_hints.gd")
const RoomSim = preload("res://game/rooms/room_sim.gd")
const RoomData = preload("res://game/rooms/room_data.gd")
const ActorView = preload("res://game/view/actor_view.gd")
const ZombieView = preload("res://game/view/zombie_view.gd")
const Zombie = preload("res://game/rooms/zombie.gd")
const UI = preload("res://core/ui/ui.gd")
## Independent shuffled playlists with matched levels (D-560).
const MUSIC := [
	["res://assets/music/exploration.ogg", -11.9],
	["res://assets/music/exploration_2.ogg", -10.0],
	["res://assets/music/neon_shadows_1.ogg", -11.1],
	["res://assets/music/neon_shadows_2.ogg", -11.9],
]
const MUSIC_COMBAT := [
	["res://assets/music/combat.ogg", -8.9],
	["res://assets/music/combat_2.ogg", -9.8],
	["res://assets/music/neon_kill_1.ogg", -9.0],
	["res://assets/music/neon_kill_2.ogg", -9.2],
]
# Playback gains for a mean level of -26 dB (D-562).
const TRACK_DB := {
	"born_twice.ogg": -9.0,
	"white_reflection.ogg": -8.7,
	"override_1.ogg": -7.9,
	"override_2.ogg": -8.6,
	"fatal_exception.ogg": -10.0,
	"carrier_down.ogg": -11.5,
}
## Step sounds (D-117): a pool of single steps, quieter the further she is from the camera.
const STEP_FILES := "res://assets/sfx/steps/step_%02d.wav"
const STEP_DB := -4.0          # a walking step right by the camera
const STEP_RUN_DB := 3.0       # a running step is this much louder
const STEP_NEAR := 2.5         # m: within this of the camera a step is at full level
const STEP_FALL := 9.0         # dB quieter for each doubling of the distance past that
const STEP_MIN_DB := -30.0
## Blows (D-128): five recorded hits, lightest first. Punches and the first
## kicks use the lighter three, finishers, knockdowns and blows on her the two heaviest.
const HIT_FILES := "res://assets/sfx/hits/hit_%02d.wav"
const HIT_LIGHT := 3           # how many of them are the light pool
## What each of her moves sounds like when it lands: [dB, pitch].
const HIT_SOUND := {"punch1": [-6.0, 1.08], "punch2": [-4.0, 1.0], "punch3": [-2.0, 0.92], "kick1": [-2.5, 0.94], "kick2": [-3.0, 0.97], "hammer": [-2.0, 0.88], "sweep": [-2.0, 0.9]}
## Loud impacts (D-132): a pool for the blows that end a string or drop a body,
## and a pool of deeper ones for a body landing on the floor. A body lands
## ZOMBIE_LAND seconds into the zombie's death clip and HER_LAND into her fall
## (measured: the hips reach the floor), after the blow's hit-stop.
const ENDER_FILES := "res://assets/sfx/impacts/ender_%02d.wav"
const FLOOR_FILES := "res://assets/sfx/impacts/floor_%02d.wav"
const ZOMBIE_LAND := 1.8
const ZOMBIE_KICK_LAND := 0.83   # (its kick fall lands sooner, D-248)
const HER_LAND := 0.72
const FLOOR_DB := -2.0
const LAND_DB := 2.0          # her feet coming down from the running kick, over a running step (D-230)
const LAND_FLOOR_DB := -10.0   # and the body-on-floor thud under it, quieter and higher: her weight, not a fall
const SHAKE_LAND := 7.0
## The zombie's grunts (D-133): a pool of three, pitched down a little for its
## size. It grunts as it starts a swipe and when a blow lands on it (under the
## impact, so quieter).
const GRUNT_FILES := "res://assets/sfx/zombie/grunt_%02d.wav"
const GRUNT_SWING_DB := -4.0
## The termininja's sounds (D-274): a laugh on seeing her and over her body,
## its blades' whoosh and their hit, its metal steps, and a zap as it goes
## down (D-275).
const NINJA_SFX := "res://assets/sfx/ninja/%s.wav"
const NINJA_LAUGH_DB := -2.0
const NINJA_BLADE_DB := -4.0
const NINJA_STEP_DB := -6.0       # on top of an enemy's step loudness by distance
const NINJA_DOWN_DB := -3.0
const NINJA_GLOAT := 0.9          # s after she falls to it that it laughs
## Enemies' growls, grunts and laughs vary a little each time, their speed
## and their pitch apart, so no two zombies sound the same (D-294).
const VOICE_VARY := 0.08          # up to 8 % either way (about 1.4 semitones)
const SCREAM_FILE := "res://assets/sfx/zombie/scream.wav"   # its long grunt on first seeing her (D-135)
const SCREAM_DB := -4.9       # (20 % quieter than its first -3 dB, D-153)
const ENEMY_STEP_DB := -2.0   # an enemy's step against one of hers at the same distance (D-153)
const ENEMY_STEP_PITCH := [0.815, 0.865]   # the same steps, lower: a heavier, dragging tread
const GRUNT_HIT_DB := -7.0
## Her grunts (D-134): a pool of three. She grunts when a blow lands on her,
## and with the effort of her finishers (kick3, the running kick).
const FIGHTER_VOICES := {
	"boxer": {"attack": "male_attack", "hit": "male_hit", "defeat": "male_defeat"},
	"containment_officer": {"attack": "male_attack", "hit": "male_hit", "defeat": "male_defeat"},
	"capoeira": {"attack": "female_attack", "hit": "female_hit"},
}
const FIGHTER_FILE := "res://assets/sfx/human/%s.wav"
const NOOR_FILE := "res://assets/sfx/kuno/noor_%s.wav"
const NOOR_CUES := ["backflip", "danger", "die", "perfect_evade_block"]
const NOOR_EFFORT := ["hah", "haah"]
const HER_GRUNT_FILES := "res://assets/sfx/kuno/grunt_%02d.wav"
const HER_GRUNT_HURT_DB := -3.0
const HER_GRUNT_EFFORT_DB := -7.0
## The screen jolts when a blow lands (D-127): pixels of a 1080-high picture, dying away.
const SHAKE_LIGHT := 1.5      # a jab: barely there (D-237; 3 before)
const SHAKE_KICK := 3.5       # (5 before)
const SHAKE_HEAVY := 11.0
const SHAKE_HURT := 14.0
const SHAKE_FADE := 9.0        # per second
## A heavy blow also knocks the picture the way it went (D-237): px at 1080
## high, springing back over KICK_BACK seconds.
const KICK_HEAVY := 14.0
const KICK_BACK := 0.22
const HEAVY_LAYER_DB := -5.0  # a deep thump under a heavy impact
## Slow motion (D-233, D-234): the engine's time slows, so the room's fixed
## ticks and every clip slow alike and the sim stays the same; [time scale,
## real seconds]. A perfect dodge gets a moment of it, the fight's last blow a
## longer one.
const SLOW_PERFECT := [0.35, 0.3]
const SLOW_LAST := [0.3, 0.5]
const SLOW_PARRY := [0.3, 0.5]   # a parry (D-367)
const PARRY_AT := 0.4            # of the way from her to the attacker: where the blow meets her guard
const PARRY_Y := 1.3             # m up: her forearms
## In focus (D-245) the picture is tinted slightly blue, easing in and out over FOCUS_TINT_EASE real seconds.
const FOCUS_TINT := Color(0.84, 0.92, 1.0)
const FOCUS_TINT_EASE := 0.2
## Heavy metal doors (D-129): two recorded takes, played in turn as a door
## opens. Each starts so its loudest moment (seconds in, DOOR_PEAK) falls as
## the door starts to swing.
const DOOR_FILES := "res://assets/sfx/doors/metal_door_%d.wav"
const SLIDE_FILES := "res://assets/sfx/doors/sliding_door_%d.mp3"
const DOOR_PEAK := [0.57, 0.18]
const DOOR_DB := -3.0
## The datapad's beeps (D-130): a pool of recorded key beeps for the keypad
## and the terminal. A key pressed is at full level; moving the cursor is quieter.
const BEEP_DB := -8.0
const BEEP_MOVE_DB := -15.0
const ItemView = preload("res://game/view/item_view.gd")
const EmitterView = preload("res://game/view/emitter_view.gd")
const PickupWindow = preload("res://game/view/pickup_window.gd")
const ProgramWindow = preload("res://game/view/program_window.gd")
const KeypadWindow = preload("res://game/view/keypad_window.gd")
const CinematicWindow = preload("res://game/view/cinematic_window.gd")
const Library = preload("res://game/rooms/library.gd")
const MessageWindow = preload("res://game/view/message_window.gd")
const TerminalScreen = preload("res://game/view/terminal_screen.gd")
const Body = preload("res://game/view/body.gd")
const CorpseView = preload("res://game/view/corpse_view.gd")
const SaveGame = preload("res://core/save_game.gd")
const WeaponPanel = preload("res://game/view/weapon_panel.gd")
const QuickPanel = preload("res://game/view/quick_panel.gd")
const ItemKinds = preload("res://game/rooms/item_kinds.gd")
const Fx = preload("res://game/view/fx.gd")
const Blood = preload("res://game/view/blood.gd")
const Casings = preload("res://game/view/casings.gd")
const MuzzleFlash = preload("res://game/view/muzzle_flash.gd")
const ContactShadow = preload("res://game/view/contact_shadow.gd")
## The handgun's sounds (D-141): the director's two shots and two casings.
## Her punches and kicks cut the air (D-147): the director's whoosh, pitched by
## the move ([dB, pitch]): quick and high for a punch, slow and low for a big kick.
const WHOOSH_FILE := "res://assets/sfx/swing/whoosh.wav"
const WHOOSH := {"punch1": [-7.0, 1.25], "punch2": [-6.0, 1.14], "punch3": [-4.0, 1.0], "kick1": [-5.0, 0.95],
	"kick2": [-5.0, 0.9], "kick3": [-2.0, 0.78], "run_kick": [-2.0, 0.74], "hammer": [-4.0, 0.92], "sweep": [-4.0, 0.84], "drop_kick": [-1.0, 0.7]}
const SHOT_FILES := "res://assets/sfx/gun/shot_%02d.wav"
const CASING_FILES := "res://assets/sfx/gun/casing_%02d.wav"
const RELOAD_FILE := "res://assets/sfx/gun/reload.wav"
const INJECT_FILE := "res://assets/sfx/items/inject.wav"
const RELOAD_DB := -4.0
const DRY_FILE := "res://assets/sfx/gun/dry_fire.wav"   # the hammer on an empty gun (D-172)
const DRY_DB := -3.0
const INJECT_DB := -4.0
const SHOT_DB := -2.0
const CASING_DB := -9.0
const SHAKE_SHOT := 4.0
const Geom = preload("res://game/rooms/geom.gd")
const Synth = preload("res://core/util/synth.gd")
const Sounds = preload("res://game/view/sounds.gd")
const Dev = preload("res://core/dev.gd")
const Buttons = preload("res://game/sim/buttons.gd")
const BACKDROP = preload("res://game/view/shaders/backdrop.gdshader")
const GLASS = preload("res://game/view/shaders/glass.gdshader")
const CATCHER = preload("res://game/view/shaders/shadow_catcher.gdshader")
const Greybox = preload("res://game/view/greybox.gd")
const FIGHTER_LAYER := 2
const CATCHER_LAYER := 8       # the shadow catcher: lit only by the key light (D-033)
const MIRRORS := 3             # flat surfaces a camera can mirror the characters in at once (D-105)
const MIRROR_LAYER := 32       # and the next MIRRORS - 1 layers: each mirror view's own clearing sheet
const MIRROR_CLIP = preload("res://game/view/shaders/mirror_clip.gdshader")
const ReflectPlanes = preload("res://game/rooms/reflect_planes.gd")
const LIGHT_LAYER := 16        # the lights' own layer, so the mirror camera (D-101) sees them: a camera drops lights off its layers
const PLAYER_BODY := "kunoichi"
const ROOM_LIGHT := 2.2        # how strongly a room light lights the characters, at full strength (D-034)
const FIXED_LIGHT := 2.0       # how strongly a room light lights the things that stand still (D-123)
const SWAP_OUT := 0.18         # s to black before her body or an item's look changes (D-124)
const SWAP_HOLD := 0.12        # s held black
const SWAP_IN := 0.25          # s back
const STUDIO := 0.25           # the neutral studio rig under the room lights (D-023, toned down D-034)
const MAX_ROOM_LIGHTS := 4     # shadowed point lights (D-314)
const OMNI_DECAY := 0.7         # the room lights' falloff past the window of their range (D-314)

var sim: RefCounted
var _room_dim: ColorRect
var _vp: SubViewport
var _world: Node3D
var _cam: Camera3D
var _room_env: Environment
var _studio_lights: Array[DirectionalLight3D] = []
var _sky_fill := 1.0
var _torch: SpotLight3D
var _dark_room := false
var _backdrop: ShaderMaterial
var _glass: MeshInstance3D     # see-through glass over the scene (D-042), when the view has any
var _lights: Node3D
var _actor: Node3D
var _fade: ColorRect
var _screen: TextureRect      # the picture of the room, as shown in the window
var _shake_material := ShaderMaterial.new()
var _shake := 0.0             # how hard the screen is jolting (D-127)
class MusicRotation:
	var order: Array
	var index := 0

	func _init(tracks: Array) -> void:
		order = tracks.duplicate()
		order.shuffle()

	func current() -> Array:
		return order[index]

	func advance() -> void:
		index += 1
		if index < order.size():
			return
		var last: Array = order.back()
		index = 0
		order.shuffle()
		if order.size() > 1 and current() == last:
			var other := randi_range(1, order.size() - 1)
			order[0] = order[other]
			order[other] = last


## Keep both positions across room changes and interruptions.
static var _exploration := MusicRotation.new(MUSIC)
static var _combat_music := MusicRotation.new(MUSIC_COMBAT)
var _fighting_music := false
var _combat_bridge := 0.0
var _music_cue := AudioStreamPlayer.new()
var _kick := Vector2.ZERO     # the heavy blow's push on the picture, px at 1080 high (D-237)
var _slow_scale := 1.0
var _tint := 0.0              # how far the focus tint is in, 0 to 1
var _focus_on := Config.flag("gr-focus")
var _slow_end := 0            # ms (real) when slow motion ends, 0 when time runs normally
var _door_n := 0              # doors opened, to take the door sounds in turn (D-129)
var _dev_god := false         # dev, F4: no damage, kept across restarts (D-302)
var _dev_enemy_life := false
var _dev_freeze_enemies := false
var _dev_ammo := false        # dev, F6: infinite ammo
var _dev_label: Label         # shows active debug toggles
var _cursor := []             # where the keypad's and the terminal's cursors were last tick, for the beeps (D-130)
var _warp_a := 0.0            # how black the picture is for an event's move to another room
var _enemies_shown: Array = []  # ordered snapshot of the instances bound to the views
var _swap_t := -1.0          # s into the fade around a change of looks, -1 when none (D-124)
var _door_scene: CanvasLayer   # the door opening between rooms (D-053)
var _acc := 0.0
var _shown := ""             # room:camera on screen now
var _mirrors: Array = []     # [SubViewport, Camera3D, clip material]: the characters seen from the camera's mirror image in a flat surface (D-101, D-105)
var _planes: Array = []      # the surfaces the camera on screen mirrors in: Vector4 (normal, offset), one per mirror in use
var _plane_cache := {}       # room:camera -> its planes, found once
var _lost: Label             # SIGNAL LOST, when her life runs out (D-109)
var _lost_continue: Control
var _wave: Label             # a program's countdown to its next wave (D-260)
var _input_label: Label      # --gr-input: what the game reads from the pad and keys
var _catcher: Node3D         # the room as invisible boxes that take character shadows
var _greybox: Node3D         # the room drawn live, for cameras not painted yet (D-065)
var _backdrop_quad: MeshInstance3D
var _fx: Node3D               # hit sparks (from the street slice), for machines
var _voiced_twirl := -1
var _blood: Node3D            # hit blood, for organic enemies (D-039)
var _casings: Node3D          # spent casings on the floor (D-141)
const HandgunLaser = preload("res://game/view/handgun_laser.gd")
var _laser: HandgunLaser
var _muzzle: Node3D           # gunshots' muzzle flashes (D-315)
var _incoming_images: Array[String] = []  # requests outstanding during the door animation
var _incoming_paths: Array = []
var _entry_resources: Array[Resource] = []
var _entry_cameras: Array = []
var _entry_id := ""
var _pending_parts := {}     # threaded body loads, path -> requesting room
var _room_res: Array = []     # this room's pictures, all held loaded while she is in it (D-148)
var _ammo: Control              # rounds in the gun / spare, while it is equipped
var _quick: Control             # the D-pad's shortcuts, bottom left (D-346)
var _enemy_views: Array = []  # one per enemy in sim.enemies (D-037)
var _vats: Node3D
const DoorBolt = preload("res://game/view/door_bolt.gd")
var _bolts: Array[DoorBolt] = []
var _item_views: Array = []   # the room's items lying about (D-057)
var _curtains: Array = []
var _mesh_views: Array = []   # the room's 3D meshes (D-152)
var _corpse_views: Array = [] # her old bodies in the room (D-288)
var _emitters: Array = []     # [spec, view]: the room's particle emitters (D-202)
var _sfx := {}                # sounds events have played, by file
var _pickup: CanvasLayer      # the pickup window (D-057), also for reading (D-085)
var _programs: CanvasLayer    # the neural training's programs menu (D-257)
var _keypad: CanvasLayer      # a PIN lock's keypad (D-085)
var _cinematic: CanvasLayer   # a cinematic (D-125, D-152)
var _message: CanvasLayer     # short messages: locks (D-085)
var _terminal: CanvasLayer    # the terminal screen: map, notes, inventory (D-089)
var _terminal_input := 0
const RoomAudio = preload("res://game/view/room_audio.gd")
var _acoustics: RoomAudio
var _room_lights: Array = [] # [OmniLight3D, the room light's dictionary] (D-034, D-314)


func _ready() -> void:
	_music_cue.bus = Audio.MUSIC_BUS
	add_child(_music_cue)
	_acoustics = RoomAudio.new()
	add_child(_acoustics)
	for s in Sounds.SOUNDS:
		Audio.register_sfx(s, Synth.make(Sounds.SOUNDS[s]))
	_build_view()
	var dev := Dev.new()
	dev.world_viewport = _vp
	add_child(dev)
	_start_sim()


func _training() -> bool:
	return OS.is_debug_build() and Config.flag("gr-training") and Config.value("gr-room", "") != ""


func _start_sim() -> void:
	var rid: String = Config.value("gr-room", RoomData.start_room())
	var spawn: String = Config.value("gr-spawn", "start")
	var training: Variant = null
	if _training():
		RoomData.invalidate(rid)
		training = {}
		const FILE := "res://assets/training/combat.json"
		if FileAccess.file_exists(FILE):
			var data = JSON.parse_string(FileAccess.get_file_as_string(FILE))
			if data is Dictionary:
				training = data
	var spawns: Dictionary = RoomData.load_room(rid).get("spawns", {})
	if not spawns.has(spawn) and not spawns.is_empty():
		spawn = spawns.keys()[0]   # dev: a room without a "start" spawn starts at its first
	sim = RoomSim.new(rid, spawn, training)
	# A debug room jump doesn't count as having used its chair.
	if training == null and Config.value("gr-room", "") != "":
		sim.relay_room = RoomData.start_room()
		sim.relay_spawn = "start"
	sim.god = Config.flag("gr-god") or (_training() and training.get("god", 0) == 1) or _dev_god   # (F4 and F6 outlast a restart, D-302)
	sim.infinite_ammo = _dev_ammo
	sim.infinite_enemy_life = _dev_enemy_life
	sim.enemies_frozen = _dev_freeze_enemies
	_dev_god = sim.god
	_show_dev()
	# A new game starts with or without her armor as the editor's world file says (D-124). Dev:
	# starting in a chosen room (--gr-room) or with --gr-armor she has it; --gr-bare takes it off.
	sim.armored = (bool(RoomData.start().armored) or Config.value("gr-room", "") != "" or Config.flag("gr-armor")) and not Config.flag("gr-bare")
	for f in str(Config.value("gr-flags", "")).split(",", false):   # dev: --gr-flags=a,b starts with those variables set to 1
		sim.vars[f] = 1
	for p in str(Config.value("gr-beaten", "")).split(",", false):   # dev: --gr-beaten=the_one, those programs already beaten (D-347)
		sim.beaten.append(p)
	sim.hp = clampi(int(Config.value("gr-hp", str(RoomSim.MAX_HP))), 1, RoomSim.MAX_HP)   # dev: --gr-hp=20 starts her hurt (D-112)
	for k in str(Config.value("gr-give", "")).split(",", false):   # dev: --gr-give=blodex,keycard puts items in her inventory (D-089)
		sim._store(k)
	if Config.flag("gr-gun"):   # dev: --gr-gun starts her with the handgun in hand, and --gr-ammo=N spare rounds (D-141)
		sim._store("handgun")
		sim.equipped = "handgun"
	if Config.flag("gr-shotgun"):
		sim._store("shotgun")
		sim.equipped = "shotgun"
		sim.slugs = maxi(0, int(Config.value("gr-ammo", "0")))
	else:
		sim.spare = int(Config.value("gr-ammo", "0"))
	if Config.flag("gr-emptied"):   # dev: --gr-emptied starts with the room's meshes in their last state: containers open and empty (D-149)
		for m in sim.meshes:
			sim.mesh_states["%s/%s" % [sim.room_id, m.get("id", "")]] = str(Library.states(m.kind)[-1].get("id", ""))
		sim._refresh_blocks()
	var at: String = Config.value("gr-pos", "")   # dev: --gr-pos=x,z[,yaw] puts her there (D-042)
	if at != "":
		var xz := at.split(",")
		sim.x = float(xz[0])
		sim.z = float(xz[1])
		if xz.size() > 2:   # dev: a third value turns her (degrees, 0 = toward +z)
			sim.fx = sin(deg_to_rad(float(xz[2])))
			sim.fz = cos(deg_to_rad(float(xz[2])))
	sim.hp_was = sim.hp
	if SaveGame.continuing and not _training():   # Continue on the title: on from the last relay node (D-288)
		SaveGame.continuing = false
		var saved := SaveGame.read()
		if not saved.is_empty():
			sim.load_state(saved)
			sim.mark_entry()
			return
	sim.mark_entry()   # the dev reload (F10, D-137) goes back to how this game starts, dev flags included
	sim.start_game()
	if (Config.flag("press") or Config.flag("screenshot")) and not Config.flag("gr-title") and not Config.flag("gr-intro"):   # a test run starts in the room, past the intro (D-232)
		sim.end_cinematic()
	_on_events()   # "the game starts" events run outside step(): show what they did now (a cinematic, D-227)
	if sim.cinematic != "":
		_cinematic.snap()   # the game opens on it: no glimpse of the room first


## Keep all active views in sync when the player changes graphics settings.
func _take_graphics() -> void:
	_vp.size = Settings.render_size()
	Settings.apply_aa(_vp)
	for m in _mirrors:
		m[0].size = Settings.render_size(true)
		Settings.apply_aa(m[0], Viewport.MSAA_2X, false)


func _build_view() -> void:
	_vp = SubViewport.new()
	_vp.size = Settings.render_size()
	_vp.own_world_3d = true
	Settings.apply_aa(_vp)   # the player's antialiasing (D-342), MSAA 4x by default
	_vp.positional_shadow_atlas_size = 4096   # the room lights' shadows (D-314)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	# Reflections (D-101, D-105): more views of the same world, each from the
	# camera's mirror image in one flat surface (the floor, a wall, a
	# tabletop), showing only the characters and other live things on a clear
	# background. The backdrop shows them where the director's masks say the
	# picture is reflective. Each only runs while a camera needs it.
	for i in MIRRORS:
		var mv := SubViewport.new()
		mv.size = Settings.render_size(true)
		mv.world_3d = _vp.find_world_3d()
		mv.transparent_bg = true
		Settings.apply_aa(mv, Viewport.MSAA_2X, false)
		mv.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(mv)
		move_child(mv, _vp.get_index())   # drawn before the room, so it is never a frame behind
		var mc := Camera3D.new()
		mc.cull_mask = FIGHTER_LAYER | ItemView.FIXED_LAYER | LIGHT_LAYER | (MIRROR_LAYER << i)
		mv.add_child(mc)
		# Over each view, a sheet that clears what lies behind its mirror.
		var clip := MeshInstance3D.new()
		clip.mesh = QuadMesh.new()
		clip.custom_aabb = AABB(Vector3(-1e4, -1e4, -1e4), Vector3(2e4, 2e4, 2e4))
		clip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		clip.layers = MIRROR_LAYER << i
		var cm := ShaderMaterial.new()
		cm.shader = MIRROR_CLIP
		cm.render_priority = 100
		clip.material_override = cm
		mc.add_child(clip)
		_mirrors.append([mv, mc, cm])
	Settings.graphics_changed.connect(_take_graphics)
	_world = Node3D.new()
	_torch = SpotLight3D.new()
	_torch.visible = false
	_torch.spot_angle = 33.0
	_torch.spot_range = 9.0
	_torch.light_energy = 3.0
	_torch.light_cull_mask = FIGHTER_LAYER | ItemView.FIXED_LAYER
	_world.add_child(_torch)
	_vp.add_child(_world)
	# Dim the combined view before HUD, dialogue and transitions.
	_room_dim = ColorRect.new()
	_room_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_room_dim.visible = false
	_vp.add_child(_room_dim)
	_room_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	# Neutral studio light for the characters (D-023): a soft grey sky they
	# reflect and are lit by, so glossy armour shows its shape instead of black.
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	psm.sky_top_color = Color(0.42, 0.42, 0.44)
	psm.sky_horizon_color = Color(0.3, 0.3, 0.31)
	psm.ground_horizon_color = Color(0.22, 0.22, 0.23)
	psm.ground_bottom_color = Color(0.08, 0.08, 0.09)
	psm.sun_angle_max = 0.0
	sky.sky_material = psm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.7
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR   # the backgrounds are finished pictures
	we.environment = env
	_room_env = env
	_world.add_child(we)
	_cam = Camera3D.new()
	_cam.keep_aspect = Camera3D.KEEP_HEIGHT
	_cam.near = 0.05
	_cam.far = 200.0
	for i in MIRRORS:   # the mirror views' clearing sheets are not for this camera
		_cam.cull_mask &= ~(MIRROR_LAYER << i)
	_world.add_child(_cam)
	var quad := MeshInstance3D.new()
	quad.mesh = QuadMesh.new()
	quad.custom_aabb = AABB(Vector3(-1e4, -1e4, -1e4), Vector3(2e4, 2e4, 2e4))   # never culled
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_backdrop = ShaderMaterial.new()
	_backdrop.shader = BACKDROP
	quad.material_override = _backdrop
	_cam.add_child(quad)
	_backdrop_quad = quad
	_glass = MeshInstance3D.new()
	_glass.mesh = QuadMesh.new()
	_glass.custom_aabb = quad.custom_aabb
	_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var gm := ShaderMaterial.new()
	gm.shader = GLASS
	gm.render_priority = 100   # over every other see-through thing
	_glass.material_override = gm
	_glass.visible = false
	_cam.add_child(_glass)
	# A three-light studio rig that turns with each camera: key from above
	# left, a soft fill from the right, a rim from behind for the silhouette.
	_studio_light(Vector3(-35, -30, 0), 1.3 * STUDIO)
	_studio_light(Vector3(-15, 40, 0), 0.45 * STUDIO)
	_studio_light(Vector3(-25, 165, 0), 0.9 * STUDIO)
	_lights = Node3D.new()
	_world.add_child(_lights)
	_catcher = Node3D.new()
	_catcher.visible = not _off("catcher")
	_world.add_child(_catcher)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	_fx = Fx.new()
	_world.add_child(_fx)
	_blood = Blood.new()
	_world.add_child(_blood)
	_casings = Casings.new()
	_world.add_child(_casings)
	_muzzle = MuzzleFlash.new()
	_world.add_child(_muzzle)
	_laser = HandgunLaser.new()
	_world.add_child(_laser)
	RenderingServer.frame_pre_draw.connect(_show_laser)
	_casings.landed.connect(func(): Audio.play_pool("casing", CASING_DB, randf_range(0.95, 1.05)))
	_actor = ActorView.new()
	_world.add_child(_actor)
	_actor.setup(PLAYER_BODY)
	var steps := []
	while ResourceLoader.exists(STEP_FILES % (steps.size() + 1)):
		steps.append(load(STEP_FILES % (steps.size() + 1)))
	Audio.register_pool("step", steps)
	var hits := []
	while ResourceLoader.exists(HIT_FILES % (hits.size() + 1)):
		hits.append(load(HIT_FILES % (hits.size() + 1)))
	Audio.register_pool("hit_light", hits.slice(0, HIT_LIGHT))
	Audio.register_pool("hit_heavy", hits.slice(HIT_LIGHT))
	for cue in NOOR_CUES:
		Audio.register_sfx("noor_" + cue, load(NOOR_FILE % cue))
	var efforts := []
	for cue in NOOR_EFFORT:
		var effort = load(NOOR_FILE % cue)
		Audio.register_sfx("noor_" + cue, effort)
		efforts.append(effort)
	Audio.register_pool("noor_effort", efforts)
	for cues in FIGHTER_VOICES.values():
		for cue in cues.values():
			Audio.register_sfx(cue, load(FIGHTER_FILE % cue))
	for set in [["hit_ender", ENDER_FILES], ["floor", FLOOR_FILES], ["grunt", GRUNT_FILES], ["her_grunt", HER_GRUNT_FILES]]:
		var takes := []
		while ResourceLoader.exists(set[1] % (takes.size() + 1)):
			takes.append(load(set[1] % (takes.size() + 1)))
		Audio.register_pool(set[0], takes)
	Audio.register_sfx("whoosh", load(WHOOSH_FILE))
	Audio.register_pool("shot", [load(SHOT_FILES % 1), load(SHOT_FILES % 2)])
	Audio.register_pool("casing", [load(CASING_FILES % 1), load(CASING_FILES % 2)])
	for cue in ["shotgun_shot", "shotgun_pump", "shotgun_reload"]:
		Audio.register_sfx(cue, load("res://assets/sfx/gun/%s.wav" % cue))
	Audio.register_sfx("reload", load(RELOAD_FILE))
	Audio.register_sfx("dry_fire", load(DRY_FILE))
	Audio.register_sfx("inject", load(INJECT_FILE))
	Audio.register_sfx("zombie_scream", load(SCREAM_FILE))
	Audio.register_pool("ninja_laugh", [load(NINJA_SFX % "laugh_01"), load(NINJA_SFX % "laugh_02")])
	for n in ["sword_hit", "sword_miss", "step", "zap"]:
		Audio.register_sfx("ninja_" + n, load(NINJA_SFX % n))
	for i in DOOR_PEAK.size():
		Audio.register_sfx("door_%d" % i, load(DOOR_FILES % (i + 1)))
	for i in DoorScene.SLIDE_DB.size():
		Audio.register_sfx("slide_%d" % i, load(SLIDE_FILES % (i + 1)))
	_actor.stepped.connect(func(running: bool):
		_acoustics.step(Vector2(sim.x, sim.z), step_db(_cam.global_position.distance_to(Vector3(sim.x, 0.0, sim.z)), running), randf_range(0.98, 1.02)))
	_actor.landed.connect(func():   # the running kick's flip comes down (D-230): both feet, and her weight
		var near := _cam.global_position.distance_to(Vector3(sim.x, 0.0, sim.z))
		_acoustics.step(Vector2(sim.x, sim.z), step_db(near, true) + LAND_DB, randf_range(0.845, 0.875))
		Audio.play_pool("floor", step_db(near, true) - STEP_RUN_DB - STEP_DB + FLOOR_DB + LAND_FLOOR_DB, randf_range(1.18, 1.22)))
	_actor.coughed.connect(func(at: Vector3, dir: Vector2): _blood.cough(at, dir, _floor_ok, _blood.NEON))   # D-115
	var layer := CanvasLayer.new()
	add_child(layer)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(black)
	var screen := TextureRect.new()
	screen.texture = _vp.get_texture()
	_shake_material.shader = preload("res://game/view/shaders/room_shake.gdshader")
	screen.material = _shake_material
	screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(screen)
	_screen = screen
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fade)
	_lost = UI.label(tr("GR_GAME_OVER"), 72, Color(1.0, 0.3, 0.26))
	_lost.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lost.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lost.modulate.a = 0.0
	layer.add_child(_lost)
	var lost_hint := ButtonHints.new()
	lost_hint.setup([[["interact"], tr("TITLE_CONTINUE")]], 1)
	layer.add_child(lost_hint)
	lost_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	lost_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	lost_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	lost_hint.offset_top = -96.0
	lost_hint.hide()
	_lost_continue = lost_hint
	_wave = UI.label("", 56, Color(0.55, 0.95, 1.0))
	_wave.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wave.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_wave.offset_top = 90
	_wave.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave.modulate.a = 0.0
	layer.add_child(_wave)
	_ammo = WeaponPanel.new()   # the weapon in hand and its rounds (D-155)
	layer.add_child(_ammo)
	_quick = QuickPanel.new()   # the D-pad's shortcuts (D-346)
	layer.add_child(_quick)
	_door_scene = DoorScene.new()
	add_child(_door_scene)
	_pickup = PickupWindow.new()
	add_child(_pickup)
	_programs = ProgramWindow.new()
	add_child(_programs)
	_keypad = KeypadWindow.new()
	add_child(_keypad)
	_cinematic = CinematicWindow.new()
	add_child(_cinematic)
	_message = MessageWindow.new()
	add_child(_message)
	_terminal = TerminalScreen.new()
	add_child(_terminal)
	_terminal.settings_requested.connect(func(): _terminal_input = Buttons.SETTINGS)
	_terminal.settings.restart.connect(_reload_room)
	_terminal.settings.exit.connect(func(): get_tree().quit())
	_dev_label = Label.new()   # (D-302)
	_dev_label.add_theme_font_size_override("font_size", 20)
	_dev_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_dev_label.add_theme_constant_override("outline_size", 6)
	_dev_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	layer.add_child(_dev_label)
	_dev_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_dev_label.offset_left = -420.0
	_dev_label.offset_right = -20.0
	_dev_label.offset_top = 20.0
	if Config.flag("gr-input"):
		_input_label = Label.new()
		_input_label.position = Vector2(20, 20)
		_input_label.add_theme_font_size_override("font_size", 24)
		layer.add_child(_input_label)


## Dev (D-309): a word top right for a moment, under the switches that are on.
func _dev_flash(text: String) -> void:
	_show_dev()
	_dev_label.text += ("\n" if _dev_label.text != "" else "") + text
	get_tree().create_timer(2.0).timeout.connect(_show_dev)


## Dev (D-302): show active combat toggles at top right.
func _show_dev() -> void:
	var on: PackedStringArray = []
	if sim.enemies_frozen:
		on.append(tr("DEV_ENEMIES_FROZEN"))
	if sim.infinite_enemy_life:
		on.append(tr("DEV_ENEMY_LIFE"))
	if sim.god:
		on.append(tr("DEV_NO_DAMAGE"))
	if sim.infinite_ammo:
		on.append(tr("DEV_INFINITE_AMMO"))
	_dev_label.text = "\n".join(on)


## Her body and the meshes' states, as the sim has them now (D-124).
func _apply_looks(enter := true) -> void:
	_invalidate_laser()
	_actor.armor_shown = sim.armored
	for v in _mesh_views:
		v.show_state(sim.mesh_state(sim.meshes[v.index]), enter)


## How black the picture is for a change of looks, 0 to 1.
func _swap_black() -> float:
	if _swap_t < 0.0:
		return 0.0
	if _swap_t < SWAP_OUT:
		return _swap_t / SWAP_OUT
	if _swap_t < SWAP_OUT + SWAP_HOLD:
		return 1.0
	return clampf(1.0 - (_swap_t - SWAP_OUT - SWAP_HOLD) / SWAP_IN, 0.0, 1.0)


func _studio_light(rot_deg: Vector3, energy: float) -> void:
	var l := DirectionalLight3D.new()
	l.rotation_degrees = rot_deg
	l.light_energy = energy
	l.light_color = Color(1.0, 0.98, 0.95)
	l.light_cull_mask = FIGHTER_LAYER | ItemView.FIXED_LAYER
	l.layers = 1 | LIGHT_LAYER
	_cam.add_child(l)
	_studio_lights.append(l)


## Knocks the picture the way a heavy blow went on the floor (D-237): its
## direction seen from the camera in use, across and (less) up the screen.
func _push_picture(d: Vector2) -> void:
	var b: Array = sim.camera_basis(sim.cam)
	var across: float = d.x * b[0] + d.y * b[1]
	var away: float = d.x * b[2] + d.y * b[3]
	var v := Vector2(across, -away * 0.5)
	if v.length() > 0.001:
		_kick = v.normalized() * KICK_HEAVY


## Slows time to `scale` for `secs` real seconds (D-233).
func _slow(scale: float, secs: float) -> void:
	_slow_scale = minf(_slow_scale, scale) if _slow_end > 0 else scale
	_slow_end = maxi(_slow_end, Time.get_ticks_msec() + roundi(secs * 1000.0))
	_time_scale()


## The pace of time (D-233, D-243): the slowest of a slow-motion moment and focus.
func _time_scale() -> void:
	var scale := 1.0
	if _slow_end > 0:
		if Time.get_ticks_msec() >= _slow_end:
			_slow_end = 0
		else:
			scale = _slow_scale
	if sim.focus_t > 0:
		scale = minf(scale, sim.focus_scale)
	Engine.time_scale = scale


func _prepare_entry(id: String) -> void:
	if OS.has_feature("web"):
		return
	_incoming_paths = RoomData.room_images(id)
	var destination := RoomData.load_room(id)
	_entry_id = id
	_entry_cameras = destination.cameras.duplicate()
	if not destination.get("emitters", []).is_empty():
		for sprite in EmitterView.SPRITES.values():
			_queue_model(sprite)
	for spec in destination.get("enemies", []):
		var definition := Library.enemy(spec.get("kind", ""))
		var base: String = definition.get("base", "zombie")
		var model: String = spec.get("body", definition.get("body", ""))
		if base in ["alter_ego", "tenant"]:
			if model == "":
				model = ZombieView.ALTER_BODY if base == "alter_ego" else "kunoichi"
			for part in Body.PARTS:
				_queue_model(Body.PATH % [model, part])
		elif base == "ninja":
			_queue_model(ZombieView.NINJA_SCENE)
		elif base == "zombie":
			_queue_model(ZombieView.zombie_scene(model))
		elif base == "containment_officer":
			_queue_model(ZombieView.OFFICER_SCENE)
	for obj in destination.get("meshes", []) + destination.get("items", []):
		_queue_model(ItemKinds.model(obj.get("type", obj.get("kind", ""))))


func _queue_model(path: String) -> void:
	if path != "" and not _incoming_paths.has(path) and ResourceLoader.exists(path):
		_incoming_paths.append(path)


func _warm_entry() -> void:
	# Spread requests across frames. The room still loads normally on short cuts.
	for n in mini(2, _incoming_paths.size()):
		var path: String = _incoming_paths.pop_back()
		if ResourceLoader.load_threaded_request(path) == OK:
			_incoming_images.append(path)
	for i in range(_incoming_images.size() - 1, -1, -1):
		var path := _incoming_images[i]
		if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			# PackedScene needs a strong reference through the last instantiate().
			_entry_resources.append(ResourceLoader.load_threaded_get(path))
			_incoming_images.remove_at(i)
	# Reading back the reflection masks synchronizes with the GPU. Do one
	# camera per frame under the door, after the uploads have completed.
	if _incoming_images.is_empty() and _incoming_paths.is_empty() and not _entry_cameras.is_empty() and sim.door_t > RoomSim.DOOR_TICKS - RoomSim.DOOR_ENTER:
		var cam: Dictionary = _entry_cameras.pop_front()
		if RoomData.painted(_entry_id, cam.id):
			_find_planes(cam, RoomData.reflect_layers(_entry_id, cam.id), _entry_id)


func _finish_entry() -> void:
	_entry_cameras.clear()
	_incoming_paths.clear()
	for path in _incoming_images:
		_entry_resources.append(ResourceLoader.load_threaded_get(path))
	_incoming_images.clear()


func _invalidate_laser() -> void:
	# Enemy views can be assembled independently of the full room renderer.
	if _laser != null:
		_laser.clear_room()


func _show_laser() -> void:
	if not is_instance_valid(_actor) or not _actor._gun.is_visible_in_tree() or sim.reload_t > 0:
		_laser.hide()
		return
	if _laser._room == null:
		var spec: Dictionary = RoomData.spec(sim.room_id) if FileAccess.file_exists(RoomData.DIR % sim.room_id + "spec.json") else sim.room
		_laser.prepare(sim.room, spec, _mesh_views + _item_views + _enemy_views + _corpse_views)
	_laser.shine(_actor._gun.global_transform, _cam)


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_show_laser):
		RenderingServer.frame_pre_draw.disconnect(_show_laser)
	Audio.pad_health = 100
	Audio.pad_mode = 0
	_finish_entry()
	for path in _pending_parts:
		ResourceLoader.load_threaded_get(path)
	_stop_room_sounds()
	Engine.time_scale = 1.0


func _stop_room_sounds() -> void:
	_acoustics.clear()
	for file in _sfx:
		Audio.stop("ev:" + file)
	_sfx.clear()


## Debug shortcuts must also catch a complete tap between two rendered frames.
var _r2_ready := false
const BEAT_MS := [55, 305]
const DIM_BETWEEN_BEATS := 8
var _next_heartbeat_ms := 0
var _beat_start_ms := -1
var _beat_pulse := 0
var _combat_rumble_until := 0


func _heartbeat_tick(now: int, interval: int) -> void:
	if interval == 0:
		_next_heartbeat_ms = 0
		_beat_start_ms = -1
		return
	if now >= _next_heartbeat_ms:
		Audio.danger_heartbeat()
		_next_heartbeat_ms = now + interval
		_beat_start_ms = now
		_beat_pulse = 0
	# Follow the two recorded impacts. Never replay a stale pulse after a hitch.
	while _beat_start_ms >= 0 and _beat_pulse < BEAT_MS.size():
		var due: int = _beat_start_ms + BEAT_MS[_beat_pulse]
		if now < due:
			break
		if now >= _combat_rumble_until and now - due < 70:
			Input.start_joy_vibration(Audio.active_pad, 0.0, 0.13 if _beat_pulse == 0 else 0.085, 0.055 if _beat_pulse == 0 else 0.04)
		_beat_pulse += 1


# The light follows the recorded double beat even when combat owns the motors.
func _heartbeat_light(now: int) -> int:
	if _beat_start_ms < 0:
		return 0
	var elapsed := now - _beat_start_ms
	for i in BEAT_MS.size():
		if elapsed >= BEAT_MS[i] and elapsed < BEAT_MS[i] + (115 if i == 0 else 85):
			return 0
	return DIM_BETWEEN_BEATS


func _heartbeat_interval_ms() -> int:
	if not sim.injured() or sim.hp <= 0 or not sim.control or sim.waiting() or sim.door_t > 0 or sim.warp_t > 0:
		return 0
	return roundi(lerpf(600.0, 750.0, inverse_lerp(1.0, RoomSim.MAX_HP * 0.25, sim.hp)))


func _gun_feedback() -> int:
	if not sim.control or sim.hp <= 0 or sim.waiting() or sim.door_t > 0 or sim.gun_kind() == "":
		return 0
	var mode := 4 if PlayerInput.pad.aim == PlayerInput.L2 else 0
	if sim.aiming and sim.reload_t == 0 and PlayerInput.R2 in [PlayerInput.pad.run, PlayerInput.pad.attack]:
		mode |= 2 if sim.equipped == "shotgun" else 1
	return mode


func _combat_input(mask: int) -> int:
	if not sim._modal():
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			mask |= Buttons.AIM
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			mask |= Buttons.ATTACK
		if mask & Buttons.AIM and Input.is_action_pressed("p1_reload"):
			mask |= Buttons.SPECIAL
	# A held run must never become a shot when L2 is pressed.
	if not Audio.dualsense_active() or PlayerInput.pad.run != PlayerInput.R2 or not (mask & Buttons.AIM) or (_gun_feedback() & 3) == 0:
		_r2_ready = false
		return mask
	return _trigger_input(mask, Input.get_joy_axis(Audio.active_pad, JOY_AXIS_TRIGGER_RIGHT))


func _trigger_input(mask: int, pull: float) -> int:
	if pull < 0.2:
		_r2_ready = true
	elif _r2_ready and pull >= (0.65 if sim.equipped == "shotgun" else 0.55):
		_r2_ready = false
		mask |= Buttons.ATTACK
	return mask


func _rumble(weak: float, strong: float, seconds: float) -> void:
	if Audio.active_pad >= 0 and Audio.active_pad in Input.get_connected_joypads():
		_combat_rumble_until = Time.get_ticks_msec() + ceili(seconds * 1000)
		Input.start_joy_vibration(Audio.active_pad, weak, strong, seconds)


func _input(event: InputEvent) -> void:
	if not OS.is_debug_build() or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match event.keycode if event.keycode != KEY_NONE else event.physical_keycode:
		KEY_F10:
			_reload_room()
		KEY_F5:
			sim.open_doors()
			Audio.play_pool("beep", BEEP_MOVE_DB, 1.2)
			_dev_flash(tr("DEV_DOORS_OPEN"))
		KEY_F2:
			_dev_freeze_enemies = not sim.enemies_frozen
			sim.enemies_frozen = _dev_freeze_enemies
			_show_dev()
		KEY_F3:
			_dev_enemy_life = not sim.infinite_enemy_life
			sim.infinite_enemy_life = _dev_enemy_life
			_show_dev()
		KEY_F4:
			_dev_god = not sim.god
			sim.god = _dev_god
			_show_dev()
		KEY_F6:
			_dev_ammo = not sim.infinite_ammo
			sim.infinite_ammo = _dev_ammo
			_show_dev()
		_:
			return
	get_viewport().set_input_as_handled()


func _update_torch() -> void:
	var item: String = sim.room.get("light_item", "")
	if item == "" and not _dark_room:
		return
	_dark_room = item != ""
	_apply_sky_fill()
	_torch.visible = sim.carries(item)
	_backdrop.set_shader_parameter("dark_room", _dark_room)
	_backdrop.set_shader_parameter("torch_on", _torch.visible)
	if _torch.visible:
		_torch.position = Vector3(sim.x, 1.32, sim.z)
		var direction := Vector3(sim.fx, -0.28, sim.fz).normalized()
		_torch.look_at(_torch.position + direction)
		_backdrop.set_shader_parameter("torch_origin", _torch.position)
		_backdrop.set_shader_parameter("torch_direction", direction)


func _process(delta: float) -> void:
	if Audio.dualsense_active():
		Audio.pad_health = sim.hp
		var beat_now := Time.get_ticks_msec()
		_heartbeat_tick(beat_now, _heartbeat_interval_ms())
		Audio.pad_mode = _gun_feedback() | _heartbeat_light(beat_now)
	else:
		_heartbeat_tick(0, 0)
		_r2_ready = false
	var settings = _terminal.settings
	if settings.editing_controls():
		settings.tick(delta)
		sim.prev_mask = PlayerInput.mask(0)
		return
	if PlayerInput.back_pressed(false):
		_terminal_input = Buttons.CANCEL if sim.menu else Buttons.SETTINGS
	if settings.is_visible_in_tree():
		settings.tick(delta)
		if settings.editing_controls() or not sim.menu:
			return
	# The editor's reflection sliders show here when the room is saved (D-104).
	if OS.is_debug_build() and Engine.get_process_frames() % 30 == 0 and _shown != "" and RoomData.spec_changed(sim.room_id):
		_show_reflections()
		_load_acoustics()
		_show_brightness()
	if _focus_on:   # (dev: --gr-focus holds focus on, D-243)
		sim.focus_t = maxi(sim.focus_t, 2)
	_time_scale()
	_acc += minf(delta, 0.1)
	while _acc >= RoomSim.DT:
		_acc -= RoomSim.DT
		var previous_door: int = sim.door_t
		sim.step([_combat_input(PlayerInput.mask(0)) | _terminal_input])
		_terminal_input = 0
		if sim.door_t > 0 and sim.door_t != previous_door:
			_door_scene.sound_tick(sim.door_len - sim.door_t)
		_on_events()
		# The datapad beeps as its cursor moves (D-130): the keypad's keys, the terminal's slots and notes.
		var cursor := [sim.panel != "", sim.pad_at, sim.menu, sim.menu_at, sim.note_at]
		if cursor != _cursor:
			if not _cursor.is_empty():
				if cursor[0] and _cursor[0]:
					Audio.play_pool("beep", BEEP_MOVE_DB, 0.9)
				elif cursor[2] and _cursor[2]:
					Audio.terminal_beep(BEEP_MOVE_DB, 0.9)
			_cursor = cursor
	if _focus_on:
		sim.focus_t = maxi(sim.focus_t, 2)
	_draw()
	var right := _cam.global_basis.x
	_acoustics.listen(Vector2(sim.x, sim.z), Vector2(right.x, right.z), sim.cinematic != "" or sim.door_t > 0, delta)
	# The jolt of a blow (D-127): the whole picture kicks and settles.
	_shake = maxf(_shake - (SHAKE_FADE * _shake + 2.0) * delta, 0.0)
	var jolt := _shake * _screen.size.y / 1080.0
	var ft := Time.get_ticks_msec() / 1000.0
	_kick = _kick.move_toward(Vector2.ZERO, _kick.length() * minf(delta / KICK_BACK * 3.0, 1.0) + delta * 4.0)
	var shift := Vector2(sin(ft * 83.0), cos(ft * 97.0)) * jolt + _kick * _screen.size.y / 1080.0
	_shake_material.set_shader_parameter("offset_uv", shift / _screen.size.max(Vector2.ONE))
	var real := delta / maxf(Engine.time_scale, 0.01)
	_tint = move_toward(_tint, 1.0 if sim.focus_t > 0 else 0.0, real / FOCUS_TINT_EASE)
	_screen.modulate = Color.WHITE.lerp(FOCUS_TINT, _tint)
	_update_music(real)


func _update_music(real: float) -> void:
	if _music_cue.playing:
		return
	# Door and warp fades freeze enemy perception. Give the destination a
	# chance to detect her before switching back to exploration.
	var hunting: bool = sim.in_combat()
	if hunting:
		_combat_bridge = 0.0
	elif _combat_bridge > 0.0:
		if sim.door_t == 0 and sim.warp_t == 0:
			_combat_bridge = maxf(0.0, _combat_bridge - real)
		if _combat_bridge > 0.0 and sim.music == "":
			return
	_fighting_music = hunting
	if sim.music != "" and ResourceLoader.exists("res://assets/music/" + sim.music):   # a track an event put on (D-152)
		Audio.music("res://assets/music/" + sim.music, false, TRACK_DB.get(sim.music, Audio.MUSIC_DB))
	elif hunting and _program_music() != "":
		var theme := _program_music()
		Audio.music(theme, true, TRACK_DB.get(theme.get_file(), -11.7), true, true)
	elif hunting:
		if Audio.music_ended(_combat_music.current()[0]):
			_combat_music.advance()
		var fight: Array = _combat_music.current()
		Audio.music(fight[0], true, fight[1], false, true)
	else:   # safe again: it fades out and the exploration theme comes back (D-107)
		var track: Array = _exploration.current()
		if Audio.music_ended(track[0]):   # it has played through: the next one (D-277)
			_exploration.advance()
			track = _exploration.current()
			Audio.music(track[0], true, track[1], false)
		else:
			Audio.music(track[0], false, track[1], MUSIC.size() < 2)


## The fight music of the training program under way, "" for the combat themes (D-281).
func _program_music() -> String:
	if sim.program == "":
		return ""
	var f := str(Library.program(sim.program).get("music", ""))
	return "res://assets/music/" + f if f != "" and ResourceLoader.exists("res://assets/music/" + f) else ""


## How far a window's wait has filled, 0 to 1; full at once with the wait off (D-278).
static func _waited(t: int) -> float:
	return 1.0 if RoomSim.pick_wait <= 0 else float(t) / RoomSim.pick_wait


## How loud a step is, `dist` metres from the camera (D-117).
static func step_db(dist: float, running: bool) -> float:
	var db := STEP_DB + (STEP_RUN_DB if running else 0.0)
	if dist > STEP_NEAR:
		db -= STEP_FALL * log(dist / STEP_NEAR) / log(2.0)
	return maxf(db, STEP_MIN_DB)


## Where blood may land: on the room's floor, not in an obstacle.
func _floor_ok(x: float, z: float) -> bool:
	if not Geom.inside(sim.room.floor, x, z):
		return false
	for o in sim.room.obstacles:
		if Geom.inside(o, x, z):
			return false
	return true


## Sounds and sparks for what happened this tick (D-038).
func _on_events() -> void:
	if not _curtains.is_empty() and sim.action != "":
		var blow := RoomSim.blow_at(sim.action, sim.action_t, sim.attacks)
		if blow >= 0:
			for v in _curtains:
				v.curtain.strike(v, sim, blow)
	# A drop kick can hit several enemies on its one contact tick.
	for ev in sim.events:
		match ev.type:
			"room":
				_stop_room_sounds()
				_combat_bridge = 0.35 if _fighting_music else 0.0
			"pickup_open":
				if ev.get("alternate", "") != "":
					_pickup.open_outfits(ev.alternate, ev.third)
				else:
					_pickup.open(ev.kind)
			"drop_prompt":
				var title := tr(ItemKinds.name_key(ev.kind))
				if ev.amount > 1:
					title += " Ã—%d" % ev.amount
				_pickup.open_ask(ev.kind, tr("INV_DROP_CONFIRM") % title)
			"item_dropped":
				var iv := ItemView.new()
				_world.add_child(iv)
				iv.setup(ev.item)
				_item_views.append(iv)
				_invalidate_laser()
			"ask_open":   # an event's YES / NO question (D-201)
				var question := tr(ev.text)
				if ev.text == "INV_DISCARD_KEY":
					var title := tr(ItemKinds.name_key(ev.kind))
					if sim.count_of(ev.kind) > 1:
						title += " Ã—%d" % sim.count_of(ev.kind)
					question = question % title
				if ev.get("source", "") == "decontamination_control_panel":
					_pickup.open_prompt(question)
				else:
					_pickup.open_ask(ev.kind, question, ev.get("look", "same"), ev.get("anim", ""))
			"pickup_take", "pickup_leave", "read_close", "ask_close":
				_pickup.close()
			"programs_open":   # the neural training's programs (D-257)
				_programs.open(sim.prog_options(), sim.dead_t > 0, ev.get("wave", false))
			"programs_close":
				_programs.close()
			"wave":   # the next wave comes in (D-260)
				Audio.play_pool("beep", BEEP_DB, 1.3)
			"program_start", "program_end":   # into the simulation, or out of it
				Audio.play_pool("beep", BEEP_DB, 0.8 if ev.type == "program_start" else 0.6)
			"read_open":
				_pickup.open_read(ev.kind, tr(ev.key) if ev.has("key") else tr(ev.text), ev.get("look", "same"), ev.get("anim", ""), ev.get("notice", {}))
			"cinematic_open":
				_cinematic.open(Library.cinematic(ev.id))
				_message.layer = 6 if str(Library.cinematic(ev.id).get("line", "")) == "" else 21   # its opening line, over the dimmed room (D-327)
			"cinematic_start":
				_cinematic.start()
				_message.layer = 6
			"cinematic_close":
				_cinematic.close()
				_message.layer = 6
			"music_cue":
				var path: String = "res://assets/music/" + ev.track
				if ResourceLoader.exists(path):
					var stream: AudioStream = load(path)
					if stream is AudioStreamOggVorbis and stream.loop:
						stream = stream.duplicate()
						stream.loop = false
					Audio.music("", true)
					_music_cue.stream = stream
					_music_cue.volume_db = TRACK_DB.get(ev.track, Audio.MUSIC_DB)
					_music_cue.play()
			"sound":   # an event's sound: a file under assets/sfx
				var file: String = "res://assets/sfx/" + str(ev.file)
				if not _sfx.has(file) and ResourceLoader.exists(file):
					_sfx[file] = true
					Audio.register_sfx("ev:" + file, load(file))
				if _sfx.has(file):
					Audio.play("ev:" + file)
			"backdrop":
				# Rebind the camera without tearing down live props and enemies.
				if _shown.begins_with(sim.room_id + ":"):
					_shown = sim.room_id + ":refresh"
			"enemies":
				_enemies_shown.clear()
			"game_end":   # an event ends the game: back to the title
				get_tree().reload_current_scene()
				return
			"keypad_key":   # a key pressed (D-130)
				Audio.play_pool("beep", BEEP_DB)
			"map_floor":
				if _terminal.change_floor(ev.direction):
					Audio.terminal_beep(BEEP_MOVE_DB, 0.9)
			"menu_tab":
				Audio.terminal_beep(BEEP_DB, 1.12)
			"keypad_open":
				_keypad.open(ev.length)
			"keypad_wrong":
				Audio.play_pool("beep", BEEP_DB, 0.6)   # a low beep: refused
				_keypad.wrong()
			"keypad_ok", "keypad_close":
				if ev.type == "keypad_ok":   # the right code: the same higher beep
					Audio.play_pool("beep", BEEP_DB, 1.25)
				_keypad.close()
			"message":   # the arg is an item kind, said by its name
				if ev.key in ["LOCK_USED", "LOCK_USED_BOX"]:   # a keycard read by its lock: a higher beep (D-130)
					Audio.play_pool("beep", BEEP_DB, 1.25)
				var arg: String = tr(ItemKinds.name_key(ev.arg)) if ev.arg != "" else ""
				_message.open(tr(ev.key).replace("%s", arg))
			"message_close":
				_message.close()
			"menu_open":
				_terminal.open(sim)
			"menu_close":
				_terminal.close()
			"menu_say":
				Audio.terminal_beep(BEEP_DB, 1.12)
				_terminal.say(ButtonHints.fill(tr(ev.key)).replace("%s", tr(ItemKinds.name_key(ev.arg))))
			"quick_say":   # a D-pad shortcut used in the room (D-346)
				if not ev.get("quiet", false):   # (one set on its own when found, D-353: the pickup has its sound)
					Audio.play_pool("beep", BEEP_DB - (7.0 if ev.key in ["QUICK_NONE_SET", "QUICK_NONE_LEFT", "INV_CANT_USE", "INV_NO_NEED"] else 0.0), 1.12)
				_quick.say(ev.dir, ButtonHints.fill(tr(ev.key)).replace("%s", tr(ItemKinds.name_key(ev.arg)) if ev.arg != "" else ""))
			"examine_open":   # the item turns, its description beside it
				_pickup.open_read(ev.kind, ButtonHints.fill(tr(ItemKinds.desc_key(ev.kind))))
			"examine_close":
				_pickup.close()
			"door":   # the room she leaves is still sim.room_id here
				var dr: Dictionary = sim.room.doors[ev.index - 1]
				_prepare_entry(ev.to)
				if dr.has("passage"):
					_door_scene.prepare_passage(dr, RoomData.door_images(sim.room_id, ev.index, dr) if dr.passage == "split" or dr.passage.begins_with("lift_") else [])
					continue
				if _door_scene.prepare_video(RoomData.door_video(sim.room_id, dr)):   # a filmed transition (D-300), sound and all
					continue
				_door_scene.prepare(RoomData.door_images(sim.room_id, ev.index, dr), RoomData.door_back(sim.room_id, dr))
				if _door_scene.sliding():
					continue   # sound_tick plays the motor when the panels start moving
				var take := _door_n % DOOR_PEAK.size()   # the heavy door's sound (D-129)
				_door_n += 1
				get_tree().create_timer(maxf(DoorScene.SWING[0] / 60.0 - DOOR_PEAK[take], 0.0)).timeout.connect(func(): Audio.play("door_%d" % take, DOOR_DB))
			"enemy_roar":   # a zombie sees her for the first time and screams (D-049, D-135); the termininja laughs (D-274)
				if ev.get("base", "") == "ninja":
					_voice("ninja_laugh", NINJA_LAUGH_DB, 1.0)
				elif ev.get("base", "") == "tenant":   # her own voice, wrong: low and slow (D-289)
					_voice("her_grunt", HER_GRUNT_HURT_DB, 0.66)
				elif ev.get("base", "") in ["alter_ego", "capoeira", "boxer", "containment_officer"]:   # it takes its stance without a sound (D-325)
					pass
				else:
					_voice("zombie_scream", SCREAM_DB, 0.96, false, float(ev.get("voice", 1.0)))
			"enemy_swing":   # a zombie winds up (D-109); the termininja's blades sound as they come (D-274)
				if ev.get("move", "") == "shield_bash":
					Audio.play("ninja_sword_hit", -8.0, 0.72)
					_voice("male_attack", HER_GRUNT_EFFORT_DB, 1.0, false)
				elif ev.get("base", "") == "tenant":   # her effort, pitched down (D-289)
					Audio.play("gr_swing_heavy", -8.0, 0.9)
					_voice("her_grunt", HER_GRUNT_EFFORT_DB, 0.74)
				elif ev.get("base", "") == "alter_ego" or FIGHTER_VOICES.has(ev.get("base", "")):
					if not str(ev.get("move", "")).begins_with("dodge") and ev.get("move", "") != "crouch":   # (a dodge, a shadow step or its crouch is silent)
						_voice("gr_swing_heavy", -8.0, float(ev.get("voice", 1.0)), false)   # each swing and grunt its own speed and pitch, round its type's (D-335)
						if FIGHTER_VOICES.has(ev.base):
							_voice(FIGHTER_VOICES[ev.base].attack, HER_GRUNT_EFFORT_DB, 1.0, false)
						else:
							_voice("her_grunt", HER_GRUNT_EFFORT_DB, 0.92 * float(ev.get("voice", 1.0)))
				elif ev.get("base", "") != "ninja":
					Audio.play("gr_swing_heavy", -8.0, 0.8)
					_voice("grunt", GRUNT_SWING_DB, 0.85, true, float(ev.get("voice", 1.0)))
			"enemy_whoosh":   # the termininja's blades only; a zombie's blow lands as a punch, in "hurt" (D-282)
				if ev.get("base", "") == "ninja":
					Audio.play("ninja_sword_miss", NINJA_BLADE_DB, randf_range(0.92, 1.08))
			"enemy_blow":
				if ev.landed and ev.get("base", "") == "ninja":
					Audio.play("ninja_sword_hit", NINJA_BLADE_DB, randf_range(0.94, 1.06))
			"vitals":   # damage from a room action
				Audio.play("noor_die" if ev.dead else "noor_danger", HER_GRUNT_HURT_DB)
			"block":   # a blow on her block (D-349): a dull knock, a small jolt of the picture
				if ev.get("entered_danger", false):
					Audio.play("noor_danger", HER_GRUNT_HURT_DB)
				Audio.play_pool("hit_light", -4.0, randf_range(0.62, 0.7))
				_shake = maxf(_shake, SHAKE_HURT * 0.4)
			"kip_up":   # up off the floor with a kick (D-362): the legs through the air, and her effort
				Audio.play("whoosh", -3.0, 0.85)
				Audio.play_pool("noor_effort", HER_GRUNT_EFFORT_DB, randf_range(0.97, 1.04))
			"parry":   # a blow turned aside (D-360): a sharp ring and a jolt, time slows and sparks fly off her guard (D-367)
				_rumble(0.9, 0.35, 0.085)
				_slow(SLOW_PARRY[0], SLOW_PARRY[1])
				var to := Vector3(ev.ex - ev.x, 0.0, ev.ez - ev.z)
				_muzzle.clash(Vector3(ev.x, PARRY_Y, ev.z) + to * PARRY_AT, to.normalized() if to.length() > 0.01 else Vector3.FORWARD)
				Audio.play("noor_perfect_evade_block", -2.0)
				_shake = maxf(_shake, SHAKE_HURT * 0.5)
			"block_break":   # her block gives: the blow lands as any other (its "hurt" follows), with a crack over it
				Audio.play_pool("hit_heavy", -2.0, randf_range(1.05, 1.12))
			"officer_block":
				Audio.play("ninja_sword_hit", -4.0 if ev.broken else -8.0, 1.18 if ev.shot else 0.86)
				if not _off("particles"):
					var view := _enemy_view(ev.enemy)
					var at := view.shield_face_point() if view != null else Vector3.INF
					if not at.is_finite():
						at = Vector3(ev.x, 1.2, ev.z)
					_muzzle.clash(at, Vector3(ev.fx, 0.0, ev.fz))
				_rumble(0.55 if ev.broken else 0.35, 0.23, 0.055)
				if ev.broken:
					_shake = maxf(_shake, SHAKE_KICK)
			"hurt":   # a blow lands on her: blood off the impact side, and the thud
				_rumble(0.45, 0.85, 0.16)
				_blood.hit(Vector3(ev.x - ev.dx * 0.15, 1.25, ev.z - ev.dz * 0.15), Vector2(ev.dx, ev.dz), ev.dead, _floor_ok, _blood.NEON)   # her blood is neon blue (D-110)
				if ev.dead:   # a pool spreads where she falls (her fall carries her back about 0.5 m)
					_blood.pool(Vector3(ev.x + ev.dx * 0.5, 0.0, ev.z + ev.dz * 0.5), Vector2(ev.dx, ev.dz), _blood.NEON)
				if ev.dead:   # the blow that drops her: a loud impact, then her body on the floor (D-132)
					Audio.play_pool("hit_ender", 0.0, randf_range(0.85, 0.92))
					if ev.get("by", "") == "ninja":   # and the termininja laughs over her (D-274)
						get_tree().create_timer(NINJA_GLOAT).timeout.connect(func(): _voice("ninja_laugh", NINJA_LAUGH_DB, 1.0))
					_land(RoomSim.HURT_STOP / 60.0 + HER_LAND)
				else:
					Audio.play_pool("hit_heavy", 0.0, randf_range(0.8, 0.88))   # a heavy recorded blow, pitched down (D-128)
				if ev.dead:
					Audio.play("noor_die", HER_GRUNT_HURT_DB)
				elif ev.get("entered_danger", false):
					Audio.play("noor_danger", HER_GRUNT_HURT_DB)
				else:
					Audio.play_pool("her_grunt", HER_GRUNT_HURT_DB, randf_range(0.97, 1.05))
				_shake = maxf(_shake, SHAKE_HURT)
			"game_over":   # the game starts over (D-109)
				get_tree().reload_current_scene()
				return
			"relay":   # rebuild the synced room, even if Noor died there
				_music_cue.stop()
				_combat_bridge = 0.0
				_fighting_music = false
				_pickup.close()
				_keypad.close()
				_message.close()
				_terminal.close()
				_cinematic.close()
				_lost.modulate.a = 0.0
				_actor.armor_shown = sim.armored
				_shake = 0.0
				_shown = ""
			"save":   # she synced with a relay node (D-288)
				SaveGame.write(sim.save_state())
			"perfect_dodge":   # she slips a blow by a hair (D-233): time slows and the perfect defense cue rings out
				_slow(SLOW_PERFECT[0], SLOW_PERFECT[1])
				Audio.play("noor_perfect_evade_block", -2.0)
			"swing":
				var air: Array = WHOOSH.get(ev.move, [-5.0, 1.0])
				Audio.play("whoosh", air[0], air[1] * randf_range(0.96, 1.04))
				if ev.move == "run_kick":
					Audio.play("noor_backflip", HER_GRUNT_EFFORT_DB)
				elif ev.move == "punch3":
					Audio.play("noor_hah", HER_GRUNT_EFFORT_DB, randf_range(0.97, 1.04))
				elif ev.move in ["kick3", "drop_kick"] or ev.get("counter", false):   # the effort of a finisher, or a counter (D-134, D-233)
					Audio.play_pool("noor_effort", HER_GRUNT_EFFORT_DB, randf_range(0.97, 1.04))
			"reload":   # the magazine drops out of the gun (D-168)
				_actor.show_sim(sim, _enemy_head(sim.aim_at) if sim.aiming else Vector3.INF)
				if int(ev.get("rounds", 0)) > 0:   # with rounds in it, it lies there as an item from when it lands (D-172)
					var lying = sim.items.filter(func(it): return it.index == ev.index)
					if not lying.is_empty():
						var iv := ItemView.new()
						_world.add_child(iv)
						iv.setup(lying[0])
						iv.scale = Vector3.ONE * 0.001   # (unseen until the falling one lands)
						_item_views.append(iv)
						_invalidate_laser()
						_casings.drop_magazine(_actor.mag_well(), atan2(sim.fx, sim.fz), Vector3(ev.pos[0], ev.pos[1], ev.pos[2]),
							func(): if is_instance_valid(iv): iv.scale = Vector3.ONE)
				else:
					_casings.drop_magazine(_actor.mag_well(), atan2(sim.fx, sim.fz))
			"reload_seat":   # the director's sound, as her hand reaches the gun again (D-166, D-168)
				Audio.play("reload", RELOAD_DB)
			"blast_land":
				Audio.play_pool("floor", FLOOR_DB, 0.86)
				_shake = maxf(_shake, SHAKE_HEAVY)
			"shotgun_pump":
				Audio.play("shotgun_pump", -3.0)
			"slug_loaded":
				Audio.play("shotgun_reload", RELOAD_DB)
			"gun_empty":
				Audio.play("dry_fire", DRY_DB)
			"reload_cancel":
				Audio.stop("reload")
			"heal_used":
				Audio.play("inject", INJECT_DB)
			"shot":   # the gun goes off (D-141): its report, a kick, and a casing out to her right
				for v in _curtains:
					v.curtain.shot(v, sim, ev)
				_rumble(0.65, 0.95 if ev.shotgun else 0.4, 0.14 if ev.shotgun else 0.065)
				if ev.shotgun:
					Audio.play("shotgun_shot", SHOT_DB)
				else:
					Audio.play_pool("shot", SHOT_DB, randf_range(0.97, 1.03))
				_shake = maxf(_shake, SHAKE_SHOT)
				_actor.show_sim(sim, _enemy_head(sim.aim_at) if sim.aiming else Vector3.INF)   # (the gun where it is this tick)
				_casings.eject(_actor.port(), Vector2(-ev.fz, ev.fx), ev.shotgun)
				if not _off("particles"):
					_muzzle.fire(_actor.muzzle(), _actor.aim_direction(ev.fx, ev.fz))   # exclude recoil from the flash
			"mesh_knock", "mesh_bump":
				_acoustics.impact(ev)
			"mesh_hit":
				_acoustics.impact(ev)
				if ev.move != "shot" and ev.move != "enemy":
					_shake = maxf(_shake, SHAKE_HEAVY if ev.heavy else SHAKE_LIGHT)
			"hit":
				if ev.move == "drop_kick" and _voiced_twirl != sim.action_n:
					Audio.play("noor_backflip", HER_GRUNT_EFFORT_DB)
					_voiced_twirl = sim.action_n
				var at := Vector3(ev.x - ev.dx * 0.15, ev.get("height", 1.15), ev.z - ev.dz * 0.15)   # on the body's near side
				if ev.get("low", false):   # a sweep on a body on the floor (D-138)
					at.y = 0.2
				if ev.has("impact"):   # a bullet: where it went in (D-303)
					at = Vector3(ev.impact[0], ev.impact[1], ev.impact[2])
					var head := _enemy_head(ev.get("head_target", -1))
					if head.is_finite():
						at = head - Vector3(ev.dx, 0.0, ev.dz) * 0.08
				var ninja: bool = ev.get("base", "") == "ninja"
				if ev.organic:   # the termininja bleeds black oil (D-274)
					var tint := Blood.enemy_tint(ev.get("base", ""))
					if ev.has("impact"):   # its spurt of thin streaks, out of the wound (D-303)
						_blood.bullet(at, Vector2(ev.dx, ev.dz), tint, ev.get("blast", false))
					_blood.hit(at, Vector2(ev.dx, ev.dz), ev.heavy or ev.ko, _floor_ok, tint)
					if ev.dead:   # down for good: a pool spreads under the body once it lands (D-040)
						_blood.pool(Vector3(ev.body_x, 0.0, ev.body_z), Vector2(-ev.fx, -ev.fz), tint)
				elif ev.get("look", "") != "hologram":   # a machine sparks; a training hologram shows no hit squares (D-261)
					_fx.hit(at, ev.heavy, Color(1.0, 0.85, 0.5))
				if ev.get("shot", false):   # a bullet (D-141): the gun's report is the sound
					pass
				elif ev.heavy or ev.ko or ev.dead:   # the end of a string, a knockdown, or the sweep that finishes it: a loud impact (D-132)
					_rumble(0.5, 0.65, 0.105)
					Audio.play_pool("hit_ender", 0.0, randf_range(0.94, 1.04))
					Audio.play_pool("hit_heavy", HEAVY_LAYER_DB, randf_range(0.62, 0.7))   # layered low (D-237)
					_shake = maxf(_shake, SHAKE_HEAVY)
					_push_picture(Vector2(ev.dx, ev.dz))
				else:
					_rumble(0.35, 0.18, 0.045)
					var snd: Array = HIT_SOUND.get(ev.move, [-3.0, 1.0])
					Audio.play_pool("hit_light", snd[0], snd[1] * randf_range(0.96, 1.04))
					_shake = maxf(_shake, SHAKE_KICK if str(ev.move).begins_with("kick") else SHAKE_LIGHT)
				if ninja and (ev.ko or ev.dead):   # it zaps as it goes down (D-274, D-275)
					Audio.play("ninja_zap", NINJA_DOWN_DB, randf_range(0.95, 1.05))
				elif ev.organic and FIGHTER_VOICES.has(ev.get("base", "")):
					var cues: Dictionary = FIGHTER_VOICES[ev.base]
					_voice(cues.get("defeat", cues.hit) if ev.dead else cues.hit, HER_GRUNT_HURT_DB, 1.0, false)
				elif ev.organic and ev.get("base", "") in ["tenant", "alter_ego"]:
					_voice("her_grunt", HER_GRUNT_HURT_DB, 0.75 * float(ev.get("voice", 1.0)))
				elif ev.organic and not ninja:   # it grunts at the blow (D-133)
					_voice("grunt", GRUNT_HIT_DB, 0.93, true, float(ev.get("voice", 1.0)))
				if ev.ko and not ev.get("blast", false):   # blasts signal the actual landing tick
					var land := ZOMBIE_LAND
					if ev.get("fell", "") == "kick_fall":
						land = ZOMBIE_KICK_LAND
					elif ev.get("base", "") == "ninja":   # its own fall lands later (D-272)
						land = ZOMBIE_LAND * float(Zombie.NINJA_FALL_TICKS) / Zombie.FALL_TICKS
					_land(ev.freeze / 60.0 + land)
				if ev.get("last", false):   # the fight's last blow (D-234)
					_slow(SLOW_LAST[0], SLOW_LAST[1])


## Dev (D-137): the room as it was when she last came in. The sim puts it
## back; here its windows close, its blood is wiped and its views are made again.
func _reload_room() -> void:
	_stop_room_sounds()
	if _training():
		_start_sim()
		if _greybox != null:
			_greybox.queue_free()
			_greybox = null
	else:
		sim.reload_room()
	_pickup.close()
	_programs.close()
	_keypad.close()
	_message.close()
	_terminal.close()
	_cinematic.close()
	_blood.clear_room(sim.room_id)
	_casings.clear()
	_lost.modulate.a = 0.0
	_swap_t = -1.0
	_actor.armor_shown = sim.armored
	_shake = 0.0
	_shown = ""   # _draw makes the room's views again
	# Back where a new game begins: its "the game starts" events again, the intro too (D-227).
	if not _training() and sim.room_id == RoomData.start_room() and str(sim.entry.get("spawn", "")) == "start":
		sim.start_game()
		_on_events()
		if sim.cinematic != "":
			_cinematic.snap()


## A body lands `after` seconds from now (D-132): the thud and a small jolt. No dust (D-136).
func _land(after: float) -> void:
	get_tree().create_timer(after, false).timeout.connect(func():
		Audio.play_pool("floor", FLOOR_DB, randf_range(0.92, 1.04))
		_shake = maxf(_shake, SHAKE_LAND))


func _draw() -> void:
	_update_torch()
	if not _incoming_paths.is_empty() or not _incoming_images.is_empty() or not _entry_cameras.is_empty():
		_warm_entry()
	if not _pending_parts.is_empty():
		for path in _pending_parts.keys():
			if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				var part := ResourceLoader.load_threaded_get(path)
				if part != null and _pending_parts[path] == sim.room_id:
					_room_res.append(part)
				_pending_parts.erase(path)
	var key := "%s:%d" % [sim.room_id, sim.cam]
	# Fade the outgoing angle before revealing a new shot with a dormant spawn.
	var hold_cut: bool = sim.fade_out_t > 0 and _shown.begins_with(sim.room_id + ":")
	if key != _shown and not hold_cut:
		_show_camera()
		_shown = key
	_aim_mirrors()
	for bolt in _bolts:
		bolt.update_lock(sim)
	if _vats:
		_vats.update_scene(sim)
	if not _planes.is_empty():
		# Where the bodies stand, for the reflection's blur and fade with height (D-102).
		var bodies: Array = [Vector4(sim.x, sim.z, 0.0, 1.0)]
		for e in sim.enemies.slice(0, 7):
			bodies.append(Vector4(e.x, e.z, 0.0, 1.0))
		while bodies.size() < 8:
			bodies.append(Vector4.ZERO)
		_backdrop.set_shader_parameter("reflect_bodies", bodies)
	_sync_enemy_views()
	for i in _enemy_views.size():
		_enemy_views[i].show_enemy(_enemies_shown[i])
	_actor.show_sim(sim, _enemy_head(sim.aim_at) if sim.aiming else Vector3.INF)
	var gun_out: bool = sim.gun_kind() != ""   # rounds in the gun | spare (D-141)
	_ammo.modulate.a = 1.0 if gun_out and not sim.menu else 0.0
	if gun_out:
		_ammo.show_weapon(sim.gun_kind(), sim.loaded(sim.equipped), sim.reserve(sim.equipped))
	var counts := {}
	for d in sim.quick:
		counts[d] = sim.count_of(sim.quick[d]) if sim.quick[d] != "" else 0
	_quick.show_quick(sim.quick, counts, sim.gear.get(sim.equipped, "") if sim.equipped != "" else "",
		sim.menu or sim.cinematic != "" or sim.dead_t > 0, get_process_delta_time())
	for e in _emitters:   # switched on or off by events (D-202)
		e[1].set_lit(sim.emitter_lit(e[0]) and not _off("particles"))
	var lying: Array = sim.items.map(func(it): return it.index)
	for v in _item_views:
		v.visible = lying.has(v.index)
	# What changes how things look (D-124): her body, a mesh whose new state looks different. The
	# picture goes quickly to black, the change is made unseen, and it comes back. A state
	# that only plays an animation is entered at once, in full view.
	var differs: bool = _actor.armor_shown != null and _actor.armor_shown != sim.armored
	for v in _mesh_views:   # dynamic ones as the sim has their bodies: pushed, kicked, turned, tumbled, rolled (D-268, D-341)
		var dm: Dictionary = sim.meshes[v.index]
		if v.curtain != null:
			v.curtain.update(v, sim, _cam.global_position, get_process_delta_time())
		if dm.get("dynamic", false):
			v.transform = sim.mesh_transform(dm)
			if dm.body.rag != null:
				v.pose_ragdoll(dm.body.rag)
			var up: bool = sim.mesh_upright(dm)
			v.show_shade(up)   # on its side: its own shadow instead of the soft patch
			v.cast_shadows(not up)
			v.ground_light(ContactShadow.strength)
	for v in _mesh_views:
		var st: String = sim.mesh_state(sim.meshes[v.index])
		if st != v.shown_state():
			if v.look_of(st) != v.look():
				differs = true
			else:
				v.show_state(st)
	# A cinematic (D-125) hides the room better than black does: under it the change is
	# made as soon as it covers the screen, and there is no fade.
	var blackout := 1.0 - float(sim.fade_out_t - 1) / RoomSim.FADE_OUT_TICKS if sim.fade_out_t > 0 else 0.0
	_cinematic.show_at(-1 if sim.cine_line else sim.cine_t, sim.cinematic_ticks() if sim.cinematic != "" else 1, get_process_delta_time(), blackout)
	# Stop drawing the 3D room and mirrors only while fully obscured.
	var covered: bool = _cinematic.covers()
	# Only suspend the hidden room between the two door fades. Render the
	# incoming room on its first black frame before the fade-in starts.
	var behind_door: bool = sim.door_t > RoomSim.DOOR_TICKS - RoomSim.DOOR_ENTER and sim.door_len - sim.door_t >= 18
	var mode := SubViewport.UPDATE_DISABLED if covered or behind_door else SubViewport.UPDATE_ALWAYS
	if _vp.render_target_update_mode != mode:
		_vp.render_target_update_mode = mode
		_update_mirror_modes()
	if sim.cinematic != "":
		if differs and covered:
			_apply_looks()
	elif _swap_t < 0.0 and differs:
		_swap_t = 0.0
	if _swap_t >= 0.0:
		var before := _swap_t
		_swap_t += get_process_delta_time()
		if before < SWAP_OUT + SWAP_HOLD / 2.0 and _swap_t >= SWAP_OUT + SWAP_HOLD / 2.0:
			_apply_looks()
		if _swap_t >= SWAP_OUT + SWAP_HOLD + SWAP_IN:
			_swap_t = -1.0
	# A window that waits for the player holds the whole room still (D-176): bodies, effects and glints stop mid-motion.
	_world.process_mode = Node.PROCESS_MODE_DISABLED if sim.waiting() else Node.PROCESS_MODE_INHERIT
	_pickup.show_choice(sim.pick_yes, get_process_delta_time(), _waited(sim.pick_t), sim.suit_index)
	if sim.programs:
		_programs.show_choice(sim.prog_at, _waited(sim.prog_t), sim.program_enemy(sim.prog_options()[sim.prog_at]))
	_keypad.show_state(sim.pin, sim.pad_at, get_process_delta_time())
	if sim.warp_t > 0:   # an event moves her to another room (D-152): to black and back
		_warp_a = 1.0 - absf(sim.warp_t - RoomSim.WARP_TICKS / 2.0) / (RoomSim.WARP_TICKS / 2.0)
	else:
		_warp_a = 0.0
	# Through a door (D-053): the room fades to black, the door sequence plays
	# over it, and the next room fades in. A door without paintings just fades.
	var a := 0.0
	var t := -1.0
	if sim.door_t > 0:
		t = sim.door_len - sim.door_t
		var out := clampf(t / 18.0, 0.0, 1.0)
		var back := clampf((sim.door_len - t) / float(RoomSim.DOOR_TICKS - RoomSim.DOOR_ENTER), 0.0, 1.0)
		a = minf(out, back)
	# Her life ran out (D-109): once she is down the room fades out under SIGNAL LOST.
	if sim.dead_t > 0:
		a = clampf((sim.dead_t - RoomSim.SIGNAL_LOST_TICK + 60) / 60.0, 0.0, 1.0)
		_lost.modulate.a = clampf((sim.dead_t - RoomSim.SIGNAL_LOST_TICK) / 20.0, 0.0, 1.0)
	_lost_continue.visible = sim.signal_lost_until > 0 and sim.cinematic == "" and not sim.menu
	_lost_continue.modulate.a = _lost.modulate.a
	_wave.modulate.a = 1.0 if sim.wave_t > 0 and sim.dead_t == 0 else 0.0   # (alpha, so nothing jumps)
	if sim.wave_t > 0:
		_wave.text = tr("PROGRAM_NEXT_WAVE").replace("%d", str(ceili(sim.wave_t / 60.0)))
	_fade.color.a = maxf(maxf(a, _swap_black()), _warp_a)
	var enter_at: int = sim.door_len - (RoomSim.DOOR_TICKS - RoomSim.DOOR_ENTER)
	_door_scene.show_door(t if t < enter_at else -1.0, enter_at)
	if _input_label != null:
		var held := []
		var m: int = PlayerInput.mask(0)
		for n in Buttons.NAMES:
			if m & Buttons.NAMES[n]:
				held.append(n)
		var pads := []
		for d in Input.get_connected_joypads():
			var down := []
			for b in 16:
				if Input.is_joy_button_pressed(d, b):
					down.append(b)
			pads.append("%s buttons %s" % [Input.get_joy_name(d), down])
		# Whose directions the stick follows (D-356): the camera on screen, or the one a cut left.
		var dirs := "-" if sim.hold_cam < 0 else str(sim.room.cameras[sim.hold_cam].id)
		_input_label.text = "held %s  running %s  %s\ncamera %s  directions %s%s\n%s" % [held, sim.running, "run" if sim.running else ("walk" if sim.moving else "idle"),
			sim.room.cameras[sim.cam].id, dirs, "  squared up" if sim.guard_index >= 0 else "", "\n".join(pads)]


## Puts each mirror camera in use (D-101, D-105) at the room camera's mirror
## image in its surface. A mirrored view is left-handed, which a camera can't
## be, so its right is turned round: its picture comes out flipped left to
## right, and the backdrop shader reads it flipped back.
func _aim_mirrors() -> void:
	var t := _cam.global_transform
	var b := t.basis
	for i in _planes.size():
		var p: Vector4 = _planes[i]
		var n := Vector3(p.x, p.y, p.z)
		var mc: Camera3D = _mirrors[i][1]
		mc.global_transform = Transform3D(
			Basis(-(b.x - 2.0 * n.dot(b.x) * n), b.y - 2.0 * n.dot(b.y) * n, b.z - 2.0 * n.dot(b.z) * n),
			t.origin - 2.0 * (n.dot(t.origin) - p.w) * n)
		mc.fov = _cam.fov
		mc.keep_aspect = _cam.keep_aspect
		mc.near = _cam.near
		mc.far = _cam.far


## The flat surfaces under a camera's reflection masks (D-105), found from its
## depth image the first time the camera is shown.
func _find_planes(c: Dictionary, layers: Array, id: String) -> Array:
	var masks_only := layers.filter(func(l): return l.mask != "")
	var floor_plane := masks_only.size() < layers.size()
	var key := "%s:%s:%s" % [id, c.id, str(layers.map(func(l): return l.mask))]
	if not _plane_cache.has(key):
		var planes := []
		if floor_plane:
			planes.append(Vector4(0, 1, 0, 0))
		if not masks_only.is_empty():
			var depth: Image = (load(RoomData.image(id, c.id, true)) as Texture2D).get_image()
			var masks: Array = masks_only.map(func(l): return (load(l.mask) as Texture2D).get_image())
			planes.append_array(ReflectPlanes.find(depth, masks, c, RoomData.load_room(id).get("depth_far", 64.0), MIRRORS - planes.size()))
		_plane_cache[key] = planes
	return _plane_cache[key]


func _update_mirror_modes() -> void:
	for i in _mirrors.size():
		var active := i < _planes.size() and _vp.render_target_update_mode == SubViewport.UPDATE_ALWAYS
		(_mirrors[i][0] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED


## The camera's reflective surfaces (D-101, D-104): their masks and values to
## the backdrop, and a mirror view on for each flat surface they lie on.
func _show_reflections() -> void:
	var c: Dictionary = sim.room.cameras[sim.cam]
	var layers: Array = RoomData.reflect_layers(sim.room_id, c.id) if RoomData.painted(sim.room_id, c.id) else []
	if _off("mirrors"):
		layers = []
	_planes = _find_planes(c, layers, sim.room_id) if not layers.is_empty() else []
	if _planes.is_empty():
		layers = []
	_backdrop.set_shader_parameter("reflect_count", layers.size())
	_backdrop.set_shader_parameter("mirror_count", _planes.size())
	_update_mirror_modes()
	if layers.is_empty():
		return
	var a: Array = []
	var b: Array = []
	for i in RoomData.REFLECT_MAX:
		a.append(layers[i].a if i < layers.size() else Vector4.ZERO)
		b.append(layers[i].b if i < layers.size() else Vector4.ZERO)
		if i < layers.size() and layers[i].mask != "":
			_backdrop.set_shader_parameter("reflect_mask%d" % i, load(layers[i].mask))
	_backdrop.set_shader_parameter("depth_floor", layers.find_custom(func(l): return l.mask == ""))
	_backdrop.set_shader_parameter("reflect_a", a)
	_backdrop.set_shader_parameter("reflect_b", b)
	var planes: Array = []
	for i in MIRRORS:
		planes.append(_planes[i] if i < _planes.size() else Vector4.ZERO)
		if i < _planes.size():
			_backdrop.set_shader_parameter("mirror_tex%d" % i, (_mirrors[i][0] as SubViewport).get_texture())
			(_mirrors[i][2] as ShaderMaterial).set_shader_parameter("plane", _planes[i])
	_backdrop.set_shader_parameter("mirror_planes", planes)
	_aim_mirrors()


## Cuts to the sim's camera: its position, lens, background and depth.
func _load_acoustics() -> void:
	var file := RoomData.DIR % sim.room_id + "spec.json"
	_acoustics.enter(RoomData.spec(sim.room_id) if FileAccess.file_exists(file) else {})


func _apply_sky_fill() -> void:
	_room_env.ambient_light_energy = (0.1 if _dark_room else 0.7) * _sky_fill


func _show_brightness() -> void:
	var settings: Dictionary = sim.room
	if OS.is_debug_build() and FileAccess.file_exists(RoomData.DIR % sim.room_id + "spec.json"):
		settings = RoomData.spec(sim.room_id)
	# An explicit sky fill replaces the camera rig, including at 0%.
	var studio := not settings.has("sky_fill")
	for light in _studio_lights:
		light.visible = studio
	_sky_fill = clampf(float(settings.get("sky_fill", 100)) / 100.0, 0.0, 1.0)
	_room_env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY if studio else Environment.REFLECTION_SOURCE_DISABLED
	_apply_sky_fill()
	var gain := clampf(float(settings.get("display_brightness", 100)) / 100.0, 0.0, 1.0)
	_room_dim.color = Color(0, 0, 0, 1.0 - gain)
	_room_dim.visible = gain < 1.0


func _show_camera() -> void:
	var room: Dictionary = sim.room
	var c: Dictionary = room.cameras[sim.cam]
	_cam.fov = c.fov
	_cam.position = Vector3(c.pos[0], c.pos[1], c.pos[2])
	_cam.look_at(Vector3(c.look[0], c.look[1], c.look[2]))
	# A painted camera shows its picture with the depth image. Before it is
	# painted, its exported lit greybox render does (D-307); with neither, the
	# room is drawn live (D-065).
	var painted := RoomData.pictured(sim.room_id, c.id)
	_backdrop_quad.visible = painted
	if not _shown.begins_with(sim.room_id + ":"):
		var panorama := RoomData.env(sim.room_id)
		Body.set_env(panorama)
		ItemView.set_env(panorama)
		if _greybox != null:
			_greybox.queue_free()
			_greybox = null
	if not painted and _greybox == null:
		_greybox = Greybox.build(room, RoomData.spec(sim.room_id))
		_world.add_child(_greybox)
	if _greybox != null:
		_greybox.visible = not painted
	if not painted:
		Greybox.aim(_greybox, room, _cam.position)   # gradient shading from this camera (D-081)
	if painted:
		_backdrop.set_shader_parameter("backdrop", load(RoomData.image(sim.room_id, c.id, false, sim.backdrops.get(sim.room_id, ""))))
		_backdrop.set_shader_parameter("depth_map", load(RoomData.image(sim.room_id, c.id, true)))
		_backdrop.set_shader_parameter("floor_only_depth", room.get("floor_only_depth", false))
		_backdrop.set_shader_parameter("depth_far", room.get("depth_far", 64.0))
	var glass := RoomData.glass(sim.room_id, c.id) if painted else []
	var glass_paint := RoomData.glass_paint(sim.room_id, c.id) if painted else ""   # the director's own mask (D-100)
	var gm: ShaderMaterial = _glass.material_override
	_backdrop.set_shader_parameter("has_glass", not glass.is_empty())
	_backdrop.set_shader_parameter("has_glass_paint", glass_paint != "")
	gm.set_shader_parameter("has_glass", not glass.is_empty())
	gm.set_shader_parameter("has_glass_paint", glass_paint != "")
	_glass.visible = (not glass.is_empty() or glass_paint != "") and not _off("glass")
	if glass_paint != "":
		_backdrop.set_shader_parameter("glass_paint", load(glass_paint))
		gm.set_shader_parameter("glass_paint", load(glass_paint))
	if not glass.is_empty():
		_backdrop.set_shader_parameter("glass_mask", load(glass[0]))
		_backdrop.set_shader_parameter("behind_map", load(glass[1]))
		gm.set_shader_parameter("glass_mask", load(glass[0]))
		gm.set_shader_parameter("behind_map", load(glass[1]))
	if _glass.visible:
		gm.set_shader_parameter("backdrop", load(RoomData.image(sim.room_id, c.id, false, sim.backdrops.get(sim.room_id, ""))))
		gm.set_shader_parameter("depth_map", load(RoomData.image(sim.room_id, c.id, true)))
		gm.set_shader_parameter("depth_far", room.get("depth_far", 64.0))
	RoomData.spec_changed(sim.room_id)   # note the spec's time, for _process
	_show_brightness()
	_show_reflections()
	if not _shown.begins_with(sim.room_id + ":"):
		_load_acoustics()
		for old in _bolts:
			old.queue_free()
		_bolts.clear()
		for door in room.get("doors", []):
			if DoorBolt.fits(door):
				var bolt := DoorBolt.new()
				_world.add_child(bolt)
				bolt.setup(sim, door)
				_bolts.append(bolt)
		if _vats:
			_vats.queue_free()
			_vats = null
		if room.has("containment") or room.get("props", []).any(func(p): return p.get("vessel", false)):
			_vats = preload("res://game/view/tank_hall.gd").new()
			_world.add_child(_vats)
			_vats.setup(sim)
		_blood.show_room(sim.room_id)
		_casings.clear()
		_room_res = RoomData.room_images(sim.room_id).map(func(p): return load(p))
		_finish_entry()
		_warm_dormant_bodies()
		_make_enemy_views()
		for v in _item_views + _mesh_views + _corpse_views:
			v.queue_free()
		_item_views.clear()
		_mesh_views.clear()
		_curtains.clear()
		_corpse_views.clear()
		for body in sim.corpses.get(sim.room_id, []):   # her old bodies (D-288)
			var cv := CorpseView.new()
			_world.add_child(cv)
			cv.setup(body)
			_corpse_views.append(cv)
		for it in sim.items:
			var iv := ItemView.new()
			_world.add_child(iv)
			iv.setup(it)
			_item_views.append(iv)
		for m in sim.meshes:
			var mv := ItemView.new()
			_world.add_child(mv)
			mv.setup(m)
			preload("res://game/view/notice_display.gd").apply(mv, sim.placed_notice(m))
			_mesh_views.append(mv)
			if mv.curtain != null:
				_curtains.append(mv)
		for e in _emitters:
			e[1].queue_free()
		_emitters.clear()
		for es in room.get("emitters", []) + _dev_emitters():
			var ev := EmitterView.new()
			ev.lit = sim.emitter_lit(es)
			_world.add_child(ev)
			ev.setup(es)
			_emitters.append([es, ev])
		_apply_looks(false)   # coming into a room nothing fades or plays: it is as she left it
		_make_room_lights(room)
		_build_catcher(room)
		for v in _mesh_views:
			v.ground_light(ContactShadow.strength)
		# Dormant spawns can instantiate long after the reveal.
		_room_res.append_array(_entry_resources.filter(func(res): return res is PackedScene))
		_entry_resources.clear()
	elif sim.room_id in ["lz_generator", "lz_stairwell"] and _shown.ends_with(":refresh"):
		_make_room_lights(room)
	for bolt in _bolts:
		bolt.visible = bolt.basis.z.dot(_cam.position - bolt.position) > 0


## Stream dormant outfits during the approach so the first combat frame
## doesn't have to read six meshes and their textures at once.
func _warm_dormant_bodies() -> void:
	var specs: Array = sim.room.get("enemies", [])
	for i in specs.size():
		var spec: Dictionary = specs[i]
		if not spec.get("off", false) or sim.killed.get(sim.room_id, []).has(i):
			continue
		if Library.enemy(spec.get("kind", "")).get("base", "") != "alter_ego":
			continue
		var folder: String = spec.get("body", ZombieView.ALTER_BODY)
		if not Body.has_outfit(folder):
			continue
		for p in Body.PARTS:
			var path := Body.PATH % [folder, p]
			if _pending_parts.has(path) or ResourceLoader.load_threaded_request(path) == OK:
				_pending_parts[path] = sim.room_id


func _enemy_view(index: int) -> ZombieView:
	if index >= 0:
		for i in _enemies_shown.size():
			if _enemies_shown[i].index == index:
				return _enemy_views[i]
	return null


func _enemy_head(index: int) -> Vector3:
	var view := _enemy_view(index)
	return view.aim_head() if view != null else Vector3.INF


func _sync_enemy_views() -> void:
	if _enemies_shown != sim.enemies + sim.fallen:   # a solo VR rematch can replace one enemy with another
		_make_enemy_views()


## A view for each enemy in the room now (D-037), by its type's base (D-152).
func _make_enemy_views() -> void:
	_invalidate_laser()
	for v in _enemy_views:
		v.queue_free()
	_enemy_views.clear()
	for e in sim.enemies + sim.fallen:
		var v := ZombieView.new()
		v.look = e.look   # a training hologram (D-257)
		v.base = e.base   # its body (D-272)
		v.model = e.body   # her body's own colours (D-333)
		v.shadow = e.shadow
		_world.add_child(v)
		_enemy_views.append(v)
		v.stepped.connect(func():   # its steps, by how far it is from the camera, as hers are (D-117, D-153); the termininja's ring metal (D-274)
			var db := step_db(_cam.global_position.distance_to(v.global_position), false)
			var at := Vector2(v.global_position.x, v.global_position.z)
			if v.base == "ninja":
				_acoustics.step(at, db + NINJA_STEP_DB, randf_range(0.98, 1.02), true)
			else:
				_acoustics.step(at, db + ENEMY_STEP_DB, randf_range(ENEMY_STEP_PITCH[0], ENEMY_STEP_PITCH[1])))
	_enemies_shown = sim.enemies + sim.fallen


## Dev: --gr-off=shadows,mirrors,catcher,glass,particles switches parts of the picture
## off, to find which one misbehaves on some renderer (D-150).
## Dev: --gr-fx=fire@x,y,z[@nx,ny,nz];smoke@... places particle emitters for a
## test run (D-202), facing up unless a normal is given.
func _dev_emitters() -> Array:
	var out: Array = []
	for one in str(Config.value("gr-fx", "")).split(";", false):
		var parts := one.split("@")
		if parts.size() < 2:
			continue
		var p := parts[1].split(",")
		var n := parts[2].split(",") if parts.size() > 2 else PackedStringArray(["0", "1", "0"])
		if p.size() == 3 and n.size() == 3:
			out.append({"preset": parts[0], "pos": [float(p[0]), float(p[1]), float(p[2])], "normal": [float(n[0]), float(n[1]), float(n[2])]})
	return out


func _off(what: String) -> bool:
	return what in str(Config.value("gr-off", "")).split(",")


## The room's lights, for the characters only (D-034): the scenery has its
## light painted in. Each is a point light at its place (D-314), lighting every
## body in its colour and casting its shadow onto the shadow catcher.
func _make_room_lights(room: Dictionary) -> void:
	for l in _lights.get_children():
		l.queue_free()
	_room_lights.clear()
	var lean_lights: Array = []
	var online: bool = sim.room_id in ["lz_generator", "lz_stairwell"] and sim.backdrops.get(sim.room_id, "") == "powered"
	for i in room.lights.size():
		var li: Dictionary = room.lights[i]
		if online:
			# Same fixtures and falloff as the restored-power bake in room_art/compiler.py.
			li = li.duplicate()
			li.color = [0.72, 0.94, 1.0]
			li.energy = float(li.get("energy", 1.0)) * 1.55
		var at := Vector3(li.pos[0], li.pos[1], li.pos[2])
		var col := Color(li.color[0], li.color[1], li.color[2])
		var rng := float(li.get("range", 8.0))
		# A point light where the room light is (D-314): every body is lit, and casts its
		# shadow, from there, wherever you stand. It once was a directional light aimed at
		# you (D-034), so the shadows of enemies standing still swung as you walked.
		var o := OmniLight3D.new()
		o.position = at
		o.light_color = col
		# Godot's falloff with OMNI_DECAY fits the old (1 - d/range)^1.5 within a few per cent.
		o.light_energy = float(li.get("energy", 1.0)) * ROOM_LIGHT * (0.5 + 0.053 * rng)
		o.omni_range = rng
		o.omni_attenuation = OMNI_DECAY
		# Further fixtures provide local fill, without another shadow cube or catcher.
		if i >= MAX_ROOM_LIGHTS:
			o.light_energy *= 0.55
			lean_lights.append([at, float(li.get("energy", 1.0)) * 0.55, rng])
			o.light_cull_mask = FIGHTER_LAYER | ItemView.FIXED_LAYER
			o.layers = 1 | LIGHT_LAYER
			_lights.add_child(o)
			continue
		o.light_cull_mask = CATCHER_LAYER | FIGHTER_LAYER
		o.layers = 1 | LIGHT_LAYER
		o.shadow_enabled = not _off("shadows")
		o.shadow_caster_mask = FIGHTER_LAYER | ItemView.FIXED_LAYER   # fixed things cast none, but one fallen over does (D-271)
		o.omni_shadow_mode = OmniLight3D.SHADOW_CUBE
		o.shadow_blur = 1.0
		o.shadow_bias = 0.03
		o.shadow_normal_bias = 0.8   # the shadow starts at the soles (D-180)
		_lights.add_child(o)
		# Its double without a shadow and with the opposite energy, on the shadow catcher only:
		# there it takes back the light's falloff, so only the shadow itself darkens the room.
		var base := o.duplicate() as OmniLight3D
		base.light_energy = -o.light_energy
		base.light_cull_mask = CATCHER_LAYER
		base.shadow_enabled = false
		_lights.add_child(base)
		_room_lights.append([o, li])
		lean_lights.append([at, float(li.get("energy", 1.0)), rng])
		# The same light for things that stand still (D-123), lighting that layer only.
		var f := OmniLight3D.new()
		f.position = at
		f.light_color = col
		f.light_energy = o.light_energy * FIXED_LIGHT / ROOM_LIGHT
		f.omni_attenuation = o.omni_attenuation
		f.omni_range = rng
		f.light_cull_mask = ItemView.FIXED_LAYER
		f.layers = 1 | LIGHT_LAYER
		_lights.add_child(f)
	ContactShadow.lights = lean_lights


## The room as boxes for the shadows (D-033): floor, a face up each wall,
## every prop. They draw nothing themselves; see shadow_catcher.gdshader.
func _build_catcher(room: Dictionary) -> void:
	for n in _catcher.get_children():
		n.queue_free()
	var mat := ShaderMaterial.new()
	mat.shader = CATCHER
	mat.set_shader_parameter("wall_gain", float(room.get("wall_shadow_gain", 1.0)))
	mat.set_shader_parameter("strength", float(room.get("shadow", 1.0)))   # the room's shadow strength (D-263)
	ContactShadow.strength = float(room.get("shadow", 1.0))
	var floor_pts := PackedVector2Array()
	for p in room.floor:
		floor_pts.append(Vector2(p[0], p[1]))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var tris := Geometry2D.triangulate_polygon(floor_pts)
	for surface in room.get("surfaces", []):
		if surface.id == "floor":
			tris.clear()
		Greybox.append_surface(st, surface.vertices)
	var ccw := _area(floor_pts) > 0.0
	for i in range(0, tris.size(), 3):
		var idx := [tris[i], tris[i + 1], tris[i + 2]]
		if ccw:   # wind so the face looks up
			idx.reverse()
		for k in idx:
			st.add_vertex(Vector3(floor_pts[k].x, 0.0, floor_pts[k].y))
	# Walls: a face along each edge, facing into the room.
	var h: float = room.get("wall_h", 3.2)
	var walls: Array = room.get("walls", [])
	for i in floor_pts.size():
		h = float(walls[i].get("height", room.wall_h)) if i < walls.size() else float(room.get("wall_h", 3.2))
		if h <= 0.0:
			continue
		var a := floor_pts[i]
		var b := floor_pts[(i + 1) % floor_pts.size()]
		var e := (b - a).normalized()
		var n2 := Vector2(-e.y, e.x) if ccw else Vector2(e.y, -e.x)   # inward
		st.set_normal(Vector3(n2.x, 0.0, n2.y))
		var q := [Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, h, b.y), Vector3(a.x, h, a.y)]
		var order := [0, 1, 2, 0, 2, 3]
		if Vector3(e.x, 0, e.y).cross(Vector3.UP).dot(Vector3(n2.x, 0, n2.y)) > 0.0:
			order = [0, 2, 1, 0, 3, 2]
		for k in order:
			st.add_vertex(q[k])
	_catcher_mesh(st.commit(), mat, Vector3.ZERO)
	for pr in room.get("props", []):
		for sd in Greybox.solids(pr):   # itself, or its joined parts (D-188)
			var mi := _catcher_mesh(Greybox.prim(sd.shape, sd.size), mat, sd.pos + Vector3(0.0, sd.size.y / 2.0, 0.0))
			mi.rotation.y = deg_to_rad(sd.rot)
		if pr.has("model"):   # drawn live over the backdrop (D-058), lit like the characters
			var m: Node3D = load("res://" + pr.model).instantiate()
			m.position = Vector3(pr.pos[0], pr.pos[1], pr.pos[2])
			m.rotation.y = deg_to_rad(float(pr.get("rot", 0.0)))
			for n in m.find_children("*", "MeshInstance3D", true, false):
				(n as MeshInstance3D).layers = 1 | FIGHTER_LAYER
			_catcher.add_child(m)


func _catcher_mesh(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.layers = CATCHER_LAYER
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_catcher.add_child(mi)
	return mi


static func _area(pts: PackedVector2Array) -> float:
	var s := 0.0
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		s += a.x * b.y - b.x * a.y
	return s / 2.0


## An enemy's voice: the pool's take (or the one sound) at `base` speed and
## pitch, each then varied by up to VOICE_VARY apart (D-294).
func _voice(sfx: String, db: float, base: float, pool: bool = true, pitch_scale := 1.0) -> void:
	var speed := base * randf_range(1.0 - VOICE_VARY, 1.0 + VOICE_VARY)
	var pitch := base * pitch_scale * randf_range(1.0 - VOICE_VARY, 1.0 + VOICE_VARY)
	if pool:
		Audio.play_pool_voice(sfx, db, speed, pitch)
	else:
		Audio.play_voice(sfx, db, speed, pitch)
