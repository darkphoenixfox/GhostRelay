## Settings autoload (D-154): what the player sets in the settings menu, kept
## in user://settings.cfg. Volumes are steps 0 to STEPS (STEPS = the mix as
## made); `tank` picks the tank controls over the modern ones.
## Dev, screenshot and test runs neither read nor write the file (D-009), so
## the director's own settings never change a check; --gr-tank picks the tank
## controls for such a run.
extends Node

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

var sfx := STEPS
var music := STEPS
var tank := false
var shine := 6               # how much her clothes reflect the room, 0 to STEPS (D-160, D-162)
var pick_wait := true        # the pickup window's second before it takes an answer (D-173, D-278)
var _saves := false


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
	if Config.flag("gr-tank"):
		tank = true
	apply()


## Puts the volumes on the sound buses, and the pickup wait on the rooms (D-278).
func apply() -> void:
	RoomSim.pick_wait = RoomSim.PICK_WAIT if pick_wait else 0
	Audio.set_volume(Audio.SFX_BUS, float(sfx) / STEPS)
	Audio.set_volume(Audio.MUSIC_BUS, float(music) / STEPS)
	Body.set_shine(float(shine) / STEPS)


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
	cfg.save(PATH)
