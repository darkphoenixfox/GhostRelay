## Settings autoload (D-154): what the player sets in the settings menu, kept
## in user://settings.cfg. Volumes are steps 0 to STEPS (STEPS = the mix as
## made).
## Dev, screenshot and test runs neither read nor write the file (D-009), so
## the director's own settings never change a check. `aa` is the antialiasing (D-342); --gr-aa=<mode>
## picks one for such a run. `pad` is the pad's buttons (D-351), kept by
## PlayerInput; such runs keep the defaults.
extends Node

signal graphics_changed      # resolution or antialiasing changed

const Body = preload("res://game/view/body.gd")
const RoomSim = preload("res://game/rooms/room_sim.gd")
const PATH := "user://settings.cfg"
const SECTION := "settings"
const STEPS := 10
const DEV_FLAGS := ["press", "screenshot"]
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

const HEIGHTS := [720, 900, 1080, 1440, 2160]
const DEFAULT_HEIGHT := 1080
var render_height := DEFAULT_HEIGHT
var _height_applied := DEFAULT_HEIGHT


static func valid_height(value: String) -> int:
	var h := value.to_int()
	return h if value.is_valid_int() and h in HEIGHTS else DEFAULT_HEIGHT


func render_size(mirror := false) -> Vector2i:
	# Three additional reflection buffers at 4K would quadruple their VRAM cost.
	var h := mini(render_height, DEFAULT_HEIGHT) if mirror else render_height
	return Vector2i(h * 16 / 9, h)


var output_device := "Default"
var fullscreen := false
var _previous_mode := Window.MODE_WINDOWED
var sfx := STEPS
var music := STEPS
var shine := 6               # how much her clothes reflect the room, 0 to STEPS (D-160, D-162)
var pick_wait := true        # the pickup window's second before it takes an answer (D-173, D-278)
# Native UHD already has four times the samples of 1080p. Keep its menu
# preference separate so switching resolution doesn't also allocate 4x MSAA.
var _aa_standard := AA_DEFAULT
var _aa_uhd := aa_index("smaa")
var aa: int:
	get:
		return _aa_uhd if render_height == 2160 else _aa_standard
	set(value):
		if render_height == 2160:
			_aa_uhd = value
		else:
			_aa_standard = value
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
			if bool(cfg.get_value(SECTION, "fullscreen", false)):
				toggle_fullscreen()
			output_device = str(cfg.get_value(SECTION, "output_device", "Default"))
			sfx = clampi(int(cfg.get_value(SECTION, "sfx", STEPS)), 0, STEPS)
			music = clampi(int(cfg.get_value(SECTION, "music", STEPS)), 0, STEPS)
			shine = clampi(int(cfg.get_value(SECTION, "shine", 6)), 0, STEPS)
			pick_wait = bool(cfg.get_value(SECTION, "pick_wait", true))
			render_height = valid_height(str(cfg.get_value(SECTION, "render_height", DEFAULT_HEIGHT)))
			_aa_standard = aa_index(str(cfg.get_value(SECTION, "aa", "")))
			var fallback := str(AA_MODES[_aa_standard][0]) if AA_MODES[_aa_standard][1] == Viewport.MSAA_DISABLED else "smaa"
			_aa_uhd = aa_index(str(cfg.get_value(SECTION, "aa_uhd", fallback)))
			PlayerInput.set_keyboard(cfg.get_value(SECTION, "keyboard", {}))
			PlayerInput.set_pad(cfg.get_value(SECTION, "pad", {}) as Dictionary)
	if Config.value("gr-height") != "":
		render_height = valid_height(Config.value("gr-height"))
	if Config.value("gr-aa") != "":
		aa = aa_index(Config.value("gr-aa"))
	_height_applied = render_height
	_aa_applied = aa
	apply_output()
	apply()


func toggle_fullscreen() -> void:
	fullscreen = not fullscreen
	if DisplayServer.get_name() != "headless":
		var window := get_window()
		if fullscreen:
			_previous_mode = Window.MODE_MAXIMIZED if window.mode == Window.MODE_MAXIMIZED else Window.MODE_WINDOWED
		window.mode = Window.MODE_FULLSCREEN if fullscreen else _previous_mode


func apply_output() -> void:
	var target := output_device if output_device in AudioServer.get_output_device_list() else "Default"
	if AudioServer.output_device != target:
		AudioServer.output_device = target


func step_output(step: int) -> void:
	var devices := AudioServer.get_output_device_list()
	if devices.is_empty():
		return
	var current := maxi(0, devices.find(output_device))
	output_device = devices[posmod(current + step, devices.size())]
	apply_output()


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
	if aa != _aa_applied or render_height != _height_applied:
		_height_applied = render_height
		_aa_applied = aa
		graphics_changed.emit()


func save() -> void:
	apply()
	if not _saves:
		return
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION, "output_device", output_device)
	cfg.set_value(SECTION, "fullscreen", fullscreen)
	cfg.set_value(SECTION, "sfx", sfx)
	cfg.set_value(SECTION, "music", music)
	cfg.set_value(SECTION, "shine", shine)
	cfg.set_value(SECTION, "pick_wait", pick_wait)
	cfg.set_value(SECTION, "render_height", render_height)
	cfg.set_value(SECTION, "aa", AA_MODES[_aa_standard][0])
	cfg.set_value(SECTION, "aa_uhd", AA_MODES[_aa_uhd][0])
	cfg.set_value(SECTION, "keyboard", PlayerInput.saved_keyboard())
	cfg.set_value(SECTION, "pad", PlayerInput.pad)
	cfg.save(PATH)
