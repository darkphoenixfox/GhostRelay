## Settings autoload (D-154): what the player sets in the settings menu, kept
## in user://settings.cfg. Volumes are steps 0 to STEPS (STEPS = the mix as
## made); `tank` picks the tank controls over the modern ones.
## Dev, screenshot and test runs neither read nor write the file (D-009), so
## the director's own settings never change a check; --gr-tank picks the tank
## controls for such a run. `aa` is the antialiasing (D-342); --gr-aa=<mode>
## picks one for such a run. `pad` is the pad's buttons (D-351), kept by
## PlayerInput; such runs keep the defaults.
extends Node

signal graphics_changed      # the antialiasing changed: views built earlier take it again

const Body = preload("res://game/view/body.gd")
const RoomSim = preload("res://game/rooms/room_sim.gd")
const PATH := "user://settings.cfg"
const SECTION := "settings"
const STEPS := 10
const DEV_FLAGS := ["press", "screenshot"]
## Tank controls are not offered for now (director, D-279): fighting with them
## doesn't work yet. Off, the title doesn't ask, the settings menu's row is
## dimmed, and a saved choice of tank is ignored; --gr-tank still picks them.
const TANK_OFFERED := false
## The antialiasing modes (D-342), in the menu's order: the name saved in the
## file and given to --gr-aa, the MSAA on the 3D edges, the screen-space pass
## over the whole picture (paintings included, which it softens a little).
const AA_MODES := [
	["off", Viewport.MSAA_DISABLED, Viewport.SCREEN_SPACE_AA_DISABLED],
	["fxaa", Viewport.MSAA_DISABLED, Viewport.SCREEN_SPACE_AA_FXAA],
	["smaa", Viewport.MSAA_DISABLED, Viewport.SCREEN_SPACE_AA_SMAA],
	["msaa2", Viewport.MSAA_2X, Viewport.SCREEN_SPACE_AA_DISABLED],
	["msaa4", Viewport.MSAA_4X, Viewport.SCREEN_SPACE_AA_DISABLED],
	["msaa8", Viewport.MSAA_8X, Viewport.SCREEN_SPACE_AA_DISABLED],
	["msaa4_smaa", Viewport.MSAA_4X, Viewport.SCREEN_SPACE_AA_SMAA],
]
const AA_DEFAULT := 4        # MSAA 4x, the look as made (D-014)

var sfx := STEPS
var music := STEPS
var tank := false
var shine := 6               # how much her clothes reflect the room, 0 to STEPS (D-160, D-162)
var pick_wait := true        # the pickup window's second before it takes an answer (D-173, D-278)
var aa := AA_DEFAULT         # an index into AA_MODES
var _saves := false
var _aa_applied := AA_DEFAULT


func _ready() -> void:
	_saves = DisplayServer.get_name() != "headless"
	for f in DEV_FLAGS:
		if Config.flag(f):
			_saves = false
	if _saves:
		var cfg := ConfigFile.new()
		if cfg.load(PATH) == OK:
			sfx = clampi(int(cfg.get_value(SECTION, "sfx", STEPS)), 0, STEPS)
			music = clampi(int(cfg.get_value(SECTION, "music", STEPS)), 0, STEPS)
			tank = TANK_OFFERED and bool(cfg.get_value(SECTION, "tank", false))
			shine = clampi(int(cfg.get_value(SECTION, "shine", 6)), 0, STEPS)
			pick_wait = bool(cfg.get_value(SECTION, "pick_wait", true))
			aa = aa_index(str(cfg.get_value(SECTION, "aa", "")))
			PlayerInput.set_pad(cfg.get_value(SECTION, "pad", {}) as Dictionary)
	if Config.flag("gr-tank"):
		tank = true
	if Config.value("gr-aa") != "":
		aa = aa_index(Config.value("gr-aa"))
	_aa_applied = aa
	apply()


## The mode with that name, or the default.
static func aa_index(name: String) -> int:
	for i in AA_MODES.size():
		if AA_MODES[i][0] == name:
			return i
	return AA_DEFAULT


## Gives a view the antialiasing: its MSAA at most `msaa_cap`, and the
## screen-space pass only if `screen` (not on views drawn over others with a
## clear background, whose edges it would smear).
func apply_aa(vp: Viewport, msaa_cap := Viewport.MSAA_8X, screen := true) -> void:
	var m: Array = AA_MODES[aa]
	vp.msaa_3d = mini(int(m[1]), msaa_cap) as Viewport.MSAA
	vp.screen_space_aa = (m[2] if screen else Viewport.SCREEN_SPACE_AA_DISABLED) as Viewport.ScreenSpaceAA


## Puts the volumes on the sound buses, and the pickup wait on the rooms (D-278).
func apply() -> void:
	RoomSim.pick_wait = RoomSim.PICK_WAIT if pick_wait else 0
	Audio.set_volume(Audio.SFX_BUS, float(sfx) / STEPS)
	Audio.set_volume(Audio.MUSIC_BUS, float(music) / STEPS)
	Body.set_shine(float(shine) / STEPS)
	if aa != _aa_applied:
		_aa_applied = aa
		graphics_changed.emit()


func save() -> void:
	apply()
	if not _saves:
		return
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION, "sfx", sfx)
	cfg.set_value(SECTION, "music", music)
	cfg.set_value(SECTION, "tank", tank)
	cfg.set_value(SECTION, "shine", shine)
	cfg.set_value(SECTION, "pick_wait", pick_wait)
	cfg.set_value(SECTION, "aa", AA_MODES[aa][0])
	cfg.set_value(SECTION, "pad", PlayerInput.pad)
	cfg.save(PATH)
