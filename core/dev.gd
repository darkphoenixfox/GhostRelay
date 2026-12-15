## Dev aids driven by command-line flags, so a change can be checked without
## anyone at the keyboard (as in PinGames):
##   --press=start,wait,attack     logical buttons for player 1, one every 12 frames
##                                 hold:right:1.5 holds for seconds; keep:tab_l holds to the end
##                                 ("hold:right:1.5" holds for seconds, "wait" skips a slot)
##   --screenshot=<dir>            after the presses + the delay, save PNGs and quit
##   --screenshot-delay=N          frames to wait before the screenshot (default 30)
##   --screenshot-seq=N[,from]     also save the world's next N frames as seq_000.png ..., starting `from` frames in
##                                 (to catch what shows for one frame, such as at a camera cut)
##   --window-size=WxH             the window's size (e.g. 1280x800 for a Steam Deck)
##   --dev-screen=other|N          put the window on a monitor that isn't the main one
##   --dev-offscreen               start it off the desktop (dev_run.sh passes both)
extends Node

const Buttons = preload("res://game/sim/buttons.gd")
const STEP_FRAMES := 12

## The presses and screenshot run once a game, even when the title has its own
## dev node before the room's (--gr-title, D-209).
static var ran := false

## The low-res world's viewport, saved as world.png beside the window's image.
var world_viewport: SubViewport


func _ready() -> void:
	_place_window()
	if not (Config.flag("press") or Config.flag("screenshot")) or ran:
		return
	ran = true
	_run.call_deferred()


func _place_window() -> void:
	var w := get_window()
	var want := Config.value("window-size")
	if "x" in want:
		var parts := want.split("x")
		w.size = Vector2i(int(parts[0]), int(parts[1]))
	if Config.flag("dev-screen"):
		var main := DisplayServer.get_primary_screen()
		var n := -1
		var v := Config.value("dev-screen")
		if v.is_valid_int():
			n = int(v)
		else:
			for i in DisplayServer.get_screen_count():
				if i != main:
					n = i
					break
		if n >= 0 and n != main and n < DisplayServer.get_screen_count():
			var area := DisplayServer.screen_get_usable_rect(n)
			w.position = area.position + Vector2i(40, 60)
			return
	if Config.flag("dev-offscreen") or Config.flag("dev-screen"):
		w.position = Vector2i(-32000, -32000)   # never over the director's work


func _run() -> void:
	if Config.flag("screenshot-seq") and Config.flag("screenshot"):
		_sequence()
	await _frames(20)
	var presses := Config.value("press")
	if not presses.is_empty():
		for step in presses.split(","):
			await _do_step(step.strip_edges())
	if Config.flag("screenshot"):
		await _frames(int(Config.value("screenshot-delay", "30")))
		_capture(Config.value("screenshot"))
		get_tree().quit()


func _do_step(step: String) -> void:
	if step == "wait" or step.is_empty():
		await _frames(STEP_FRAMES)
		return
	if step == "back":   # BACK (Esc): the settings menu
		PlayerInput.forced_back = true
		await _frames(STEP_FRAMES)
		return
	if step.begins_with("keep:"):   # held from here to the end of the run (keep:tab_l,attack = aim, then fire)
		PlayerInput.forced[0] |= _bits(step.split(":")[1])
		return
	if step.begins_with("hold:"):
		var parts := step.split(":")
		var bits := _bits(parts[1])
		PlayerInput.forced[0] |= bits
		await get_tree().create_timer(parts[2].to_float() if parts.size() > 2 else 1.0).timeout
		PlayerInput.forced[0] &= ~bits
		await _frames(STEP_FRAMES)
		return
	var b := _bits(step)
	PlayerInput.forced[0] |= b
	await _frames(3)
	PlayerInput.forced[0] &= ~b
	await _frames(STEP_FRAMES)


func _bits(names: String) -> int:
	var out := 0
	for n in names.split("+"):
		out |= int(Buttons.NAMES.get(n, 0))
	return out


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _sequence() -> void:
	var parts := str(Config.value("screenshot-seq")).split(",")
	var dir: String = Config.value("screenshot")
	DirAccess.make_dir_recursive_absolute(dir)
	await _frames(int(parts[1]) if parts.size() > 1 else 0)
	for i in int(parts[0]):
		await RenderingServer.frame_post_draw
		if world_viewport != null:
			world_viewport.get_texture().get_image().save_png(dir.path_join("seq_%03d.png" % i))


func _capture(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	get_viewport().get_texture().get_image().save_png(dir.path_join("window.png"))
	if world_viewport != null:
		world_viewport.get_texture().get_image().save_png(dir.path_join("world.png"))
	print("Dev: screenshots saved to %s" % dir)
