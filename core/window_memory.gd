## WindowMemory autoload (D-098): the game window opens where it was left, at
## the same size, maximised or not. Saved to user://window.cfg a moment after
## the window is moved or resized, and when the game closes.
## Dev, screenshot and test runs (any dev flag, or headless) neither read nor
## write it, so they never disturb the director's window (D-009).
extends Node

const PATH := "user://window.cfg"
const SECTION := "window"
const SAVE_AFTER := 0.75     # seconds of stillness after a move or resize
const DEV_FLAGS := ["press", "screenshot", "window-size", "dev-screen", "dev-offscreen"]

var _on := false
var _path := PATH   # --window-file=<path> points it elsewhere (for checking it)
var _wait := -1.0
var _last := ""


func _ready() -> void:
	_on = DisplayServer.get_name() != "headless"
	for f in DEV_FLAGS:
		if Config.flag(f):
			_on = false
	if not _on:
		set_process(false)
		return
	_path = Config.value("window-file", PATH)
	_restore()
	_last = _state()
	get_window().size_changed.connect(_changed)


## A window's moves don't signal: each frame compares, then saves once it settles.
func _process(dt: float) -> void:
	var s := _state()
	if s != _last:
		_last = s
		_changed()
	if _wait >= 0.0:
		_wait -= dt
		if _wait < 0.0:
			_save()


func _changed() -> void:
	_wait = SAVE_AFTER


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _on:
		_save()


func _state() -> String:
	var w := get_window()
	return "%s %s %d" % [w.position, w.size, w.mode]


func _restore() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(_path) != OK:
		return
	for k in ["x", "y", "w", "h"]:
		if not cfg.has_section_key(SECTION, k):
			return
	var pos := Vector2i(int(cfg.get_value(SECTION, "x")), int(cfg.get_value(SECTION, "y")))
	var size := Vector2i(int(cfg.get_value(SECTION, "w")), int(cfg.get_value(SECTION, "h")))
	var maxed: bool = cfg.has_section_key(SECTION, "maximized") and bool(cfg.get_value(SECTION, "maximized"))
	if size.x < 320 or size.y < 180 or not _on_a_screen(Rect2i(pos, size)):
		return   # a monitor that's gone, or nonsense: keep the default place
	var w := get_window()
	w.size = size
	w.position = pos
	if maxed:
		w.mode = Window.MODE_MAXIMIZED


## At least a good piece of the title bar on some monitor, so it can be grabbed.
static func _on_a_screen(r: Rect2i) -> bool:
	var bar := Rect2i(r.position, Vector2i(r.size.x, 40))
	for i in DisplayServer.get_screen_count():
		var hit := DisplayServer.screen_get_usable_rect(i).intersection(bar)
		if hit.size.x >= 100 and hit.size.y >= 20:
			return true
	return false


func _save() -> void:
	_wait = -1.0
	var w := get_window()
	if w.mode not in [Window.MODE_WINDOWED, Window.MODE_MAXIMIZED]:
		return
	var cfg := ConfigFile.new()
	cfg.load(_path)   # keep anything else in it
	var maxed := w.mode == Window.MODE_MAXIMIZED
	cfg.set_value(SECTION, "maximized", maxed)
	if not maxed and w.mode == Window.MODE_WINDOWED:   # the size to come back to when un-maximised
		cfg.set_value(SECTION, "x", w.position.x)
		cfg.set_value(SECTION, "y", w.position.y)
		cfg.set_value(SECTION, "w", w.size.x)
		cfg.set_value(SECTION, "h", w.size.y)
	cfg.save(_path)
